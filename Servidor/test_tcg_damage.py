import unittest
from tcg_damage import profile, attack_damage, apply_damage
class DamageTest(unittest.TestCase):
    def setUp(self):
        self.m=profile('MAXXOR'); self.f=profile('FRAFDO'); self.m['battlegear']='viledriver'
    def test_matchups(self):
        self.assertEqual([attack_damage(self.m,k,self.f) for k in range(4)],[20,10,25,10])
        self.assertEqual([attack_damage(self.f,k,self.m) for k in range(4)],[5,10,10,10])
    def test_check_boundaries(self):
        for value,expected in [(49,0),(50,5),(51,5)]:
            self.f['disciplines']={'power':value}; self.assertEqual(attack_damage(self.f,0,self.m),expected)
        for value,expected in [(74,10),(75,20)]:
            self.m['disciplines']={'wisdom':value}; self.assertEqual(attack_damage(self.m,0,self.f),expected)
    def test_challenge_boundaries(self):
        for value,expected in [(94,0),(95,10),(96,10)]:
            self.m['disciplines']={'courage':value}; self.assertEqual(attack_damage(self.m,1,self.f),expected)
        for value,expected in [(89,10),(90,20)]:
            self.f['disciplines']={'power':value}; self.assertEqual(attack_damage(self.f,2,self.m),expected)
        self.f['disciplines']={'courage':125}; self.assertEqual(attack_damage(self.f,1,self.m),20)
    def test_elements(self):
        for elements,expected in [([],10),(['earth'],15),(['fire'],20),(['fire','earth'],25)]:
            self.m['elements']=elements; self.assertEqual(attack_damage(self.m,2,self.f),expected)
        self.m['battlegear']=''; self.assertEqual(attack_damage(self.m,2,self.f),20)
    def test_full_pattern_damage(self):
        self.assertEqual(attack_damage(self.m,0,self.f),20)
        self.assertEqual(attack_damage(self.f,2,self.m),10)
        self.f['disciplines']={'power':90}
        self.assertEqual(attack_damage(self.f,2,self.m),20)
    def test_rock_wave_independent_conditions(self):
        for elements in ([], ["earth"]):
            for wisdom in (74, 75, 90):
                self.m["elements"] = elements
                self.m["disciplines"] = {"wisdom": wisdom}
                self.assertEqual(attack_damage(self.m, 0, self.f), 5 + (5 if elements else 0) + (10 if wisdom >= 75 else 0))
    def test_modifiers_support(self):
        self.f['discipline_modifiers']={'courage':40}; self.f['adjacent_overworld_allies']=1
        self.assertEqual(attack_damage(self.f,1,self.m),20)
        self.f['adjacent_overworld_allies']=0; self.assertEqual(attack_damage(self.f,1,self.m),10)
if __name__=='__main__': unittest.main()
