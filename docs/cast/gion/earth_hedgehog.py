"""Shale-backed tunneler with a fan of long sandstone quills."""
from steppe import *


def build():
    q=Clay("earth_hedgehog")
    b="Body"
    skin=["35242a","6e4534","966344","c68f60"]
    stone=["4a2a22","785039","a4784b","cf995c"]
    q.egg(b,(0,.608,-.082),(.467,.408,.784),skin,ASH,n=22)
    forepaws(q,.31,.512,.48,skin,ASH,BASALT)
    g=q.joint("Crest",(0,.869,-.114))
    # Narrow outer ridges frame three great slabs of weathered stone.
    for k in [-2,-1,0,1,2]:
        for j in range(3):
            x=k*.168
            z=.21-.319*j
            height=[1.655,1.476,1.238][j]-.215*abs(k)+.093*((k+j)%2)
            tip=(x*1.71,height,z-.13-.066*j)
            shard(q,g,(x,.667-.026*abs(k),z),tip,.192-.016*abs(k),stone if (k+j)%2 else skin,ASH,7,.93)
            if k and abs(k)==2:
                q.gem(g,(x*1.286,.739,z),(.102,.131,.17),skin,ASH,(0,0,k*.23))
    t=q.joint("Tail",(0,.559,-.718))
    q.stroke(t,[(0,.582,-.619,.193),(0,.591,-.954,.154),(0,.696,-1.269,.089),
                (0,.758,-1.594,.029)],skin,ASH,guide=(1,0,0),n=12)
    for s in S:
        shard(q,t,(0,.72,-1.389),(s*.132,.836,-1.59),.081,SHALE,ASH)
    h=q.joint("Head",(0,.695,.489))
    # A long, low head with plated cheeks and a flat, split lower jaw.
    q.egg(h,(0,.684,.579),(.39,.315,.47),skin,ASH,n=26,shape=.87)
    q.egg(h,(0,.47,1.016),(.237,.105,.357),"352321",STONE,n=18,shape=.65)
    q.egg(h,(0,.459,1.053),(.232,.089,.336),stone,ASH,n=18,shape=.7)
    q.stroke(h,[(0,.685,.623,.351,.271),(0,.671,.904,.255,.203),
                (0,.631,1.199,.242,.163),(0,.6,1.356,.196,.119),
                (0,.591,1.41,.122,.091)],skin,ASH,n=19,guide=(0,1,0))
    for s in S:
        q.egg(h,(s*.139,.683,1.342),(.044,.032,.056),"22171c",SATIN,(-.32,s*.3,0),n=11)
        for j in range(4):
            q.egg(h,(s*(.224-.022*j),.522,1.067+.082*j),(.026,.031,.023),"fbd597",BONE,n=7)
        q.egg(h,(s*.255,.731,.885),(.132,.106,.103),"e6d0a2",SATIN,n=18)
    e=q.joint("Eyes",(0,.745,.94),h)
    for s in S:
        a=(-.28,s*.84,s*.16)
        q.egg(e,(s*.296,.734,.94),(.098,.092,.065),"f6e6c8",SATIN,a,n=18)
        q.egg(e,(s*.325,.747,.979),(.069,.074,.042),"834220",EYE,a,n=16)
        q.egg(e,(s*.336,.75,1.002),(.039,.046,.026),"251929",EYE,a,n=12)
        q.egg(e,(s*.341,.775,1.023),.014,"fffbea",LAMP,n=9)
    for i,s in enumerate(S):
        e=q.joint("Flap"+str(i),(s*.309,.904,.439),h)
        shard(q,e,(s*.244,.905,.592),(s*.317,1.251,.328),.117,IRON,METAL)
        for j in range(3):
            shard(q,h,(s*.339,.819-.124*j,.644),(s*.436,.914-.147*j,.296),.136,skin,ASH)
        q.stroke(h,[(s*.13,.753,1.015,.033),(s*.279,.843,.941,.073),
                    (s*.378,.874,.702,.045)],stone,ASH,n=9,flat=True)
        for j in range(3):
            q.gem(h,(s*(.145-.026*j),.993-.076*j,.643+j*.175),(.114,.059,.148),stone,ASH,(.27,0,0))
    return q
