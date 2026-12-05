"""Map registry sourced from the shared card catalog."""
from pathlib import Path
import zlib, random
from card_catalog import DATA
import cordac_remastered as cordac
MAPS = {int(k): v for k,v in DATA['location_maps'].items()}
BY_KEY = {v['key']: v for v in MAPS.values()}
MASKS = {k: zlib.decompress(Path(__file__).with_name(v['mask']).read_bytes()) for k,v in BY_KEY.items()}
for k,v in BY_KEY.items():
    assert len(MASKS[k]) == v['mask_size'][0]*v['mask_size'][1]
BY_KEY['cordac_falls'].update(size=[cordac.SIZE,cordac.SIZE], spawns=cordac.SPAWNS)
def select_location(decks):
    ids = [card for deck in decks for card in deck['locations'] if card in MAPS]
    if not ids: raise ValueError('No supported location')
    return MAPS[random.choice(ids)]
def allowed(x,y,key='cordac_falls'):
    if key == 'cordac_falls': return cordac.allowed(x,y)
    v=BY_KEY[key]; w,h=v['size']; mw,mh=v['mask_size']
    return 0 <= x < w and 0 <= y < h and MASKS[key][int(y/h*mh)*mw+int(x/w*mw)] > 127
def step(x,y,dx,dy,key='cordac_falls'):
    if key == 'cordac_falls': return cordac.step(x,y,dx,dy)
    if allowed(x+dx,y+dy,key): return x+dx,y+dy
    if allowed(x+dx,y,key): x+=dx
    if allowed(x,y+dy,key): y+=dy
    return x,y
