from tcg_damage import RULES, discipline, apply_damage
from card_catalog import GEAR_CARDS
from effect_executor import execute
def equip(p):
    g=RULES['gears'].get(p.get('battlegear',''),{})
    p['elements']=list(RULES['creatures'][p['creature']]['elements'])
    bonus=g.get('energy',0) if discipline(p,'power') >= g.get('power_min',0) else 0
    if discipline(p,'courage') < g.get('courage_min',0): bonus=0
    if g.get('no_abilities'): p['strike_ready']=False
    p['gear_energy']=bonus
    p['max_energy']+=bonus
    p['energy']=p['max_energy']
def sync_intimidate(players):
    for i,p in enumerate(players):
        other=players[1-i]
        p["gear_intimidate"]=dict(RULES["gears"].get(other.get("battlegear",""),{}).get("intimidate",{})) if other.get("gear_state")=="active" else {}
def sacrifice(p, target=None):
    g=RULES['gears'].get(p.get('battlegear',''),{})
    if p.get('gear_state')!='active' or p['energy']<=0 or not any(k in g for k in ('heal','grant','mugic','damage','reduce_power')) or (any(k in g for k in ('damage','reduce_power')) and (target is None or target['energy']<=0)): return False
    p['gear_consumed']=True
    p['gear_restore_energy']=p.get('gear_energy',0)
    p['gear_state']='destroyed'
    p['max_energy']-=p.get('gear_energy',0)
    p['gear_energy']=0
    p['energy']=min(p['max_energy'],p['energy'])
    if 'heal' in g: execute(p, {'effect':'heal','amount':g['heal']})
    if 'grant' in g and g['grant'] not in p['elements']: p['elements'].append(g['grant'])
    p['mugic']=p.get('mugic',0)+g.get('mugic',0)
    if 'damage' in g: execute(target, {'effect':'damage','amount':g['damage']})
    if 'reduce_power' in g:
        execute(target, {"effect":"discipline", "stat":"power", "amount":-g["reduce_power"]})
    return True
