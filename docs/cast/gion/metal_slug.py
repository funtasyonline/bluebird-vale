"""Metal Slug. A river of quicksilver, with a working magnetic fork."""
from clay import *

def build():
    q=Clay("metal_slug")
    b="Body"
    chrome=["172443","3c5778","637ea5","aac7dd","8295b0"]
    steel=["182043","283b66","506e97","87a8c6"]
    alloy=["87382d","f17d38","ffd779","fff0b4"]
    aqua=["1c507d","217f97","68dabf","baffdc"]
    # Broad foot flows to a single upturned liquid tip.
    def swim(x,y,z):
        return np.stack([x*(1+.26*z)*(1+.059*np.cos(z*11)),y+.74*np.maximum(0,-z)**3,z],axis=-1)
    q.egg(b,(0,.152,-.136),(.547,.151,.993),chrome,METAL,n=26,shape=.88,bend=swim)
    q.egg(b,(0,.254,-.069),(.506,.183,.864),aqua,GLASS,n=24,bend=swim)
    q.stroke(b,[(0,.204,-.877,.189,.117),(0,.278,-1.039,.117,.065),(0,.442,-1.19,.033,.025),(0,.532,-1.174,.005,.005)],chrome,METAL,guide=(0,1,0))
    # Curved pole plates overlap like falling dominoes. The pair of
    # copper seams is narrow so the back still reads as polished silver.
    q.egg(b,(0,.437,-.214),(.405,.33,.586),steel,METAL)
    for j in reversed(range(4)):
        z=.044-.235*j
        a=(-.37,0,0)
        r=.496-j*.058
        h=.474-j*.066
        q.egg(b,(0,.44-j*.026,z),(r,h,.231),steel, METAL,a,18,shape=.75)
        q.egg(b,(0,.461-j*.026,z-.058),(r+.012,h,.164),alloy, METAL,a,16,shape=.73)
        q.egg(b,(0,.464-j*.026,z-.013),(r+.02,h+.024,.175),chrome, METAL,a,20,shape=.76)
        for s in S:
            p=(s*(r+.019),.439-j*.026,z)
            q.egg(b,p,(.034,.076,.071),"233957",METAL,n=10)
            q.egg(b,(p[0]+s*.017,p[1],z),(.028,.048,.047),GOLD,LAMP,n=9)
    g=q.joint("Head",(0,.547,.425))
    q.egg(g,(0,.527,.454),(.445,.433,.404),aqua,GLASS,n=22,shape=.89)
    q.egg(g,(0,.512,.609),(.433,.302,.294),["295377","2f6590","213455","1a223e"],SATIN,(-.21,0,0),22,shape=.81)
    q.egg(g,(0,.742,.424),(.487,.297,.426),["162446","3d5078","637a9f","bacee2"],METAL,n=22,shape=.83)
    for i,s in enumerate(S):
        q.stroke(g,[(0,.782,.863,.053,.035),(.197*s,.828,.825,.053,.046),(.393*s,.774,.672,.053,.042),(.462*s,.684,.471,.06,.068)],alloy,METAL,guide=(0,1,0))
        q.egg(g,(s*.441,.649,.467),(.088,.127,.128),steel,METAL,n=12)
        q.egg(g,(s*.485,.648,.463),(.069,.099,.098),alloy,METAL,n=12)
        q.egg(g,(s*.531,.648,.463),(.036,.051,.048),"28355c",METAL,n=10)
        q.stroke(g,[(s*.27,.42,.856,.006),(s*.32,.453,.826,.015),(s*.342,.477,.81,.005)],"68e8d4",LAMP,n=6)
        # Opposite pole tips, square outside and tapered at the stalk.
        flap=q.joint("Flap"+str(i),(s*.251,.877,.402),g)
        q.stroke(flap,[(s*.231,.81,.375,.117),(s*.32,.969,.369,.105),(s*.367,1.19,.378,.083),(s*.273,1.268,.4,.072)],steel,METAL,n=12)
        q.egg(flap,(s*.301,.988,.376),(.119,.053,.119),alloy,METAL,angles=(0,0,-s*.33),n=12)
        q.egg(flap,(s*.321,1.241,.382),(.124,.115,.116),["a63235","e75635","ffd05d"] if s<0 else ["245ab3","48b2e9","bcffff"],METAL,angles=(0,0,s*.24),shape=.54,n=12)
        q.egg(flap,(s*.219,1.269,.402),(.045,.099,.117),chrome,METAL,angles=(0,0,s*.24),shape=.57,n=10)
    q.gem(g,(0,.84,.85),(.079,.107,.048),["d3471d","ff9c29","fff189"],METAL)
    q.eyes((0,.59,.873),.187,.112,"81f6ee",.29,.04,.68)
    q.stroke(g,[(-.066,.492,.907,.005),(-.02,.47,.924,.012),(.033,.474,.922,.012),(.09,.515,.903,.003)],"9cffdc",LAMP,n=7)
    c=q.joint("Crest",(0,1.293,.409),g)
    q.gem(c,(0,1.294,.41),(.112,.185,.111),["d85e20","ff9727","ffee89","fff9cd"],METAL,angles=(0,.43,0),n=5)
    q.star(c,(.043,1.362,.518),.049,"fffce7",(-.31,.16,.25))
    return q
