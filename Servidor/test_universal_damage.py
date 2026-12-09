import unittest
from attack_database import CARDS
from tcg_damage import card_rule, card_damage, deck_damage, profile, discipline, hit_card, apply_damage

class UniversalDamageTest(unittest.TestCase):
    def test_all_cards_all_matchups(self):
        from tcg_damage import RULES
        for a in RULES['creatures']:
            for b in RULES['creatures']:
                for cid, card in CARDS.items():
                    self.assertEqual(card_rule(cid), card['damage'])
                    self.assertEqual(deck_damage(profile(a),cid,profile(b)),card_damage(profile(a),card['damage'],profile(b)))
    def test_unknown_ids(self):
        for cid in (-2, 11, 999):
            with self.assertRaises(KeyError): card_rule(cid)
    def test_stone_mail(self):
        t=profile('MAXXOR'); t.update(energy=100,battlegear='stone_mail',gear_state='active')
        apply_damage(t,0); self.assertEqual(t['energy'],100)
        apply_damage(t,10); self.assertEqual(t['energy'],85)
        t['gear_state']='destroyed'; apply_damage(t,10); self.assertEqual(t['energy'],75)
    def test_basic(self):
        self.assertEqual(deck_damage(profile('MAXXOR'),-1,profile('FRAFDO')),10)
    def test_support(self):
        p=profile('FRAFDO'); p['adjacent_overworld_allies']=2
        self.assertEqual(discipline(p,'courage'),90)
    def test_feedback_and_damage(self):
        p=profile('MAXXOR'); p['battlegear']='viledriver'; t=profile('FRAFDO'); t['energy']=100
        hit_card(p,5,t)
        self.assertEqual(t['energy'],75)
        self.assertIn('FIRE +10',t['feedback'][-1]['labels'])
