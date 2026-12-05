import unittest, hashlib, json
from attack_database import CARDS
from tcg_damage import deck_damage, profile
class Lote2(unittest.TestCase):
    def test_preserve(self):
        self.assertEqual(hashlib.sha256(json.dumps([CARDS[i] for i in sorted(CARDS) if i<69],sort_keys=True).encode()).hexdigest(), 'cc922b449b1202e61d30d28ec7bc8250a3a02b92a2e10cf962cb4adc80ab61af')
    def test_checks(self):
        p=profile('MAXXOR'); t=profile('FRAFDO'); p['disciplines']=dict.fromkeys(('power','courage','wisdom','speed'),69)
        self.assertEqual(deck_damage(p,70,t),0)
        for i,k in enumerate(p['disciplines'],1):
            p['disciplines'][k]=70
            self.assertEqual(deck_damage(p,70,t),i*10)
    def test_lucky(self):
        p=profile('MAXXOR'); t=profile('FRAFDO'); p['disciplines']=dict.fromkeys(('power','courage','wisdom','speed'),20); t['disciplines']=dict.fromkeys(p['disciplines'],30); p['energy']=20; t['energy']=30
        self.assertEqual(deck_damage(p,69,t),40)
        p['energy']=30
        self.assertEqual(deck_damage(p,69,t),0)
        p['energy']=20; p['disciplines']['power']=30
        self.assertEqual(deck_damage(p,69,t),0)
