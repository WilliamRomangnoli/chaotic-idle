import unittest
from tcg_damage import profile, hit_card

class VfxFeedbackTest(unittest.TestCase):
    def test_confirmed_hit_metadata(self):
        p=profile('MAXXOR'); t=profile('FRAFDO')
        t.update(energy=100,x=120,y=240)
        hit_card(p,63,t)
        event=t['feedback'][-1]
        self.assertEqual((event['card'],event['x'],event['y']),(63,120,240))
        hit_card(p,63,t)
        self.assertEqual(t['feedback'][-1]['seq'],event['seq']+1)
