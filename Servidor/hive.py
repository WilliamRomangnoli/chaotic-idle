"""Battle-local Hive, authoritative on the server."""
import combat_status as status
DURATION = 15.0
def active(actor):
    return status.active(actor, 'hive_active')
def activate(actor, duration=DURATION):
    return actor.get('energy',0)>0 and status.apply(actor,'hive_active',duration)
def call(actor, consent):
    if consent is not True or actor.get('mugic',0)<1 or not status.can_act(actor): return False
    if not activate(actor): return False
    actor['mugic']-=1
    return True
