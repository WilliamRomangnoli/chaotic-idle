"""Reusable battle-local attack effects, resolved after damage."""
import combat_status as status

def resolve(actor, target, specs, discipline, profiles):
    labels=[]
    for spec in specs:
        elements=actor.setdefault('elements',list(profiles[actor['creature']]['elements']))
        if spec.get('element') and spec['element'] not in elements: continue
        if 'check' in spec and discipline(actor,spec['check'][0]) < spec['check'][1]: continue
        if 'challenge' in spec and discipline(actor,spec['challenge'][0])-discipline(target,spec['challenge'][0]) < spec['challenge'][1]: continue
        op=spec['op']
        if op=='heal':
            from effect_executor import execute
            execute(actor, {'effect':'heal','amount':spec['amount']})
        elif op=='destroy_gear' and target.get('gear_state')=='active':
            target['gear_state']='destroyed'
            target['max_energy']=max(0,target['max_energy']-target.get('gear_energy',0))
            target['gear_energy']=0
            target['energy']=min(target['energy'],target['max_energy'])
            actor['gear_intimidate']={}
            labels.append('GEAR DESTROYED')
        elif op=='restore_gear' and actor.get('gear_state')=='destroyed' and actor.get('gear_consumed') and actor.get('energy',0)>0:
            actor['gear_state']='active'
            actor['gear_consumed']=False
            actor['gear_energy']=actor.pop('gear_restore_energy',0)
            actor['max_energy']+=actor['gear_energy']
            from battlegears import sync_intimidate
            sync_intimidate([actor,target])
            labels.append('GEAR RESTORED')
        elif op=='reduce_all':
            for stat in ('power','courage','wisdom','speed'): status.modify_discipline(target,stat,-spec['amount'])
            labels.append('DISCIPLINES -'+str(spec['amount']))
        elif op=='lose_element':
            elements.remove(spec['element']); labels.append('CASTER LOST '+spec['element'].upper())
        elif op=='generic_mugic_only':
            for player in (actor,target): status.apply(player,'generic_mugic_only',spec['duration'])
            labels.append('GENERIC MUGIC ONLY')
        elif op=='shuffle_decks':
            actor['shuffle_decks_pending']=True
            labels.append('DECKS SHUFFLED')
    return labels
