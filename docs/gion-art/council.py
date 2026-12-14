"""Gion town hall. Local Z is up, the bell and the front steps face -Y."""
from studio import *


SLATES = ("276e6b", "33847c", "307672", "398782", "337c7b", "276f71")
ASHLAR = ("a38872", "b09883", "b69e86", "ac8f7a", "947969", "a79080")
BRASS = "f2b44c"
VARNISH = "ae6036"


def _rim(a, center, rx, ry, power):
    # A rounded rectangle for the hall, a circle for the towers.
    x, y = cos(a), sin(a)
    s = (abs(x)**power + abs(y)**power)**(-1/power)
    return center[0]+rx*x*s, center[1]+ry*y*s


def _roof(center, wide, top, low, high, rows, density, power=2):
    """Overlapping courses of individually bevelled, scallop-ended jade tiles."""
    def course(t):
        return (wide[0]+(top[0]-wide[0])*t,
                wide[1]+(top[1]-wide[1])*t,
                low+(high-low)*(.60*t+.40*t*t))

    def point(t, a, dz):
        rx, ry, z = course(t)
        return (*_rim(a, center, rx, ry, power), z+dz)

    # The roof deck seals the spaces between adjacent tiles.
    count = 64
    for dz, height, mat in [(-.18,.145,WOOD),(-.063,.085,VARNISH),(.014,.022,BRASS)]:
        verts = [point(.022, i*tau/count, delta) for delta in (dz,dz+height) for i in range(count)]
        faces = [(i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count)]
        faces += [tuple(reversed(range(count))),tuple(range(count,2*count))]
        mesh(verts,faces,mat,.012)

    # Group the solid shingles by glaze to keep the scene small.
    batches = {mat: ([],[]) for mat in SLATES}
    for j in range(rows):
        n = max(7,round(density*course(j/rows)[0]/wide[0]))
        def phase(a):
            return tau*(a + .5*(j%2))/n
        for i in range(n):
            verts, faces = batches[SLATES[(i*7 + j*5 + i//3 + (i*j)%5) % len(SLATES)]]
            offset = len(verts)
            for dz in (-.06,.018):
                # The lower lip lifts slightly off the previous course.
                for k in range(7):
                    t = k/6
                    u = ((j - (.13 if j else 0)) + .17*(2*t-1)**4)/rows
                    verts.append(point(u, phase(i+t), dz+.052))
                for k in range(6,-1,-1):
                    verts.append(point((j+1.15)/rows, phase(i+k/6), dz))
            for a in range(14):
                b = (a+1)%14
                faces.append((offset+a,offset+b,offset+14+b,offset+14+a))
            for a in range(6):
                faces.append(tuple(offset+i for i in [a,13-a,12-a,a+1]))
                faces.append(tuple(offset+i for i in [a+14,a+15,26-a,27-a]))
    for mat,(verts,faces) in batches.items():
        if verts:
            mesh(verts,faces,mat,.012)


def _arc(x, z, radius, left=0., right=pi, segments=24):
    return [(x+radius*cos(left+(right-left)*i/segments),
             z+radius*sin(left+(right-left)*i/segments)) for i in range(segments+1)]


def _circle(x, y, z, radius, depth, color):
    rod((x,y-depth*.5,z),(x,y+depth*.5,z),radius,color,n=32,bevel=.01)


def _crest(x, y, z, r, petal, heart):
    for i in range(5):
        a = i*tau/5
        ball((x+.59*r*sin(a),y,z+.59*r*cos(a)), (.277*r,.04,.44*r),petal,rot=(0,a,0))
    ball((x,y-.035,z),(.28*r,.05,.28*r),heart)


def _window(x):
    y, z = -1.555, 1.56
    for w, d, mat in [(.33,0.,WOOD),(.28,-.033,HONEY),(.238,-.051,GLASS)]:
        panel([(x-w,1.04),(x+w,1.04)]+_arc(x,z,w), y+d,.09, mat,.016)
    box((x,y-.131,1.43),(.056,.068,.746),WOOD,.012)
    box((x,y-.13,1.44),(.495,.067,.054),WOOD,.01)
    box((x,y-.118,1.03),(.73,.21,.115),OAK)
    box((x,y-.159,1.092),(.68,.175,.047),HONEY,.011)


def _doors():
    # Recess, split door, keyed arch and ironwork.
    panel([(-.94,.43),(.94,.43)]+_arc(0,1.26,.94),-1.634,.26,DARK)
    for i in range(10):
        x = (i-5)*.15
        def top(u):
            return 1.25+sqrt(max(0,.75**2-u**2))
        x1, x2 = x+.003, x+.147
        panel([(x1,.455),(x2,.455),(x2,top(x2)),(x1,top(x1))],
              -1.756,.133,("992b29","a7362d","b33d30","ac3229")[i%4],.012)
    for i in range(9):
        a, b = i*pi/9+.006, (i+1)*pi/9-.006
        key = i==4
        block = _arc(0,1.25,.988 if key else .954,a,b,6)
        block += _arc(0,1.25,.702 if key else .741,b,a,6)
        panel(block,-1.766,.302 if key else .25,("d6ae82","e3c09a","c99153")[2 if key else i%2],.018)
    for s in (-1,1):
        for i in range(3):
            box((s*.851,-1.751,.59+i*.266),(.223,.269,.266),("dab489","e4c6a0")[i%2],.016)
        for z in (.715,1.377):
            box((s*.534,-1.839,z),(.372,.07,.079),DARK,.016)
            for dx in (.4,.612):
                ball((s*dx,-1.883,z),.028,BRASS)
        _circle(s*.16,-1.856,1.278,.094,.063,WOOD)
        ball((s*.16,-1.914,1.278),.075,GOLD)
        ring((s*.16,-1.957,1.174),.109,.030,BRASS)
        for z, w, h in ((.525,.31,.155),(1.238,.302,.117)):
            box((s*.849,-1.775,z),(w,.323,h),"ce9b69")
    box((0,-1.788,.434),(1.65,.45,.098),IVORY)


def _portico():
    # The raised central eyebrow has twin swept fascia boards and a gilt inlay.
    def z_at(x):
        return 2.48+.625*(.5+.5*cos(pi*x/1.38))**1.3
    xs = [i*1.38/18 for i in range(-18,19)]
    panel([(-1.38,2.23),(1.38,2.23)]+[(x,z_at(x)) for x in reversed(xs)],-1.751,.534,OAK,.018)
    for i in range(-5,6):
        x = i*.237
        cap = [(x+dx,z_at(x+dx)+.02) for dx in (.117,0,-.117)]
        panel([(x-.117,2.241),(x+.117,2.241)]+cap,-2.037,.056,
              ("925037","a05a3a","a76138")[i%3],.009)
    for z,h,depth,y,mat in [
        (0,.23,.76,-1.692,WOOD),(.056,.147,.125,-2.048,VARNISH),
        (.093,.034,.044,-2.112,HONEY),(.238,.053,.86,-1.68,"184746")
    ]:
        # A thin swept strip needs explicit quads for a clean bevel in the bends.
        verts = [(x, y+d*depth, z_at(x)+z+rise) for x in xs
                 for d,rise in ((-.5,0),(.5,0),(.5,h),(-.5,h))]
        faces = [(i+j,i+(j+1)%4,i+4+(j+1)%4,i+4+j)
                 for i in range(0,len(verts)-4,4) for j in range(4)]
        faces.extend([(3,2,1,0), tuple(range(len(verts)-4,len(verts)))])
        mesh(verts,faces,mat,min(.014,h*.23))
    for i in range(12):
        xa = -1.38 + i*.23
        xb = xa+.23
        points = [(xa,z_at(xa)+.25),(xb,z_at(xb)+.25),
                  (xb,z_at(xb)+.34),(xa,z_at(xa)+.34)]
        panel(points,-1.696,.874,SLATES[(i+2)%6],.017)
    box((0,-1.755,2.29),(2.46,.234,.172),OAK)
    for s in (-1,1):
        x = s*1.134
        box((x,-1.663,1.495),(.235,.327,2.077),OAK)
        box((x,-1.838,1.503),(.14,.048,1.92),VARNISH,.012)
        for z, mat in ((.579,STONE),(2.271,WOOD),(2.411,HONEY)):
            box((x,-1.684,z),(.306,.43,.158),mat)
        # Flanking lamps
        box((x,-1.903,1.49),(.099,.25,.089),IRON)
        for z, r1, r2, h, mat in [(1.294,.064,.158,.105,WOOD),(1.389,.123,.123,.237,GLASS),
                                   (1.623,.187,.074,.107,WOOD),(1.723,.075,.035,.067,BRASS)]:
            rod((x,-2.013,z),(x,-2.013,z+h),r1,mat,r2,n=8)
        for dx in (-.096,.096):
            box((x+dx,-2.089,1.50),(.024,.022,.25),GOLD,.005)
    _circle(0,-2.015,2.623,.411,.158,WOOD)
    _circle(0,-2.098,2.623,.352,.075,IVORY)
    ring((0,-2.136,2.623),.343,.031,BRASS)
    _crest(0,-2.154,2.623,.291,"bf393e",JADE)


def _turret(s):
    x, y = s*2.564, -1.249
    def course(z, h, radius, mat, taper=None):
        rod((x,y,z),(x,y,z+h),radius,mat,taper, n=24, bevel=.022)
    course(.37,3.484,.616,IVORY)
    for row in range(2):
        for i in range(10):
            a = tau*(i+.5*row)/10
            box((x+.573*cos(a),y+.573*sin(a),.119+row*.221),(.245,.429,.221),
                ASHLAR[(i*5+row)%6],.028,rot=(0,0,a))
    for z,h,r,mat in [
        (.032,.399,.67,STONE),(.437,.131,.708,WOOD),(.536,.11,.641,VARNISH),
        (2.372,.247,.654,OAK),(2.658,.128,.668,VARNISH),(2.789,.146,.68,WOOD),
        (2.929,.211,.639,OAK),(3.14,.117,.7,HONEY),(3.746,.169,.69,WOOD)
    ]:
        course(z,h,r,mat)
    for i in range(8):
        a = tau*i/8
        dx, dy = .603*cos(a),.603*sin(a)
        for z,h in [(1.52,1.82),(3.431,.96)]:
            box((x+dx,y+dy,z),(.088,.113,h),OAK,.01,rot=(0,0,a))
    _roof((x,y),(.898,.898),(.085,.085),3.911,4.855,5,19)
    course(4.637,.292,.219,GOLD,.097)
    course(4.638,.059,.224,BRASS)
    ball((x,y,4.957),.148,GOLD)
    # Tailored banner with a sewn gold edge and blossom insignia.
    y -= .877
    for dz, r, mat in [(0,.356,"82222d"),(-.028,.322,IVORY),(-.049,.28,"bb3939")]:
        panel([(x,1.52-dz*2),(x+r,1.81-dz),(x+r,2.879),(x-r,2.879),(x-r,1.81-dz)],y+dz,.037,mat)
    _crest(x,y-.093,2.227,.222,IVORY,GOLD)
    rod((x-.46,y,2.885),(x+.46,y,2.885),.058,HONEY)
    for d in (-1,1):
        ball((x+d*.465,y,2.885),.081,BRASS)
        box((x+d*.25,y,2.857),(.087,.142,.147),"c23d35")
        box((x+d*.25,y+.203,2.889),(.078,.431,.099),WOOD)


def _belfry():
    # Raised drum and open front arch
    for z,r,h,mat in [(3.40,1.04,.17,WOOD),(3.553,1.074,.084,HONEY),(3.632,.98,.143,OAK)]:
        rod((0,0,z),(0,0,z+h),r,mat,n=12,bevel=.02)
    box((0,.173,4.095),(1.469,.949,1.039),WOOD)
    for s in (-1,1):
        box((s*.698,-.339,4.094),(.196,.75,.99),IVORY)
        box((s*.71,-.494,4.115),(.245,.156,1.04),OAK)
        box((s*.636,-.705,4.137),(.197,.263,.987),VARNISH)
        box((s*.636,-.738,3.77),(.262,.26,.204),OAK)
        box((s*.646,-.737,4.46),(.275,.255,.142),OAK)
    box((0,-.355,4.127),(1.20,.138,.853),DARK)
    for r,y,mat in [(.61,-.733,WOOD),(.541,-.822,HONEY)]:
        panel(_arc(0,4.026,r,.03,pi-.03)+_arc(0,4.026,r-.083,pi-.03,.03),y,.137,mat,.013)
    # Cast bronze village bell with lip, chime and clapper.
    x, y = 0, -.766
    profile = [(3.886,.305),(3.937,.303),(3.969,.267),(4.031,.227),
               (4.182,.218),(4.249,.189),(4.298,.133),(4.330,.061)]
    for (z0,r0),(z1,r1) in zip(profile,profile[1:]):
        rod((x,y,z0),(x,y,z1),r0,GOLD,r1,n=28,bevel=.005)
    for z, r in [(3.908,.31),(3.984,.254),(4.169,.222)]:
        ring((x,y,z),r,.015,BRASS,rot=(0,0,0))
    rod((x,y,4.277),(x,y,4.562),.061,IRON)
    ball((x,y,3.836),.096,GOLD)
    box((0,-.885,3.732),(1.53,.352,.13),HONEY)
    # Flared roof and gilt weather vane
    _roof((0,0),(1.14,1.084),(.217,.19),4.635,5.199,3,24,3)
    rod((0,0,5.112),(0,0,5.292),.318,GOLD,.133,n=16)
    ball((0,0,5.3),.138,GOLD)
    rod((0,0,5.291),(0,0,5.664),.045,BRASS)
    rod((-.679,0,5.47),(.699,0,5.47),.031,BRASS)
    panel([(-.866,5.47),(-.553,5.607),(-.61,5.47),(-.553,5.336)],0,.1,GOLD)
    panel([(.536,5.361),(.833,5.361),(.745,5.47),(.833,5.578),(.536,5.578),(.425,5.47)],0,.089,GOLD)
    # Cockerel
    ball((-.062,0,5.7),(.275,.107,.157),GOLD,rot=(0,-.151,0))
    ball((-.206,0,5.805),(.117,.108,.214),BRASS,rot=(0,-.281,0))
    ball((-.259,0,5.955),.128,GOLD)
    ball((-.268,-.108,5.986),.028,DARK)
    for i in range(3):
        ball((-.328+i*.075,0,6.057),(.054,.048,.093-i*.012),BRASS,rot=(0,.485,0))
    rod((-.329,0,5.966),(-.529,0,5.93),.066,BRASS,.001)
    for i in range(3):
        ball((.269,0,5.889-i*.087),(.112,.074,.268-i*.029),GOLD,rot=(0,.982+i*.192,0))
        ball((-.014,-.087,5.781-i*.048),(.166-i*.024,.048,.041),BRASS,rot=(0,-.31,0))


def _masonry():
    for row in range(2):
        for i in range(10):
            x = (i-4.5)*.502 + (.143 if row else 0)
            box((x,-1.545,.124+row*.235),(.499,.492,.234),ASHLAR[(row+i*5)%6],.028)
    # Paved landing, three broad steps with dressed stone cheeks
    for step in range(3):
        height = (step+1)*.144
        for i in range(3):
            box(((i-1)*.548,-2.523+step*.287,height/2),
                (.544,.305,height),("b9a48f","c4ae94","c9b598")[(i+step)%3],.024)
        for side in (-1,1):
            box((side*.969,-2.515+step*.289,height*.5+.049),
                (.263,.306,height+.099),ASHLAR[step],.03)
    # Short balustrades beside the entrance
    for side in (-1,1):
        for i in range(4):
            x = (1.172+i*.322)*side
            rod((x,-1.768,.422),(x,-1.768,.827),.067,WOOD,.054,n=8)
            rod((x,-1.768,.471),(x,-1.768,.555),.098,VARNISH,n=8)
            ball((x,-1.768,.688),.081,OAK)
        box((side*1.665,-1.768,.829),(1.168,.17,.096),VARNISH,.036)
        # Paired copper planters with small fabric-like blossoms
        x = side*1.341
        rod((x,-2.062,.008),(x,-2.062,.38),.162,OAK,.219,n=12)
        rod((x,-2.062,.358),(x,-2.062,.44),.244,HONEY,n=12)
        ring((x,-2.062,.105),.17,.028,GOLD,rot=(0,0,0))
        for i in range(7):
            a = i*tau/7
            ball((x+.158*cos(a),-2.062+.158*sin(a),.456+(.054 if i%2 else 0)),
                 (.12,.064,.112),("507335","7b9b49","568340")[i%3],rot=(0,.78,a))
        for i in (-1,0,1):
            _crest(x+i*.154,-2.186-i*.026,.674-.088*abs(i),.111 if i else .139,
                   "f48585" if i else "ffd7bf",GOLD)


def council():
    """Town Center at pin ten, scaled to a seven-unit street frontage."""
    with group("Hall and porch"):
        box((0,.026,1.29),(4.814,3.146,2.506),IVORY,.07)
        for z, h, mat in [(.51,.127,OAK),(2.065,.145,WOOD),(2.21,.167,HONEY)]:
            box((0,-1.534,z),(4.89,.231,h),mat)
        for side in (-1,1):
            box((side*2.172,-1.568,1.287),(.167,.19,1.698),OAK)
            _window(side*1.716)
        _masonry()
        _doors()
        _portico()
        _roof((0,.111),(3.315,2.074),(.893,.711),2.39,3.696,6,46,3.4)
    with group("West tower"):
        _turret(-1)
    with group("East tower"):
        _turret(1)
    with group("Morning bell"):
        _belfry()
