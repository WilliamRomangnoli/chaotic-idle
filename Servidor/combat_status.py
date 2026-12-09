"""Battle-local timed states; permanent disciplines remain separate."""
import math
KINDS = {'slow','root','stun','silence','shield','immunity','invulnerability','damage_over_time','heal_over_time','invisibility','damage_reduction','generic_mugic_only','hive_active'}
def active(p, kind):
    return any(e['kind']==kind for e in p.get('status_effects', []))
def apply(p, kind, duration, amount=0., interval=1., blocked=()):
    if kind not in KINDS or not all(math.isfinite(x) for x in (duration,amount,interval)) or duration<=0 or amount<0 or interval<=0: return False
    effects=p.setdefault('status_effects',[])
    if any(e['kind']=='immunity' and kind in e['blocked'] for e in effects): return False
    if kind=='hive_active':
        effects[:]=[e for e in effects if e['kind']!=kind]
    if kind == "slow":
        for e in effects[:]:
            if e["kind"] == kind and math.isclose(e["amount"], amount):
                duration = max(duration, e["remaining"])
                effects.remove(e)
    effects.append(dict(kind=kind,remaining=duration,amount=amount,interval=interval,until_tick=interval,blocked=list(blocked)))
    return True
def movement_multiplier(p):
    if active(p,'root') or active(p,'stun'): return 0.
    return min([1.]+[max(0.,1-e['amount']) for e in p.get('status_effects',[]) if e['kind']=='slow'])
def can_act(p, ability=True):
    return p.get('energy',0)>0 and not active(p,'stun') and (not ability or not active(p,'silence'))
def can_target(p):
    return p.get('energy',0)>0 and not active(p,'invisibility')
def damage(p, amount):
    if active(p,'invulnerability'): return 0.
    effects=p.get('status_effects',[])
    reduction=max([0.]+[min(1.,e['amount']) for e in effects if e['kind']=='damage_reduction'])
    amount=max(0.,amount)*(1-reduction)
    for e in effects[:]:
        if e['kind']!='shield': continue
        absorbed=min(amount,e['amount']); amount-=absorbed; e['amount']-=absorbed
        if e['amount']<=0: effects.remove(e)
    before=p['energy']; p['energy']=max(0.,before-amount)
    return before-p['energy']
def tick(p, delta):
    effects=p.get('status_effects',[])
    for e in effects[:]:
        if e not in effects: continue
        elapsed=min(max(0.,delta),e['remaining']); e['remaining']-=elapsed
        if e['kind'] in ('damage_over_time','heal_over_time'):
            e['until_tick']-=elapsed
            while e['until_tick']<=1e-6 and p['energy']>0:
                if e['kind']=='damage_over_time': damage(p,e['amount'])
                else: p['energy']=min(p.get('max_energy',100),p['energy']+e['amount'])
                e['until_tick']+=e['interval']
        if e['remaining']<=1e-6 and e in effects: effects.remove(e)

def modify_discipline(p, stat, amount):
    if stat not in ('courage','power','wisdom','speed') or not math.isfinite(amount): return False
    mods = p.setdefault('discipline_modifiers', {})
    mods[stat] = mods.get(stat, 0) + amount
    return True
