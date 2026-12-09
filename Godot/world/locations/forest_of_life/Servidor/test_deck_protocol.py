import asyncio,json
from websockets.asyncio.client import connect
from websockets.asyncio.server import serve
import server
from test_deck_validation import sample

async def recv(w,t):
    while True:
        m=json.loads(await asyncio.wait_for(w.recv(),5))
        if m['type']==t:return m
async def main():
    async with serve(server.handler,'127.0.0.1',0) as listener:
        url='ws://127.0.0.1:'+str(listener.sockets[0].getsockname()[1])
        async with connect(url) as a,connect(url) as b:
            await a.send(json.dumps(dict(type='join',catalog_version=server.CATALOG_VERSION,map_revision='cordac-187',name='A',deck=dict(sample(),attacks=[0]*10))))
            await recv(a,'deck_error'); assert not server.queue
            for version in (None, 'old'):
                msg = dict(type='join',name='A',deck=sample())
                if version is not None: msg['catalog_version'] = version
                await a.send(json.dumps(msg)); await recv(a,'deck_error'); assert not server.queue
            for w,c in [(a,11),(b,12)]:
                await w.send(json.dumps(dict(type='join',catalog_version=server.CATALOG_VERSION,map_revision='cordac-187',name='Test',creature='INVALID',deck=sample(c))))
                if c == 11: await recv(w,'waiting')
            m=await recv(a,'match'); await recv(b,'match')
            assert m['location']=='cordac_falls' and m['initiative'] in (0,1)
            assert all(p['energy']==p['max_energy']==105 for p in m['players'])
            assert [p['creature'] for p in m['players']]==['MAXXOR','FRAFDO']
            r=server.clients[next(iter(server.clients))]; assert r['decks'][0]['build_points']==9
            await server.finish(r,0,'energia'); await recv(a,'result'); await recv(b,'result')
            for w in (a,b): await w.send('{"type":"rematch"}')
            await recv(a,'match'); await recv(b,'match')
            assert all(q['decks']==r['decks'] for q in server.rooms.values())
    print('PASS: invalid deck rejected, valid matchmaking, authoritative creature, rematch decks')
if __name__=='__main__': asyncio.run(main())
