import unittest
from card_catalog import CREATURES, GEAR_CARDS, MUGIC_CARDS
from deck_validation import validate_deck
from tcg_damage import RULES
from test_deck_validation import sample

class Integration(unittest.TestCase):
    def test_all_deck_combinations(self):
        for c, creature in CREATURES.items():
            for g in GEAR_CARDS:
                for m in (-1, *MUGIC_CARDS):
                    d = sample(c)
                    d['categories'].update(battlegear=[g], mugic=[m])
                    if m == -1 or MUGIC_CARDS[m][1] in ('generic', RULES['creatures'][creature]['tribe']):
                        self.assertEqual(validate_deck(d)['categories'], d['categories'])
                    else:
                        with self.assertRaises(ValueError): validate_deck(d)
    def test_starter_decks(self):
        for c,m in ((11,14),(16,17),(18,-1),(19,-1)):
            d=sample(c); d['categories']['mugic']=[m]
            self.assertEqual(validate_deck(d)['build_points'],9)
