"""Coal-black snout, lava horns and a clapper hammered from a volcano."""
from steppe import *


def build():
    q=Clay("fire_bull")
    b="Body"
    fur=["4d1321","86151f","bf2520","e33d26"]
    coal=["100e19","201725","352337"]
    hot=["fff86a","ffc032","ff5213","e71816"]
    def flame(part,x,y,z,r,lean):
        q.stroke(part,[(x,y,z,.86*r),(x+.16*lean,y+.94*r,z,.79*r),
                       (x+lean,y+1.87*r,z,.446*r),(x+lean*.68,y+2.87*r,z,.004)],hot,FLAME,n=9)
    def blaze(x,y,z,base):
        # Tangled flame tips follow the flank and wrap under the belly.
        a=np.arctan2(x,z)
        uv=a*5+y*4
        p=uv+.87*np.sin(uv+y*3)+.56*np.sin(uv*2.7-y*4)
        line=y+.11-.326*np.cos(p)-.112*np.cos(uv*3)
        core=np.clip(.5-line*6,0,1)[...,None]
        heat=gradient(["ffd445","ff7a16","e13313"],np.clip(line+.73,0,1))
        return base*(1-core)+heat*core
    q.egg(b,(0,.664,-.054),(.554,.588,.487),fur,n=72,m=42,paint=blaze,
          bend=lambda x,y,z: np.stack([x*(1.-.21*y),y,z],-1))
    for i,s in enumerate(S):
        g=q.joint("Leg"+str(i),(s*.314,.468,-.046))
        q.egg(g,(s*.348,.312,-.04),(.206,.243,.216),fur,n=16)
        for k in S:
            q.egg(g,(s*.366+k*.061,.105,.056),(.092,.109,.166),coal,MAGMA,n=14,shape=.78)
        flame(g,s*.464,.134,.084,.086,s*.091)
        flame(g,s*.381,.129,.183,.047,-s*.024)
        a=q.joint("Flap"+str(i),(s*.366,.911,-.062))
        q.stroke(a,[(s*.333,.923,-.044,.137),(s*.489,.776,-.033,.145),
                    (s*.649,.462,.095,.117)],fur[::-1],n=18)
        for k in S:
            q.egg(a,(s*.649+.055*k,.426,.112),(.071,.111,.108),coal,MAGMA,n=10)
        flame(a,s*.713,.383,.152,.082,-s*.032)
        flame(a,s*.598,.399,.206,.064,s*.051)
        for j in range(3):
            z=.029+.147*j
            x=.557-.058*j
            flame(b,s*x,.328,z,.068-.01*j,-s*.083)
    t=q.joint("Tail",(0,.66,-.422))
    q.stroke(t,[(0,.681,-.421,.06),(.063,.537,-.634,.037),(.129,.525,-.764,.033)],fur,guide=(1,0,0))
    flame(t,.126,.494,-.772,.106,.054)
    q.egg(b,(0,1.002,.022),(.536,.093,.497),coal,METAL,n=34,shape=.744)
    for j in range(10):
        a=tau*j/10
        shard(q,b,(.478*sin(a),1.,.442*cos(a)),(.681*sin(a),1.041,.629*cos(a)),.071,coal,MAGMA)
    g=q.joint("Crest",(0,.963,.511))
    q.hoop(g,(0,.911,.546),(.062,0,0),(0,.083,.006),.024,BRASS,n=16)
    q.stroke(g,[(0,.893,.551,.034),(0,.856,.571,.114),(0,.717,.621,.137),
                (0,.643,.638,.187)],coal,MAGMA,n=16)
    q.egg(g,(0,.641,.651),(.195,.037,.187),coal,MAGMA,n=15)
    q.egg(g,(0,.61,.691),.061,hot,LAMP,n=12)
    h=q.joint("Head",(0,1.394,.041))
    q.egg(h,(0,1.452,.048),(.55,.486,.493),fur,n=26)
    watch(q,(0,1.546,.389),.388,.121,.748,.24,"ff8210")
    for s in S:
        q.stroke(h,[(s*.216,1.583,.514,.041),(s*.367,1.623,.448,.064),
                    (s*.493,1.654,.243,.022)],fur,n=12)
        q.egg(h,(s*.573,1.433,-.016),(.215,.107,.091),fur,FUR,(-.224,0,-s*.275),n=14)
        q.egg(h,(s*.603,1.42,.046),(.147,.073,.051),"bb6255",SATIN,(-.224,0,-s*.275),n=14)
        q.stroke(h,[(s*.336,1.63,.009,.128),(s*.563,1.747,.027,.123),
                    (s*.677,1.93,.052,.086),(s*.605,2.145,.092,.009)],coal,MAGMA,n=17,steps=5)
        flame(h,s*.645,2.019,.091,.071,-s*.073)
        flame(h,s*.676,1.965,.109,.038,s*.046)
    for k in [-1,0,1]:
        q.stroke(h,[(k*.109,1.804,.051,.098),(k*.127+.069,1.998-.057*abs(k),-.044,.003)],fur,n=10)
    q.egg(h,(0,1.374,.503),(.392,.351,.376),["110e17","1a161b","211e25"],SATIN,n=26,shape=.921)
    for s in S:
        q.egg(h,(s*.191,1.273,.833),(.049,.057,.024),"130b17",angles=(0,s*.33,0),n=11)
    q.hoop(h,(0,1.152,.919),(.254,0,0),(0,.183,-.109),.046,coal,MAGMA,n=32)
    return q
