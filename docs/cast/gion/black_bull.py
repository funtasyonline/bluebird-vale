"""A smoky shadow calf, its obsidian bell suspended from a forged chain."""
from twilight import *


def build():
    q=Clay("black_bull")
    body="Body"
    fur=["121228","27283c","36374a","444964"]
    steel=["0f0d1e","2b273a","3f4354"]
    fog=q.joint("Mist",(0,.719,-.076))
    q.egg(body,(0,.691,-.033),(.559,.608,.489),fur,FUR,n=31,
          bend=lambda x,y,z:np.stack([x*(1.-.206*y),y,z],-1))
    for i,s in enumerate(S):
        g=q.joint("Leg"+str(i),(s*.311,.461,-.046))
        q.egg(g,(s*.349,.314,-.04),(.209,.242,.209),fur,n=17)
        for k in S:
            q.egg(g,(s*.359+k*.061,.105,.057),(.092,.109,.165),steel,ONYX,n=14,shape=.76)
        a=q.joint("Flap"+str(i),(s*.368,.916,-.056))
        q.stroke(a,[(s*.342,.925,-.047,.139),(s*.485,.761,-.034,.143),
                    (s*.648,.463,.097,.113)],fur[::-1],n=18)
        for k in S:
            q.egg(a,(s*.648+.055*k,.429,.113),(.074,.114,.111),steel,ONYX,n=11)
        for j in range(7):
            z=.323-.109*j
            x=.413+.082*sin(pi*j/6)
            y=.352+.091*cos(4*j)
            vapor(q,fog,(s*x,y,z),(s*(.248+.061*cos(j*2)),.413+.151*cos(j*3),-.254),.147,j)
        for j in range(5):
            vapor(q,fog,(s*(.072+j*.087),.258+.063*sin(j),.242),
                  (s*(.119+.085*sin(j)),.366+.068*sin(j*3),.143),.103,j)
        foot=q.joint("MistFoot"+str(i),(s*.348,.178,.119),g)
        for j in range(3):
            vapor(q,foot,(s*(.289+.063*j),.059,.124),(.154*s,.31+.099*cos(j),-.148),.068,j)
    t=q.joint("Tail",(0,.66,-.419))
    q.stroke(t,[(0,.681,-.427,.062),(.062,.534,-.632,.033),(.127,.523,-.761,.031)],fur,guide=(1,0,0))
    quill(q,t,(.126,.491,-.762),(.213,.825,-.955),.092,DUSK,bow=(.065,0,0))
    mist=q.joint("MistTail",(.126,.491,-.762),t)
    for j in range(4):
        vapor(q,mist,(.123+.022*j,.529,-.764),(.044*j,.326+.071*sin(j),-.188),.076,j)
    q.egg(body,(0,1.,.04),(.497,.197,.438),fur,n=18,shadow=.23)
    # Connected links alternate between the radial and vertical planes.
    for j in range(22):
        a=tau*j/22
        radius=.483
        outward=v((sin(a),0,cos(a)))
        axis=v((cos(a),0,-sin(a)))
        knot=outward*radius+v((0,.98-.052*cos(a),.025))
        q.hoop(body,knot,axis*.117,outward*.047 if j%2 else (0,.056,0),.026,steel,n=15)
    g=q.joint("Crest",(0,.951,.509))
    q.hoop(g,(0,.922,.545),(.061,0,0),(0,.078,.006),.024,steel,n=16)
    q.stroke(g,[(0,.891,.551,.036),(0,.849,.568,.122),(0,.706,.62,.131),
                (0,.639,.647,.174)],steel,ONYX,n=21)
    q.egg(g,(0,.637,.653),(.187,.031,.181),steel,METAL,n=16)
    q.egg(g,(0,.592,.67),.056,SILVER,METAL,n=12)
    h=q.joint("Head",(0,1.394,.043))
    q.egg(h,(0,1.433,.051),(.555,.502,.498),fur,n=33)
    glow(q,(0,1.539,.396),.409,.173,.089,.811,.316,
         ["232033","545486","a2bbff","fafeff"],False)
    mane=q.joint("MistHead",(0,1.589,-.048),h)
    for s in S:
        quill(q,h,(s*.212,1.548,.497),(s*.54,1.667,.198),.059,JET,SATIN,bow=(0,.02,.059))
        q.egg(h,(s*.567,1.425,-.017),(.209,.114,.09),JET,FUR,(-.228,0,-s*.269),n=16)
        q.egg(h,(s*.61,1.413,.048),(.145,.075,.046),"734254",FUR,(-.224,0,-s*.267),n=13)
        q.stroke(h,[(s*.344,1.614,.032,.127),(s*.532,1.687,.045,.124),
                    (s*.681,1.843,.061,.079),(s*.674,2.013,.109,.004)],steel,SATIN,n=15,steps=5)
        for j in range(7):
            vapor(q,mane,(s*(.038+.061*j),1.821-.03*j,.124),(.134*s,.489-.027*j,-.348),.117,j)
            vapor(q,mane,(s*.449,1.172+.075*j,.19-.095*j),(.198*s,.351,-.268),.131,j*.81)
        for j in range(3):
            vapor(q,mane,(s*(.141+.118*j),1.615,.401-.058*j),(.181*s,.448-.036*j,-.09),.128,j)
            vapor(q,mane,(s*(.512+.048*j),1.696,.039),(.073*s,.374+.127*cos(j*3),-.137),.079,j)
    for k in [-1,0,1]:
        quill(q,h,(k*.11,1.773,.052),(k*.138+.052,2.011-.053*abs(k),-.093),.103,DUSK,bow=(.041,.039,0))
    q.egg(h,(0,1.371,.526),(.429,.406,.413),["05040a","0a0812","191823"],SATIN,n=34,shape=.94)
    for s in S:
        q.egg(h,(s*.191,1.264,.876),(.05,.061,.024),"070410",angles=(0,s*.287,0),n=12)
    q.hoop(h,(0,1.151,.956),(.254,0,0),(0,.193,-.111),.044,steel,ONYX,n=36)
    return q
