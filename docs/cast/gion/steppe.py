"""Shared metalwork and lapidary details used in the grassland sculpts."""
from clay import *

BRASS = ["542d25","9a521b","d99830","eab749","ffda80"]
GILT = ["764120","bb7420","e9b840","ffde81"]
IRON = ["151321","252134","46465a"]
FELDSPAR = ["351923","663439","a85c35","d98b4e","ffc680"]
SHALE = ["201321","4a2830","77382c","bc6540"]
BASALT = ["171321","302235","42364a","77635b"]
CYAN, RUBY = "29f6ff","ff2242"


def shard(q,part,start,end,r,c=SHALE,finish=STONE,n=6,depth=.8):
    # A broad asymmetric waist and a beveled cap interrupt each long edge.
    a,b = v(start),v(end)
    def at(t,w):
        return (*(a+(b-a)*t),r*w,r*w*depth)
    guide = (0,0,1) if abs(unit(b-a)[2])<.92 else (0,1,0)
    q.stroke(part,[at(0,.57),at(.41,1),at(.72,.71),at(1,.009)],c,finish,
             guide=guide,n=n,steps=1,flat=True)


def lens(q,part,at,normal,r,tint):
    m = rot(*normal)
    for offset,wide,shade,material in [(0,1,IRON,METAL),(.015,.79,GILT,METAL),
                                         (.027,.68,INK,SATIN),(.039,.56,tint,LAMP)]:
        q.egg(part,v(at)+m[:,2]*offset,(r*wide,r*wide,.034),shade,material,normal,n=12)
    q.egg(part,v(at)+m@v((-.16*r,.24*r,.072)),.097*r,PEARL,LAMP,n=6)


def watch(q,at,spacing,r,tilt,slant,tint,wide=1.06):
    """Individually cut eyelids, corneas and luminous irises."""
    eyes=q.joint("Eyes",at,"Head")
    for s in S:
        angles=(-.21,s*tilt,s*slant)
        m=rot(*angles)
        center=v(at)+[s*spacing,0,0]
        def iris(x,y,z,w,h,d,pigment,finish):
            q.egg(eyes,center+m@v((x*s,y,z))*r,v((w,h,d))*r,pigment,finish,angles,n=22,shadow=0)
        if q.id=="metal_rat":
            iris(0,0,0,1.12,1.05,.44,"4b2b20",SATIN)
            iris(0,.02,.19,.92,.89,.41,"211825",EYE)
            iris(-.04,.07,.41,.62,.69,.31,"37d9ed",LAMP)
            iris(-.05,.14,.59,.276,.456,.21,"e2fdff",LAMP)
        elif q.id=="fire_bull":
            iris(0,0,0,1.22,1.,.39,"700f11",FUR)
            iris(0,0,.21,1.04,.76,.32,"ff5b12",LAMP)
            iris(-.05,.02,.36,.91,.5,.26,"ffef8d",LAMP)
            iris(-.25,.10,.54,.36,.4,.13,"c63306",EYE)
            iris(-.4,.18,.67,.1,.125,.06,"fff6aa",LAMP)
        elif q.id in ("earth_lion","earth_butterfly"):
            iris(0,0,0,1.31,.95,.39,"35191a",STONE)
            iris(0,0,.19,1.08,.71,.32,"f67a13",LAMP)
            iris(0,0,.34,.87,.54,.24,"ffdb36",LAMP)
            iris(-.1,.01,.48,.65,.36,.14,"fff579",LAMP)
        else:
            iris(0,0,0,wide,1,.41,"161321",METAL)
            iris(0,.02,.19,wide*.91,.84,.33,"0b101e",EYE)
            iris(-.11,.02,.365,.4,.73,.234,tint,LAMP)
            iris(-.125,.095,.48,.19,.504,.175,"151224",EYE)
            iris(-.29,.31,.615,.105,.12,.04,PEARL,LAMP)


def seam(q,joint,center,radii,path,c="52352a",radius=.008,finish=METAL):
    """Inset trim, with coordinates in longitudes and latitudes."""
    pts=[]
    for lon,lat in path:
        p=v(center)+v(radii)*v((sin(lon)*cos(lat),sin(lat),cos(lon)*cos(lat)))
        pts.append((*p,radius))
    q.stroke(joint,pts,c,finish,n=6,steps=2)


def forepaws(q,x,y,z,pelt,finish,claws):
    for j in range(2):
        for i,s in enumerate(S):
            pos=(j*2-1)*z
            xx=s*x
            leg=q.joint("Leg"+str(2*j+i),(xx,y,pos))
            q.stroke(leg,[(xx,y,pos,.164),(xx*1.12,y*.63,pos-.079,.157),
                          (xx*1.2,.135,pos+.036,.126)],pelt[::-1],finish,n=12)
            q.egg(leg,(xx*1.17,y*.79,pos),(.179,.22,.19),pelt,finish,n=12)
            q.egg(leg,(xx*1.23,.123,pos+.061),(.18,.126,.185),pelt,finish,n=13,shape=.75)
            for toe in [-1,0,1]:
                tx=xx*1.23+.099*toe
                front=pos+.192-.03*abs(toe)
                q.stroke(leg,[(tx,.118,front-.05,.049),(tx,.091,front+.027,.056),
                              (tx+.024*toe,.014,front+.092,.004)],claws,METAL,guide=(0,1,0),n=7,steps=2)
