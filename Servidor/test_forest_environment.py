import unittest
import environment_trees as env
import location_maps as maps
import combat_status as status
class ForestTest(unittest.TestCase):
    def test_fall(self):
        cell, ids=next((int(k),v) for k,v in maps.FOREST_CELLS.items() if len(v)==1)
        i=ids[0]; x,y,w,*_=env.FOREST[i]
        p={'x':x+w*.5,'y':y,'energy':100}
        room={'location':'forest_of_life','p':[p]}
        cx,cy=(cell%1504)*4+2,(cell//1504)*4+2
        self.assertFalse(maps.allowed(cx,cy,'forest_of_life'))
        env.impact(room,i,63,1,0,0)
        self.assertFalse(maps.allowed(cx,cy,'forest_of_life',room['trees']))
        env.tick(room,.8)
        self.assertTrue(maps.allowed(cx,cy,'forest_of_life',room['trees']))
        self.assertTrue(status.active(p,'stun'))
        self.assertEqual(p['status_effects'][0]['remaining'],1.5)
        self.assertEqual(env.snapshot(room,1)[0][-1],0)
    def test_fixed(self):
        i=next(i for i,r in env.FOREST.items() if r[3]==4)
        room={'location':'forest_of_life','p':[]}
        env.impact(room,i,63,1,0,0)
        self.assertFalse(room.get('trees'))
    def test_cover(self):
        i=next(i for i,r in env.FOREST.items() if r[3]==0)
        x,y,*_=env.FOREST[i]
        room={'location':'forest_of_life','p':[]}
        self.assertTrue(env.cover(room,0,(x,y),(x+1,y),0))
        self.assertFalse(room['trees'])
