import server
import asyncio,json
from test_deck_validation import sample
from websockets.asyncio.client import connect
async def until(w,t):
    while True:
        m=json.loads(await asyncio.wait_for(w.recv(),5))
        if m['type']==t:return m
async def main():
    async with connect('ws://127.0.0.1:8765') as a, connect('ws://127.0.0.1:8765') as b, connect('ws://127.0.0.1:8765') as c, connect('ws://127.0.0.1:8765') as d:
        for i,w in enumerate([a,b,c,d]):
            await w.send(json.dumps(dict(type='join',catalog_version=server.CATALOG_VERSION,map_revision='cordac-187',name=str(i),deck=sample(11+i%2))))
            if i%2 == 0: await until(w,'waiting')
        for i,w in enumerate([a,b,c,d]):
            m=await until(w,'match'); assert m['you']==i%2; assert [p['name'] for p in m['players']]==[str(i//2*2),str(i//2*2+1)]
        await a.send(json.dumps(dict(type='input',x=1,y=0,run=True,jump=True,attack=0)))
        for w in [a,b,c,d]:
            m=await until(w,'state'); assert m['countdown']>0 and m['remaining']==180
            assert m['players'][0]['x']==240 and m['players'][0]['vz']==0 and m['players'][0]['cd']==[0]*4
        for w in [a,b,c,d]:
            while (await until(w,'state'))['countdown']>0: pass
        for _ in range(34):
            await a.send(json.dumps(dict(type='input',x=1,y=0,run=True))); await asyncio.sleep(.05)
        await a.send(json.dumps(dict(type='input',x=0,y=0,attack=3)))
        for _ in range(100):
            m=await until(b,'state')
            if m['players'][0]['x']>300 and m['players'][1]['energy']<105:break
        else: raise AssertionError('damage')
        m=await until(d,'state'); assert m['players'][1]['energy']==105
        await a.close(); assert (await until(b,'result'))['winner']==1
        print('PASS: FIFO, isolated rooms, movement, damage, disconnect')
if __name__ == "__main__":
    asyncio.run(main())
