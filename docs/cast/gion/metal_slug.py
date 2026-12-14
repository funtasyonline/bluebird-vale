"""Clockwork gastropod. Raised shell ribs, inlaid bearings and optical stalks."""
from clay import *


def build():
    q=Clay("metal_slug")
    b="Body"
    brass=["69402c","905122","bc7422","c5892d","e8ae48"]
    edge=["68301a","c37c32","f7be59","ffdc85"]
    iron=["140f20","2b2330","473945","75655e"]
    blue="54d8ff"
    # A flared bronze foot and a dark flexible joint above it.
    def foot(x,y,z):
        return np.stack((x*(1.-.29*y-.16*z+.046*np.sin(10*z)),y,z),-1)
    q.egg(b,(0,.14,.045),(.489,.133,1.),brass,METAL,n=32,shape=.81,bend=foot)
    q.egg(b,(0,.114,.028),(.517,.076,.98),edge,METAL,n=30,shape=.74,bend=foot)
    q.egg(b,(0,.293,-.023),(.478,.227,.743),iron,METAL,n=22)
    # Roll the mantle into a coil instead of stacking flat bands.
    g=q.joint("Crest",(0,.693,-.223))
    spine=[(.414,.434,.434,.355),(.574,.224,.485,.39),(.797,.078,.497,.389),
           (.881,-.211,.515,.378),(.807,-.462,.493,.345),(.57,-.639,.432,.26),
           (.347,-.591,.372,.192),(.309,-.394,.29,.115)]
    q.stroke(g,[(0,y,z,r,w) for y,z,w,r in spine],["9b5e26","be7620","c3882a","95571c","c28b3a"],
             METAL,guide=(1,0,0),n=32,steps=5)
    # Guide is the X axis, so the fourth coordinate is the radial thickness.
    q.egg(g,(0,.611,-.285),(.50,.48,.53),brass,METAL,n=24)
    for j in [0,1,3,4,5]:
        y,z,w,r=spine[j]
        dy,dz=v(spine[j+1][:2])-v(spine[max(j-1,0)][:2])
        across=unit(v((0,-dz,dy)))
        q.hoop(g,(0,y,z),[w,0,0],across*r,.032 if j!=3 else .043,iron if j else edge)
        if j in (1,3,4):
            q.hoop(g,(0,y+.045*dy,z+.045*dz),[w,0,0],across*r,.014,edge)
            for k in range(8):
                a=tau*(k+.5)/8
                q.egg(g,v((0,y,z))+[w*cos(a)*1.065,0,0]+across*(r+.034)*sin(a),.018,blue,LAMP,n=7)
    # Two stepped inlays follow the actual sweep of the front plate.
    # Sample its cross sections so the inlays sit flush through the bend.
    shell=spline(spine,5)
    tangent=unit(np.gradient(shell[:,:2],axis=0))
    def panel(index,angle):
        y,z,w,r=shell[index]
        dy,dz=tangent[index]
        return v((w*sin(angle),y-r*dz*cos(angle),z+r*dy*cos(angle)))
    for i,s in enumerate(S):
        for offset in [0.,.087]:
            line=[]
            for k in range(5,16):
                angle=s*(.408+offset+min(1.,max(0.,(k-8)/2.))*.193)
                line.append((*panel(k,angle),.006))
            q.stroke(g,line,"864619",SATIN,n=6,steps=1)
        for k in (7,13):
            q.egg(g,panel(k,s*.86),.018,"82411b",METAL,n=8)
            q.egg(g,panel(k,s*.86)+v((s*.01,.005,.005)),.012,edge,METAL,n=8)
        # Circular side bearings and a dark inlaid volute.
        q.egg(g,(s*.462,.606,-.305),(.075,.297,.281),brass,METAL,n=18)
        q.hoop(g,(s*.494,.61,-.305),(0,.255,0),(0,0,.255),.023,iron)
        curve=[]
        for k in range(23):
            a=k*.293
            r=.23-.0083*k
            curve.append((s*(.543-.036*(r/.233)**2),.61+r*sin(a),-.305+r*cos(a),.017))
        q.stroke(g,curve,iron,METAL,guide=(1,0,0),n=7,steps=2)
        q.egg(g,(s*.546,.61,-.305),(.043,.07,.07),iron,METAL,n=10)
        q.egg(g,(s*.586,.61,-.305),(.015,.039,.039),blue,LAMP,n=9)
    h=q.joint("Head",(0,.283,.585))
    q.egg(h,(0,.258,.64),(.374,.183,.34),iron,METAL,n=18)
    q.egg(h,(0,.327,.639),(.397,.197,.352),brass,METAL,n=22)
    q.egg(h,(0,.235,.949),(.239,.054,.065),"481621",EYE,n=18)
    for j in range(-3,4):
        q.egg(h,(j*.059,.218,.998-.014*(j*j)/3),(.021,.029,.021),"968577",METAL,shape=.6,n=8)
    # Both glass pupils blink around their optical center. The upper casing
    # stays rigid. Pistons and cables follow the skull.
    eyes=q.joint("Eyes",(0,.861,.897),h)
    for i,s in enumerate(S):
        pivot=q.joint("Flap"+str(i),(s*.252,.86,.827),h)
        x=s*.258
        q.stroke(h,[(s*.154,.374,.711,.052),(s*.193,.497,.747,.05),(x,.793,.82,.045)],iron,METAL,n=11)
        q.stroke(h,[(s*.144,.352,.767,.017),(s*.171,.565,.8,.014),(s*.256,.665,.818,.015),(x,.844,.827,.011)],"8e2425",SATIN,n=7)
        q.egg(h,(s*.178,.464,.748),(.085,.057,.084),iron,METAL,n=12)
        q.egg(h,(s*.18,.488,.754),(.065,.044,.066),edge,METAL,n=9)
        q.egg(h,(x,.853,.839),.194,iron,METAL,n=20)
        q.egg(h,(x,.869,.839),.19,brass,METAL,n=20)
        q.egg(h,(x,.839,.894),(.162,.168,.138),"ebdcc6",SATIN,n=18)
        q.egg(eyes,(x-s*.021,.851,1.013),(.103,.107,.047),"59202b",METAL,n=16)
        q.egg(eyes,(x-s*.025,.851,1.04),(.072,.079,.034),["fc3337","ff3020","ff764b"],LAMP,n=12)
        q.egg(eyes,(x-s*.027,.856,1.068),(.038,.049,.017),"ffe2ba",LAMP,n=10)
        q.egg(pivot,(x,.955,.88),(.201,.146,.193),brass,METAL,n=18,shape=.89)
        q.hoop(pivot,(x,.91,.884),(.205,0,0),(0,.005,.192),.014,edge)
        for j in range(3):
            q.egg(pivot,(x+s*.191,.93,.793+.072*j),.017,iron,METAL,n=7)
        q.hoop(h,(s*.364,.321,.586),(0,.088,0),(0,0,.088),.021,iron)
    return q
