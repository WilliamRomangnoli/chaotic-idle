"""Map registry sourced from the shared card catalog."""
from pathlib import Path
import zlib, random, json
FOREST_CELLS=json.loads(Path(__file__).with_name("forest_environment.json").read_text())["cells"]
from card_catalog import DATA
import cordac_remastered as cordac
MAPS = {int(k): v for k,v in DATA['location_maps'].items()}
BY_KEY = {v['key']: v for v in MAPS.values()}
MASKS = {k: zlib.decompress(Path(__file__).with_name(v['mask']).read_bytes()) for k,v in BY_KEY.items() if 'mask' in v}
for k,v in BY_KEY.items():
    if k not in MASKS: continue
    assert len(MASKS[k]) == v['mask_size'][0]*v['mask_size'][1]
BY_KEY['cordac_falls'].update(size=[cordac.SIZE,cordac.SIZE], spawns=cordac.SPAWNS)
def select_location(decks):
    ids = [card for deck in decks for card in deck['locations'] if card in MAPS]
    if not ids: raise ValueError('No supported location')
    return MAPS[random.choice(ids)]
def allowed(x,y,key='cordac_falls',fallen=()):
    if key == 'cordac_falls': return cordac.allowed(x,y)
    v=BY_KEY[key]; w,h=v['size']
    if not (0 <= x < w and 0 <= y < h): return False
    if key not in MASKS: return True
    mw,mh=v['mask_size']
    cell=int(y/h*mh)*mw+int(x/w*mw)
    if MASKS[key][cell]>127: return True
    ids=FOREST_CELLS.get(str(cell),[]) if key=='forest_of_life' else []
    return bool(ids) and isinstance(fallen,dict) and all(i in fallen and fallen[i].get('landed',False) for i in ids)
FOREST_FOOTPRINT = ((0, -6), (-4, -4), (-2, -4), (0, -4), (2, -4), (4, -4), (-4, -2), (-2, -2), (0, -2), (2, -2), (4, -2), (-6, 0), (-4, 0), (-2, 0), (0, 0), (2, 0), (4, 0), (6, 0), (-4, 2), (-2, 2), (0, 2), (2, 2), (4, 2), (-4, 4), (-2, 4), (0, 4), (2, 4), (4, 4), (0, 6))
def movement_allowed(x,y,key,fallen):
    if key != "forest_of_life": return allowed(x,y,key,fallen)
    return all(allowed(x+ox,y+oy,key,fallen) for ox,oy in FOREST_FOOTPRINT)

def step(x,y,dx,dy,key='cordac_falls',fallen=()):
    if key == 'cordac_falls': return cordac.step(x,y,dx,dy,fallen)
    import math
    count = max(1, math.ceil(math.hypot(dx,dy)/4))
    dx,dy=dx/count,dy/count
    for _ in range(count):
        if movement_allowed(x+dx,y+dy,key,fallen): x,y=x+dx,y+dy
        else:
            if movement_allowed(x+dx,y,key,fallen): x+=dx
            if movement_allowed(x,y+dy,key,fallen): y+=dy
    return x,y
