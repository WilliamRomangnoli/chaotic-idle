import unittest
from combat_geometry import projectile_clashes
from attack_database import CARDS
class SkillshotClashes(unittest.TestCase):
    def test_catalog(self):
        self.assertFalse(any(c['execution']['kind']=='homing' for c in CARDS.values()))
    def test_cross(self):
        a=(0,9,0,0,1,0,0,0,0); b=(1,9,200,0,-1,0,0,0,0)
        self.assertEqual(len(projectile_clashes([a,b],[{},{}],.5,.2)),1)
    def test_same_owner(self):
        a=(0,9,0,0,1,0,0,0,0); b=(0,9,200,0,-1,0,0,0,0)
        self.assertFalse(projectile_clashes([a,b],[{},{}],.5,.2))
    def test_before_launch(self):
        a=(0,9,0,0,1,0,0,0,0); b=(1,9,60,0,-1,0,0,0,0)
        self.assertFalse(projectile_clashes([a,b],[{},{}],.1,.1))
