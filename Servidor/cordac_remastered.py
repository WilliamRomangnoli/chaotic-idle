import json, math
from pathlib import Path
from collections import defaultdict
SIZE = 4096
FEET = [1280.0, 1273.63, 1266.65, 1259.1, 1251.06, 1242.59, 1233.75, 1224.63, 1215.29, 1205.82, 1196.3, 1186.81, 1177.44, 1168.28, 1159.42, 1150.97, 1143.02, 1135.67, 1129.02, 1123.19, 1118.27, 1114.37, 1111.61, 1110.1, 1108.45, 1107.25, 1106.62, 1106.5, 1106.82, 1107.52, 1108.54, 1109.82, 1111.29, 1112.89, 1114.54, 1116.19, 1117.76, 1119.19, 1120.4, 1121.32, 1121.88, 1122.0, 1121.6, 1120.6, 1118.93, 1116.5, 1113.81, 1111.92, 1110.74, 1110.19, 1110.18, 1110.62, 1111.43, 1112.53, 1113.82, 1115.2, 1116.6, 1117.92, 1119.04, 1119.88, 1120.32, 1120.24, 1119.53, 1118.06, 1115.68, 1112.92, 1110.91, 1109.63, 1109.02, 1109.01, 1109.53, 1110.46, 1111.71, 1113.16, 1114.69, 1116.19, 1117.55, 1118.65, 1119.42, 1119.77, 1119.63, 1118.95, 1117.69, 1115.82, 1113.17, 1110.35, 1108.28, 1106.86, 1106.02, 1105.69, 1105.77, 1106.2, 1106.9, 1107.79, 1108.8, 1109.87, 1110.92, 1111.9, 1112.73, 1113.35, 1113.71, 1113.76, 1113.43, 1112.69, 1111.48, 1110.1, 1111.61, 1114.38, 1118.27, 1123.2, 1129.04, 1135.7, 1143.07, 1151.04, 1159.5, 1168.37, 1177.54, 1186.93, 1196.43, 1205.95, 1215.43, 1224.76, 1233.87, 1242.69, 1251.15, 1259.17, 1266.69, 1273.66, 1279.81]
def north_blocked(x,y):
    q=max(0,min(4095,x))/32; i=int(q)
    return y < FEET[i]+(FEET[i+1]-FEET[i])*(q-i)+6
SPAWNS = [[2048,3955],[2048,3827]]
ROCK_IDS = (4,5,7,9,12,14,15)
BUCKETS = defaultdict(list)
for ident,(x,y,size,idx,solid) in enumerate(json.loads(Path(__file__).with_name('cordac_remastered_props.json').read_text())):
    if solid: BUCKETS[int(x//512),int(y//512)].append((x,y,(max(5,size*(.30 if idx in ROCK_IDS else .09))+6)**2,ident))
def in_abyss(x,y):
    dx,dy=x-2048,y-1455
    a=math.atan2(dy/334.8,dx/388.8)
    r=13*math.sin(5*a+.3)+12*math.sin(9*a+1.4)+6*math.sin(19*a-.8)
    return (dx/(370.0+r/2))**2+(dy/(315.0+.425*r))**2 < 1
def allowed(x,y,fallen=()):
    if not (6 <= x < 4090 and 6 <= y < 4090): return False
    if north_blocked(x,y): return False
    kx,ky=int(x//512),int(y//512)
    return not any(ident not in fallen and (x-px)**2+(y-py)**2 < radius for i in range(kx-1,kx+2) for j in range(ky-1,ky+2) for px,py,radius,ident in BUCKETS.get((i,j),()))
def step(x,y,dx,dy,fallen=()):
    n=max(1,math.ceil(math.hypot(dx,dy)/4)); dx/=n; dy/=n
    for _ in range(n):
        if in_abyss(x,y): break
        if allowed(x+dx,y+dy,fallen): x+=dx; y+=dy
        else:
            if allowed(x+dx,y,fallen): x+=dx
            if allowed(x,y+dy,fallen): y+=dy
    return x,y
