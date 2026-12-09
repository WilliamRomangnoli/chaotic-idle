"""Reusable effects for card sources; caller owns costs and targeting."""
import math
import combat_status as status
from tcg_damage import apply_damage

def execute(target, spec, *, allow_defeated=False):
    if not target or (target.get('energy',0)<=0 and not allow_defeated): return False
    if spec.get('requires_hive') and not status.active(target,'hive_active'): return False
    kind=spec.get('effect'); amount=spec.get('amount',0)
    if not math.isfinite(amount): return False
    if kind=='discipline':
        return status.modify_discipline(target,spec.get('stat'),amount)
    if amount<0: return False
    if kind=='heal': target['energy']=min(target.get('max_energy',100),target['energy']+amount); return True
    if kind=='damage': apply_damage(target,amount); return True
    return status.apply(target,kind,spec.get('duration',0),amount,spec.get('interval',1),spec.get('blocked',[]))
