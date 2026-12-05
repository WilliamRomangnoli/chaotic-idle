import unittest
from attack_deck import AttackDeck
from squeeze_pause import resume
class SqueezeTest(unittest.TestCase):
 def test_choices(self):
  for index in (0,1):
   d=AttackDeck(list(range(10))); options=d.squeeze_options(); d.choose_squeeze(index); d.use(0,recycle=False)
   self.assertEqual(d.hand[0],options[index]); self.assertEqual(d.pile[0],options[1-index]); self.assertEqual(sorted(d.hand+d.pile+d.discard),list(range(10)))
 def test_invalid(self):
  d=AttackDeck(list(range(10))); before=d.pile[:]
  for i in (-1,2,True):
   with self.assertRaises(ValueError): d.choose_squeeze(i)
  self.assertEqual(d.pile,before)
 def test_pause(self):
  hit=(0,81,0,0,1,0,10,0,0)
  r=dict(squeeze_started=10,end=100,p=[dict(cd=[13,0,0,0],cast_until=11)],hits=[hit],patterns=[],zone_state={hit:True},effects=[dict(deadline=12)])
  resume(r,15); self.assertEqual(r['end'],105); self.assertEqual(r['p'][0]['cd'][0],18); self.assertEqual(r['hits'][0][6],15); self.assertIn(r['hits'][0],r['zone_state']); self.assertEqual(r['effects'][0]['deadline'],17)
