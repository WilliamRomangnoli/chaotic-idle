import unittest, hashlib, json
from attack_database import CARDS
from tcg_damage import hit_card, discipline
from server import player
from battlegears import equip
from attack_deck import AttackDeck
import combat_status as status
class Lote3(unittest.TestCase):
    def pair(self):
        p=player('a','MAXXOR',0); t=player('b','FRAFDO',1)
        for x in (p,t): x.update(max_energy=100,energy=100,elements=['fire','water','air'],disciplines=dict.fromkeys(('power','courage','wisdom','speed'),75))
        return p,t
    def test_preserve(self):
        self.assertEqual(hashlib.sha256(json.dumps([CARDS[i] for i in sorted(CARDS) if i<72],sort_keys=True).encode()).hexdigest(), '1f54614d999e6e3603933d80f3361db997351eec251e4ca6b052171f8be5d0bc')
    def test_destroy(self):
        p,t=self.pair(); t.update(battlegear='stone_mail',gear_state='active',gear_energy=50,max_energy=150,energy=150)
        p['disciplines']['power']=74; hit_card(p,72,t); self.assertEqual(t['gear_state'],'active')
        p['disciplines']['power']=75; hit_card(p,72,t); self.assertEqual(t['gear_state'],'destroyed'); self.assertEqual(t['max_energy'],100)
    def test_elements(self):
        p,t=self.pair(); hit_card(p,73,t); self.assertNotIn('water',p['elements']); self.assertEqual(discipline(t,'power'),50)
        hit_card(p,73,t); self.assertEqual(discipline(t,'power'),50)
        hit_card(p,74,t); self.assertNotIn('fire',p['elements']); self.assertEqual(t['energy'],90)
    def test_mugic(self):
        p,t=self.pair(); hit_card(p,75,t)
        for x in (p,t):
            self.assertTrue(status.active(x,'generic_mugic_only')); status.tick(x,3); self.assertFalse(status.active(x,'generic_mugic_only'))
    def test_shuffle(self):
        p,t=self.pair(); hit_card(p,76,t); self.assertTrue(p['shuffle_decks_pending'])
        d=AttackDeck(list(range(10))); before=d.state(); pile=sorted(d.pile); d.reshuffle(); self.assertEqual(sorted(d.pile),pile); self.assertEqual(d.hand,before['hand']); self.assertEqual(d.revision,1)
