import unittest
import environment_trees as env
import combat_status as status
class TreesTest(unittest.TestCase):
    def setUp(self):
        self.i=next(iter(env.TREES)); self.x,self.y,self.w,*_=env.TREES[self.i]
        self.room={'location':'cordac_falls','p':[{'x':self.x+self.w*.5,'y':self.y,'energy':100},{'x':-100,'y':-100,'energy':100}]}
    def test_cost_and_fall(self):
        env.impact(self.room,self.i,0,1,0,0); self.assertFalse(self.room.get('trees'))
        env.impact(self.room,self.i,63,1,0,0); self.assertIn(self.i,self.room['trees'])
        env.tick(self.room,.79); self.assertFalse(status.active(self.room['p'][0],'stun'))
        env.tick(self.room,.8); self.assertTrue(status.active(self.room['p'][0],'stun'))
        self.assertEqual(self.room['p'][0]['status_effects'][0]['remaining'],1.5)
        self.assertEqual(self.room['p'][0]['energy'],100)
        env.tick(self.room,1); self.assertEqual(len(self.room['p'][0]['status_effects']),1)
        self.assertFalse(status.active(self.room['p'][1],'stun'))
    def test_cover_and_isolation(self):
        a=(self.x,self.y); b=(self.x+1,self.y)
        self.assertTrue(env.cover(self.room,-1,a,b,0)); self.assertFalse(self.room['trees'])
        self.assertTrue(env.cover(self.room,63,a,b,0)); self.assertIn(self.i,self.room['trees'])
        self.assertEqual(env.snapshot({'location':'cordac_falls'},0),[])
        self.assertFalse(env.cover({'location':'other'},63,a,b,0))
