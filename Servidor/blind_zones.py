import math
RADIUS = 55.0
DELAY = .90
HOLD = 10.0

def add(room, owner, p, now):
    room.setdefault('blind_zones', []).append((owner,p['x']+200*p['fx'],p['y']+200*p['fy'],now+DELAY))

def refresh(room, now):
    zones = room.setdefault('blind_zones', [])
    zones[:] = [z for z in zones if now < z[3]+HOLD]
    for i,p in enumerate(room['p']):
        p['blind'] = any(owner != i and start <= now and math.hypot(p['x']-x,p['y']-y)<=RADIUS for owner,x,y,start in zones)
