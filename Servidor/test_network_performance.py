import asyncio,json,math
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
from test_deck_validation import sample
import server

async def until(ws, predicate):
    async with asyncio.timeout(5):
        while True:
            msg=json.loads(await ws.recv())
            if predicate(msg): return msg

async def main():
    server.PREPARATION_SECONDS=.15
    async with serve(server.handler,'127.0.0.1',0) as listener:
        url='ws://127.0.0.1:'+str(listener.sockets[0].getsockname()[1])
        async with connect(url) as a,connect(url) as b:
            for i,w in enumerate((a,b)):
                await w.send(json.dumps(dict(type='join',catalog_version=server.CATALOG_VERSION,map_revision='cordac-187',name=str(i),deck=sample(11+i))))
                if i == 0: await until(w,lambda m:m['type']=='waiting')
            for w in (a,b): await until(w,lambda m:m['type']=='match')
            await until(a,lambda m:m['type']=='state' and not m['countdown'])
            await a.send(json.dumps(dict(type='ping',nonce=123)))
            await until(a,lambda m:m['type']=='pong' and m['nonce']==123)
            await a.send(json.dumps(dict(type='input',seq=1,x=1,y=0)))
            first=await until(a,lambda m:m['type']=='state' and m['players'][0]['ack']==1)
            last=first
            for _ in range(6): last=await until(a,lambda m:m['type']=='state')
            assert abs((last['server_time']-first['server_time'])-.2)<.08
            assert abs(last['players'][0]['x']-first['players'][0]['x']-28)<.01
            await a.send(json.dumps(dict(type='input',seq=2,x=0,y=0)))
            await a.send(json.dumps(dict(type='input',seq=1,x=-1,y=0)))
            stopped=await until(a,lambda m:m['type']=='state' and m['players'][0]['ack']==2)
            assert stopped['players'][0]['dx']==0
            await a.send(json.dumps(dict(type='input',seq=3,x=1,y=0,jump=True)))
            dash=await until(a,lambda m:m['type']=='state' and m['players'][0]['ack']==3)
            assert dash['players'][0]['dash_cd']>9
            await a.send(json.dumps(dict(type='input',seq=4,x=0,y=0,attack=3,aim_x=1,aim_y=0)))
            attack=await until(a,lambda m:m['type']=='attack')
            assert attack['server_time']>0
            paused=await until(a,lambda m:m['type']=='state' and m['players'][0]['ack']==4)
            assert paused['players'][0]['cast_locked'] and paused['players'][0]['dash_left']==0
            assert 'last' not in paused['players'][0]
            print('PASS: real WebSocket, ping, 30 Hz, movement, sequence, dash, attack timestamp, cast lock')
    p=[server.player('A','MAXXOR',0),server.player('B','FRAFDO',1)]
    p[0]['x']=400;p[1]['x']=450
    server.move_pair(p,[(20,0),(-20,0)],100)
    assert p[0]['energy']==98 and p[1]['energy']==98
    assert p[0]['recoil_x']<0<p[1]['recoil_x']
    print('PASS: collision and recoil')

if __name__=='__main__': asyncio.run(main())
