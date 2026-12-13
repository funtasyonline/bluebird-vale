"""Starter garments in the existing Chest and Arm coordinate systems (+Y up)."""
from math import cos, sin, pi, tau, exp, tanh
import build as cast

# Sweep a split length of piping without capping the adjoining cloth panels.
def _strip(p, shade, loops, closed=True):
    n=len(loops[0])
    faces=[]
    for j in range(len(loops)-1):
        for i in range(n if closed else n-1):
            u=j*n+i
            v=j*n+(i+1)%n
            faces.append((u,u+n,v+n,v))
    cast.poly(p,shade,[point for loop in loops for point in loop],faces)

def _welt(p,shade,loop,r):
    cast.sweep(p,shade,[(*v,r) for v in loop+loop[:1]],steps=1,n=7,axis=(0,1,0))

def _band(p,shade,rows):
    cast.loft(p,shade,[(y,w,d,0,z) for y,w,d,z in rows],40)

def _brooch(p,x,y,z,r):
    for col,scale,d in [('Antique',1,0),('Gold',.93,.008),('Jade',.71,.021)]:
        cast.ell(p,col,(x,y,z+d),(r*scale,r*scale,.021),n=18,m=8)
    cast.ell(p,'Glint',(x-.21*r,y+.29*r,z+.041),(.008,.008,.004),n=8,m=5)

def robe(p):
    # Padded crossing collar, fitted bodice, and overlapping sash. The
    # necklace is a separate item and can sit over either neckline.
    _band(p,'44377c',[(-.116,.339,.248,.002),(-.045,.328,.243,.004),
        (.085,.343,.247,.014),(.218,.357,.251,.015),(.31,.38,.243,.014),
        (.391,.378,.224,.006),(.425,.323,.192,0),(.447,.194,.168,0),(.449,.139,.147,0)])
    _band(p,'6555a8',[(.365,.232,.19,0),(.425,.229,.188,.003),
        (.476,.201,.179,.011),(.509,.186,.16,.013),(.514,.14,.14,.012)])
    _band(p,'Gold',[(.48,.195,.174,.012),(.486,.203,.178,.012),
        (.5,.196,.17,.012),(.504,.191,.161,.012)])
    # A light V frames the jewel. Its two tails cross at the waist.
    for sign in [1,-1]:
        path=[(.19,.478,.102),(.226,.405,.176),(.193,.333,.222),
              (.118,.236,.261),(.026,.141,.276),(-.101,.028,.259),(-.15,-.044,.232)]
        for c,w,z in [('Gold',.064,0),('Linen',.048,.011)]:
            cast.sweep(p,c,[(x*sign,y,d+z+(sign<0)*.009,w) for x,y,d in path],
                       flat=.23,axis=(0,0,1),n=14,steps=4)
    for sign in [-1,1]:
        cast.sweep(p,'6555a8',[(sign*x,y,z,.018) for x,y,z in [
            (.282,.37,.165),(.263,.267,.198),(.248,.118,.191),(.196,-.04,.203)]],n=9,flat=.55)
    _band(p,'291f51',[(-.129,.337,.249,0),(-.113,.361,.273,.005),
         (-.036,.349,.284,.009),(.01,.358,.285,.005),(.022,.332,.26,0)])
    for y,d in [(-.111,.274),(.005,.287)]:
        _band(p,'Gold',[(y-.01,.353,d-.003,.006),(y-.004,.366,d+.006,.006),
                        (y+.012,.364,d+.005,.006),(y+.016,.352,d-.003,.004)])
    for k in range(2):
        pts=[]
        for i in range(49):
            a=i*tau/48
            pts.append((.357*cos(a),-.046+.025*cos(a+k*pi),.011+.286*sin(a),.011))
        cast.sweep(p,'Cream' if k else 'Gold',pts,n=7,steps=1,axis=(0,1,0))
    _brooch(p,0,-.048,.304,.069)

def sleeve(p):
    # Symmetric rounded sleeve cap bound to an upper arm. Its cuff stays
    # above the elbow so the hand and independent leather glove can bend.
    cast.gathered(p,'6555a8',[(-.281,.141,.151,.006,0),(-.235,.161,.172,.01,0),
        (-.209,.155,.174,.01,.006),(-.156,.178,.199,.008,.009),
        (-.099,.181,.197,.01,.003),(-.057,.171,.185,.008,0),
        (.013,.157,.164,.006,0),(.065,.124,.135,.005,0),
        (.082,.092,.104,.003,0),(.09,.019,.033,0,0)],.15,32)
    _band(p,'44377c',[(-.315,.125,.134,.012),(-.302,.166,.185,.012),
        (-.277,.169,.184,.011),(-.231,.167,.181,.003),(-.215,.151,.175,0)])
    for y,z in [(-.295,.013),(-.236,.005)]:
        _band(p,'Gold',[(y-.011,.163,.18,z),(y-.006,.171,.189,z),
            (y+.007,.17,.187,z),(y+.011,.163,.18,z)])

def skirt(p):
    # The panels are cut from one rippled surface. The shorter forepart
    # clears the boots while the two longer side folds track the stride.
    n=72
    def cloth(t,a,offset=0):
        fold=(.009+.03*t)*(.67*cos(9*a+.53*t)+.34*cos(14*a-.63*t))
        y=-.057-.72*t+.025*t*sin(5*a+.45)+.124*t**2*exp(-6.2*(1-cos(a)))
        w=.326+.172*t**.76+.019*sin(pi*t)+fold+offset
        d=.244+.183*t**.86+.034*sin(pi*t)+fold+offset
        return (w*sin(a),y,d*cos(a)+.011-.037*t)
    def loop(t): return [cloth(t,-i*tau/n) for i in range(n)]
    # Joined bands stop the differently coloured borders from flickering.
    rows=[0,.13,.25,.42,.62,.76,.867,.891,.953,.973,1]
    for a,b,col in [(0,6,'6555a8'),(6,7,'Gold'),(7,8,'44377c'),
                    (8,9,'Gold'),(9,10,'291f51')]:
        _strip(p,col,[loop(t) for t in rows[a:b+1][::-1]])
    _welt(p,'Gold',loop(.974),.008)
    _welt(p,'44377c',loop(1),.013)
    # Narrow ivory inset with edged vertical orphreys and a four-ray star.
    def panel(t,u,offset=.011):
        a=(.242+.061*t)*u
        return cloth(t,a,offset)
    ts=[.04+i*.058 for i in range(17)]
    _strip(p,'Linen',[[panel(t,-i/6) for i in range(-6,7)] for t in ts[::-1]],False)
    for side in [-1,1]:
        for u,col,r in [(1.11,'44377c',.018),(1.01,'Gold',.013)]:
            cast.sweep(p,col,[(*panel(t,side*u,.016),r) for t in ts],n=9,steps=1)
    cast.sweep(p,'Gold',[(*panel(ts[-1],i/6,.015),.012) for i in range(-6,7)],n=9,steps=1)
    # Embroidery follows the pleats, including the stars around the back.
    def glimmer(a,t,span,shade,z):
        for i in range(4):
            b=i*pi/2
            pts=[(*cloth(t-span*k*cos(b),a+span*k*.94*sin(b),z),r*span)
                 for k,r in [(0,.129),(.27,.123),(.57,.067),(1,0)]]
            cast.sweep(p,shade,pts,n=7,steps=2)
    glimmer(0,.587,.18,'44377c',.03)
    glimmer(0,.587,.104,'Gold',.043)
    for a in [-.68,.68,-2.54,2.54,pi]:
        glimmer(a,.728,.092,'Gilt',.011)

def stride_folds(mesh):
    """At full extension pull each pleat over its leading or trailing knee."""
    mesh.shape_key_add(name='Basis')
    for name,side in [('LeftStep',-1),('RightStep',1)]:
        key=mesh.shape_key_add(name=name,from_mix=False)
        for vertex in key.data:
            x,back,height=vertex.co
            t=max(0,min(1,(-height-.115)/.644))
            # Weight grows below the sash. The arc between the knees keeps
            # its volume and the embroidery moves with the same cloth.
            vertex.co.y += t*(.32*back-side*.276*tanh(5.6*x))
            vertex.co.z += t*(.019+.024*abs(x))

def jerkin(p):
    # A short fitted leather vest with a linen inset, two toggles, a neck
    # kerchief in the player's trim dye and a cross-body satchel.
    _band(p,'Honey',[(-.217,.391,.278,.007),(-.17,.384,.274,.009),
        (-.041,.329,.234,0),(.084,.343,.236,.016),(.218,.362,.247,.014),
        (.322,.379,.245,.009),(.396,.37,.215,.005),(.414,.334,.186,.004),
        (.446,.219,.157,.003),(.447,.134,.144,.004)])
    _band(p,'Hide',[(-.248,.376,.26,.007),(-.243,.4,.285,.007),
        (-.207,.399,.285,.007),(-.186,.38,.268,.007)])
    cast.running_stitch(p,lambda f:(.402*sin(f*tau),-.217,.007+.288*cos(f*tau)),45,'Cream',.0037)
    cast.ell(p,'Linen',(0,.269,.192),(.165,.106,.075),n=26,m=12)
    for s in (-1,1):
        lapel=[(.214,.442,.132,.053),(.2,.394,.179,.063),(.148,.321,.23,.064),
               (.088,.236,.264,.039),(.03,.161,.279,.02),(.025,.064,.27,.017)]
        cast.sweep(p,'Hide',[(s*x,y,z,w) for x,y,z,w in lapel],flat=.44,n=11)
        cast.sweep(p,'ab7447',[(s*x,y,z+.012,w*.71) for x,y,z,w in lapel],flat=.41,n=10)
    for i in range(2):
        y=.062+i*.078
        cast.sweep(p,'Cordovan',[(-.093,y,.262,.016),(0,y-.012,.288,.014),(.094,y,.263,.016)],n=9)
        cast.ell(p,'Gold',(.067,y-.005,.277),(.024,.015,.015),n=10,m=6)
    # Linen peeks through below the gathered kerchief.
    _band(p,'TrimShade',[(.328,.2,.239,.035),(.358,.267,.256,.026),
        (.417,.285,.228,.006),(.455,.232,.194,0),(.472,.162,.154,.009)])
    cast.gathered(p,'Trim',[(.353,.244,.266,.005,.028),(.382,.3,.295,.005,.027),
        (.427,.295,.259,.004,.021),(.465,.252,.22,.005,.004),
        (.492,.216,.183,.004,0),(.495,.136,.139,0,0)],-1.,32)
    cast.sweep(p,'Trim',[(-.169,.429,.198,.05),(-.207,.359,.205,.069),
        (-.255,.302,.211,.049),(-.304,.222,.178,0)],n=12,flat=.46)
    # Leather bag strap passes over the right shoulder and behind the waist.
    strap=[(-.284,-.102,.18),(-.207,.013,.239),(-.089,.128,.295),(.054,.236,.29),
           (.195,.33,.224),(.27,.422,.151),(.279,.464,.015),(.266,.416,-.141),
           (.122,.279,-.247),(-.075,.123,-.239),(-.251,-.046,-.188),(-.341,-.112,.02)]
    for color,width,lift in [('Cordovan',.048,0),('ab7447',.032,.012)]:
        cast.sweep(p,color,[(x,y,z+(lift if z>0 else -lift),width) for x,y,z in strap],n=12,flat=.36)
    _band(p,'Hide',[(-.129,.35,.247,.004),(-.119,.367,.273,.005),
        (-.028,.354,.276,.005),(-.02,.339,.254,.005)])
    cast.buckle(p,(0,-.076,.29),.083,.052,.014)
    for y in [-.21,-.148]:
        cast.ell(p,'Honey',(-.3,y,.168),(.147,.122,.123),n=18,m=10)
    cast.loft(p,'Hide',[(-.362,.085,.069,-.295,.153),(-.336,.144,.112,-.295,.153),
        (-.29,.154,.123,-.295,.153),(-.126,.151,.12,-.289,.149),
        (-.1,.134,.101,-.285,.148)],24)
    cast.loft(p,'ab7447',[(-.242,.128,.088,-.293,.208),(-.202,.153,.102,-.293,.193),
        (-.135,.158,.128,-.293,.161),(-.097,.145,.12,-.29,.147),
        (-.085,.116,.093,-.284,.139)],24)
    cast.ell(p,'Gold',(-.312,-.22,.296),(.026,.026,.015),n=12,m=7)
