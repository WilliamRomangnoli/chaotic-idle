import unittest
from attack_database import CARDS, cooldown_for_card

class CooldownTests(unittest.TestCase):
    def test_all_cards(self):
        self.assertEqual(len(CARDS),49)
        for card, data in CARDS.items():
            with self.subTest(card=card):
                self.assertEqual(cooldown_for_card(card),4+2*data['cost'])
    def test_basic(self):
        self.assertEqual(cooldown_for_card(-1),0.35)
    def test_slot_retains_used_card_duration(self):
        deadline=100+cooldown_for_card(51)
        self.assertEqual(deadline,114)
        self.assertEqual(cooldown_for_card(0),4)
        self.assertEqual(deadline-103,11)
