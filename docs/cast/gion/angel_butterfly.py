"""Ivory damselfly with four leaf-shaped wings in hammered gold settings."""
from twilight import *


def build():
    q=Clay("angel_butterfly")
    body="Body"
    q.egg(body,(0,.749,-.112),(.276,.246,.536),IVORY,SATIN,n=23)
    g=q.joint("Crest",(0,.761,-.357))
    q.stroke(g,[(0,.773,-.199,.174),(0,.735,-.571,.175),(0,.708,-.824,.112),
                (0,.783,-.967,.027)],OPAL,SATIN,guide=(1,0,0),n=16)
    for z,w in [(-.584,.175),(-.637,.168),(-.701,.158)]:
        q.hoop(g,(0,.731,z),(w,0,0),(0,w,.068),.008,SILVER,METAL,n=18)
    for s in S:
        for j in range(3):
            z=.341-.133*j
            q.stroke(body,[(s*.148,.678,z,.036),(s*.297,.566,z-.014,.046),
                           (s*.235,.398,z+.094,.003)],SILVER,METAL,n=10)
    h=q.joint("Head",(0,.758,.267))
    q.egg(h,(0,.784,.311),(.427,.369,.388),OPAL,SATIN,n=29)
    glow(q,(0,.797,.614),.239,.122,.085,.666,.474,
         ["65667a","9195b8","95b8da","cfefff"])
    q.gem(h,(0,1.047,.576),(.049,.061,.037),CYAN,GLASS,angles=(-.51,0,0))
    for i,s in enumerate(S):
        # Double etched chevron running down the forehead plate.
        for t in [0,.067]:
            seam(q,h,(0,.784,.311),(.434,.375,.398),
                 [(s*a,b) for a,b in [(0,.013+t),(.19,.248+t),(.119,.414+t),(.317,.789+t),(.334,1.48)]],
                 "87869a",.009,SATIN)
        q.stroke(h,[(s*.036,.748,.701,.009),(s*.205,.891,.648,.029),
                    (s*.399,.941,.371,.004)],SILVER,METAL,n=9)
        shard(q,h,(s*.131,1.021,.492),(s*.284,1.47,.522),.091,OPAL,SATIN,n=6)
        shard(q,h,(s*.349,.743,.337),(s*.563,.733,.233),.062,SILVER,METAL)
        seam(q,h,(0,.784,.311),(.431,.374,.393),
             [(s*a,b) for a,b in [(.268,-.909),(.345,-.555),(.913,-.492),(1.571,-.377)]],"9097b1",.009)
        seam(q,h,(0,.784,.311),(.432,.379,.396),[(s*a,b) for a,b in [
            (.463,-.868),(.554,-.699),(1.195,-.565),(1.413,-.361),(1.944,-.291),(2.82,.023)]],SILVER,.009)
        for j in range(4):
            at=(s*(.199-.032*j),.926-.019*j,-.304-.14*j)
            q.gem(g,at,(.021,.032,.061),SILVER,METAL)
        f=q.joint("Flap"+str(i),(s*.156,.829,-.08))
        for j in range(2):
            # Each wing is an individually rimmed lamina, its motif inlaid on both faces.
            root=v((s*.092,.796,-.016-.127*j))
            tip=v((s*(1.116-.147*j),1.608-.351*j,.39-1.154*j))
            u=unit(tip-root)
            side=unit(np.cross(u,[0,1,0]))
            axis=unit(np.cross(side,u))
            length=np.linalg.norm(tip-root)
            width=.343-.044*j
            def at(t,x,z):
                return root+u*(t*length)+side*(x*width)+axis*(z*.072)
            q.stroke(f,[(*at(t,0,0),width*r,.072*r) for t,r in
                        [(0,.086),(.244,.755),(.55,1),(.791,.717),(1.,.004)]],IVORY,SATIN,guide=axis,n=22,steps=6)
            for side_dir in S:
                q.stroke(f,[(*at(t,0,z*side_dir),.009) for t,z in
                            [(.064,.244),(.248,.769),(.427,.966)]],SILVER,METAL,n=7)
            for edge in S:
                q.stroke(f,[(*at(t,edge*r,0),.0185) for t,r in
                            [(0,.086),(.244,.755),(.55,1),(.791,.717),(1.,.004)]],SUN,METAL,guide=axis,n=9,steps=6)
                for face in S:
                    q.stroke(f,[(*at(t,x*edge,z*face),.01) for t,x,z in
                               [(.084,.281,.32),(.304,.621,.583),(.57,.843,.545),(.888,.297,.295)]],"a7a6bb",SATIN,n=7)
                q.stroke(f,[(*at(t,x,edge*z),.015) for t,x,z in
                           [(.427,0,.971),(.56,.308,.982),(.533,.119,1.),(.73,.014,.848),
                            (.533,-.119,1.),(.56,-.308,.982),(.427,0,.971)]],SILVER,METAL,n=8,steps=1)
    return q
