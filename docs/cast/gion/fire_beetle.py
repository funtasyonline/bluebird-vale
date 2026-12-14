"""Cinder beetle. The wing cases split apart to reveal the fire beneath."""
from clay import *


def build():
    q=Clay("fire_beetle")
    b="Body"
    coal=["221722","32252c","53434a"]
    char=["381d27","602126","752521","413034"]
    core=["d82312","ff621c","ffb427","ffe555"]
    q.egg(b,(0,.57,-.186),(.484,.424,.604),char,MAGMA,n=22)
    for j,(x,z,end) in enumerate([(.573,-.366,-.634),(.682,-.062,-.154),(.601,.272,.49)]):
        for i,s in enumerate(S):
            g=q.joint("Leg"+str(2*j+i),(s*.292,.419,z))
            q.stroke(g,[(s*.24,.36,z,.066),(s*x*.85,.479,end*.8,.079),(s*x,.365,end,.054),
                        (s*(x+.022),.198,end+.018,.051),(s*(x+.076),.079,end+.083,.038),
                        (s*(x+.128),.016,end+.157,.002)],coal,ASH,n=9)
            for y,x1,z1 in [(.361,x,end),(.197,x+.024,end+.016)]:
                q.egg(g,(s*x1,y,z1),(.056,.018,.06),"ed4d18",EMBER,n=9)
    for i,s in enumerate(S):
        g=q.joint("Flap"+str(i),(s*.17,.681,.018))
        axis=(-.484,.067*s,-.74*s)
        m=rot(*axis)
        p=v((s*.533,1.014,-.222))
        q.egg(g,p,(.334,.597,.206),char,MAGMA,angles=axis,n=28,
              bend=lambda x,y,z: np.stack([x*(1.+.11*y),y,z],-1))
        # Tongues on the edge have their own roots. The dark centers
        # remain exposed, so the incandescent seams show at small sizes.
        rim=[]
        for a in np.linspace(-.91,2.69,22):
            edge=p+m@v((s*.317*cos(a)*(1.+.11*sin(a)),.567*sin(a),-.005))
            rim.append((*edge,.055+.009*cos(7*a)))
        q.stroke(g,rim,["ff7617","ffb11e","ff7919"],FLAME,guide=m[:,2],n=8,steps=2)
        for j in range(9):
            a=-.77+j*.434
            root=p+m@v((s*.31*cos(a),.554*sin(a),.019))
            out=m@v((s*cos(a),sin(a),-.34))
            length=[.36,.435,.344,.458,.393,.403,.341,.254,.19][j]
            def plume(t,offset=0):
                return root+length*(t*out*.56+v([s*.114*sin(t*6+j),.565*t,-.01*t]))+v([0,0,offset])
            q.stroke(g,[(*plume(0),.112,.082),(*plume(.389),.098,.055),
                        (*plume(.744),.045,.029),(*plume(1.),.002,.002)],
                     ["ffcd26","ffa115","ff5e19","fb3e13"],FLAME,n=10)
            q.stroke(g,[(*plume(.015,.049),.05,.026),(*plume(.28,.053),.041,.023),
                        (*plume(.59,.037),.002,.002)],["fff16a","fff4a1","ffcb25"],FLAME,n=8)
        # Thin, folded flight wings visible behind the shell.
        q.stroke(g,[(s*.068,.728,-.08,.036,.027),(s*.108,1.002,-.296,.099,.044),
                    (s*.193,1.292,-.488,.091,.038),(s*.268,1.413,-.621,.002,.002)],
                 ["f9aa30","ec5530","a92220"],EMBER,n=10)
    h=q.joint("Head",(0,.549,.37))
    q.egg(h,(0,.562,.394),(.509,.416,.431),coal,ASH,n=26)
    e=q.joint("Eyes",(0,.631,.737),h)
    for s in S:
        # Tapered hot slits echo the gap between the two wing cases.
        for r,z,c,f in [(.084,.003,"ae3019",EMBER),(.059,.023,"ff7418",EMBER),(.037,.044,"fff276",LAMP)]:
            q.stroke(e,[(s*.072,.56,.816+z,.002,.002),(s*.199,.627,.783+z,r,r*.55),
                        (s*.323,.716,.677+z,r*.71,r*.51),(s*.426,.81,.524+z,.002,.002)],
                     c,f,guide=(s*.422,.06,1),n=9,steps=4)
        q.stroke(h,[(s*.049,.666,.801,.016),(s*.212,.742,.719,.058),
                    (s*.419,.785,.56,.055),(s*.47,.865,.456,.003)],coal,ASH)
        q.stroke(h,[(s*.146,.34,.692,.061),(s*.108,.288,.775,.036),(s*.049,.32,.844,.002)],coal,SATIN,n=9)
    g=q.joint("Crest",(0,.816,.381),h)
    for s in S:
        q.stroke(g,[(s*.119,.816,.376,.047),(s*.25,.945,.403,.048),
                    (s*.342,1.002,.491,.034),(s*.354,.96,.607,.004)],coal,SATIN,n=9)
        for j in range(3):
            q.egg(g,(s*(.237+j*.228),1.33+.187*sin(j+1),-.214+j*.018),
                  (.015,.026,.015),core,FLAME,angles=(0,0,-s*.39),n=8)
    return q
