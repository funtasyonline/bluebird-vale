"""A gravel ball on patrol with two chipped flint halberds."""
from steppe import *


def build():
    q=Clay("earth_poli")
    b="Body"
    rock=["311c22","5d382d","80533d","b27b53"]
    tooth=["924226","f19842","fff4ba"]
    q.egg(b,(0,.391,0),(.449,.397,.432),rock,MUD,n=18)
    # Each mineral band is offset halfway between the rocks below it.
    for j in range(3):
        for i in range(11):
            a=tau*(i+j*.5)/11
            d=.317+.056*(j==1)
            q.gem(b,(d*sin(a),.189+.177*j,d*cos(a)),(.145,.169,.139),
                  rock if (i+j)%3 else SHALE,ASH,(.32*sin(3*a),a,.264*cos(a)))
    h=q.joint("Head",(0,.692,0))
    q.egg(h,(0,.791,.056),(.393,.319,.317),rock,ASH,n=18,shape=.758)
    q.egg(h,(0,.743,.325),(.309,.168,.112),"360f18",STONE,n=16,shape=.64)
    for j in [-1,1]:
        for i in range(7):
            x=.076*(i-3)
            y=.743+j*(.142-.009*abs(i-3))
            z=.432-.015*abs(i-3)
            q.stroke(h,[(x,y,z,.038),(x+.011*j,y-.113*j,z+.023,.001)],tooth,SATIN,n=7,steps=1)
    g=q.joint("Crest",(0,1.,.04),h)
    e=q.joint("Eyes",(0,1.251,.126),h)
    for i,s in enumerate(S):
        q.stroke(h,[(s*.083,.899,.03,.094),(s*.154,1.117,.037,.084),
                    (s*.212,1.21,.033,.056)],rock,MUD,n=12)
        q.egg(h,(s*.245,1.263,.059),(.232,.251,.191),rock,ASH,n=20)
        q.egg(e,(s*.245,1.266,.138),(.176,.189,.159),["dfbd9e","fffced"],SATIN,n=16)
        q.egg(e,(s*.253,1.246,.28),(.094,.093,.061),"1c1221",EYE,n=15)
        q.egg(e,(s*.221,1.278,.328),.024,PEARL,LAMP,n=9)
        q.hoop(g,(s*.245,1.266,.201),(.193,0,0),(0,.203,0),.038,rock,ASH,n=14)
        a=q.joint("Flap"+str(i),(s*.274,.806,0))
        q.stroke(a,[(s*.28,.822,.013,.078),(s*.462,.827,.038,.056),
                    (s*.64,.74,.112,.061)],rock,MUD,n=11)
        q.stroke(a,[(s*.539,.578,.119,.037),(s*.864,1.088,.151,.037)],SHALE,FUR,n=8)
        q.egg(a,(s*.642,.733,.126),(.108,.102,.102),rock,ASH,n=11)
        for j in range(3):
            q.egg(a,(s*(.611+.026*j),.68+.042*j,.207),(.068,.033,.039),rock,ASH,(0,0,-s*.44),n=8)
        q.stroke(a,[(s*.729,.853,.141,.144,.052),(s*.863,.772,.15,.201,.047),
                    (s*1.006,.605,.159,.158,.036),(s*1.162,.474,.159,.081,.027),
                    (s*1.313,.424,.162,.002,.001)],["473d40","73665b","555459","302e32"],ASH,n=9,flat=True,steps=2)
        q.stroke(a,[(s*.774,.969,.14,.021),(s*.943,.859,.15,.026),
                    (s*1.123,.649,.156,.024),(s*1.313,.424,.162,.001)],["c6c7c7","715f69"],METAL,n=7)
    return q
