import math
from location_maps import step, BY_KEY
import combat_status as status
from tcg_damage import gear_flag

BODY_DISTANCE = 48.0
CONTACT_RECOIL = 35.0

from combat_geometry import wall_blocks

def move_pair(players, moves, now, location=None, walls=()):
    # Sweep relative motion, including dash and Flash Kick, in small steps.
    a,b=players
    def move(p,dx,dy):
        if location in BY_KEY:
            p['x'], p['y'] = step(p['x'], p['y'], dx, dy, location)
            return
        p['x']=max(24,min(1310,p['x']+dx)); p['y']=max(30,min(734,p['y']+dy))
    steps=max(1,math.ceil(max(math.hypot(*m) for m in moves)/4))
    for _ in range(steps):
        old=[(p['x'],p['y']) for p in players]
        for p,(dx,dy) in zip(players,moves): move(p,dx/steps,dy/steps)
        for p,prev in zip(players,old):
            if wall_blocks(walls,now,prev,(p['x'],p['y']),True):
                p['x'],p['y']=prev; p['dash_left']=0
        dx,dy=b['x']-a['x'],b['y']-a['y']
        d=math.hypot(dx,dy)
        if d>=BODY_DISTANCE: continue
        for p,(x,y) in zip(players,old): p['x'],p['y']=x,y
        dx,dy=b['x']-a['x'],b['y']-a['y']; d=math.hypot(dx,dy)
        nx,ny=(dx/d,dy/d) if d>1e-6 else (1,0)
        for p in players: p['dash_left']=0
        if now>=max(p.get('contact_until',0) for p in players):
            for p,sign in ((a,-1),(b,1)):
                status.damage(p,2)
                p['contact_until']=now+.5
                if not gear_flag(p,'immobile'):
                    p['recoil_until']=now+.15
                    p['recoil_x']=sign*nx*CONTACT_RECOIL/.15
                    p['recoil_y']=sign*ny*CONTACT_RECOIL/.15
        break

