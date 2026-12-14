"""Stormwool. An ivory mask frames two embers in a mane of drifting ink."""
from clay import *


def build():
    q=Clay("dark_sheep")
    b="Body"
    fleece=["12152b","232344","353858","515579"]
    curl=["17162d","2f3052","4e5384","7a78c6"]
    horn=["0a0914","13111c","252232","181325","302338"]
    ivory=["81787a","b0a394","ddd3bb","ede4cd"]
    # Short split hooves under a single rounded, dark cloud.
    for i in range(4):
        s=S[i%2]
        x=s*.307
        z=.281 if i>=2 else -.348
        g=q.joint("Leg"+str(i),(x,.452,z))
        q.stroke(g,[(x,.49,z,.122),(x,.266,z,.086),(x,.105,z+.029,.074)],ivory,BONE,n=10)
        for j in S:
            q.egg(g,(x+j*.049,.104,z+.048),(.061,.101,.134),horn,ONYX,angles=(0,.09*j,0),n=10,shape=.74)
    q.egg(b,(0,.809,-.096),(.703,.655,.806),fleece,FUR,n=26)
    for j in range(11):
        a=tau*j/11
        q.egg(b,(.481*cos(a),.717+.049*cos(a*4),-.118+.597*sin(a)),(.281,.376,.277),fleece,FUR,n=14)
    for j in range(7):
        a=tau*j/7
        q.egg(b,(.336*cos(a),1.075+.051*sin(a*3),-.162+.402*sin(a)),(.337,.327,.315),fleece,FUR,n=14)
    # Ragged, swept-back curls form a moving silhouette around the rump.
    plume=q.joint("Crest",(0,1.022,-.302))
    for j in range(13):
        a=tau*j/13
        x=.681*cos(a)
        y=.804+.589*sin(a)
        dx=.128*sin(7*a+.3)
        length=.901+.137*sin(a*5)
        q.stroke(plume,[(x*.84,y-.057,.02,.098,.121),(x,y,-.343,.123,.088),
                        (x*.896+dx,y+.089,-.637,.102,.071),
                        (x*.873-dx,y+.161,-length,.049,.036),
                        (x*.92,y+.276,-length-.146,.002,.002)],
                 curl,MIST,guide=(cos(a),sin(a),0),n=10,steps=4)
    tail=q.joint("Tail",(0,.764,-.694))
    q.stroke(tail,[(0,.687,-.719,.101),(.036,.826,-.94,.181),(-.084,1.044,-1.062,.123),
                   (-.006,1.219,-1.104,.042),(.102,1.293,-1.173,.003)],curl,MIST,guide=(1,0,0),n=11)
    h=q.joint("Head",(0,.941,.464))
    q.egg(h,(0,.94,.45),(.564,.579,.495),fleece,n=22)
    q.egg(h,(0,.916,.638),(.465,.493,.441),ivory,BONE,angles=(-.14,0,0),n=30,
          bend=lambda x,y,z: np.stack((x*(1.+.123*y),y,z),-1))
    e=q.joint("Eyes",(0,.903,.98),h)
    for i,s in enumerate(S):
        a=(-.11,.729*s,.097*s)
        m=rot(*a)
        eye=v((s*.305,.899,.934))
        def lens(z,dims,c,f):
            q.egg(e,eye+m@v((0,0,z)),dims,c,f,a,n=18,shadow=0)
        lens(.002,(.156,.174,.057),"22172b",SATIN)
        lens(.015,(.14,.162,.056),["861326","cf2216","9e0d17"],EYE)
        lens(.032,(.093,.136,.049),["d92b0a","ff5613","e62904"],LAMP)
        lens(.044,(.048,.128,.044),"ffb02c",LAMP)
        lens(.048,(.017,.134,.043),"1c0a14",EYE)
        q.egg(e,eye+m@v((-.058,.073,.064)),(.019,.014,.012),MILK,LAMP,a,n=8)
        q.stroke(h,[(0,.672,1.018,.01),(.042*s,.641,1.004,.009),(.113*s,.641,.985,.001)],"3e3140",n=6)
        ear=q.joint("Flap"+str(i),(s*.417,.795,.474),h)
        q.stroke(ear,[(s*.397,.786,.472,.085),(s*.601,.681,.565,.091),(s*.758,.673,.577,.002)],fleece,n=10)
        # Ram horn with a massive root and a pointed opening at the cheek.
        spiral=[]
        for j in range(31):
            t=j/30
            angle=2.84-5.97*t
            r=.351-.203*t
            radius=.19*(1.-t**1.9)+.002
            spiral.append((s*(.566+r*cos(angle)),1.179+r*sin(angle),.39+.37*t,radius*(1.+.04*sin(42*t))))
        q.stroke(h,spiral,horn,ONYX,n=16,steps=2)
    q.egg(h,(0,.705,1.026),(.055,.033,.03),"4c3a40",n=10)
    return q
