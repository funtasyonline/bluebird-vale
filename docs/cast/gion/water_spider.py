"""An ice floe on eight obsidian-tipped legs."""
from clay import *


def build():
    q=Clay("water_spider")
    b="Body"
    blue=["1d4371","397fb5","68bae0","adeaff","dcfaff"]
    polar=["275885","67b8e6","b7e8fc","cbf2ff"]
    jet=["060d20","102035","22364b"]
    q.egg(b,(0,.48,.021),(.422,.33,.536),blue,ICE,n=20)
    # One continuous, moving ice shell avoids seams as the abdomen rocks.
    g=q.joint("Crest",(0,.797,-.33))
    def facet(x,y,z):
        return np.stack([x*(1.-.059*y),y,z],-1)
    q.egg(g,(0,.794,-.328),(.606,.591,.639),polar,ICE,n=18,m=11,shape=.837,bend=facet)
    for j,(x,z,k,reach) in enumerate([(.732,-.326,.537,-.898),(.816,-.131,.616,-.353),
                                      (.813,.126,.569,.267),(.683,.33,.5,.824)]):
        for i,s in enumerate(S):
            leg=q.joint("Leg"+str(2*j+i),(s*.236,.401,z))
            top=v((x*.82*s,k,reach*.697))
            shank=v((x*s,k*.569,reach*.91))
            toe=v(((x+.07)*s,.014,reach*1.088))
            q.stroke(leg,[(s*.218,.39,z,.09),(*top,.113),(*shank,.068)],blue,ICE,n=7,steps=1,flat=True)
            q.stroke(leg,[(*top,.107),(*shank,.081),(*(shank*.62+toe*.38),.041)],polar,ICE,n=7,steps=1,flat=True)
            q.stroke(leg,[(*shank,.067),(*(shank*.57+toe*.43+v((s*.024,0,0))),.054),
                          (*toe,.002)],jet,SATIN,n=9)
    h=q.joint("Head",(0,.569,.444))
    q.egg(h,(0,.58,.438),(.428,.421,.409),polar,ICE,n=24,shape=.94)
    e=q.joint("Eyes",(0,.585,.795),h)
    for i,s in enumerate(S):
        a=(-.21,s*.444,0)
        q.egg(e,(s*.172,.58,.797),(.142,.146,.091),"142440",SATIN,a,n=15)
        q.egg(e,(s*.172,.584,.819),(.122,.131,.096),"090d16",EYE,a,n=18)
        q.egg(e,(s*.169-.013,.637,.906),.025,"f7faff",LAMP,n=9)
        q.egg(e,(s*.195,.561,.913),.01,"69bfe9",GLASS,n=7)
        g=q.joint("Flap"+str(i),(s*.244,.415,.675),h)
        q.stroke(g,[(s*.229,.439,.678,.053),(s*.269,.339,.756,.071),
                    (s*.276,.251,.811,.048),(s*.218,.175,.835,.004)],jet,SATIN,n=10)
        q.stroke(h,[(s*.097,.42,.75,.074),(s*.078,.332,.791,.052),
                    (s*.004,.31,.815,.002)],blue,ICE,n=8,steps=2,flat=True)
    return q
