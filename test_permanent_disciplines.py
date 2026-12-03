import unittest
from tcg_damage import profile, discipline, hit_card, deck_damage
from server import player

class PermanentDisciplines(unittest.TestCase):
    def test_stack_all_elements(self):
        for card, element, stat in [(44,'earth','speed'),(47,'air','power'),(50,'water','courage')]:
            a=profile('MAXXOR'); a['elements']=[element]
            t=profile('MAXXOR'); t['energy']=1000
            base=discipline(t,stat)
            for n in range(1,7):
                hit_card(a,card,t)
                self.assertEqual(discipline(t,stat),max(0,base-25*n))
            self.assertEqual(t['discipline_modifiers'][stat],-150)
            self.assertFalse(any(k in t for k in ('vine_left','rip_left','lightning_left')))
    def test_no_element(self):
        a=profile('FRAFDO'); t=profile('MAXXOR'); t['energy']=1000
        for card in (44,47,50): hit_card(a,card,t)
        self.assertEqual(t.get('discipline_modifiers',{}),{})
    def test_check_and_challenge(self):
        a=profile('MAXXOR'); a['elements']=['air','water']; t=profile('FRAFDO'); t['energy']=1000
        self.assertEqual(deck_damage(t,0,a),5)
        hit_card(a,47,t); hit_card(a,47,t)
        self.assertEqual(deck_damage(t,0,a),0)
        hit_card(a,50,t)
        self.assertEqual(deck_damage(a,3,t),10)
    def test_gear_and_wisdom(self):
        p=profile('MAXXOR'); p['battlegear']='staff_of_wisdom'; p['discipline_modifiers']={'wisdom':-30}
        self.assertEqual(discipline(p,'wisdom'),85)
        p['gear_state']='destroyed'; self.assertEqual(discipline(p,'wisdom'),60)
    def test_new_player_reset(self):
        p=player('a','MAXXOR',0); p['discipline_modifiers']['speed']=-50
        q=player('a','MAXXOR',0); self.assertEqual(discipline(q,'speed'),60)
        self.assertEqual(q['discipline_modifiers'],{})
if __name__=='__main__': unittest.main()
