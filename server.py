import asyncio, json, math, os, time, uuid
from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed
queue=[]; rooms={}; clients={}
async def send(ws, msg):
    try: await asyncio.wait_for(ws.send(json.dumps(msg)), 1)
    except (ConnectionClosed, TimeoutError): pass
async def broadcast(room,msg):
    await asyncio.gather(*(send(w,msg) for w in room['ws']))
def player(name, creature, i):
    return dict(name=name,creature=creature,x=240+480*i,y=240,dx=0,dy=0,fx=1-2*i,fy=0,energy=100,mugic=2 if creature=="MAXXOR" else 0,run=False,height=0,vz=0,cd=[0]*4,last=0,pose=0,attack=-1,dash_left=0.0,dash_cd=0.0,dash_x=0.0,dash_y=0.0)
def snapshot(r):
    now=time.monotonic()
    return dict(type='state',players=r['p'],remaining=min(180,max(0,math.ceil(r['end']-now))),countdown=max(0,math.ceil(r['start']-now)))
async def finish(r,winner,reason):
    if r['done']: return
    r['done']=True
    r['votes']=set()
    r['eligible']=reason!='desconexão'
    await broadcast(r,dict(type='result',winner=winner,reason=reason))
async def tick(r):
    try:
        while not r['done']:
            await asyncio.sleep(.05); now=time.monotonic()
            if now < r['start']:
                await broadcast(r,snapshot(r))
                continue
            for p in r['p']:
                if now-p['last']>.5: p['dx']=p['dy']=0
                speed=260 if p['run'] else 140
                p['dash_cd']=max(0,p['dash_cd']-.05)
                step=min(.05,p['dash_left'])
                p['dash_left']=max(0,p['dash_left']-step)
                mx=p['dash_x']*(120/.18)*step+p['dx']*speed*(.05-step)
                my=p['dash_y']*(120/.18)*step+p['dy']*speed*(.05-step)
                p['x']=max(72,min(888,p['x']+mx)); p['y']=max(110,min(350,p['y']+my))
            for pattern in r['patterns'][:]:
                i,k,x,y,fx,fy,start,remaining=pattern
                target=r['p'][1-i]; age=now-start
                if k==0:
                    for j in list(remaining):
                        if age<j*.12: continue
                        remaining.remove(j)
                        distance=50+j*50
                        if math.hypot(target['x']-x-fx*distance,target['y']-y-fy*distance)<=25:
                            target['energy']=max(0,target['energy']-20)
                            remaining.clear(); break
                elif age>=.25:
                    distance=min(240,(age-.25)*440)
                    for j in list(remaining):
                        angle=math.radians(-30+j*10)
                        dx=fx*math.cos(angle)-fy*math.sin(angle)
                        dy=fx*math.sin(angle)+fy*math.cos(angle)
                        if math.hypot(target['x']-x-dx*(30+distance),target['y']-y-dy*(30+distance))<=42:
                            target['energy']=max(0,target['energy']-40/7)
                            remaining.remove(j)
                        elif distance>=240: remaining.remove(j)
                if not remaining: r['patterns'].remove(pattern)
            for a in r['hits'][:]:
                i,k,x,y,fx,fy,start=a; age=now-start; target=r['p'][1-i]; creature=r['p'][i]['creature']
                projectile=k==0 or (k==2 and creature=='FRAFDO')
                if projectile:
                    if age<.25: continue
                    distance=min(320,(age-.25)*440); cx=x+fx*(30+distance); cy=y+fy*(30+distance); radius=55 if k==0 else 90
                    hit=math.hypot(target['x']-cx,target['y']-cy)<=radius
                    if not hit and distance<320: continue
                else:
                    delay=[.25,.57,.65,.1][k]
                    if age<delay: continue
                    distance=([0,150,170,40] if creature=='FRAFDO' else [0,90,170,40])[k]
                    hit=math.hypot(target['x']-x-fx*distance,target['y']-y-fy*distance)<=[55,85,90,55][k]
                r['hits'].remove(a)
                if hit: target['energy']=max(0,target['energy']-[20,30,40,10][k])
            await broadcast(r,snapshot(r))
            e=[p['energy'] for p in r['p']]
            if min(e)==0 or now>=r['end']: await finish(r,-1 if e[0]==e[1] else int(e[1]>e[0]),'energia' if min(e)==0 else 'tempo')
    finally: rooms.pop(r['id'],None)
async def start_match(pair):
    rid=uuid.uuid4().hex
    start=time.monotonic()+3
    room=dict(start=start,id=rid,ws=[q[0] for q in pair],p=[player(q[1],q[2],i) for i,q in enumerate(pair)],end=start+180,hits=[],done=False,patterns=[])
    rooms[rid]=room
    for w in room['ws']: clients[w]=room
    await asyncio.gather(*(send(w,dict(type='match',you=i,players=room['p'],countdown=3)) for i,w in enumerate(room['ws'])))
    asyncio.create_task(tick(room))

async def leave_result(ws,r):
    if clients.get(ws) is r: clients[ws]=None
    if r.get('eligible'):
        r['eligible']=False
        r['votes'].clear()
        other=r['ws'][1-r['ws'].index(ws)]
        if clients.get(other) is r:
            await send(other,dict(type='rematch_unavailable'))

async def request_rematch(ws,r):
    if not r.get('eligible') or any(clients.get(w) is not r for w in r['ws']):
        await send(ws,dict(type='rematch_unavailable'))
        return
    r['votes'].add(ws)
    if len(r['votes'])==2:
        r['eligible']=False
        await start_match([(w,p['name'],p['creature']) for w,p in zip(r['ws'],r['p'])])
    else:
        await send(ws,dict(type='rematch_waiting'))
        other=r['ws'][1-r['ws'].index(ws)]
        if clients.get(other) is r:
            await send(other,dict(type='rematch_requested'))

def cast_mugic(p, slot):
    if type(slot) is not int or slot != 0 or p['creature'] != 'MAXXOR' or p['mugic'] < 1 or p['energy'] <= 0:
        return False
    p['mugic'] -= 1
    p['energy'] = min(100, p['energy'] + 20)
    return True

async def handler(ws):
    clients[ws]=None
    try:
        async for raw in ws:
            try: m=json.loads(raw)
            except (ValueError,TypeError): continue
            if not isinstance(m,dict): continue
            t=m.get('type'); r=clients[ws]
            if t=='join' and r is None and not any(q[0]==ws for q in queue):
                c=m.get('creature'); name=m.get('name')
                if c not in ('MAXXOR','FRAFDO') or not isinstance(name,str): continue
                queue.append((ws,name[:24] or 'Player',c)); await send(ws,{'type':'waiting'})
                if len(queue)>=2:
                    await start_match([queue.pop(0),queue.pop(0)])
            elif r and r['done'] and t=='rematch':
                await request_rematch(ws,r)
            elif r and r['done'] and t=='leave_result':
                await leave_result(ws,r)
            elif r and t=='mugic':
                i=r['ws'].index(ws); p=r['p'][i]
                ok=False
                if not r['done'] and r['start'] <= time.monotonic() < r['end'] and all(q['energy'] > 0 for q in r['p']):
                    ok=cast_mugic(p,m.get('slot'))
                await send(ws,dict(type='mugic_result',mugic=p['mugic'],ok=ok))
            elif r and not r['done'] and t=='input':
                i=r['ws'].index(ws); p=r['p'][i]; now=time.monotonic()
                if now < r['start']: continue
                try: x=float(m.get('x',0)); y=float(m.get('y',0))
                except (ValueError,TypeError): continue
                if not math.isfinite(x) or not math.isfinite(y): continue
                norm=max(1,math.hypot(x,y)); p['dx']=x/norm; p['dy']=y/norm; p['run']=m.get('run') is True; p['last']=now
                if math.hypot(x,y)>.1: p['fx']=x/math.hypot(x,y); p['fy']=y/math.hypot(x,y)
                if m.get('jump') is True and p['dash_cd']<=0:
                    p['dash_x'],p['dash_y']=p['fx'],p['fy']
                    p['dash_left']=.18
                    p['dash_cd']=10.0
                k=m.get('attack',-1)
                if type(k) is int and 0<=k<4 and now>=p['cd'][k]:
                    try:
                        ax=float(m.get('aim_x',p['fx'])); ay=float(m.get('aim_y',p['fy']))
                    except (ValueError,TypeError,OverflowError): continue
                    length=math.hypot(ax,ay)
                    if not math.isfinite(length) or length<.001: continue
                    p['fx']=ax/length; p['fy']=ay/length
                    p['cd'][k]=now+[1,3,6,.35][k]; p['attack']=k; p['pose']=now
                    if (k==0 and p['creature']!='FRAFDO') or (k==2 and p['creature']=='FRAFDO'):
                        r['patterns'].append((i,k,p['x'],p['y'],p['fx'],p['fy'],now,set(range(5 if k==0 else 7))))
                    else:
                        r['hits'].append((i,k,p['x'],p['y'],p['fx'],p['fy'],now))
                    await broadcast(r,dict(type='attack',who=i,k=k,x=p['x'],y=p['y'],fx=p['fx'],fy=p['fy']))
    except ConnectionClosed: pass
    finally:
        queue[:]=[q for q in queue if q[0]!=ws]; r=clients.pop(ws,None)
        if r and not r['done']: await finish(r,1-r['ws'].index(ws),'desconexão')
        elif r: await leave_result(ws,r)
async def main():
    async with serve(handler,'0.0.0.0',int(os.getenv('PORT','8765')),max_size=4096,ping_interval=20): await asyncio.Future()
if __name__=='__main__': asyncio.run(main())
