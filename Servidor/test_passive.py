from server import player, activate_passive, cast_mugic, support_courage

def test_passive():
    p=player('a','MAXXOR',0); p['energy']=65
    assert activate_passive(p) and p['energy']==75 and p['mugic']==1
    assert cast_mugic(p,0) and p['energy']==95 and p['mugic']==0
    assert not activate_passive(p)
    p=player('a','MAXXOR',0); p['energy']=95
    assert activate_passive(p) and p['energy']==100
    assert activate_passive(p) and p['mugic']==0
    p=player('b','FRAFDO',1); p['mugic']=2
    assert not activate_passive(p)
    assert support_courage(0)==0 and support_courage(2)==10

if __name__=='__main__':
    test_passive(); print('PASS: passive rules')
