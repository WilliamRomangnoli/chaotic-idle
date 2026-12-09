import unittest
from attack_database import CARDS
from tcg_damage import deck_damage, profile, hit_card, discipline
class NewAttacks(unittest.TestCase):
    def test_card_damage_boundaries(self):
        for cid in range(52,69):
            rule=CARDS[cid]['damage']; p=profile('MAXXOR'); t=profile('FRAFDO')
            p.update(elements=[], disciplines=dict.fromkeys(('power','wisdom','speed','courage'),0),battlegear='')
            t.update(disciplines=dict.fromkeys(('power','wisdom','speed','courage'),0),battlegear='')
            self.assertEqual(deck_damage(p,cid,t),rule['base'])
            p['elements']=list(rule.get('elements',{}))
            expected=rule['base']+sum(rule.get('elements',{}).values())
            self.assertEqual(deck_damage(p,cid,t),expected)
            for key in ('check','challenge'):
                if key in rule:
                    stat,threshold,bonus=rule[key]; p['disciplines'][stat]=threshold-1
                    self.assertEqual(deck_damage(p,cid,t),expected)
                    p['disciplines'][stat]=threshold
                    self.assertEqual(deck_damage(p,cid,t),expected+bonus)
    def test_ember_swarm(self):
        p=profile('MAXXOR'); t=profile('FRAFDO'); p['elements']=['fire']; t['energy']=100
        before=discipline(t,'wisdom'); hit_card(p,54,t)
        self.assertEqual(discipline(t,'wisdom'),max(0,before-25))
        p['elements']=[]; before=discipline(t,'wisdom'); hit_card(p,54,t)
        self.assertEqual(discipline(t,'wisdom'),before)
