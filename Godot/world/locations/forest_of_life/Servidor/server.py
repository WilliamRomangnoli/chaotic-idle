import environment_trees as trees
from attack_execution import effect_rule as attack_effect_rule
import asyncio, json, math, os, time, uuid, random, secrets
from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed
from attack_deck import AttackDeck
from location_maps import select_location
from combat_geometry import projectile_delay, projectile_clashes, wall_blocks, blocked, vine_contains, projectile_position, rock_contains, ROCK_FIRST, ROCK_INTERVAL, ROCK_COUNT
from attack_execution import execution, kind
import combat_status as status
import blind_zones
import hive
from effect_executor import execute as execute_effect
from attack_database import CARDS, cooldown_for_card
from card_catalog import DATA as CATALOG, VERSION as CATALOG_VERSION
from deck_validation import validate_deck, CREATURES, MUGIC_CARDS
queue=[]; rooms={}; clients={}
private_rooms={}
ROOM_ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
PREPARATION_SECONDS = 8
TICK_DT = 1.0 / 30
PRIVATE_FIELDS = {"last", "pose", "attack", "cast_until", "contact_until", "recoil_until", "feedback_seq"}
async def send(ws, msg):
    try: await asyncio.wait_for(ws.send(json.dumps(msg,separators=(",", ":"))), 1)
    except (ConnectionClosed, TimeoutError): pass
async def broadcast(room,msg):
    await asyncio.gather(*(send(w,msg) for w in room['ws']))
from tcg_damage import RULES, deck_damage, discipline, apply_damage, gear_flag, hit_card
from battlegears import GEAR_CARDS, equip, sacrifice, sync_intimidate
def player(name, creature, i, deck=None):
    gear = "" if deck is None else GEAR_CARDS.get(deck["categories"]["battlegear"][0], "")
    mugics = ["song_of_resurgence", None, None] if deck is None else [MUGIC_CARDS[card][0] if card != -1 else None for card in deck["categories"]["mugic"]]
    mugics += [None] * (3 - len(mugics))
    return dict(name=name,creature=creature,discipline_modifiers={},status_effects=[],battlegear=gear,gear_state="active" if gear else "empty",x=427+480*i,y=375,dx=0,dy=0,fx=1-2*i,fy=0,energy=100,strike_ready=RULES["creatures"][creature].get("ability")=="first_strike",mugic=CATALOG["creature_stats"].get(creature.lower(), {}).get("mugic",0),mugic_slots=mugics,mugic_spent=[False]*3,run=False,height=0,vz=0,cd=[0]*4,last=0,pose=0,attack=-1,dash_left=0.0,dash_cd=0.0,dash_x=0.0,dash_y=0.0)
def pause_cast(p, now, duration):
    p["cast_until"] = max(p.get("cast_until", 0), now + duration)
    p["dash_left"] = 0.0

def attack_pause(card):
    return 1.75 if card == 5 else execution(card).get("pause", .25)

def snapshot(r):
    now=time.monotonic()
    return dict(type='state',trees=trees.snapshot(r,now),server_time=now,players=[dict({k:v for k,v in p.items() if k not in PRIVATE_FIELDS}, cast_locked=now < p.get('cast_until',0), cast_left=max(0,p.get('cast_until',0)-now), recoil_left=max(0,p.get('recoil_until',0)-now), **movement_state(p), ack=p.get('ack',0)) for p in r['p']],remaining=min(180,max(0,math.ceil(r['end']-now))),countdown=max(0,math.ceil(r['start']-now)))
async def finish(r,winner,reason):
    if r['done']: return
    r['done']=True
    for key in ('hits','patterns','effects','zone_state','rock_walls','blind_zones','environment_hits'):
        r.get(key,[]).clear()
    r['votes']=set()
    r['eligible']=reason!='desconexão'
    await broadcast(r,dict(type='result',winner=winner,reason=reason))
from combat_movement import move_pair, BODY_DISTANCE, CONTACT_RECOIL
from combat_motion_state import movement_step, movement_state

from squeeze_pause import resume as resume_squeeze

KNOCKBACK_DISTANCE = {70: 100, 50: 90, 1: 80, 64: 80, 80: 60, 5: 50, 79: 50, 60: 40, 45: 30}

def environment_hit(r,i,k,target,bonus,now,origin,fraction=1,heading=None):
    if not trees.cover(r,k,origin,(target['x'],target['y']),now):
        result = hit_card(r['p'][i],k,target,bonus,fraction=fraction)
        distance = KNOCKBACK_DISTANCE.get(k,0)
        if distance and target['energy']>0 and not gear_flag(target,'immobile'):
            dx,dy = heading if heading is not None and k not in (70,79,45) else (target['x']-origin[0],target['y']-origin[1])
            length=math.hypot(dx,dy)
            if length>1e-6:
                target.update(knockback_left=.2,knockback_x=dx/length*distance/.2,knockback_y=dy/length*distance/.2,dash_left=0.)
        return result

async def tick(r):
    try:
        deadline=time.monotonic()
        while not r['done']:
            deadline += TICK_DT
            await asyncio.sleep(max(0,deadline-time.monotonic())); now=time.monotonic()
            if now-deadline > TICK_DT: deadline=now
            if now < r['start']:
                await broadcast(r,snapshot(r))
                continue
            if 'squeeze_started' in r:
                if now < r['orb_deadline']:
                    continue
                i=next(iter(r['orb_pending']))
                r['attack_decks'][i].choose_squeeze(0)
                used=r['attack_decks'][i].use(r['squeeze_slot'], recycle=False)
                r['orb_pending'].clear()
                resume_squeeze(r,now)
                r['orb_deadline']=0
                await send(r['ws'][i],dict(type='attack_deck',used=used,**r['attack_decks'][i].state()))
                await broadcast(r,dict(type='orb_close'))
                continue
            if r['orb_pending']:
                if not r['orb_deadline']:
                    r['orb_deadline']=now+10.8
                    for i,w in enumerate(r['ws']):
                        await send(w,dict(type='orb_open',cards=r['attack_decks'][i].foresight() if i in r['orb_pending'] else [],seconds=10.8))
                if now >= r['orb_deadline']:
                    for i in list(r['orb_pending']):
                        r['attack_decks'][i].choose_foresight(0)
                    r['orb_pending'].clear()
                if r['orb_pending']:
                    r['end']=now+180
                    await broadcast(r,snapshot(r))
                    continue
                r['end']=now+180
            if r['orb_deadline'] and not r['orb_pending']:
                r['orb_deadline']=0
                r['end']=now+180
                await broadcast(r,dict(type='orb_close'))
            trees.tick(r,now)
            trees.tick_attacks(r,now)
            resolve_effects(r, now)
            moves=[]
            for p in r['p']:
                moves.append(movement_step(p,now,TICK_DT))
            move_pair(r['p'],moves,now,r.get('location'),r.get('rock_walls',[]),r.get('trees',{}))
            if any(p.get('abyss_fall',False) for p in r['p']):
                await broadcast(r,snapshot(r))
                e=[p['energy'] for p in r['p']]
                await finish(r,-1 if e[0]==e[1] else int(e[1]>e[0]),'energia')
                return
            blind_zones.refresh(r, now)
            r['rock_walls']=[w for w in r.get('rock_walls',[]) if now-w[4]<15+ROCK_FIRST+(ROCK_COUNT-1)*ROCK_INTERVAL]
            # Resolve interceptions before either attack can deal damage.
            for a,b,pos in projectile_clashes(r['hits'],r['p'],now,TICK_DT):
                for index, shot in enumerate((a,b)):
                    r['hits'].remove(shot)
                    await broadcast(r,dict(type="projectile_intercept",who=shot[0],card=shot[1],cast_time=shot[6],server_time=now,x=pos[0],y=pos[1],silent=index==1))
            intercepted=[a for a in r['hits'] if kind(a[1]) in ("homing","projectile") and (blocked(a,r['hits'],r['patterns'],r['p'],now,TICK_DT) or (now-a[6]>=projectile_delay(a[1]) and wall_blocks(r['rock_walls'],now,projectile_position(a,now-a[6]-TICK_DT,r['p'][1-a[0]]),projectile_position(a,now-a[6],r['p'][1-a[0]]))))]
            for a in intercepted:
                r['hits'].remove(a)
                px,py=projectile_position(a,now-a[6],r['p'][1-a[0]])
                await broadcast(r,dict(type='projectile_intercept',who=a[0],card=a[1],cast_time=a[6],server_time=now,x=px,y=py))
            for pattern in r['patterns'][:]:
                i,k,x,y,fx,fy,start,remaining,bonus=pattern
                target=r['p'][1-i]; age=now-start
                if kind(k)=="wave":
                    for j in list(remaining):
                        if age<ROCK_FIRST+j*ROCK_INTERVAL: continue
                        remaining.remove(j)
                        trees.area_impact(r,k,(x,y),(fx,fy),0,age,now,pulse=j)
                        if rock_contains(x,y,fx,fy,j,target['x'],target['y']):
                            environment_hit(r,i,k,target,bonus,now,(x,y),heading=(fx,fy))
                            remaining.clear()
                            break
                elif age>=.25:
                    trees.area_impact(r,k,(x,y),(fx,fy),0,age,now)
                    distance=min(240,(age-.25)*330)
                    for j in list(remaining):
                        angle=math.radians(-30+j*10)
                        dx=fx*math.cos(angle)-fy*math.sin(angle)
                        dy=fx*math.sin(angle)+fy*math.cos(angle)
                        if math.hypot(target['x']-x-dx*(30+distance),target['y']-y-dy*(30+distance))<=42:
                            environment_hit(r,i,k,target,bonus,now,(x,y),heading=(fx,fy))
                            remaining.clear()
                            break
                        elif distance>=240: remaining.remove(j)
                if not remaining: r['patterns'].remove(pattern)
            for a in r['hits'][:]:
                i,k,x,y,fx,fy,start,bonus,distance=a; age=now-start; target=r['p'][1-i]; creature=r['p'][i]['creature']
                trees.area_impact(r,k,(x,y),(fx,fy),distance,age,now,(r['p'][i]['x'],r['p'][i]['y']))
                if kind(k) in ("homing","projectile") and age>=projectile_delay(k):
                    prev=projectile_position(a,max(projectile_delay(k),age-TICK_DT),target) if age-TICK_DT>=projectile_delay(k) else (x,y)
                    cur=projectile_position(a,age,target)
                    if trees.cover(r,k,prev,cur,now):
                        r['hits'].remove(a)
                        await broadcast(r,dict(type='projectile_intercept',who=i,card=k,cast_time=start,server_time=now,x=cur[0],y=cur[1]))
                        continue
                if kind(k)=="homing" and target.get('strike_ready'):
                    r['hits'].remove(a)
                    continue
                if kind(k)=="periodic":
                    if age < .60: continue
                    state=r.setdefault('zone_state',{}).setdefault(a, [0,False])
                    while state[0]<4 and age>=.60+state[0]*.50:
                        state[0]+=1
                        if age<2.60 and math.hypot(target['x']-x-fx*distance,target['y']-y-fy*distance)<=65 and target['energy']>0:
                            environment_hit(r,i,k,target,0 if state[1] else bonus,now,(x,y),fraction=.25)
                            state[1]=True
                    if age>=2.60:
                        r['hits'].remove(a); r['zone_state'].pop(a,None)
                    continue
                if kind(k)=="split":
                    if age < .15: continue
                    u=min(1,(age-.15)/.65)
                    lateral=min(65,distance*65/220)*math.sin(math.pi*u)
                    dx,dy=target['x']-x-fx*distance*u,target['y']-y-fy*distance*u
                    hit=any(math.hypot(dx+fy*s*lateral,dy-fx*s*lateral)<=32 for s in (-1,1))
                    if u>=1: hit=math.hypot(dx,dy)<=55
                    if not hit and u<1: continue
                elif kind(k)=="sweep":
                    if age < .15: continue
                    reach, duration = execution(k)["reach"], execution(k)["duration"]
                    progress=min(1,(age-.15)/duration)
                    center=reach*progress
                    dx,dy=target['x']-x,target['y']-y
                    along=dx*fx+dy*fy
                    width=max(15,along*math.tan(math.radians(30)))
                    hit=0<=along<=reach and abs(along-center)<=45 and abs(dx*fy-dy*fx)<=width
                    if not hit and progress<1: continue
                elif kind(k)=="radial":
                    spec=execution(k)
                    if age<spec["delay"]: continue
                    progress=min(1.,(age-spec["delay"])/spec["duration"])
                    dist=math.hypot(target["x"]-x,target["y"]-y)
                    hit=dist<=spec["radius"] and abs(dist-spec["radius"]*progress)<=24
                    if not hit and progress<1: continue
                elif kind(k)=="area":
                    spec=execution(k); delay,radius=spec["delay"],spec["radius"]
                    if age<delay: continue
                    hit=math.hypot(target['x']-x-fx*distance,target['y']-y-fy*distance)<=radius
                elif kind(k) in ("melee","lunge"):
                    if age < (.20 if kind(k)=="lunge" else .35): continue
                    dx,dy=target['x']-x,target['y']-y
                    hit=math.hypot(target['x']-r['p'][i]['x'],target['y']-r['p'][i]['y'])<=100
                elif kind(k)=="barrier":
                    if age < .35: continue
                    if age>=2.35:
                        r['hits'].remove(a); r.setdefault('zone_state',{}).pop(a,None)
                    elif not r.setdefault('zone_state',{}).get(a) and vine_contains(x,y,fx,fy,distance,target['x'],target['y']):
                        environment_hit(r,i,k,target,bonus,now,(x,y),heading=(fx,fy)); r['zone_state'][a]=True
                    continue
                elif kind(k)=="retreat":
                    if age < .4: continue
                    hit = math.hypot(target['x']-x, target['y']-y) <= 120
                    if not gear_flag(r['p'][i],'immobile'):
                        moves=[(0,0),(0,0)]; moves[i]=(-fx*90,-fy*90)
                        move_pair(r['p'],moves,now,r.get('location'),r.get('rock_walls',[]),r.get('trees',{}))
                elif kind(k)=="cone":
                    if age < .4: continue
                    dx, dy = target['x']-x, target['y']-y
                    distance = math.hypot(dx, dy)
                    hit = distance <= 260 and dx*fx+dy*fy >= distance*math.cos(math.radians(30))
                elif k == 5:
                    if age < .25: continue
                    length=min(450.,(age-.25)*420.)
                    dx=target['x']-r['p'][i]['x']; dy=target['y']-r['p'][i]['y']
                    hit=age<1.75 and 0<=dx*fx+dy*fy<=length and abs(dx*fy-dy*fx)<=24
                    if not hit and age<1.75: continue
                elif kind(k) in ("homing","projectile"):
                    if age<projectile_delay(k): continue
                    speed=execution(k).get("speed",525 if kind(k)=="projectile" else 240)
                    limit=execution(k).get("projectile_range",350 if kind(k)=="projectile" else 420)
                    distance=min(limit,(age-projectile_delay(k))*speed)
                    if kind(k)!="projectile":
                        # Limited homing: aim bends toward target, never beyond 60 degrees.
                        desired=math.atan2(target['y']-y,target['x']-x)
                        angle=math.atan2(fy,fx)
                        turn=max(-math.pi/3,min(math.pi/3,math.atan2(math.sin(desired-angle),math.cos(desired-angle))))
                        angle+=turn*min(1,distance/160)
                        fx,fy=math.cos(angle),math.sin(angle)
                    cx=x+fx*(30+distance); cy=y+fy*(30+distance)
                    hit=math.hypot(target['x']-cx,target['y']-cy)<=execution(k).get('hit_radius',35)
                    if not hit and distance<limit: continue
                else:
                    delay, distance, radius = .1,52,71.5
                    if age<delay: continue
                    hit=math.hypot(target['x']-x-fx*distance,target['y']-y-fy*distance)<=radius
                r['hits'].remove(a)
                if hit: environment_hit(r,i,k,target,bonus,now,(x,y),heading=(fx,fy))
            if any(p.pop('shuffle_decks_pending',False) for p in r['p']):
                for p in r['p']: p.pop('shuffle_decks_pending',None)
                for j, deck in enumerate(r['attack_decks']):
                    deck.reshuffle()
                    await send(r['ws'][j],dict(type='attack_deck',**deck.state()))
            for p in r['p']:
                if p.get('abyss_fall',False): p['energy']=0.0
            await broadcast(r,snapshot(r))
            e=[p['energy'] for p in r['p']]
            if min(e)==0 or now>=r['end']: await finish(r,-1 if e[0]==e[1] else int(e[1]>e[0]),'energia' if min(e)==0 else 'tempo')
    finally: rooms.pop(r['id'],None)
def choose_initiative(players, location='cordac_falls'):
    stat = RULES['locations'][location].get('initiative_stat')
    if stat:
        scores = [discipline(p, stat) for p in players]
        return random.choice([i for i, score in enumerate(scores) if score == max(scores)])
    eligible = [i for i, p in enumerate(players) if RULES['creatures'][p['creature']]['tribe'] == RULES['locations'][location]['initiative_tribe']]
    return random.choice(eligible if eligible else list(range(len(players))))

def apply_location_opening(players, location):
    rule = RULES['locations'][location]
    for p in players:
        p['location'] = location
        p['location_first_hit_used'] = False
        if p['creature'] == rule.get('grant_creature'):
            p['elements'] = list(set(p.get('elements', RULES['creatures'][p['creature']]['elements'])) | {rule['grant_element']})
    loss_stat = rule.get('opening_loss_stat')
    if loss_stat:
        scores = [discipline(p, loss_stat) for p in players]
        if scores.count(min(scores)) == 1:
            victim = players[scores.index(min(scores))]
            victim['energy'] = max(0, victim['energy'] - rule['opening_loss'])
    stat = rule.get('opening_energy_stat')
    if not stat:
        return
    scores = [discipline(p, stat) for p in players]
    winners = [i for i, score in enumerate(scores) if score == max(scores)]
    if len(winners) == 1:
        p = players[winners[0]]
        bonus = rule['opening_energy_bonus']
        p['max_energy'] += bonus
        p['energy'] += bonus

def mandiblor_energy_bonus(creature, controlled):
    profile = RULES['creatures'][creature]
    return profile.get('energy_per_mandiblor', 0) * sum(1 for ally in controlled if RULES['creatures'][ally['creature']].get('mandiblor', False))

async def start_match(pair):
    rid=uuid.uuid4().hex
    start=time.monotonic()+PREPARATION_SECONDS
    room=dict(start=start,id=rid,ws=[q[0] for q in pair],p=[player(q[1],q[2],i,q[3]) for i,q in enumerate(pair)],end=start+180,hits=[],done=False,patterns=[])
    room['effects']=[]
    room['decks']=[q[3] for q in pair]
    room['attack_decks']=[AttackDeck(d['attacks']) for d in room['decks']]
    selected = select_location(room['decks'])
    room['location'] = selected['key']
    for p, (x, y) in zip(room['p'], selected['spawns']):
        p['x'], p['y'] = x, y
    for p in room['p']:
        profile = RULES['creatures'][p['creature']]
        location = RULES['locations'][room['location']]
        p['tribe'] = profile['tribe']
        p['max_energy'] = profile['energy'] + mandiblor_energy_bonus(p['creature'], [p]) + (location['energy_bonus'] if profile['tribe'] == location['required_tribe'] else 0)
        equip(p)
    room['orb_pending']={i for i,p in enumerate(room['p']) if p['battlegear']=='orb_of_foresight'}
    room['orb_deadline']=0
    sync_intimidate(room['p'])
    apply_location_opening(room['p'], room['location'])
    room['initiative']=choose_initiative(room['p'], room['location'])
    rooms[rid]=room
    for w in room['ws']: clients[w]=room
    await asyncio.gather(*(send(w,dict(type='match',you=i,players=room['p'],countdown=PREPARATION_SECONDS,location=room['location'],world_map=True,initiative=room['initiative'],attack_deck=room['attack_decks'][i].state())) for i,w in enumerate(room['ws'])))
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
        await start_match([(w,p['name'],p['creature'],d) for w,p,d in zip(r['ws'],r['p'],r['decks'])])
    else:
        await send(ws,dict(type='rematch_waiting'))
        other=r['ws'][1-r['ws'].index(ws)]
        if clients.get(other) is r:
            await send(other,dict(type='rematch_requested'))

def ability(p):
    return RULES["creatures"][p["creature"]].get("ability", "")

REACTION_SECONDS = 1.0

def eligible_effect(effect, i):
    return effect['source'] != i and ((effect['kind'] == 'mugic' and effect['tribe'] == 'OverWorld') or (effect['kind'] == 'ability' and (effect['tribe'] == 'OverWorld' or effect['target'] == i)))

def queue_effect(r, source, target, kind, tribe, heal, now):
    effect = dict(source=source,target=target,kind=kind,tribe=tribe,heal=heal,deadline=now+REACTION_SECONDS)
    opponent = 1-source
    p = r['p'][opponent]
    if not gear_flag(p,'no_abilities') and ability(p) == 'counter' and p['mugic'] >= 3 and eligible_effect(effect, opponent):
        r.setdefault('effects', []).append(effect)
    else:
        apply_effect(r, effect)

def apply_effect(r, effect):
    p = r['p'][effect['target']]
    if p['energy'] > 0:
        execute_effect(p, {'effect':'heal','amount':effect['heal']})

def resolve_effects(r, now):
    for effect in r.get('effects', [])[:]:
        if now >= effect['deadline']:
            r['effects'].remove(effect)
            apply_effect(r, effect)

def counter_effect(r, i, now):
    p = r['p'][i]
    if not status.can_act(p) or gear_flag(p,'no_abilities') or ability(p) != 'counter' or p['mugic'] < 3 or p['energy'] <= 0: return False
    for effect in r.get('effects', [])[:]:
        if now < effect['deadline'] and eligible_effect(effect, i):
            r['effects'].remove(effect)
            p['mugic'] -= 3
            return True
    return False

def cast_mugic(p, slot, r=None, i=0):
    if not status.can_act(p) or type(slot) is not int or not 0 <= slot < 3 or p['mugic_spent'][slot] or p['mugic'] < 1 or p['energy'] <= 0:
        return False
    card = p['mugic_slots'][slot]
    tribe = RULES['creatures'][p['creature']]['tribe']
    spec=CATALOG['mugics'].get(card,{})
    if status.active(p,'generic_mugic_only') and spec.get('tribe') != 'generic': return False
    location = RULES['locations'].get(p.get('location'), {})
    cost = spec.get('cost', 1) + (location.get('mugic_extra', 0) if spec.get('tribe') == location.get('mugic_tribe') else 0)
    if spec.get('tribe') not in (tribe, 'generic') or p['mugic'] < cost: return False
    amount=spec['amount']
    if spec['effect']=='damage' and spec['target']=='enemy':
        if r is None or r['p'][1-i]['energy']<=0: return False
        execute_effect(r['p'][1-i],spec)
    elif spec['effect']=='heal' and spec['target']=='self':
        if r is None: execute_effect(p,spec)
        else: queue_effect(r,i,i,'mugic',tribe.capitalize() if tribe!='overworld' else 'OverWorld',amount,time.monotonic())
    else:
        target = p if spec.get('target')=='self' else r['p'][1-i] if r is not None and spec.get('target')=='enemy' else None
        if not execute_effect(target,spec): return False
    p['mugic_spent'][slot]=True
    p['mugic']-=cost
    return True

def support_courage(adjacent_overworld_allies):
    return 5 * max(0, adjacent_overworld_allies)

def activate_passive(p, r=None, i=0):
    if not status.can_act(p) or gear_flag(p,'no_abilities') or ability(p) != 'heal' or p['mugic'] < 1 or p['energy'] <= 0:
        return False
    p['mugic'] -= 1
    if r is None: execute_effect(p, {'effect':'heal','amount':10})
    else: queue_effect(r,i,i,'ability','OverWorld',10,time.monotonic())
    return True

async def handler(ws):
    clients[ws]=None
    try:
        async for raw in ws:
            try: m=json.loads(raw)
            except (ValueError,TypeError): continue
            if not isinstance(m,dict): continue
            t=m.get('type'); r=clients[ws]
            if t=='ping':
                nonce=m.get('nonce')
                if type(nonce) is int and 0 <= nonce <= 2147483647:
                    await send(ws,dict(type='pong',nonce=nonce))
                continue
            if t=='join' and r is None and not any(q[0]==ws for q in queue) and not any(q[0]==ws for q in private_rooms.values()):
                name=m.get('name')
                try:
                    if not isinstance(name,str): raise ValueError('Nome de jogador invalido.')
                    if m.get('catalog_version') != CATALOG_VERSION:
                        raise ValueError('Catalogo desatualizado. Atualize o jogo.')
                    if m.get('map_revision') != 'cordac-187':
                        raise ValueError('Mapa desatualizado. Atualize o jogo.')
                    deck=validate_deck(m.get('deck'))
                    c=CREATURES[deck['categories']['creature'][0]]
                except ValueError as exc:
                    await send(ws,dict(type='deck_error',message=str(exc)))
                    continue
                entry=(ws,name[:24] or 'Player',c,deck)
                mode=m.get('mode','public')
                if mode=='create':
                    code=''.join(secrets.choice(ROOM_ALPHABET) for _ in range(6))
                    while code in private_rooms:
                        code=''.join(secrets.choice(ROOM_ALPHABET) for _ in range(6))
                    private_rooms[code]=entry
                    await send(ws,dict(type='private_waiting',code=code))
                elif mode=='private':
                    code=m.get('code')
                    host=private_rooms.pop(code.strip().upper(),None) if isinstance(code,str) and len(code)<=16 else None
                    if host is None:
                        await send(ws,dict(type='room_error',message='Sala inexistente, encerrada ou cheia.'))
                    else:
                        await start_match([host,entry])
                elif mode=='public':
                    queue.append(entry)
                    if len(queue)>=2:
                        await start_match([queue.pop(0),queue.pop(0)])
                    else:
                        await send(ws,{'type':'waiting'})
                else:
                    await send(ws,dict(type='room_error',message='Modo invalido.'))
            elif r and r['done'] and t=='rematch':
                await request_rematch(ws,r)
            elif r and r['done'] and t=='leave_result':
                await leave_result(ws,r)
            elif r and t=='orb_choose':
                i=r['ws'].index(ws)
                index=m.get('index')
                if not r['done'] and r['orb_deadline'] and time.monotonic()<r['orb_deadline'] and i in r['orb_pending'] and type(index) is int and 0<=index<3:
                    if 'squeeze_started' in r:
                        if index >= 2: continue
                        r['attack_decks'][i].choose_squeeze(index)
                        used=r['attack_decks'][i].use(r['squeeze_slot'], recycle=False)
                        r['orb_pending'].clear()
                        resume_squeeze(r,time.monotonic())
                        r['orb_deadline']=0
                        await send(ws,dict(type='attack_deck',used=used,**r['attack_decks'][i].state()))
                        await broadcast(r,dict(type='orb_close'))
                        continue
                    r['attack_decks'][i].choose_foresight(index)
                    r['orb_pending'].remove(i)
                    await send(ws,dict(type='orb_wait'))
            elif r and t=='passive':
                i=r['ws'].index(ws); p=r['p'][i]
                ok=False
                if not r['done'] and not r['orb_pending'] and not r['orb_deadline'] and r['start'] <= time.monotonic() < r['end'] and all(q['energy'] > 0 for q in r['p']):
                    ok=False if gear_flag(p,'no_abilities') else counter_effect(r,i,time.monotonic()) if ability(p)=='counter' else activate_passive(p,r,i)
                if ok:
                    await broadcast(r,dict(type='passive_cast',who=i))
                    if ability(p)=='counter': await broadcast(r,dict(type='counter_success'))
                    elif any(e['source']==i for e in r.get('effects',[])): await send(r['ws'][1-i],dict(type='counter_window',seconds=REACTION_SECONDS))
                await send(ws,dict(type='passive_result',mugic=p['mugic'],ok=ok))
            elif r and t=='gear':
                if not r['done'] and not r['orb_pending'] and not r['orb_deadline'] and r['start'] <= time.monotonic() < r['end'] and all(q['energy'] > 0 for q in r['p']):
                    i=r['ws'].index(ws)
                    if not status.can_act(r['p'][i]): continue
                    sacrifice(r['p'][i],r['p'][1-i])
                    sync_intimidate(r['p'])
            elif r and t=='mugic':
                i=r['ws'].index(ws); p=r['p'][i]
                ok=False
                if not r['done'] and not r['orb_pending'] and not r['orb_deadline'] and r['start'] <= time.monotonic() < r['end'] and all(q['energy'] > 0 for q in r['p']):
                    ok=cast_mugic(p,m.get('slot'),r,i)
                if ok:
                    pause_cast(p,time.monotonic(),.30)
                    await broadcast(r,dict(type='mugic_cast',server_time=time.monotonic(),who=i))
                    if r.get('effects'): await send(r['ws'][1-i],dict(type='counter_window',seconds=REACTION_SECONDS))
                await send(ws,dict(type='mugic_result',mugic=p['mugic'],mugic_spent=p['mugic_spent'],slot=m.get('slot'),ok=ok))
            elif r and not r['done'] and t=='input':
                i=r['ws'].index(ws); p=r['p'][i]; now=time.monotonic()
                if r['orb_pending'] or r['orb_deadline'] or now < r['start'] or now >= r['end'] or any(q['energy'] <= 0 for q in r['p']): continue
                try: x=float(m.get('x',0)); y=float(m.get('y',0))
                except (ValueError,TypeError): continue
                if not math.isfinite(x) or not math.isfinite(y): continue
                seq=m.get('seq')
                if seq is not None:
                    if type(seq) is not int or not p.get('ack',0)<seq<=2147483647: continue
                    p['ack']=seq
                norm=max(1,math.hypot(x,y)); p['dx']=x/norm; p['dy']=y/norm; p['run']=m.get('run') is True; p['last']=now
                if math.hypot(x,y)>.1 and now >= p.get("channel_until",0): p['fx']=x/math.hypot(x,y); p['fy']=y/math.hypot(x,y)
                if not gear_flag(p,'immobile') and m.get('jump') is True and status.movement_multiplier(p)>0 and p['dash_cd']<=0 and now >= p.get('cast_until',0) and m.get('attack',-1)==-1:
                    p['dash_x'],p['dash_y']=p['fx'],p['fy']
                    p['dash_left']=.18
                    p['dash_cd']=10.0
                k=m.get('attack',-1)
                if type(k) is int and 0<=k<4 and now>=p['cd'][k] and status.can_act(p,k<3) and now >= p.get("channel_until",0):
                    try:
                        ax=float(m.get('aim_x',p['fx'])); ay=float(m.get('aim_y',p['fy']))
                    except (ValueError,TypeError,OverflowError): continue
                    length=math.hypot(ax,ay)
                    if not math.isfinite(length) or length<.001: continue
                    p['fx']=ax/length; p['fy']=ay/length
                    card = r['attack_decks'][i].hand[k] if k < 3 else -1
                    if card != -1 and card not in CARDS: continue
                    reach = execution(card).get("reach",0) if kind(card) != "sweep" else 0
                    try: distance = float(m.get('aim_distance',reach)) if reach else 0.0
                    except (ValueError,TypeError,OverflowError): continue
                    if not math.isfinite(distance): continue
                    distance = max(0.0,min(reach,distance))
                    if card != -1 and card not in CARDS: continue
                    if kind(card)=="homing":
                        target=r['p'][1-i]
                        dx,dy=target['x']-p['x'],target['y']-p['y']
                        d=math.hypot(dx,dy)
                        if target.get('strike_ready') or not status.can_target(target) or d>420: continue
                        if d>0: p['fx'],p['fy']=dx/d,dy/d
                    pause_cast(p, now, attack_pause(card))
                    if card in (5, 59): p["channel_until"] = now + attack_pause(card)
                    p['cd'][k]=now+cooldown_for_card(card); p['attack']=k; p['pose']=now
                    bonus = 20 if p['strike_ready'] and kind(card)!="heal" else 0
                    if bonus:
                        p['strike_ready'] = False
                        await broadcast(r,dict(type='passive_cast',who=i))
                    blind_zones.refresh(r, now)
                    miss = p.get('blind', False) and kind(card) != 'heal'
                    if card == 48 and not miss: blind_zones.add(r,i,p,now)
                    if card == 1 and not miss:
                        r.setdefault("rock_walls",[]).append((p["x"],p["y"],p["fx"],p["fy"],now))
                    if not miss:
                        trees.queue(r,card,(p['x'],p['y']),(p['fx'],p['fy']),distance,now,i)
                    if miss:
                        pass
                    elif kind(card) in ("wave","fan"):
                        r['patterns'].append((i,card,p['x'],p['y'],p['fx'],p['fy'],now,set(range(ROCK_COUNT if kind(card)=="wave" else 7)),bonus))
                    elif kind(card)=="heal":
                        effect = attack_effect_rule(card)
                        if effect.get('hive_call'):
                            hive.call(p, m.get('hive_consent'))
                        elif 'challenge' in effect:
                            stat, threshold = effect['challenge']
                            eligible = discipline(p,stat)-discipline(r['p'][1-i],stat) >= threshold
                        else:
                            stat, threshold = effect['check']
                            eligible = discipline(p,stat) >= threshold
                        if not effect.get('hive_call') and eligible:
                            execute_effect(p, {'effect':'heal','amount':effect['heal']})
                    else:
                        r['hits'].append((i,card,p['x'],p['y'],p['fx'],p['fy'],now,bonus,distance))
                    if k < 3 and attack_effect_rule(card).get('squeeze_play'):
                        if len(r['attack_decks'][i].pile)<2:
                            r['attack_decks'][i].pile[0:0]=r['attack_decks'][i].discard
                            r['attack_decks'][i].discard.clear()
                        r['squeeze_started']=now
                        r['squeeze_slot']=k
                        r['orb_pending']={i}
                        r['orb_deadline']=now+10.0
                        await broadcast(r,dict(type='attack',server_time=now,who=i,k=k,card=card,x=p['x'],y=p['y'],fx=p['fx'],fy=p['fy'],aim_distance=distance,miss=miss))
                        for j,w in enumerate(r['ws']):
                            await send(w,dict(type='orb_open',mode='squeeze',cards=r['attack_decks'][i].squeeze_options() if j==i else [],seconds=10.0))
                        continue
                    if k < 3:
                        used = r['attack_decks'][i].use(k)
                        await send(ws,dict(type='attack_deck',used=used,**r['attack_decks'][i].state()))
                    await broadcast(r,dict(type='attack',server_time=now,who=i,k=k,card=card,x=p['x'],y=p['y'],fx=p['fx'],fy=p['fy'],aim_distance=distance,miss=miss))
                    if not miss and kind(card)=="lunge" and not gear_flag(p,'immobile'):
                        moves=[(0,0),(0,0)]
                        advance = attack_effect_rule(card).get('advance', 0)
                        moves[i]=(advance*p['fx'],advance*p['fy'])
                        move_pair(r['p'],moves,now,r.get('location'),r.get('rock_walls',[]),r.get('trees',{}))
    except ConnectionClosed: pass
    finally:
        for code,entry in list(private_rooms.items()):
            if entry[0]==ws: private_rooms.pop(code,None)
        queue[:]=[q for q in queue if q[0]!=ws]; r=clients.pop(ws,None)
        if r and not r['done']: await finish(r,1-r['ws'].index(ws),'desconexão')
        elif r: await leave_result(ws,r)
async def main():
    async with serve(handler,'0.0.0.0',int(os.getenv('PORT','8765')),max_size=4096,ping_interval=20): await asyncio.Future()
if __name__=='__main__': asyncio.run(main())
