"""A vent crab with one heavy breaker claw and a precise little nipper."""
from steppe import *


def build():
    q=Clay("fire_crab")
    b="Body"
    coal=["201821","30272c","423738","514648"]
    lava=["ff9d23","fc4419","90272b"]
    q.egg(b,(0,.498,-.079),(.727,.263,.612),lava,MAGMA,n=22)
    g=q.joint("Crest",(0,.656,-.092))
    q.egg(g,(0,.668,-.116),(.812,.456,.68),coal,MAGMA,n=32,shape=.785)
    for i in range(7):
        a=tau*i/7
        q.egg(g,(.451*sin(a),.991,.382*cos(a)-.094),(.228,.075,.193),coal,MAGMA,
              angles=(-.412*cos(a),0,.431*sin(a)),n=12,shape=.72)
    q.egg(g,(0,1.115,-.091),(.296,.079,.266),coal,MAGMA,n=14,shape=.69)
    for j in range(3):
        for i,s in enumerate(S):
            z=.373*j-.462
            a=v((s*.39,.479,z*.664))
            leg=q.joint("Leg"+str(2*j+i),a)
            top=v((s*(.786-.084*abs(j-1)),.525,z))
            bend=v((s*(.986-.076*abs(j-1)),.274,z*1.25))
            toe=v((s*(1.081-.096*abs(j-1)),.012,z*1.59))
            q.stroke(leg,[(*a,.142),(*top,.141),(*bend,.092)],coal,MAGMA,n=12)
            q.stroke(leg,[(*bend,.104),(*(.44*bend+.56*toe+[s*.021,0,0]),.069),
                          (*toe,.004)],coal[::-1],MAGMA,n=11)
    h=q.joint("Head",(0,.594,.41))
    q.egg(h,(0,.57,.504),(.522,.191,.23),["6a1910","fd600f","ad280e"],MAGMA,n=25)
    e=q.joint("Eyes",(0,.612,.696),h)
    for s in S:
        at=v((s*.205,.612,.696))
        a=(-.28,s*.273,.145*s)
        q.egg(e,at,(.186,.165,.1),["301820","512526","372025"],STONE,a,n=20)
        q.egg(e,at+v((s*.008,.001,.052)),(.158,.136,.075),["372a2d","705453","321820"],EYE,a,n=21)
        q.gem(e,at+v((s*.014,0,.123)),(.056,.137,.026),["ff6412","fff626","ffa10b"],LAMP,a,n=9)
        q.egg(e,at+v((s*.014,.012,.149)),(.018,.084,.015),"fffed1",LAMP,a,n=10)
    for i,s in enumerate(S):
        q.stroke(h,[(s*.007,.696,.784,.051),(s*.188,.792,.739,.089),
                    (s*.392,.83,.59,.095),(s*.54,.791,.389,.04)],coal,ASH,n=16)
        a=q.joint("Flap"+str(i),(s*.511,.391,.322))
        q.stroke(a,[(s*.465,.43,.277,.082),(s*.731,.302,.483,.096),
                    (s*.64,.339,.743,.083)],coal,MAGMA,n=12)
        r=1.01 if i else 1.45
        q.egg(a,(s*.659,.324,.814),v((.212,.165,.228))*r,coal,MAGMA,n=16)
        # The large crusher opens toward the midline. Keep a clear gap
        # between the two fingers in the top-down battle camera.
        for k in S:
            outer=k==1
            j=r if outer else r*.77
            jaw=[(.66+.088*k*j,.326,.839,.125*j),(.65+.157*k*j,.354,.993,.118*j),
                 (.537+.192*k*j,.378,1.227 if outer else 1.087,.097*j),
                 (.338+.152*k*j,.413,1.324 if outer else 1.163,.069*j),
                 (.159+.101*k*j,.454,1.301 if outer else 1.218,.004)]
            q.stroke(a,[(s*x,y,z,w) for x,y,z,w in jaw],
                     coal[:3]+["97321b","f35310","ffbd12"],MAGMA,n=16,steps=4)
            for x,y,z,w in jaw[1:4]:
                q.egg(a,(s*x,y+w*.62,z),(w*.84,w*.65,w*.91),coal,MAGMA,n=11,shape=.73)
    return q
