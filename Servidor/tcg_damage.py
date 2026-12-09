"""TCG damage rules; no client-supplied damage or attributes."""
import json
import combat_status as status
from attack_database import CARDS
from pathlib import Path
RULES = json.loads(Path(__file__).with_name("tcg_rules.json").read_text())

def profile(creature):
    return dict(RULES['creatures'][creature], creature=creature)

def discipline(p, stat):
    value = p.get('disciplines', {}).get(stat, RULES['creatures'][p['creature']][stat])
    value += p.get('discipline_modifiers', {}).get(stat, 0)
    if p.get('gear_state','active') == 'active':
        value += RULES['gears'].get(p.get('battlegear',''), {}).get(stat,0)
    value -= p.get('gear_intimidate', {}).get(stat, 0)
    if stat == 'courage' and RULES['creatures'][p['creature']].get('ability') == 'support':
        value += 5 * max(0, p.get('adjacent_overworld_allies', 0))
    return max(0, value)

def attack_damage(p, k, target):
    if k == 3:
        return RULES['basic']
    if 'attack_ids' in p: return deck_damage(p,p['attack_ids'][k],target)
    card = RULES['attacks'][p['creature']][k]
    return card_damage(p, card, target)

def card_damage(p, card, target):
    total = card['base']
    elements = p.get('elements', RULES['creatures'][p['creature']]['elements'])
    gear = RULES['gears'].get(p.get('battlegear', ''), {}) if p.get('gear_state', 'active') == 'active' else {} 
    for element, amount in card.get('elements', {}).items():
        if element in elements:
            total += amount
            if gear.get(element+'_tribe', RULES['creatures'][p['creature']]['tribe']) == RULES['creatures'][p['creature']]['tribe']:
                total += gear.get(element, 0)
    if 'check' in card:
        stat, threshold, bonus = card['check']
        if discipline(p, stat) >= threshold:
            total += bonus
    if 'challenge' in card:
        stat, threshold, bonus = card['challenge']
        if discipline(p, stat) - discipline(target, stat) >= threshold:
            total += bonus
    for stat, step, bonus in card.get("discipline_bonus", []):
        if step > 0: total += int(discipline(p, stat) // step) * bonus
    for stat, threshold, bonus in card.get("checks", []):
        if discipline(p, stat) >= threshold: total += bonus
    if card.get("all_lower") and all(discipline(p, stat) < discipline(target, stat) for stat in ("power", "courage", "wisdom", "speed")) and p["energy"] < target["energy"]:
        total += card["all_lower"]
    location = RULES['locations'].get(p.get('location'), {})
    for element, modifier in location.get('element_damage', {}).items():
        if element in elements and card.get('elements', {}).get(element, 0) > 0:
            total += modifier
    return max(0, total)

def apply_damage(target, amount):
    # Avoid residual floating-point HP after seven fractional hits.
    if amount > 0 and target.get("gear_state")=="active": amount += RULES["gears"].get(target.get("battlegear"),{}).get("incoming",0)
    status.damage(target, amount)
    target['energy'] = round(target['energy'], 9)
    if target['energy'] < 1e-7:
        target['energy'] = 0

CARD_RULES = [CARDS[i]["damage"] for i in range(11)]
ELEMENT_RULES = {i: CARDS[i]["damage"] for i in range(46, 52)}
VINE_RULE = CARDS[44]["damage"]

def card_rule(card):
    return {'base': RULES['basic']} if card == -1 else CARDS[card]['damage']


def deck_damage(p, card, target):
    return card_damage(p, card_rule(card), target)


def gear_flag(p, flag):
    return p.get('gear_state')=='active' and RULES['gears'].get(p.get('battlegear'),{}).get(flag,False)

def hit_card(p, card, target, bonus=0, fraction=1):
    amount=deck_damage(p,card,target)*fraction+bonus
    location = RULES["locations"].get(p.get("location"), {})
    if card >= 0 and not p.get("location_first_hit_used", False):
        p["location_first_hit_used"] = True
        if RULES["creatures"][p["creature"]]["tribe"] == location.get("first_hit_tribe"):
            amount += location.get("first_hit_bonus", 0)
        stat = location.get("first_hit_zero_stat")
        if stat and discipline(p, stat) < discipline(target, stat):
            amount = 0
    apply_damage(target,amount)
    rule = card_rule(card)
    gear = RULES['gears'].get(p.get('battlegear',''), {}) if p.get('gear_state','active') == 'active' else {}
    tribe = RULES['creatures'][p['creature']]['tribe']
    labels = []
    for element, value in rule.get('elements', {}).items():
        if element in p.get('elements', RULES['creatures'][p['creature']]['elements']):
            extra = gear.get(element,0) if gear.get(element+'_tribe',tribe)==tribe else 0
            labels.append(element.upper()+' +'+str(value+extra))
    effect = CARDS.get(card, {}).get('effects', {})
    if 'stat' in effect and effect['element'] in p.get('elements', RULES['creatures'][p['creature']]['elements']):
        key = effect['stat']
        before = discipline(target, key)
        from effect_executor import execute
        execute(target, {"effect":"discipline", "stat":key, "amount":effect['delta']}, allow_defeated=True)
        lost = before - discipline(target, key)
        if lost > 0: labels.append(key.upper()+' -'+str(lost))
    if card == 44 and target["energy"] > 0 and status.apply(target, "root", 2.0):
        target["dash_left"] = 0.0
        labels.append("ROOT")
    if "slow" in effect and target["energy"] > 0:
        slow = effect["slow"]
        if status.apply(target, "slow", slow["duration"], slow["amount"]):
            labels.append("SLOW")
    from special_attack_effects import resolve
    labels.extend(resolve(p,target,effect.get('special',[]),discipline,RULES['creatures']))
    events = target.setdefault('feedback', [])
    seq = target.get('feedback_seq',0)+1
    target['feedback_seq'] = seq
    events.append({'seq':seq,'labels':labels,'zero':amount==0,'card':card,'x':target.get('x'), 'y':target.get('y')})
    del events[:-16]
    if amount>0 and card>=0 and gear_flag(p,'water_heal') and RULES['creatures'][p['creature']]['tribe']=='overworld' and 'water' in p.get('elements', RULES['creatures'][p['creature']]['elements']) and rule.get('elements',{}).get('water',0)>0:
        from effect_executor import execute
        execute(p, {'effect':'heal','amount':gear_flag(p,'water_heal')}, allow_defeated=True)
