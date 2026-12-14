"""Shopfront miniatures for the Gion exterior renders.

Each scene faces -Y and shares a 1.7-wide bay with its origin at the sill's
projection on the ground. The signs are raised reliefs in their own frames.
"""
from studio import *

RED = "b93837"
BLUE = "366796"
PINK = "d57086"
PLUM = "844e86"
LEAF = "658349"
Z_UP = (0, 0, 0)


def _window():
    # Round top with a fanlight and little projecting timber sill.
    for r, y, mat in [(.565, -.022, DARK), (.51, -.066, HONEY),
                      (.465, -.098, WOOD), (.42, -.115, GLASS)]:
        arc = [(r*cos(i*pi/16), 1.24 + r*sin(i*pi/16)) for i in range(17)]
        panel([(-r, .67), (r, .67), *arc], y, .048, mat)
    box((0, -.15, 1.24), (.93, .08, .065), WOOD)
    for a in [pi/4, pi/2, 3*pi/4]:
        rod((0, -.15, 1.24), (.425*cos(a), -.15, 1.24+.425*sin(a)), .023, WOOD)
    for x in [-.16, .16]:
        box((x, -.15, .96), (.055, .067, .55), WOOD)
    box((0, -.15, .96), (.93, .065, .045), WOOD)
    box((0, -.13, .67), (1.27, .32, .105), OAK)
    for side in [-1, 1]:
        box((side*.43, -.084, .55), (.1, .18, .2), WOOD)


def _awning(color):
    # Sloping canvas, with a rolled rail and six scallops under the hem.
    for side in [-1, 1]:
        rod((side*.74, -.06, 1.1), (side*.74, -.68, 1.65), .036, WOOD)
        ball((side*.79, -.68, 1.65), .055, GOLD)
    rod((-.8, -.68, 1.65), (.8, -.68, 1.65), .048, OAK)
    for i in range(6):
        x = (i-2.5)*.278
        cloth = color if i%2 else IVORY
        box((x, -.37, 1.795), (.28, .777, .066), cloth, .015, (.34,0,0))
        arc = [(x+.138*cos(k*pi/12), 1.58-.115*sin(k*pi/12)) for k in range(13)]
        panel([(x-.138, 1.675), (x+.138, 1.675), *arc], -.72, .058, cloth)


def _shopfront(color):
    box((0, -.02, 1.095), (1.57, .08, 1.48), DARK)
    for side in [-1,1]:
        box((side*.71, -.096, 1.15), (.1, .15, 1.38), OAK)
    box((0, -.34, .245), (1.38, .56, .49), WOOD)
    for i in range(4):
        box(((i-1.5)*.34, -.628, .255), (.334, .065, .46), OAK)
    for z in [.08, .44]:
        box((0, -.664, z), (1.44, .065, .08), WOOD)
        for x in [-.62, .62]:
            ball((x, -.705, z), .023, GOLD)
    box((0,-.37,.53), (1.55,.71,.123), HONEY)
    _awning(color)


def _barrel(x,y,r,h):
    # Rounded coopered staves with iron hoops and a recessed lid.
    for i in range(12):
        a = i*pi/6
        for s in [-1,1]:
            box((x+.85*r*cos(a), y+.85*r*sin(a), h*(.5+.25*s)),
                (r*.22, r*.47, h*.535), HONEY if i%3==0 else OAK,
                .013, (0,-s*atan(.32*r/h),a))
    rod((x,y,.02), (x,y,h-.044), r*.825, WOOD)
    rod((x,y,h-.046), (x,y,h-.01), r*.78, OAK)
    for t in [.15, .83]:
        rod((x,y,h*(t-.055)), (x,y,h*(t+.055)), r*1.01, IRON, n=24)
        ball((x,y-r*1.01,h*t),.018,GOLD)


def _bread(x,y,z,r):
    ball((x,y,z), (r*1.34, r, r*.89), "e09439")
    for i in [-1,0,1]:
        ball((x+i*r*.51,y-r*.44,z+r*(.745-.08*abs(i))),
             (r*.095,r*.46,r*.10), IVORY, (.50,0,-.33))


def _bakery():
    _shopfront(RED)
    box((0,-.24,.928), (1.36,.37,.068), OAK)
    for x in [-.425,0,.425]:
        _bread(x,-.289,1.075,.15)
    for x in [-.435, .015]:
        _bread(x,-.54,.733,.163)
    rod((.493,-.457,.585), (.493,-.457,.885), .159, OAK, .205)
    for z,r in [(.64,.17), (.84,.201)]:
        ring((.493,-.457,z), r, .022, HONEY, Z_UP)
    for i in [-1,1,0]:
        ball((.493+i*.134,-.446+.08*abs(i),1.04), (.079,.083,.322-.04*abs(i)),
             "e6a33e",(.18,i*.236,0))


def _butcher():
    _shopfront("962c34")
    for x in [-.684,.684]:
        rod((x,-.1,1.42),(x,-.435,1.42),.037, WOOD)
    rod((-.7,-.422,1.42), (.7,-.422,1.42), .03, IRON)
    for i in range(4):
        x=(i-1.5)*.313
        ring((x,-.422,1.38), .056,.013,GOLD)
        z=1.21-.046*(i%2)
        rod((x,-.422,1.34),(x,-.422,z-.30),.012,HONEY)
        for h in [z,z-.232]:
            ball((x,-.422,h), (.089,.09,.124), "d75940", (0,.12,0))
    for x in [-.37,.34]:
        for z,r,c in [(.647,.27,"f4c8a7"), (.695,.231,"bb473f"), (.704,.083,IVORY)]:
            ball((x + (.052 if r<.1 else 0),-.47,z),(r*1.14,r*.77,.047),c, (.14,0,.1))


def _farm():
    _window()
    cx,cy,cz=.322,-.285,.455
    ring((cx,cy,cz),.401,.06,OAK)
    ring((cx,cy,cz),.454,.018,IRON)
    for i in range(4):
        dx,dz = .398*cos(i*pi/4),.398*sin(i*pi/4)
        rod((cx-dx,cy,cz-dz),(cx+dx,cy,cz+dz),.033,HONEY)
    rod((cx,cy-.129,cz),(cx,cy+.09,cz),.098,WOOD)
    ball((cx,cy-.139,cz),.055,GOLD)
    for x,y,r,c in [(-.449,-.303,.32,"df7226"),(-.077,-.558,.19,"efa329")]:
        for i in range(8):
            a=i*pi/4
            ball((x+.5*r*cos(a), y+.5*r*sin(a), .78*r),
                 (.55*r,.39*r,.78*r),c,(0,0,a))
        rod((x,y,1.36*r),(x-.24*r,y,1.88*r),r*.175,LEAF,r*.1)
        ball((x+.3*r,y-.12*r,1.51*r),(r*.51,r*.27,r*.126),LEAF,(0,.23,-.39))


def _tavern():
    _window()
    _barrel(-.285,-.365,.376,.915)
    _barrel(.386,-.455,.278,.669)
    for x,y,z in [(-.32,-.38,.904), (.375,-.48,.658)]:
        rod((x,y,z),(x,y,z+.225),.101,HONEY)
        for h in [.029,.203]:
            ring((x,y,z+h),.098,.014,IRON,Z_UP)
        ring((x+.108,y,z+.116),.068,.017,GOLD)
        for dx,dy,dz,r in [(-.043,.011,0,.061),(.046,-.025,.012,.059),(0,.034,.032,.061)]:
            ball((x+dx,y+dy,z+.226+dz),r,IVORY)


def _fishmonger():
    _shopfront(BLUE)
    # Indigo noren with rolling ivory waves.
    for i in [-1,0,1]:
        x=i*.433
        box((x,-.122,1.375),(.415,.043,.643),BLUE,.023)
        for h in [1.13,1.215]:
            tube([(x+t*.047,-.153,h+.041*cos(pi*t/4)) for t in range(-4,5)],.017,IVORY)
    # Display the fresh catch on stepped trays, with heads toward the street.
    for i,c in enumerate(["6ea0b1","dc6853","9fb6b1"]):
        x=(i-1)*.466
        box((x,-.4,.788),(.459,.709,.089), OAK,.02,(.55,0,0))
        box((x,-.4,.818),(.396,.65,.076), "bcd2ca",.02,(.55,0,0))
        box((x,-.72,.674),(.471,.056,.162), HONEY,.018)
        ball((x,-.441,.907),(.147,.279,.139), c, (.55,0,0))
        for s in [-1,1]:
            ball((x+.107*s,-.615,.87),.039,IVORY)
            ball((x+.11*s,-.642,.885),.027,DARK)
            ball((x+.069*s,-.214,1.042),(.052,.132,.04), c,(.55,0,-.57*s))
            ball((x+.12*s,-.394,.937),(.048,.111,.032), c,(.55,0,-.45*s))


def _flask(x,y,z,c,scale=1,porcelain=False):
    with group("Glazed bottle",(x,y,z),scale=scale):
        ball((0,0,.148),(.16,.16,.153),c)
        rod((0,0,.238),(0,0,.388),.104,c,.057)
        rod((0,0,.367),(0,0,.4),.09,BLUE if porcelain else GOLD)
        rod((0,0,0),(0,0,.04),.103, BLUE if porcelain else IVORY)
        if porcelain:
            for h in [.094,.205]:
                ring((0,0,h),.148,.011,BLUE,Z_UP)
            for i in range(8):
                a=i*pi/4
                ball((.155*sin(a),.155*cos(a),.15),(.026,.012,.042), BLUE,(0,.32,-a))
        else:
            rod((0,0,.4),(0,0,.457),.05,HONEY,.065)
            ball((-.049,-.127,.214),(.034,.019,.035),IVORY)


def _apothecary():
    # Paired apothecary shelves with floral fretwork and a planted herb jar.
    box((0,-.055,1.094),(1.389,.116,1.343),DARK)
    for side in [-1,1]:
        box((side*.67,-.11,1.063),(.112,.212,1.447),OAK)
    for h in [.434,1.024,1.599]:
        box((0,-.223,h),(1.49,.409,.073),HONEY)
    for i,c in enumerate([PLUM,JADE,"db8965","6299c3",RED,"a378bd"]):
        _flask((i%3-1)*.407,-.251,.47+.59*(i//3),c,1.09 if i%2 else .958)
    for side in [-1,1]:
        for i in range(4):
            x=side*(.643-.083*i)
            ball((x,-.376,1.696+.035*i),(.069,.038,.119),LEAF,(0,side*.911,0))
        for i in range(5):
            a=i*tau/5
            ball((side*.60+.123*sin(a),-.46,1.589+.123*cos(a)),(.089,.066,.114),PINK,(0,a,0))
        ball((side*.6,-.5,1.589),.092,GOLD)
    rod((.432,-.512,0),(.432,-.512,.269),.136,CLAY,.205)
    ring((.432,-.512,.25),.207,.024,HONEY,Z_UP)
    for i in range(8):
        a=i*tau/8
        ball((.432+.149*sin(a),-.512+.149*cos(a),.358),
             (.084,.056,.196),"89a756" if i%2 else LEAF,(.949,0,pi-a))


def _pottery():
    _shopfront("a9473c")
    box((0,-.232,1.058),(1.34,.344,.067),OAK)
    for i in [-1,0,1]:
        _flask(i*.445,-.436,.594,IVORY,1.25 if i==0 else 1,True)
        _flask(i*.431,-.233,1.092,IVORY,.826,True)


def _tailor():
    # Bolts of cloth on a rail and oversized spools of wool in the window.
    box((0,-.03,1.132),(1.522,.09,1.345),WOOD)
    for side in [-1,1]:
        box((side*.714,-.138,1.117),(.115,.217,1.515),OAK)
        ball((side*.784,-.218,1.717),.076,GOLD)
    rod((-.786,-.218,1.717),(.786,-.218,1.717),.045,HONEY)
    for i,c in enumerate([PLUM,PINK,JADE]):
        x=(i-1)*.438
        z=.925 if i==1 else 1.061
        for h,mat in [(z,GOLD),(z+.054,c)]:
            panel([(x-.209,1.733),(x+.209,1.733),(x+.209,h+.134),
                   (x,h),(x-.209,h+.134)],-.284 if mat==c else -.254,.055,mat)
        rod((x-.207,-.218,1.728),(x+.207,-.218,1.728),.074,c)
        panel([(x,z+.136),(x-.055,z+.221),(x,z+.306),(x+.055,z+.221)],-.317,.02,IVORY)
    box((0,-.347,.247),(1.408,.584,.494),OAK)
    box((0,-.347,.458),(1.477,.64,.091),HONEY)
    for i,c in enumerate(["5c9dcc",PLUM,RED]):
        x=(i-1)*.44
        for h in [.527,.865]:
            rod((x,-.425,h-.028),(x,-.425,h+.028),.193,HONEY)
        rod((x,-.425,.553),(x,-.425,.84),.156,c)
        for j in range(5):
            ring((x,-.425,.58+.055*j),.15,.027,c,(0,.08*(-1)**i,0))
        rod((x,-.425,.891),(x,-.425,.933),.054,OAK)


def _carpenter():
    box((0,-.056,1.085),(1.442,.124,1.257),DARK)
    for s in [-1,1]:
        box((s*.69,-.12,1.094),(.107,.21,1.38),OAK)
    for row in range(3):
        for i in range(4-row):
            x=(i-1.5+row*.5)*.324
            z=.89+.28*row
            y=-.323-.037*((i+row)%3)
            rod((x,-.038,z),(x,y,z),.161,OAK if i%2 else WOOD)
            rod((x,y,z),(x,y-.012,z),.135,"dfaa6b")
            ring((x,y-.015,z), .087,.008,HONEY)
            ball((x,y-.016,z),(.034,.01,.034),OAK)
    box((0,-.228,.721),(1.386,.441,.068),HONEY)
    for x in [-.503,.503]:
        for y in [-.187,-.572]:
            box((x,y,.291),(.142,.121,.612),OAK,.021,(.194 if y<-.4 else -.194,0,0))
        box((x,-.39,.497),(.158,.6,.108),WOOD)
        ball((x,-.696,.495),.028,IRON)
    box((0,-.35,.364),(1.11,.11,.108),WOOD)
    for y in [-.206,-.536]:
        box((0,y,.623),(1.528,.325,.107),HONEY)


def _armorer():
    # Enamel crest against a gilt-edged burgundy guild banner.
    rod((-.727,-.134,1.773),(.727,-.134,1.773),.05,OAK)
    for side in [-1,1]:
        rod((side*.644,0,1.773),(side*.644,-.134,1.773),.036,IRON)
        ball((side*.735,-.134,1.773),.075,GOLD)
    rod((0,0,1.108),(0,-.241,1.108),.18,WOOD)
    for w,h,y,mat in [(.57,.146,-.115,GOLD),(.507,.222,-.16,RED)]:
        panel([(-w,1.76),(w,1.76),(w,h+.234),(0,h),(-w,h+.234)],y,.054,mat)
    for size,y,mat in [(1,-.255,IRON),(.94,-.316,GOLD),(.79,-.375,"435980")]:
        outline = [(-.46,.31),(0,.407),(.46,.31),(.409,-.121),
                   (.256,-.316),(0,-.475),(-.256,-.316),(-.409,-.121)]
        panel([(x*size,1.108+z*size) for x,z in outline],y,.095,mat,.029)
    for i in range(4):
        a=i*pi/2
        panel([(.277*sin(a),1.102+.277*cos(a)),
               (.10*sin(a-.81),1.102+.10*cos(a-.81)),
               (.10*sin(a+.81),1.102+.10*cos(a+.81))],-.441,.048,GOLD)
    ball((0,-.484,1.102),(.11,.064,.11),GOLD)
    ball((0,-.536,1.102),(.081,.064,.081),JADE)
    for x in [-.532,.532]:
        box((x,-.42,.224),(.36,.386,.448),WOOD)
        box((x,-.42,.453),(.446,.443,.087),OAK)
        ball((x,-.42,.575),(.211,.192,.179),IRON)
        ring((x,-.42,.538),.207,.021,GOLD,Z_UP)


def dress(kind):
    if kind == "farm":
        _farm()
    elif kind == "deli":
        _bakery()
    elif kind == "butcher":
        _butcher()
    elif kind == "tavern":
        _tavern()
    elif kind == "fish":
        _fishmonger()
    elif kind == "healer":
        _apothecary()
    elif kind == "tailor":
        _tailor()
    elif kind == "carpenter":
        _carpenter()
    elif kind == "armorer":
        _armorer()
    elif kind == "wares":
        _pottery()


def emblem(kind):
    """Inlaid pictograms. Large forms stay legible on the field map."""
    if kind == "deli":
        ball((0,-.022,-.017), (.268,.052,.145), GOLD)
        for i in [-1,0,1]:
            ball((i*.108,-.069,.041), (.024,.016,.072), IVORY, (0,-.355,0))
    elif kind == "butcher":
        rod((-.085,-.035,.048),(-.21,-.035,.164), .038, IVORY)
        for x,z in [(-.23,.14),(-.19,.192)]:
            ball((x,-.033,z),.043,IVORY)
        ball((.036,-.04,-.034),(.202,.036,.15), "c85837", (0,.7,0))
        ball((.094,-.065,-.093),(.141,.02,.12), IVORY)
        ball((.094,-.081,-.093),(.107,.015,.089), RED)
        ball((.094,-.093,-.093),(.036,.012,.033), IVORY)
    elif kind == "tavern":
        ring((.125,-.035,-.009),.104,.035,IVORY)
        box((-.036,-.047,-.044),(.297,.066,.302),GOLD)
        for x in [-.096,.005]:
            box((x,-.086,-.046),(.023,.012,.213),HONEY)
        for x,z in [(-.134,.113),(-.041,.145),(.047,.111)]:
            ball((x,-.076,z),(.087,.035,.075),IVORY)
    elif kind == "farm":
        rod((0,-.029,-.217),(0,-.029,.145),.02,GOLD)
        for i in [-1,1]:
            for z in [-.095,.015,.116]:
                ball((.073*i,-.04,z),(.042,.026,.094),GOLD,(0,.73*i,0))
        ball((0,-.03,.172),(.043,.035,.079),IVORY)
    elif kind == "tailor":
        for i in [-1,1]:
            ring((.115*i,-.031,-.126), .073,.023,GOLD)
            panel([(.102*i,-.093),(.055*i,-.141),(-.179*i,.208),(-.074*i,.156)],-.046,.036,IVORY)
        ball((0,-.072,0),.043,GOLD)
    elif kind == "healer":
        ball((0,-.036,-.059),(.166,.036,.15),IVORY)
        ball((0,-.059,-.074),(.138,.032,.108),PLUM)
        box((0,-.037,.103),(.117,.063,.145),IVORY)
        box((0,-.04,.18),(.169,.068,.07),GOLD)
        ball((-.054,-.091,-.036),(.039,.01,.027),IVORY)
    elif kind == "fish":
        panel([(.114,.015),(.264,.131),(.236,.012),(.264,-.108)],-.03,.047,GOLD)
        ball((-.039,-.039,.003),(.211,.045,.128),IVORY)
        ball((-.145,-.083,.028),.031,DARK)
        tube([(-.263,-.031,-.126),(-.122,-.031,-.189),(.021,-.031,-.145),(.187,-.031,-.175)],.024,"66b7c0")
    elif kind == "carpenter":
        box((-.175,-.048,.064),(.164,.065,.187), GOLD,.028,(0,.31,0))
        box((-.195,-.081,.072),(.067,.029,.094),WOOD,.014,(0,.31,0))
        teeth=[(i*.041,-.016-.014*i-.043*(i%2)) for i in range(6)]
        panel([(-.113,.117),(.239,.008),(.259,-.088), *reversed(teeth),(-.113,-.005)],-.036,.04,IVORY)
    elif kind == "armorer":
        for size,y,c in [(1,-.021,GOLD),(.78,-.05,BLUE)]:
            panel([(size*x,size*z) for x,z in [(-.179,.149),(0,.197),(.179,.149),(.147,-.084),(0,-.229),(-.147,-.084)]],y,.04,c)
        panel([(0,.119),(.066,0),(0,-.119),(-.066,0)],-.082,.029,IVORY)
    elif kind == "wares":
        ball((0,-.037,-.061),(.157,.05,.145),IVORY)
        box((0,-.035,.08),(.136,.06,.142),IVORY)
        box((0,-.04,.16),(.208,.075,.046),GOLD)
        ball((0,-.085,-.054),(.135,.018,.044),BLUE)
