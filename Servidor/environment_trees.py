"""Battle-local Cordac tree state. IDs are indices in the shared prop list."""
import json, math
from pathlib import Path
from attack_database import ATTACK_COSTS
from combat_geometry import segment_distance
import combat_status as status
ROWS=json.loads(Path(__file__).with_name('cordac_remastered_props.json').read_text())
ROCK_IDS=(4,5,7,9,12,14,15)
TREES={i:r for i,r in enumerate(ROWS) if r[3] in (0,1,2,16,17,18,19,20,25,26,27)+ROCK_IDS}
FALL_TIME=.8
FOREST_DATA=json.loads(Path(__file__).with_name('forest_environment.json').read_text())
FOREST_ROWS=FOREST_DATA['rows']
FOREST_CELLS=FOREST_DATA['cells']
FOREST={i:r[:5] for i,r in enumerate(FOREST_ROWS)}
def props(room):
    return FOREST if room.get('location')=='forest_of_life' else TREES
def radius(room,i,w,idx):
    return FOREST_ROWS[i][5] if room.get('location')=='forest_of_life' else max(5,w*(.30 if idx in ROCK_IDS else .09))


def first_tree(fallen,a,b,room=None):
    room=room or {}
    if room.get('location')=='forest_of_life':
        count=max(1,math.ceil(math.dist(a,b)))
        for j in range(count+1):
            x=a[0]+(b[0]-a[0])*j/count
            y=a[1]+(b[1]-a[1])*j/count
            if not (0<=x<6016 and 0<=y<3328): continue
            for i in FOREST_CELLS.get(str(int(y/4)*1504+int(x/4)),[]):
                if not fallen.get(i,{}).get('landed',False): return i
        return None
    candidates=[]
    for i,(x,y,w,idx,solid) in props(room).items():
        if i in fallen and fallen[i].get("landed",False): continue
        if segment_distance((a[0]-x,a[1]-y),(b[0]-x,b[1]-y))<=radius(room,i,w,idx):
            candidates.append((math.hypot(x-a[0],y-a[1]),i))
    return min(candidates)[1] if candidates else None

def impact(room,i,card,dx,dy,now):
    if ATTACK_COSTS.get(card,0)<=1: return
    if room.get('location')=='forest_of_life' and props(room)[i][3]!=0: return
    fallen=room.setdefault('trees',{})
    if i in fallen: return
    length=math.hypot(dx,dy)
    dx,dy=(dx/length,dy/length) if length else (1,0)
    fallen[i]={'dx':dx,'dy':dy,'end':now+FALL_TIME,'landed':False}

def cover(room,card,a,b,now):
    if room.get('location') not in ('cordac_falls','forest_of_life'): return False
    i=first_tree(room.setdefault('trees',{}),a,b,room)
    if i is None: return False
    impact(room,i,card,b[0]-a[0],b[1]-a[1],now)
    return True

def tick(room,now):
    for i,s in room.get('trees',{}).items():
        if s['landed'] or now<s['end']: continue
        s['landed']=True
        if props(room)[i][3] in ROCK_IDS: continue
        x,y,w,*_=props(room)[i]; dx,dy=s['dx']*w*.8,s['dy']*w*.8
        for p in room['p']:
            if p['energy']>0 and segment_distance((x-p['x'],y-p['y']),(x+dx-p['x'],y+dy-p['y']))<=24+radius(room,i,w,0):
                status.apply(p,'stun',1.5); p['dash_left']=0

def snapshot(room,now):
    return [[i,s['dx'],s['dy'],(0 if s['landed'] else max(0.001,s['end']-now))] for i,s in room.get('trees',{}).items()]

def area_impact(room, card, origin, direction, distance, age, now, caster=None, pulse=None):
    """Evaluate environmental contacts independently of creature hits."""
    from attack_execution import execution, kind
    from combat_geometry import rock_contains
    if room.get('location') not in ('cordac_falls','forest_of_life') or ATTACK_COSTS.get(card,0)<=1: return
    spec=execution(card); k=kind(card); x,y=origin; fx,fy=direction
    for i,(tx,ty,w,idx,solid) in props(room).items():
        if i in room.get('trees',{}): continue
        dx,dy=tx-x,ty-y; d=math.hypot(dx,dy); along=dx*fx+dy*fy; cross=abs(dx*fy-dy*fx)
        hit=False
        if k=='wave' and pulse is not None: hit=rock_contains(x,y,fx,fy,pulse,tx,ty)
        elif k=='fan' and age>=.25:
            travel=30+min(240,(age-.25)*330)
            hit=any(math.hypot(dx-travel*math.cos(math.atan2(fy,fx)+math.radians(-30+j*10)),dy-travel*math.sin(math.atan2(fy,fx)+math.radians(-30+j*10)))<=42 for j in range(7))
        elif k=='radial' and age>=spec['delay']: hit=d<=spec['radius']+radius(room,i,w,idx) and d<=spec['radius']*min(1,(age-spec['delay'])/spec['duration'])+24+radius(room,i,w,idx)
        elif k=='area' and age>=spec['delay']: hit=math.hypot(dx-fx*distance,dy-fy*distance)<=spec['radius']
        elif k=='cone' and age>=.4: hit=d<=260 and along>=d*math.cos(math.pi/6)
        elif k=='sweep' and age>=.15: hit=0<=along<=spec['reach'] and abs(along-spec['reach']*min(1,(age-.15)/spec['duration']))<=45 and cross<=max(15,along*math.tan(math.pi/6))
        elif k=='periodic' and .6<=age<2.6: hit=math.hypot(dx-fx*distance,dy-fy*distance)<=65
        elif k=='barrier' and .35<=age<2.35:
            from combat_geometry import vine_contains
            hit=vine_contains(x,y,fx,fy,distance,tx,ty)
        elif k in ('melee','lunge') and age>=(.2 if k=='lunge' else .35): hit=math.hypot(tx-(caster or origin)[0],ty-(caster or origin)[1])<=100
        elif k=='retreat' and age>=.4: hit=d<=120
        elif k=='split' and age>=.15:
            u=min(1,(age-.15)/.65); lateral=min(65,distance*65/220)*math.sin(math.pi*u)
            hit=any(math.hypot(dx-fx*distance*u+fy*s*lateral,dy-fy*distance*u-fx*s*lateral)<=32 for s in (-1,1)) if u<1 else math.hypot(dx-fx*distance,dy-fy*distance)<=55
        if hit: impact(room,i,card,dx,dy,now)


def queue(room,card,origin,direction,distance,now,who):
    from attack_execution import kind
    if room.get('location') in ('cordac_falls','forest_of_life') and ATTACK_COSTS.get(card,0)>1 and kind(card) not in ('projectile','homing','heal'):
        room.setdefault('environment_hits',[]).append((card,origin,direction,distance,now,who))

def tick_attacks(room,now):
    from attack_execution import kind
    from combat_geometry import ROCK_COUNT, ROCK_FIRST, ROCK_INTERVAL
    for a in room.get('environment_hits',[])[:]:
        card,origin,direction,distance,start,who=a
        age=now-start
        p=room['p'][who]
        if kind(card)=='wave':
            for j in range(ROCK_COUNT):
                if age>=ROCK_FIRST+j*ROCK_INTERVAL:
                    area_impact(room,card,origin,direction,distance,age,now,pulse=j)
        else:
            area_impact(room,card,origin,direction,distance,age,now,(p['x'],p['y']))
        if age>3.0: room['environment_hits'].remove(a)
