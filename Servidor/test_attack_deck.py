import unittest
import random
from collections import Counter
from attack_deck import AttackDeck

class Tests(unittest.TestCase):
    def test_rotation(self):
        cards = [0,0,1,2,3,4,5,6,7,8]
        d = AttackDeck(cards, random.Random(7))
        self.assertEqual((len(d.hand),len(d.pile),len(d.discard)),(3,7,0))
        for i in range(100):
            slot = i % 3
            before = d.hand[:]
            self.assertEqual(d.use(slot),before[slot])
            self.assertEqual(Counter(d.hand+d.pile+d.discard),Counter(cards))
            self.assertEqual(len(d.hand),3)
            self.assertEqual(len(d.pile),7-(i+1)%5)
            self.assertEqual(len(d.discard),(i+1)%5)
            for j in range(3):
                if j != slot: self.assertEqual(d.hand[j],before[j])
    def test_invalid(self):
        d=AttackDeck(list(range(10)))
        before=d.state()
        for slot in [-1,3,True,'1']:
            with self.assertRaises(ValueError): d.use(slot)
        self.assertEqual(before,d.state())
    def test_independent(self):
        a=AttackDeck(list(range(10))); b=AttackDeck(list(range(10)))
        before=b.state(); a.use(0); self.assertEqual(b.state(),before)

if __name__ == '__main__': unittest.main()
