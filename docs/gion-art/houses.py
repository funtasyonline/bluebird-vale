"""Timber framed cottages, stalls and storefronts for Gion."""
from studio import *
import shops

HOMES = ('leaf', 'moss', 'rose', 'acorn', 'willow')
# Shingle glazes, limewash, lacquer, height of the ridge above the eaves
STYLE = {
    'wares': ('367b81 297582 3b8c91 447684', 'ffebbe', 'ac4931', 1.38),
    'leaf': ('67963b 548743 759d40 689638', 'ffe7bb', '357059', 1.64),
    'moss': ('467753 598956 628d4d 5c8845', 'eedcb7', 'a75532', 1.30),
    'rose': ('438569 588f65 42805b 51845c', 'ffe3c2', 'a54150', 1.86),
    'willow': ('407b70 558969 4a896b 528356', 'f9e7c7', '446c78', 1.52),
    'acorn': ('a5993e 92913b 8a8d33 9a882f', 'fce4b2', '9b4b29', 1.42),
    'deli': ('d55a30 d16b37 c55727 cd4e28', 'ffe7b2', '9f3925', 1.32),
    'healer': ('ab5066 be5a6e ad475f c06675', 'fff0dc', '326f65', 1.80),
    'butcher': ('ae442f c95330 b84324 b54935', 'f4dcc0', '853029', 1.22),
    'farm': ('e5ab4b d99034 dda546 cb842c', 'ffe9b5', 'a83d28', 1.72),
    'tailor': ('795d8f 935b87 88649d 794e8b', 'ffe3c7', '733f77', 1.85),
    'tavern': ('8c3927 b94e2e a94231 9e3824', 'f1d49f', '355c52', 1.72),
    'carpenter': ('ae6b38 ad6230 95512d b7662e', 'e7bd86', '87502c', 1.22),
    'armorer': ('465879 45546b 3d4e6a 54677e', 'd3c5ac', '435577', 1.48),
    'fish': ('307493 307f93 4884a2 42809c', 'ffefd1', '30658e', 1.20),
}
MASONRY = ('8e7969','a28e7d','b19a89','968170','ac9887')
WALL = -1.3
DOOR = .78


def arch(r, spring=1.19):
    return [(r,.13)]+[(r*cos(t*pi/20),spring+r*sin(t*pi/20)) for t in range(21)]+[(-r,.13)]


def threshold(color):
    for w,d,z,col in [(1.55,.78,.052,'a58e7d'), (1.38,.47,.135,'d2b595')]:
        box((0,-d/2,z),(w,d,.108),col,.035)
    for r,y,mat in [(.67,-.05,DARK),(.626,-.09,OAK),(.529,-.145,HONEY),(.50,-.163,DARK)]:
        panel(arch(r),y,.122,mat,.019)
    for i in range(7):
        x = (i-3)*.136
        h = 1.19+sqrt(.484**2-x**2)-.187
        box((x,-.218,.187+h/2),(.135,.055,h),color,.012)
    for z in (.39,1.14):
        box((-.022,-.254,z),(.91,.06,.096),DARK,.017)
        box((-.022,-.29,z),(.88,.025,.067),IRON,.012)
        for x in (-.397,0,.34):
            ball((x,-.308,z),.028,GOLD)
        box((-.428,-.27,z),(.09,.097,.17),IRON,.018)
    ring((.272,-.305,.812),.089,.022,GOLD)
    ball((.272,-.29,.896),.055,GOLD)
    for r,mat,y in [(.17,GOLD,-.253),(.126,DARK,-.264),(.101,GLASS,-.277)]:
        box((0,y,1.388),(r,.044,r),mat,.016,(0,pi/4,0))
    for i in range(9):
        a = (i+.5)*pi/9
        stone = [(r*cos(t),1.19+r*sin(t)) for r,t in
                 [(.524,a-.168),(.68,a-.146),(.68,a+.146),(.524,a+.168)]]
        panel(stone,-.168,.114,OAK if i!=4 else GOLD,.012)
    for s in [-1,1]:
        box((s*.588,-.133,.673),(.14,.198,1.01),OAK,.024)
        for z in [.248,1.18]:
            box((s*.588,-.151,z),(.18,.254,.091),GOLD,.018)


def lamp(x,y,z):
    box((x,y,z+.18),(.12,.125,.24),IRON)
    tube([(x,y,z+.13),(x,y-.19,z+.3),(x,y-.33,z+.28),(x,y-.33,z+.18)],.025,IRON)
    rod((x,y-.33,z-.15),(x,y-.33,z+.11),.10,GLASS,.133,8)
    rod((x,y-.33,z+.09),(x,y-.33,z+.2),.174,IRON,.04,8)
    rod((x,y-.33,z-.207),(x,y-.33,z-.137),.05,IRON,.131,8)
    for i in range(4):
        a = i*pi/2+pi/4
        rod((x+.10*cos(a),y-.33+.10*sin(a),z-.15),
            (x+.134*cos(a),y-.33+.134*sin(a),z+.11),.014,IRON)


def porthole(radius, frame=WOOD):
    for r,y,mat in [(1,0,DARK),(.92,-.04,frame),(.78,-.08,HONEY),(.70,-.11,GLASS)]:
        rod((0,y+.025,0),(0,y-.035,0),r*radius,mat,n=32)
    for a in (0,pi/2):
        box((0,-.145,0),(.048,.044,1.45*radius),WOOD,.01,(0,a,0))
    ring((0,-.115,0),radius*.72,.028,frame)


def bloom(x,y,z,c,s=1):
    for i in range(5):
        a = i*tau/5
        ball((x+.078*s*cos(a),y,z+.078*s*sin(a)),(.067*s,.048*s,.067*s),c)
    ball((x,y-.052*s,z),.049*s,'f4b837')


def garland(x,y,z,kind,n):
    for i in range(n):
        a = cos(i*1.46)*.6
        c = random.choice(['4b813a','629146','84a641','376944'])
        ball((x+.09*a,y,z),(.113,.086,.21),c,(0,a,0))
        if i%2==0:
            bloom(x-.074*a,y-.077,z,'f48694' if kind in ('rose','healer') else IVORY,.86)
        z -= .155


def window_box(kind):
    with group('Round light',(0,0,1.26)):
        porthole(.55)
    for s in [-1,1]:
        box((s*.61,-.083,1.22),(.21,.11,.795),OAK,.036,(0,0,s*.16))
        for z in (1,1.42):
            box((s*.61,-.15,z),(.25,.067,.083),WOOD,.016)
    box((0,-.243,.55),(1.36,.47,.35),WOOD,.06)
    for i in range(8):
        box(((i-3.5)*.165,-.455,.54),(.158,.10,.34),OAK)
    for z in [.39,.682]:
        box((0,-.248,z),(1.40,.555,.076),HONEY,.021)
    for i in range(12):
        ball((.107*(i-5.5),-.34,.765+random.random()*.07),(.146,.12,.18),
             random.choice(['639e42','4f8837','407249']),(0,sin(i)*.79,0))
    for i in range(5):
        bloom(.263*(i-2),-.488,.76+sin(i*2)*.081,
              ['e46968','ffd964','fff6d5','fb8c81','fff4cd'][i],.83)


def walls(kind, plaster, eave):
    box((0,0,(eave+.145)/2),(3.61,2.60,eave-.105),plaster,.08)
    box((0,0,.248),(3.755,2.703,.48),'66554d',.046)
    for j in range(2):
        for s in [-1,1]:
            for span,count,side in [(3.8,8,False),(2.55,5,True)]:
                w = span/(count+j)
                for i in range(count+j):
                    x = (i-(count+j-1)*.5)*w
                    z = .125+.221*j
                    pt = (1.838*s,x,z) if side else (x,1.32*s,z)
                    box(pt,(.20,w-.006,.229) if side else (w-.006,.20,.229),
                        random.choice(MASONRY),.042,(0,random.uniform(-.035,.035),0))
    for s in [-1,1]:
        with group('Side bay',(s*1.814,0,0),angle=s*pi/2):
            for z in (.54,eave-.1):
                box((0,0,z),(2.68,.18,.155),WOOD)
            for x in [-.78,.78]:
                box((x,0,(eave+.5)*.5),(.131,.17,eave-.50),WOOD)
                box((x*1.24,0,eave-.405),(.112,.162,.7),OAK,.02,(0,.7*(1 if x>0 else -1),0))
            with group('Side light',(0,-.016,1.297)):
                porthole(.465)
            box((0,-.075,.829),(1.16,.25,.093),OAK)
            for x in [-1.263,1.263]:
                box((x,0,(eave+.368)*.5),(.215,.202,eave-.2),WOOD,.032)
                box((x,0,.242),(.38,.381,.48),random.choice(MASONRY),.069)
                for z in (.54,eave-.125):
                    box((x,0,z),(.264,.26,.146),OAK,.019)
    box((0,WALL,eave-.09),(3.91,.228,.18),WOOD)
    box((0,WALL-.087,eave-.13),(3.87,.09,.058),OAK)
    box((-.06,WALL,.55),(3.6,.142,.153),WOOD)
    box((-.016,WALL,eave/2),(.147,.174,eave-.191),WOOD)
    if kind == 'armorer':
        for side in [-1,1]:
            for y in (-1.22,1.22):
                for j in range(6):
                    box((1.79*side,y,.647+j*.28),(.45 if j%2 else .36,.36 if j%2 else .45,.282),
                        random.choice(MASONRY),.041)
    if kind=='carpenter':
        for s in [-1,1]:
            for i in range(8):
                box((s*1.81,0,.7+i*.184),(.125,2.6,.178),OAK,.035)


def shingle(x,y,z,run,width,tilt,mat,scallop):
    # Tile tip is slightly rolled. A wide, flat roundover catches the sky.
    lip = .127 if scallop else .052
    points = [(-run/2,-width/2),(-run/2,width/2)]
    for i in range(9):
        a = pi*i/8
        points.append((run/2-lip+lip*sin(a),width*.5*cos(a)))
    n = len(points)
    vertices = [(u,v,h) for h in [-.039,.039] for u,v in points]
    faces = [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    ob = mesh(vertices, faces+[tuple(range(n)),tuple(range(n,2*n))],mat,.018)
    ob.location, ob.rotation_euler.y = (x,y,z),tilt


def curved_beam(curve,y,z,depth,height,material):
    # Join successive rectangular sections with quads. A single concave
    # polygon across both slopes can triangulate across the gable opening.
    points = [(x,y+u*depth,v+z+w*height) for x,v in curve
              for u,w in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]]
    faces = [(0,1,2,3),tuple(range(len(points)-4,len(points)))]
    for j in range(0,len(points)-4,4):
        for i in range(4):
            a, b = j+i,j+(i+1)%4
            faces.append((a,b,b+4,a+4))
    mesh(points,faces,material,min(.027,height*.38,depth*.38))


def roof(kind,colors,h,eave):
    home = kind in HOMES
    broad = kind in ('moss','acorn','tavern','farm')
    power = .89 if broad else 1.44 if home or kind in ('healer','tailor') else 1.25
    crest = .128 if home else .072
    radius = 2.24
    def top(x):
        u = min(1,abs(x)/radius)
        if kind=='farm':
            return eave+h*(1-.5*u-max(0,u-.55)*1.11)
        return eave+h*(1-u)**power + crest*u**7

    # Front plaster, the raking bargeboards and the ornament under the ridge.
    outline = [(i*.15,top(i*.15)) for i in range(-12,13)]
    panel([(-1.8,eave-.07)]+outline+[(1.8,eave-.07)],0,2.61,STYLE[kind][1])
    box((0,WALL,eave+h/2),(.164,.16,h),WOOD)
    for s in [-1,1]:
        # Let the diagonal braces terminate inside the curved roofline.
        rise = top(1.19)-eave
        box((s*.799,WALL,eave+rise*.5),(.129,.165,hypot(.782,rise)+.086),
            WOOD,.022,(0,s*atan2(.782,rise),0))
    with group('Gable light',(0,WALL-.118,eave+h*.312),scale=.94*h/1.54):
        if kind=='armorer':
            for s in [-1,1]:
                panel([(s*.26,-.13),(s*.26,.04),(s*.73,.3),(s*.66,.01),(s*.48,-.13)],
                      -.16,.091,GOLD)
            for r,y,m in [(.365,-.13,WOOD),(.332,-.17,GOLD),(.243,-.224,JADE)]:
                ball((0,y,0),(r,.089,r),m)
        elif kind in ('farm','tavern','acorn'):
            for s in [-1,1]:
                with group('Paired lights',(s*.302,0,-.011),scale=(.786,1,1.21)):
                    porthole(.343,STYLE[kind][2])
        else:
            porthole(.413,STYLE[kind][2])
        if home and kind!='acorn':
            for s in [-1,1]:
                ball((s*.461,-.105,-.141),(.095,.062,.20),colors[1],(0,s*.82,0))
        elif kind=='tailor':
            for s in [-1,1]:
                ball((s*.41,-.174,0),.057,GOLD)
    # Cut each fascia from a single curved timber to keep the seams closed.
    fascia = [(i*radius/24,top(i*radius/24)) for i in range(-24,25)]
    for s in [-1,1]:
        curved_beam(fascia,s*1.59,-.067,.177,.22,OAK)
        curved_beam(fascia,s*1.673,-.101,.047,.061,WOOD)
    for side in [0,pi]:
        with group('Shingles',angle=side):
            steps = 8 if h>1.58 else 7
            for i in range(steps):
                a, b = radius*i/steps,radius*(i+1)/steps
                x, z = (a+b)/2, (top(a)+top(b))/2
                pitch = atan2(top(a)-top(b),b-a)
                length = hypot(top(b)-top(a),b-a)
                box((x,0,z-.081),(length+.077,3.16,.169),WOOD,.017,(0,pitch,0))
                count = 8 if home else 9
                w = 3.438/count
                for j in range(count+i%2):
                    span = .51*w if i%2 and j in (0,count) else w
                    y = max(-1.719+span/2,min(1.719-span/2,(j-(count-1+i%2)/2)*w))
                    upturn = .084*(abs(y)/1.75)**4
                    shingle(x+.042*sin(pitch),y,z+.114+upturn, length+.158, span+.004,
                            pitch-.151+random.uniform(-.017,.017),random.choice(colors),home)
    # Bent ridge cap with turned tips.
    def lift(i):
        return h+eave+.149+.217*(abs(i)/6)**5
    with group('Carved ridge',angle=pi/2):
        curve = [(.306*j,lift(j)) for j in range(-6,7)]
        curved_beam(curve,0,0,.303,.304,OAK)
        curved_beam(curve,0,-.053,.315,.047,WOOD)
    ring((0,-1.858,lift(6)-.04),.085,.025,GOLD)
    ball((0,-1.873,lift(6)-.04),(.073,.06,.073),STYLE[kind][2])
    if kind in ('rose','leaf','willow','healer'):
        for i in (-1,1):
            ball((i*.14,-1.757,lift(6)+.121),(.114,.066,.249),colors[0],(0,i*.67,0))
        ball((0,-1.76,lift(6)+.19),(.089,.065,.177),colors[2])
        if kind in ('rose','healer'):
            bloom(0,-1.892,lift(6)+.127,'ff99aa',1.43)
    if kind not in ('willow','fish','tailor','farm'):
        sign = -1 if home or kind in ('deli','healer') else 1
        if kind in ('rose','moss'):
            sign *= -1
        with group('Chimney',(1.15*sign,.39 if broad else .09,top(1.15)-.36)):
            chimney(kind, .65+.544*h if kind!='moss' else 1.105)
    if kind in ('willow','rose','healer','moss'):
        garland(-1.715,-1.554,eave-.144,kind,6 if kind!='willow' else 8)
        garland(1.739,-1.558,eave-.121,kind,3)
    if kind=='acorn':
        ball((0,-1.88,lift(6)+.158),(.167,.162,.25),HONEY)
        ball((0,-1.88,lift(6)+.308),(.207,.192,.116),WOOD)
    if kind=='farm':
        # A four-bladed wind wheel mounted on the front beam.
        for i in range(4):
            a = pi*.18+i*pi*.5
            def blade(x,z):
                return (x*cos(a)+z*sin(a),lift(6)+z*cos(a)-x*sin(a))
            end = blade(0,.916)
            rod((0,-1.954,lift(6)),(end[0],-1.954,end[1]),.04,WOOD)
            panel([blade(x,z) for x,z in [(0,.19),(.148,.27),(.232,.88),(0,.88)]],
                  -1.956,.057,IVORY)
            for z in [.306,.575,.85]:
                a1,a2 = blade(0,z),blade(.11+.124*z,z)
                rod((a1[0],-1.989,a1[1]),(a2[0],-1.989,a2[1]),.017,OAK)
        ball((0,-2.017,lift(6)),(.138,.088,.138),GOLD)
    if kind=='tailor':
        with group('Thread spool',(0,-1.092,lift(4)+.278)) as spool:
            rod((0,0,-.255),(0,0,.255),.186,'b94868')
            for i in range(-3,4):
                ring((0,0,i*.059),.18,.032,'c75979',(0,0,0))
            for s in [-1,1]:
                rod((0,0,.209*s),(0,0,.298*s),.261,HONEY)
            rod((-.23,0,-.192),(.353,0,.552),.025,GOLD)
            ball((.353,0,.552),.068,IVORY)
        spool.rotation_euler.y = -.31
    if kind=='tavern':
        box((0,-1.581,eave+.033),(1.892,.57,.128),WOOD)
        for j in range(-4,5):
            box((j*.216,-1.794,eave+.23),(.087,.089,.444),OAK)
            if abs(j)==4:
                ball((j*.216,-1.794,eave+.499),.078,GOLD)
                lamp(j*.216,-1.53,eave-.287)
        box((0,-1.793,eave+.434),(1.921,.117,.09),WOOD)
        for i in range(9):
            x = (i-4)*.37
            panel([(x-.174,eave-.19),(x+.174,eave-.19),(x,eave-.427)],-1.493,.045,
                  ['b73830','f8cb5e',JADE][i%3])


def chimney(kind,h):
    warm = kind in ('deli','tavern','butcher')
    stones = ('bb5b3e','b56841','ae5236') if warm else MASONRY
    box((0,0,h/2),(.48,.48,h),'716052',.046)
    for i in range(7):
        z = h*(i+.5)/7
        for s in (-1,1):
            for side in (0,1):
                full = (side+i)%2==0
                w = .555 if full else .405
                split = w*(.42+.15*sin(14.1*i+side)) if full else w
                for a,b in [(0,split),(split,w)]:
                    if b<=a: continue
                    center = (a+b-w)/2
                    pos = (.234*s,center,z) if side else (center,.234*s,z)
                    size = (.085,b-a,h/7) if side else (b-a,.085,h/7)
                    box(pos,size,random.choice(stones),.032)
    for s in (-1,1):
        box((0,s*.254,h),(.69,.171,.176),stones[1],.041)
        box((s*.254,0,h),(.172,.368,.176),stones[1],.044)
    box((0,0,h+.006),(.36,.36,.045),'271b19')


def signboard(kind,s):
    x = 2.298*s
    y = WALL-.30
    box((1.816*s,WALL-.16,1.839),(.14,.395,.126),IRON)
    box((2.104*s,y,1.887),(.944,.123,.107),WOOD)
    ball((2.577*s,y,1.887),.097,GOLD)
    for d in [-.172,.172]:
        rod((x+d,y,1.88),(x+d,y,1.6),.025,IRON)
    with group('Shop shield',(x,y,1.297),angle=-.084*s):
        for r,d,col in [(.411,0,WOOD),(.376,-.059,GOLD),(.338,-.101,DARK)]:
            rod((0,d+.072,0),(0,d-.034,0),r,col,n=12,bevel=.019)
        with group('Emblem',(0,-.143,0),scale=1.085):
            shops.emblem(kind)


def market():
    box((0,.135,.118),(2.814,1.624,.236),WOOD,.05)
    for i in range(10):
        box(((i-4.5)*.283,.127,.228),(.275,1.74,.133),OAK,.034)
    for s in [-1,1]:
        for t in [-1,1]:
            box((s*1.23,t*.516+.137,1.11),(.162,.17,2.11),OAK)
        box((0,s*.516+.137,2.084),(2.644,.156,.159),WOOD)
    with group('Potter',(0,.256,.288),scale=1.28):
        shops.dress('wares')
    for i in range(9):
        x, c = (i-4)*.36, 'b94632' if i%2==0 else IVORY
        for s in [-1,1]:
            for j in range(4):
                a = .794-.167*j
                y = s*(.128+j*.259)+.139
                z = 2.73-sum(.259*tan(.794-k*.167) for k in range(j))-.13*tan(a)
                box((x,y,z),(.366,.259/cos(a)+.053,.115),c,.033,(-s*a,0,0))
            rod((x,.14+s*.964,2.059),(x,.14+s*1.089,2.059),.181,c,n=24,bevel=.022)
    box((0,.14,2.721),(3.39,.155,.169),WOOD,.052)
    for s in [-1,1]:
        ball((1.692*s,.14,2.725),.112,GOLD)


def build(kind):
    tiles,plaster,accent,h = STYLE[kind]
    eave = 2.29 if kind!='tavern' else 2.83
    walls(kind, plaster, eave)
    with group('Door',(DOOR,WALL,0)):
        threshold(accent)
    if kind in ('tavern','healer','rose','farm','wares','armorer'):
        lamp(1.586,WALL-.1,1.441)
    with group('Front bay',(-.88,WALL-.075,0)):
        if kind in HOMES:
            window_box(kind)
        else:
            shops.dress(kind)
    if kind not in HOMES:
        signboard(kind,1 if kind in ('healer','deli','fish') else -1)
    roof(kind,tiles.split(),h,eave)
