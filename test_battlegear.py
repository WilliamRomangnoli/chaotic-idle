"""Regression tests for the existing TCG gear damage rules."""
import unittest
from tcg_damage import profile, attack_damage


class GearTest(unittest.TestCase):
    def test_fire(self):
        p, t = profile('MAXXOR'), profile('FRAFDO')
        p['battlegear'] = 'viledriver'
        self.assertEqual([attack_damage(p, k, t) for k in range(4)], [20, 10, 25, 10])
        p['battlegear'] = ''
        self.assertEqual(attack_damage(p, 2, t), 20)

    def test_frafdo(self):
        p, t = profile('FRAFDO'), profile('MAXXOR')
        self.assertEqual(p['battlegear'], '')
        self.assertEqual(attack_damage(p, 2, t), 10)


if __name__ == '__main__':
    unittest.main()
