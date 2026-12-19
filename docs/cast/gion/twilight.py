"""Pearl enamel, carved eyes and drifting ink for the valley and western fields."""
from steppe import *

IVORY = ["898098", "c6bed1", "f2e6d8", "fffaf9", "fffef9"]
SILVER = ["484261", "817e9d", "aeaeca", "ecf2ff"]
OPAL = ["72809e", "c1bed7", "e8f4ff", "fffaf6"]
SUN = ["945114", "eaaa31", "ffd760", "ffefb1"]
JET = ["100d20","191727","262438","3a3a50"]
DUSK = ["121020", "2f2946", "484562", "68688e"]


def glow(q,at,spacing,width,height,tilt,slant,colors,gleam=True):
    """Layered luminous corneas. All pieces share a single blink pivot."""
    e=q.joint("Eyes",at,"Head")
    for s in S:
        a=(-.17,s*tilt,s*slant)
        m=rot(*a)
        center=v(at)+[s*spacing,0,0]
        for (scale,z),c,f in zip([(1.16,0),(1,.22),(.85,.38),(.65,.53)],colors,[SATIN,EYE,LAMP,LAMP]):
            q.egg(e,center+m[:,2]*height*z,(width*scale,height*scale,height*.375),c,f,a,n=20,shadow=0)
        if gleam:
            for u,y,r in [(-.32,.41,.187),(.38,-.38,.079)]:
                q.egg(e,center+m@v((u*width,y*height,height*.827)),(r*height,r*height,r*.5*height),PEARL,LAMP,a,n=8)
    return e


def vapor(q,part,root,fly,r,phase=0):
    """The wisp shader bends the tips and fades their last third."""
    a=v(root)
    end=v(fly)
    ortho=unit(np.cross([0,0,1],end))
    pts=[]
    for t,w in [(0,.84),(.26,1.),(.52,.63),(.81,.36),(1.,.014)]:
        curl=ortho*r*sin(t*7.3+phase)*1.18*t
        pts.append((*(a+t*end+curl),w*r,w*r*.67))
    q.stroke(part,pts,["15102e","1d1a52","403ca3","766dea","bfbfff"],MIST,n=8,steps=3)


def quill(q,p,a,b,width,c,finish=FUR,guide=(0,0,1),bow=(0,0,0),depth=.46):
    """Long broad vane with soft shoulders, a curved centre and a drawn tip."""
    start,vect=v(a),v(b)-v(a)
    pts=[(*(start+t*vect+v(bow)*sin(pi*t)),width*r,width*r*depth)
         for t,r in [(0,.56),(.28,.94),(.58,.89),(.84,.46),(1.,.018)]]
    q.stroke(p,pts,c,finish,guide=guide,n=10,steps=2)


def curl(q,p,at,radii,u,lat,scale,side,c=SUN,width=.011,finish=METAL):
    path=[]
    for j in range(30):
        t=j/29.
        a=t*2.8*pi
        x=scale*(.166+t*.82)*cos(a)
        y=scale*(.166+t*.82)*sin(a)
        path.append((u+side*x,lat+y))
    seam(q,p,at,radii,path,c,width,finish)


def beetle(id):
    """The beetle family shares a low body plan, six split tarsi and a wing hinge."""
    day=id=="light_beetle"
    q=Clay(id)
    shell,trim,claws=(OPAL,SILVER,"696981") if day else (JET,JET,"13111d")
    q.egg("Body",(0,.56,-.154),(.438,.384,.592),shell,SATIN,n=24)
    for j in range(3):
        q.egg("Body",(0,.545,-.452-.088*j),(.396-.066*j,.341-.058*j,.173),
              shell,SATIN,n=21)
    if not day:
        mist=q.joint("MistTail",(0,.534,-.61))
        for j in range(6):
            a=tau*j/6
            vapor(q,mist,(.292*sin(a),.516+.212*cos(a),-.501),(.15*sin(a),.252,-.344),.148,j)
    for j,(x,z,end) in enumerate([(.533,-.327,-.59),(.619,-.055,-.109),(.54,.285,.461)]):
        for i,s in enumerate(S):
            g=q.joint("Leg"+str(2*j+i),(s*.269,.48,z))
            q.stroke(g,[(s*.246,.48,z,.053),(s*x*.88,.522,end*.75,.061),(s*x,.364,end,.048),
                        (s*(x+.022),.201,end+.033,.036)],trim,SATIN,n=11)
            q.egg(g,(s*x,.361,end),(.061,.068,.061),shell,SATIN,n=9)
            q.stroke(g,[(s*(x+.018),.233,end+.018,.032),(s*(x+.081),.126,end+.094,.051),
                        (s*(x+.131),.048,end+.121,.034),(s*(x+.128),.009,end+.157,.005)],
                     trim+[claws],METAL,n=10)
    h=q.joint("Head",(0,.565,.359))
    q.egg(h,(0,.567,.399),(.524,.397,.469),shell,SATIN,n=32,
          bend=lambda x,y,z:np.stack((x*(1-.19*y),y,z),-1))
    shine=["76778d","93cbea","45eaff","d5ffff"] if day else ["292838","c4cad8","d9daff","fffbff"]
    glow(q,(0,.614,.733),.332,.132,.177,.596,.085,shine,day)
    g=q.joint("Crest",(0,.785,.497),h)
    for i,s in enumerate(S):
        if day:
            q.stroke(g,[(s*.164,.81,.534,.018),(s*.168,1.208,.741,.012),
                        (s*.304,1.363,.808,.014),(s*.412,1.272,.79,.011)],SILVER,METAL,n=8,steps=5)
            q.egg(g,(s*.412,1.262,.791),.027,OPAL,GLASS,n=8)
        else:
            q.stroke(g,[(s*.043,.81,.719,.012),(s*.148,.861,.7,.041),
                        (s*.257,.86,.643,.007)],"12111f",SATIN,n=9)
        f=q.joint("Flap"+str(i),(s*.139,.732,.048))
        q.stroke(f,[(s*.055,.756,-.119,.022,.012),(s*.104,1.144,-.393,.102,.042),
                    (s*.204,1.411,-.496,.088,.037),(s*.272,1.601,-.52,.005,.004)],
                 ["86a6ed","92ecff","c9faff"] if day else ["9994cb","45435b","18162c"],SATIN,n=12)
        axis=(-.374,s*.163,-s*.734)
        m=rot(*axis)
        center=v((s*.552,1.095,-.163))
        q.egg(f,center,(.373,.62,.224),shell,GLASS if day else ONYX,angles=axis,n=34,
              bend=lambda x,y,z:np.stack((x*(1.-.19*y),y,z),-1))
        if day:
            # Coat the two sides of each shell so its spots stay visible
            # when viewed behind the traveler.
            for u,vv,r in [(-.42,.257,.106),(.329,-.226,.113),(-.278,-.59,.079),(.282,.632,.102)]:
                normal=unit(v((s*u/.373,vv/.62,(1-u*u-vv*vv)**.5/.224)))
                for face in S:
                    at=center+m@v((s*.373*u*(1.-.19*vv),.62*vv,face*.224*(1-u*u-vv*vv)**.5))
                    direction=m@(normal*[1,1,face])
                    ang=(-np.arcsin(direction[1]),np.arctan2(direction[0],direction[2]),0)
                    q.egg(f,at,(r,r*.96,.017),"19172a",SATIN,angles=ang,n=14)
            # Long white flight feathers feather out from either case.
            for j in range(10):
                t=j/9.
                start=(s*.414,.858,-.271)
                end=(s*(1.087+.244*sin(pi*t)),.582+1.313*t,-.548-.161*t)
                quill(q,f,start,end,.109-.033*t,IVORY,SATIN,bow=(s*.126,-.138,.019))
                quill(q,f,start,end,.011,OPAL,SATIN,bow=(s*.126,-.138,.049))
                quill(q,f,(s*.413,.904,-.169),(s*(1.005+.133*sin(pi*t)),.61+.818*t,-.47),.094,OPAL)
                quill(q,f,(s*.494,.908,-.324),(s*(.872+.141*sin(pi*t)),.69+.518*t,-.406),.078,IVORY)
        else:
            smoke=q.joint("Mist"+str(i),(s*.321,.923,-.086),f)
            for j,a in enumerate(np.linspace(-1.28,3.53,15)):
                at=center+m@v((s*.347*cos(a)*(1-.16*sin(a)),.567*sin(a),.032))
                vapor(q,smoke,at,(s*.153*cos(a),.305+.151*sin(j*2.07),-.165),.101,j)
            for j,a in enumerate(np.linspace(-1.9,1.6,5)):
                at=center+m@v((s*.296*cos(a),.521*sin(a),-.071))
                vapor(q,smoke,at,(s*.053,.261+.145*sin(j*2.37),-.327),.129,j)
    return q
