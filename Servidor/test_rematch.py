import asyncio,json
from test_deck_validation import sample
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
import server

async def until(w,t):
    while True:
        m=json.loads(await asyncio.wait_for(w.recv(),5))
        if m['type']==t:return m

async def send(w,t,**kw):
    if t=='join': kw['catalog_version']=server.CATALOG_VERSION; kw['map_revision']='cordac-187'; kw['deck']=sample(11 if kw.pop('creature')=='MAXXOR' else 12)
    await w.send(json.dumps(dict(type=t,**kw)))

async def main():
    async with serve(server.handler,'127.0.0.1',0) as listener:
        url='ws://127.0.0.1:'+str(listener.sockets[0].getsockname()[1])
        async with connect(url) as a,connect(url) as b,connect(url) as c:
            for w,n,k in [(a,'A','MAXXOR'),(b,'B','FRAFDO')]:
                await send(w,'join',name=n,creature=k)
                if w is a: await until(w,'waiting')
            await until(a,'match'); await until(b,'match')
            r=next(iter(server.rooms.values())); r['p'][1]['energy']=0
            await server.finish(r,0,'energia')
            await until(a,'result'); await until(b,'result')
            await send(a,'rematch'); await until(a,'rematch_waiting'); await until(b,'rematch_requested')
            await send(a,'rematch'); await until(a,'rematch_waiting')
            await send(b,'rematch')
            for w in [a,b]:
                m=await until(w,'match'); assert m['countdown']==server.PREPARATION_SECONDS
                assert [p['energy'] for p in m['players']]==[105,105]
                assert [p['creature'] for p in m['players']]==['MAXXOR','FRAFDO']
                assert all(p['cd']==[0]*4 for p in m['players'])
            r=next(r for r in server.rooms.values() if not r['done'])
            await server.finish(r,1,'tempo'); await until(a,'result'); await until(b,'result')
            await send(a,'rematch'); await until(a,'rematch_waiting')
            await send(b,'leave_result'); await until(a,'rematch_unavailable')
            await send(b,'join',name='B',creature='FRAFDO'); await until(b,'waiting')
            await send(c,'join',name='C',creature='MAXXOR')
            assert [p['name'] for p in (await until(b,'match'))['players']]==['B','C']
            await until(c,'match')
            print('PASS: mutual consent, duplicate vote, reset, cancellation, new matchmaking')

if __name__=='__main__': asyncio.run(main())
