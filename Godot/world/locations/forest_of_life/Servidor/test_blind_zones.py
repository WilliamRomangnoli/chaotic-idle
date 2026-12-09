import unittest
import blind_zones as b
class BlindTests(unittest.TestCase):
    def test_lifecycle(self):
        p=dict(x=0,y=0,fx=1,fy=0); q=dict(x=200,y=0); r={'p':[p,q]}
        b.add(r,0,p,0); b.refresh(r,.89); self.assertFalse(q['blind'])
        b.refresh(r,.9); self.assertTrue(q['blind']); self.assertFalse(p['blind'])
        q['x']=256; b.refresh(r,2); self.assertFalse(q['blind'])
        q['x']=200; b.refresh(r,3); self.assertTrue(q['blind'])
        b.refresh(r,10.9); self.assertFalse(q['blind']); self.assertEqual(r['blind_zones'],[])
    def test_overlap(self):
        p=dict(x=0,y=0,fx=1,fy=0); q=dict(x=200,y=0); r={'p':[p,q]}
        b.add(r,0,p,0); b.add(r,0,p,2); b.refresh(r,11); self.assertTrue(q['blind'])
        b.refresh(r,13); self.assertFalse(q['blind'])
