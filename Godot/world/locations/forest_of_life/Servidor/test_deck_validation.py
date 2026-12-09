import unittest
from deck_validation import validate_deck

def sample(creature=11):
    return dict(name='Test',format=1,attacks=[0,1,2,3,4,5,6,7,8,10],categories=dict(creature=[creature],battlegear=[13],mugic=[14]),locations=[15])

class Validation(unittest.TestCase):
    def test_valid(self):
        for c in (11,12): self.assertEqual(validate_deck(sample(c))['build_points'],9)
    def test_invalid(self):
        for attacks in ([0]*10,[0,1,2,3,4,5,5,7,8,10],[0]*9,[0,1,2,3,4,5,6,7,8,99],[False,1,2,3,4,5,6,7,8,10]):
            with self.subTest(attacks=attacks), self.assertRaises(ValueError): validate_deck(dict(sample(),attacks=attacks))
    def test_wrong_category(self):
        d=sample(); d['categories']['creature']=[13]
        with self.assertRaises(ValueError): validate_deck(d)
    def test_missing(self):
        with self.assertRaises(ValueError): validate_deck(None)
    def test_location(self):
        for loc in ([], [99], [15,15], [15.0]):
            with self.assertRaises(ValueError): validate_deck(dict(sample(),locations=loc))
    def test_forged_points(self):
        self.assertEqual(validate_deck(dict(sample(),build_points=0))['build_points'],9)
if __name__=='__main__': unittest.main()
