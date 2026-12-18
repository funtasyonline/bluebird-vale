"""Scarlet cut-glass lenses under an articulated brass carapace."""
from steppe import *


def build():
    q=Clay("metal_spider")
    b="Body"
    q.egg(b,(0,.493,.008),(.448,.35,.545),IRON,METAL,n=20)
    g=q.joint("Crest",(0,.787,-.341))
    q.egg(g,(0,.836,-.341),(.589,.574,.612),IRON,METAL,n=26)
    # Radially inset enamel channels, laid on the same ellipsoid as the gilding.
    for i in range(8):
        yaw=tau*i/8.
        def shell(a,lat,t):
            return v((0,.836,-.341))+v([.612*sin(a+yaw)*cos(lat),.593*sin(lat),.637*cos(a+yaw)*cos(lat)])*t
        faces=[]
        for lat in np.linspace(-1.05,1.21,14):
            faces.append([shell(a,lat,1) for a in np.linspace(-.307,.307,7)])
        p=v(faces)
        a=np.arange(13*7).reshape(-1,7)[:,:-1]
        q.mesh(g,p,np.stack([a,a+1,a+8,a,a+8,a+7],-1),
               gradient(BRASS,(p[:,:,1]-.23)/1.27),METAL)
        q.stroke(g,[(*shell(.393,l,.979),.024) for l in np.linspace(-.69,.96,14)],RUBY,LAMP,n=7,steps=1,
                 guide=(cos(yaw),0,-sin(yaw)))
        for lat in [.93,-.58]:
            q.egg(g,shell(.393,lat,.988),.034,GILT,METAL,n=9)
        for lat in [.12,.215,.58,.694]:
            q.stroke(g,[(*shell(a,lat+.34*abs(a),1.003),.009) for a in [-.29,-.145,0,.145,.29]],"a75b27",METAL,n=6,steps=1)
        for a in [-.228,.228]:
            q.egg(g,shell(a,.49,.994),.023,IRON,METAL,n=7)
    q.egg(g,(0,1.388,-.341),(.244,.061,.248),BRASS,METAL,n=18)
    q.star(g,(0,1.45,-.341),.134,RUBY,(-pi/2,0,0),finish=LAMP)
    for j,(x,z,k,end) in enumerate([(.782,-.324,.579,-.89),(.914,-.137,.631,-.349),
                                    (.924,.113,.611,.34),(.721,.312,.545,.864)]):
        for i,s in enumerate(S):
            a=v((s*.218,.439,z))
            leg=q.joint("Leg"+str(2*j+i),a)
            top=v((x*.821*s,k,end*.73))
            elbow=v((x*s,k*.572,end*.95))
            toe=v(((x+.079)*s,.01,end*1.1))
            q.stroke(leg,[(*a,.083),(*top,.087),(*elbow,.062)],IRON,METAL,n=9,steps=1)
            q.egg(leg,top,.105,IRON,METAL,n=10)
            q.egg(leg,top+[s*.036,.043,.008],.081,GILT,METAL,n=10)
            q.stroke(leg,[(*(.9*top+.1*elbow),.085),(*(.5*top+.5*elbow),.109),(*elbow,.091)],BRASS,METAL,n=9)
            q.stroke(leg,[(*(.71*top+.29*elbow+[s*.081,.066,0]),.019),
                          (*(.2*top+.8*elbow+[s*.079,.06,0]),.018)],RUBY,LAMP,n=7)
            lens(q,leg,top+[s*.061,.034,.034],(-.25,s*1.04,0),.062,BRASS)
            q.egg(leg,elbow,.097,IRON,METAL,n=10)
            q.stroke(leg,[(*elbow,.075),(*(.52*elbow+.48*toe+[s*.022,0,0]),.052),(*toe,.002)],IRON,METAL,n=9)
    h=q.joint("Head",(0,.556,.461))
    q.egg(h,(0,.58,.484),(.421,.393,.414),BRASS,METAL,n=26)
    for s in S:
        seam(q,h,(0,.58,.484),(.423,.398,.419),[(s*a,b) for a,b in [(.14,.17),(.15,.51),(.37,.58),(.37,.72),(.253,.84),(.26,1.14)]])
        for j in range(3):
            a=(.4+.279*j)
            q.egg(h,(s*.421*sin(a)*.78,.844,.484+.413*cos(a)*.788),.019,IRON,METAL,n=8)
        shard(q,h,(s*.274,.452,.599),(s*.53,.27,.825),.098,GILT,METAL,8)
    q.egg(h,(0,.652,.877),(.041,.029,.037),IRON,METAL,n=11)
    e=q.joint("Eyes",(0,.61,.855),h)
    for i,s in enumerate(S):
        a=(-.32,s*.46,0)
        q.egg(e,(s*.177,.609,.827),(.165,.166,.106),IRON,METAL,a,n=18)
        q.hoop(e,(s*.177,.61,.884),rot(*a)[:,0]*.143,rot(*a)[:,1]*.143,.021,"2d2226",METAL,n=16)
        q.egg(e,(s*.186,.624,.914),(.123,.125,.086),["a60835","ff143a","ff6579"],LAMP,a,n=15)
        q.gem(e,(s*.199,.644,.964),(.088,.054,.087),["ad0734","f52339","ff8182"],LAMP,(1.22,s*.46,0),n=7)
        q.egg(e,(s*.188-.027,.684,.986),.024,"fff4bd",LAMP,n=8)
        g=q.joint("Flap"+str(i),(s*.21,.432,.717),h)
        q.stroke(g,[(s*.18,.445,.718,.071),(s*.238,.327,.855,.075),
                    (s*.16,.164,.952,.002)],IRON,METAL,n=10)
        shard(q,h,(s*.08,.413,.842),(s*.051,.259,.955),.051,GILT,METAL)
    return q
