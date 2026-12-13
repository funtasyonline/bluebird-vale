"""Exchangeable forearm pieces and an off-hand pose for a closed spellbook."""
from math import pi, sin, cos, tau
from mathutils import Matrix, Vector
import build as cast


def _band(p, shade, profile):
    cast.loft(p,shade,[(y,w,w+.011,0,0) for y,w in profile],28)


def _edge(p, shade, y, w, h=.012):
    _band(p,shade,[(y-h,w-.006),(y-.66*h,w+.003),
                   (y+.66*h,w+.003),(y+h,w-.006)])


def _wrist(p,shade):
    # The inner glove meets all three hand shapes without changing the
    # articulation point. The band stops just short of the knuckles.
    _band(p,shade,[(-.371,.076),(-.35,.086),(-.312,.089),
                  (-.295,.094),(-.266,.101),(-.222,.102)])


def soldier_gloves(p):
    _wrist(p,'283552')
    # Three overlapping lames above a navy leather wrist.
    _band(p,'293e58',[(-.316,.09),(-.28,.095),(-.149,.109),
                       (-.092,.122),(-.084,.136),(-.064,.121)])
    for i in range(3):
        y=-.312+i*.073
        r=.103+.011*i
        _band(p,'98b6c2',[(y,r-.006),(y+.008,r+.004),(y+.055,r+.009),
                            (y+.071,r+.016),(y+.075,r+.016),(y+.079,r+.004)])
        _edge(p,'314f74',y+.07,r+.015,.008)
    _edge(p,'Gold',-.09,.143,.012)
    _edge(p,'Gold',-.31,.103,.009)
    for sign in [-1,1]:
        for i in range(3):
            cast.ell(p,'Gold',(sign*(.107+.011*i),-.272+.072*i,.035),
                     (.011,.014,.014),n=10,m=7)


def diviner_gloves(p):
    _wrist(p,'fae7c5')
    # Slightly flared violet and ivory cuff. Embroider a star on each side
    # so the same geometry can follow either forearm.
    _band(p,'44377c',[(-.322,.093),(-.303,.103),(-.253,.106),
                        (-.188,.116),(-.119,.131),(-.081,.147),(-.068,.13)])
    _band(p,'6555a8',[(-.264,.106),(-.218,.116),(-.164,.125),(-.117,.133)])
    _edge(p,'Gold',-.304,.104,.01)
    _edge(p,'Gold',-.109,.141,.012)
    _edge(p,'Linen',-.083,.148,.016)
    _edge(p,'Gold',-.272,.108,.005)
    for s in [-1,1]:
        for i in range(4):
            a=i*pi/2
            pts=[]
            for t,r in [(0,.012),(.4,.013),(1,0)]:
                v=t*.067*cos(a)
                z=t*.058*sin(a)
                pts.append((s*(.123+v*.2-2.8*z*z),-.192+v,z,r))
            cast.sweep(p,'Gilt',pts,n=8,steps=2,axis=(1,0,0))
        cast.ell(p,'Gold',(s*.124,-.192,0),(.012,.03,.03),n=12,m=7)
        cast.ell(p,'Jade',(s*.134,-.192,0),(.013,.021,.021),n=12,m=7)


def trail_gloves(p):
    _wrist(p,'ab6233')
    _band(p,'Honey',[(-.308,.092),(-.278,.105),(-.19,.111),(-.096,.126),(-.074,.122)])
    _band(p,'Trim',[(-.178,.116),(-.162,.134),(-.142,.137),(-.092,.142),
                     (-.079,.146),(-.071,.137)])
    _edge(p,'TrimShade',-.164,.132,.008)
    _edge(p,'ab7447',-.084,.146,.007)
    _band(p,'Cordovan',[(-.278,.104),(-.268,.114),(-.221,.117),(-.213,.109)])
    _edge(p,'ab7447',-.286,.107,.009)
    cast.running_stitch(p,lambda f:(.138*cos(tau*f),-.131,.151*sin(tau*f)),21,'Cream',.0039)
    for s in [-1,1]:
        cast.ell(p,'Gold',(s*.113,-.243,0),(.013,.023,.025),n=12,m=8)


def _cradle(pad,digit):
    # Book frame, with y=0 on its bottom edge. The front board is +Z.
    # The palm is continuous with the heel. The thumb opposes four fingers
    # curling under the page block and up the rear board.
    pad((-.108,-.055,-.108),(.064,.063,.064))
    pad((-.086,-.056,-.054),(.071,.059,.081))
    pad((-.085,-.038,.016),(.059,.051,.072))
    pad((-.032,-.037,.012),(.092,.042,.075))
    pad((-.049,-.009,.058),(.066,.045,.042))
    for i,(x,length,r) in enumerate([(.064,.091,.024),(.021,.105,.025),
                                     (-.022,.094,.024),(-.063,.071,.021)]):
        digit([(x-.044,-.039,.038,r+.008),(x-.009,-.045,.004,r+.006),
               (x,-.036,-.041,r+.004),(x+.003,-.01,-.073,r+.002),
               (x+.006,length*.56,-.082,r),(x+.002,length,-.076,r-.003)],.004)
    digit([(-.093,-.018,.047,.043),(-.091,.025,.079,.038),
           (-.07,.065,.091,.032),(-.038,.095,.084,.029),
           (-.018,.105,.078,.023)],.014)


def book_grip(root,make_cover):
    # Author the book, sculpted palm and ring socket in a single frame.
    # Convert the hold from Godot axes into Blender axes only here.
    rot=Matrix.Rotation
    local=rot(1.015,3,'X') @ rot(.21,3,'Z') @ rot(-1.09,3,'Y') @ rot(.323,3,'Z') @ rot(-.188,3,'X')
    axes=rot(pi/2,3,'X')
    hold=cast.joint(root,'BookHold',local @ Vector((.122,.264,.131)))
    hold.rotation_euler=(axes @ local @ axes.transposed()).to_euler()
    cover=cast.joint(hold,'Book')
    make_cover(cover)
    # Two slim leather boards. Adjust the thickness without stretching
    # the grip, the thumb or the registration of the ring.
    cover.scale.y=.72
    hand=cast.joint(hold,'BookGripL',(0,-.206,0))
    verts,faces=cast._palm(False,_cradle)
    cast.poly(hand,'Skin',verts,faces)
    socket=cast.joint(hold,'BookRing',(-.018,-.171,-.082))
    socket.rotation_euler=(axes @ rot(-pi/2,3,'Y') @ axes.transposed()).to_euler()
    socket.scale=(.82,.82,.82)
    return hand,socket
