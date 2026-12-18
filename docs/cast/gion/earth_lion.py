"""A lion with a crown of smoky crystals and a double brass earring."""
from steppe import *


def build():
    q=Clay("earth_lion")
    b="Body"
    skin=["5a2627","a05230","c7743e","e39d55"]
    mane=["21171c","391d21","56241b","86392b"]
    q.egg(b,(0,.712,-.192),(.479,.414,.716),skin,ASH,n=25)
    forepaws(q,.364,.674,.542,skin,ASH,BASALT)
    for s in S:
        for j in range(5):
            z=-.695+j*.215
            q.gem(b,(s*(.427+.042*sin(j*.81)),.803+.072*sin(j*4.3),z),(.079,.097,.122),SHALE,ASH,(0,s*.57,.49*j))
    t=q.joint("Tail",(0,.744,-.671))
    q.stroke(t,[(0,.706,-.669,.115),(.073,.84,-1.039,.073),(.194,1.129,-1.202,.05),
                (.237,1.354,-1.259,.041)],skin,MUD,guide=(1,0,0),n=10)
    for k in [-1,0,1]:
        shard(q,t,(.197,1.183,-1.207),(.243+.146*k,1.656-.159*abs(k),-1.309),.108,mane,GLASS)
    h=q.joint("Head",(0,.935,.41))
    q.egg(h,(0,.959,.499),(.531,.452,.514),skin,ASH,n=28)
    # Alternating sections of the crest give the mane depth at every angle.
    g=q.joint("Crest",(0,.932,.304),h)
    for row in range(2):
        for j in range(15):
            a=(j+.47*row)*tau/15
            x,y=sin(a),cos(a)
            scale=.852-.077*row+.06*sin(3*a)+.112*max(0,y)
            shard(q,g,(x*.256,.971+y*.274,.38+row*.087),
                  (scale*x,.978+scale*y*(1.04 if y>0 else .8),.071+.304*row),
                  .241-.039*row,[mane,["190e19","321e24","572922","7d4335"]][(row+j)%2],GLASS,n=6)
    for k in [-1,0,1]:
        shard(q,g,(k*.114,1.284,.714),(k*.323,1.924-.183*abs(k),.492),.197,mane,METAL)
    watch(q,(0,1.032,.944),.265,.112,.458,.379,"ffbc2a")
    for i,s in enumerate(S):
        e=q.joint("Flap"+str(i),(s*.454,1.19,.561),h)
        q.egg(e,(s*.472,1.226,.586),(.164,.164,.094),skin,MUD,(-.257,s*.5,0),n=15)
        q.egg(e,(s*.507,1.242,.639),(.108,.101,.06),mane,STONE,(-.257,s*.5,0),n=14)
        q.hoop(e,(s*.592,1.112,.672),(.096,0,0),(0,.119,.018),.033,["50210b","d58941","ffe486"],n=22)
        q.hoop(e,(s*.58,1.107,.687),(.093,0,-s*.04),(0,.111,.019),.013,BRASS,n=20)
        for j in range(4):
            q.gem(h,(s*(.44+.037*sin(j)),.744+j*.094,.74-.052*abs(j-2)),(.095,.092,.084),SHALE,STONE,(0,.69*s,.49*j))
        q.gem(h,(s*.176,1.253,.873),(.081,.165,.075),SHALE,STONE,(-.58,0,-s*.28))
        q.stroke(h,[(s*.105,1.06,1.007,.035),(s*.253,1.122,.963,.066),
                    (s*.391,1.208,.723,.06),(s*.46,1.199,.652,.001)],mane,ASH,n=8,flat=True)
        q.egg(h,(s*.137,.824,.961),(.201,.147,.234),skin,STONE,n=17)
        shard(q,h,(s*.195,.781,1.139),(s*.173,.576,1.166),.051,["e29d60","fffad5"],SATIN)
        for j in range(3):
            q.egg(h,(s*(.11+.047*j),.809-.03*(j%2),1.202-.012*j),.012,SHALE,STONE,n=8)
    q.egg(h,(0,.694,.956),(.274,.131,.224),mane,STONE,n=16)
    q.egg(h,(0,.706,1.126),(.196,.057,.087),"27151d",SATIN,n=18)
    for j in range(5):
        q.egg(h,((j-2)*.053,.727,1.197),(.025,.027,.015),"ffcd91",SATIN,n=8)
    q.egg(h,(0,.95,1.161),(.213,.113,.114),["1d1518","2d2021","4e4143"],GLASS,n=16)
    return q
