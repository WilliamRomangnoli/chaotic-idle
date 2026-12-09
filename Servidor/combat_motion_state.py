"""Authoritative movement step and public movement state."""
import combat_status as status
from tcg_damage import gear_flag

def movement_step(p, now, TICK_DT):
    if gear_flag(p,'immobile'): p['dash_left']=0; p['dx']=p['dy']=0
    if now-p['last']>.5: p['dx']=p['dy']=0
    status.tick(p,TICK_DT)
    if status.movement_multiplier(p)==0: p['dash_left']=0
    speed=(260 if p['run'] else 140)*status.movement_multiplier(p)
    p['dash_cd']=max(0,p['dash_cd']-TICK_DT)
    step=min(TICK_DT,p['dash_left'])
    p['dash_left']=max(0,p['dash_left']-step)
    mx=p['dash_x']*(120/.18)*step+p['dx']*speed*(TICK_DT-step)
    my=p['dash_y']*(120/.18)*step+p['dy']*speed*(TICK_DT-step)
    if now < p.get('cast_until',0): mx=my=0
    if now < p.get('recoil_until',0):
        mx=p['recoil_x']*TICK_DT; my=p['recoil_y']*TICK_DT
    if gear_flag(p,'immobile') or status.movement_multiplier(p)==0: mx=my=0
    left=p.get('knockback_left',0.)
    if left>0:
        elapsed=min(left,TICK_DT)
        p['knockback_left']=left-elapsed
        if not gear_flag(p,'immobile'):
            mx=p['knockback_x']*elapsed; my=p['knockback_y']*elapsed
    return mx,my

def movement_state(p):
    return {"movement_multiplier": status.movement_multiplier(p), "immobile": bool(gear_flag(p,"immobile")), "can_act": status.can_act(p), "can_basic_attack": status.can_act(p,False)}
