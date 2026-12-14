"""Earth Slime. An amber geode wearing its own little slice of mesa."""
from clay import *

def build():
    q=Clay("earth_slime")
    b="Body"
    ochre=["853830","cb602a","f58626","ffbd42","ffdf6d"]
    strata=["5e2c33","99442b","da7735","f5aa58"]
    amber=["c75018","ed680c","ed9217","ffcd36","fff199"]
    moss=["35643a","68a937","b4d449"]
    # The skirt flows as one continuous scalloped volume, with two forward
    # lobes and a low, dark seam of iron ore just above the ground.
    def skirt(x,y,z):
        a=np.arctan2(x,z)
        dr=1+.103*np.cos(6*a+pi)
        return np.stack([x*dr*(1-y*.21),y,z*dr*(1-y*.21)],-1)
    q.egg(b,(0,.203,0),(.703,.199,.603),strata,SATIN,n=42,m=13,bend=skirt,shape=.79)
    h=q.joint("Head",(0,.567,.02))
    def mound(x,y,z):
        return np.stack([x*(1-.229*y)+.064*y,y,z*(1-.245*y)],-1)
    def layers(x,y,z,c):
        seam=y+.109*np.sin(8*x+z*1.7)+.054*np.sin(12*z)
        return np.where((seam<-.51)[...,None],gradient(["e87b2d","ffba4b","f39826"],(seam+1)*2.),
                        np.where((seam<-.39)[...,None],rgb("ffd066"),c))
    q.egg(h,(0,.578,.019),(.603,.503,.561),ochre,SATIN,n=36,m=24,shape=.93,bend=mound,paint=layers)
    # Each floating fist is a basalt piece with an illuminated fault line.
    for i,s in enumerate(S):
        g=q.joint("Flap"+str(i),(s*.65,.392,.118),h)
        a=(-.12,s*.357,-s*.21)
        q.gem(g,(s*.651,.424,.132),(.17,.192,.171),strata,STONE,a,6)
        q.gem(g,(s*.651,.442,.132),(.178,.063,.182),amber,EMBER,a,6)
        q.gem(g,(s*.689,.657,.121),(.057,.059,.06),GOLD,METAL,a,5)
        q.egg(h,(.387*s,.541,.466),(.093,.053,.04),"f67540",SATIN,angles=(0,s*.59,0),n=12)
        for k in range(3):
            q.egg(h,((.419-k*.037)*s,.615+(k%2)*.047,.426+k*.035),.018,MILK,n=7)
    q.eyes((0,.658,.534),.227,.116,"ae4928",.385,0,.693)
    q.egg(h,(0,.511,.608),(.101,.074,.028),"542039",EYE,n=14)
    q.egg(h,(0,.489,.626),(.065,.035,.017),"ff9781",EYE,n=10)
    q.egg(h,(-.038,.552,.627),(.034,.031,.017),PEARL,SATIN,shape=.57,n=9)
    # Offset rock tables replace the usual round tuft. Two striations and
    # a beveled, mossy lip preserve the silhouette at field scale.
    for i,(x,y,z,r,t) in enumerate([(-.22,1.011,-.017,.237,.292),(.187,.974,-.156,.218,.261),(.362,.867,.094,.177,.152)]):
        a=.16+1.22*i
        u=np.arange(7)*tau/7+a
        widths=v([1.,.83,1.09,.93,.88,1.08,.97])
        profile=v([[.79,-.91],[1.03,-.42],[.88,-.27],[.95,-.17],[1.,.34],[.82,.49],[.001,.49]])
        b0=r*profile[:,0,None]*widths[None,:]
        e=np.broadcast_to(t*profile[:,1,None],b0.shape)
        pts=np.stack([x+b0*np.sin(u),y+e+.12*b0*np.sin(u),z+b0*np.cos(u)],-1)
        colors=v([rgb(k) for k in ["692837","b35433","ffbe63","92392f","b76541","fcab55","ffd58d"]])
        q.skin(h,pts,colors[:,None,:],STONE,True)
        q.egg(h,(x,y+t*.516,z),(r*.887,.066,r*.814),moss,FUR,angles=(0,a,.116),n=12,shape=.725)
    g=q.joint("Crest",(0,1.017,.115),h)
    for x,y,z,tilt,r in [(0,1.168,.142,-.231,.17),(-.161,1.031,.293,.56,.089),(.204,1.035,.216,-.72,.106)]:
        q.gem(g,(x,y,z),(r,r*1.84,r*.975),amber,GLASS,(.161,.5,tilt),6)
    q.star(g,(.04,1.237,.298),.058,"ffffd9",(-.38,0,.16))
    for k in range(3):
        a=k*tau/3
        q.stroke(h,[(-.283,1.134,-.085,.024),(-.281+cos(a)*.078,1.238,-.085+sin(a)*.055,.053,.025),(-.282+cos(a)*.177,1.325,-.084+sin(a)*.114,.002,.002)],moss,SATIN,n=8)
    return q
