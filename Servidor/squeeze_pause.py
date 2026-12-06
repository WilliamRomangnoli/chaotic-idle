def resume(room, now):
    elapsed = max(0, now-room.pop('squeeze_started'))
    room['end'] += elapsed
    for p in room['p']:
        for key in ('last','pose','cast_until','contact_until','recoil_until'):
            if p.get(key,0): p[key] += elapsed
        p['cd'] = [v+elapsed if v else 0 for v in p['cd']]
        p['dx']=p['dy']=0
    def shift(a): return a[:6]+(a[6]+elapsed,)+a[7:]
    room['hits'] = [shift(a) for a in room['hits']]
    room['patterns'] = [shift(a) for a in room['patterns']]
    room['zone_state'] = {shift(a):v for a,v in room.get('zone_state',{}).items()}
    for effect in room.get('effects',[]): effect['deadline'] += elapsed
    room['blind_zones'] = [(i,x,y,t+elapsed) for i,x,y,t in room.get('blind_zones',[])]
    room.pop('squeeze_slot',None)
