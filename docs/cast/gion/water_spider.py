"""Water Spider. Eight paddle feet support a breaking tide on its back."""
from clay import *

def build():
    q=Clay("water_spider")
    b="Body"
    sea=["112542","183975","2365ac","358ccb"]
    pool=["273780","1769b4","16c6d1","90f9e6"]
    surf=["114e90","229bc7","75dfeb","d9fff7"]
    # Fan legs out in opposing pairs. Highest arches are on the middle two.
    for j,(z,x,k,reach) in enumerate([(-.37,.662,.527,-.785),(-.122,.831,.61,-.304),(.106,.842,.596,.205),(.313,.691,.486,.725)]):
        for i,s in enumerate(S):
            g=q.joint("Leg"+str(j*2+i),(s*.305,.392,z))
            q.stroke(g,[(s*.282,.389,z,.083),(s*x*.84,k,(z+reach)*.5,.084),(s*x,k-.044,reach*.85,.067),(s*(x+.068),.244,reach,.042),(s*x,.075,reach,.033)],sea,SATIN,guide=(0,0,1),steps=3,n=9)
            q.egg(g,(s*x*.954,k-.011,reach*.791),(.097,.106,.098),pool,GLASS,n=10)
            q.egg(g,(s*(x+.057),.235,reach),(.057,.064,.06),"a6fff9",LAMP,n=9)
            q.stroke(g,[(s*x,.186,reach,.024,.02),(s*x,.065,reach,.074,.105),(s*x,.042,reach+.101,.048,.055),(s*x,.064,reach+.155,.002,.002)],surf,GLASS,guide=(1,0,0),n=9)
    # Inclined water globe with a painted white spiral on each flank.
    q.egg(b,(0,.539,-.16),(.505,.395,.493),sea,SATIN,n=20)
    center=v((0,.736,-.317))
    radii=v((.58,.561,.59))
    def whorl(x,y,z,c):
        a=np.arctan2(y,z)
        line=abs(y+.13-.145*np.sin(a*1.7+z*3))
        return np.where(((line<.098)&(z<.42))[...,None],c*.55+.45*rgb("75fff6"),c)
    q.egg(b,center,radii,["0f215c","1a4cac","0d83c8","13bbcf","76eade"],GLASS,n=26,m=20,paint=whorl)
    for s in S:
        curl=[]
        for j in range(19):
            a=1.09+j*.369
            r=.837-.036*j
            off=(s*(1-r*r)**.5,r*sin(a),r*cos(a))
            curl.append((*(center+radii*v(off)),.008+.029*sin(j*pi/20)))
        q.stroke(b,curl,["329cd5","e3fffb","a0ebff"],LAMP,guide=(1,0,0),steps=2,n=6)
    # The wave curls over the opposite side from its trailing spray.
    g=q.joint("Crest",(0,1.036,-.21))
    q.stroke(g,[(-.341,.84,-.47,.21,.27),(-.328,1.157,-.39,.223,.282),(-.155,1.399,-.324,.193,.224),(.111,1.487,-.24,.124,.158),(.309,1.407,-.212,.071,.106),(.279,1.307,-.142,.004,.004)],["1b60c0","1394d4","48dde8","86f8f1","f1fff9"],GLASS,n=16,steps=4)
    q.stroke(g,[(-.573,.967,-.33,.01),(-.481,1.333,-.299,.048),(-.228,1.538,-.27,.075),(.091,1.57,-.213,.058),(.328,1.423,-.20,.044),(.351,1.334,-.16,.002)],["27cde7","c0fff1","fffdea","eaffff"],SATIN,steps=4)
    for j,(x,y,z,r) in enumerate([(-.317,1.518,-.32,.096),(-.216,1.575,-.282,.091),(.197,1.536,-.23,.072),(.497,1.408,-.27,.061),(.565,1.287,-.343,.036)]):
        q.egg(g,(x,y,z),r,surf,GLASS,n=10)
    h=q.joint("Head",(0,.627,.392))
    q.egg(h,(0,.595,.397),(.509,.425,.398),["1e3052","244a8f","153d79","2da3c0"],SATIN,n=24)
    for i,s in enumerate(S):
        q.egg(h,(s*.213,.656,.672),(.204,.234,.125),["388ac5","62f3e4","a0ffeb"],GLASS,angles=(-.32,.33*s,0),n=16)
        q.egg(h,(s*.108,.902,.651),(.06,.062,.054),"71f3fa",LAMP,n=10)
        q.egg(h,(s*.104,.913,.683),(.039,.038,.032),INK,EYE,n=9)
        q.egg(h,(s*.097,.934,.703),.014,PEARL,LAMP,n=7)
        q.stroke(h,[(s*.096,.528,.736,.07),(s*.085,.444,.759,.052),(s*.036,.372,.753,.003)],["fff3da","c0f4ff","9cdeff"],SATIN,n=9)
        g=q.joint("Flap"+str(i),(s*.24,.438,.634),h)
        q.egg(g,(s*.245,.436,.716),(.105,.132,.114),pool,GLASS,angles=(-.45,s*.33,-s*.45),n=12)
        q.stroke(h,[(s*.327,.819,.486,.036,.035),(s*.462,.942,.423,.084,.053),(s*.546,1.082,.381,.003,.002)],surf,GLASS,n=10)
    q.eyes((0,.679,.78),.211,.157,"39c7f7",.35,-.07,.866)
    return q
