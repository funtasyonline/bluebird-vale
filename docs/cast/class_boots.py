"""Class footwear. A shin follows Knee and its shoe follows the rolling Foot."""
from math import cos, sin, tau, sqrt

import build as cast


# Height, width radius, length radius, forward offset. All six pieces can
# mount on either leg. The shared outsole fixes the walking contact plane.
_LAST = [(-.087,.165,.264,.091),(-.062,.173,.269,.094),
         (-.021,.174,.266,.097),(.014,.166,.256,.094),
         (.049,.147,.228,.079),(.079,.123,.195,.055),
         (.107,.116,.142,.006),(.144,.106,.118,0)]


def _loft(p, color, profile, n=24):
    cast.loft(p,color,[(y,w,d,0,z) for y,w,d,z in profile],n)


def _shoe(p, upper, edge):
    _loft(p,'Sole',[(-.14,.159,.247,.087),(-.132,.171,.266,.091),
                    (-.119,.175,.274,.092),(-.096,.175,.274,.092),
                    (-.085,.166,.264,.09)])
    _loft(p,edge,[(-.11,.171,.269,.091),(-.103,.178,.276,.092),
                  (-.081,.178,.276,.092),(-.073,.17,.268,.092)])
    _loft(p,upper,_LAST)


def _face(x,y):
    # Lay inlays along the curved toe and instep of the last.
    for a,b in zip(_LAST,_LAST[1:]):
        if a[0] <= y <= b[0]:
            t=(y-a[0])/(b[0]-a[0])
            w,d,z=(u+(v-u)*t for u,v in zip(a[1:],b[1:]))
            return z+d*sqrt(max(0,1-(x/w)**2))
    raise ValueError('Toe inlay outside the boot')


def _welt(p,color,y,w,d,r):
    cast.sweep(p,color,[(w*cos(i*tau/24),y,d*sin(i*tau/24),r)
                        for i in range(25)],n=6,steps=1,axis=(0,1,0))


def soldier_boot(p):
    _shoe(p,'7899b6','314f74')
    # Three overlapping steel lames. Fan the ridges from the side rivets
    # over the vamp and leave the ankle flexible underneath.
    for j,color in enumerate(('98b6c2','7899b6','98b6c2')):
        rings=[]
        for dy,lift in ((-.009,.002),(0,.016),(.01,.019),(.035,.008),(.041,-.004)):
            row=[]
            for i in range(21):
                u=i/10-1
                span=1-u*u
                y=-.037+(.055+j*.026+dy)*span
                x=.162*u
                row.append((x,y,_face(x,y)+lift*(.25+.75*span)))
            rings.append(row)
        # Fold the lip under each plate. Sink both ends under the rivets.
        faces=[]
        for k in range(4):
            for i in range(20):
                a=k*21+i
                faces.append((a,a+1,a+22,a+21))
        cast.poly(p,color,[pt for row in rings for pt in row],faces)
        cast.sweep(p,'Gold' if j==0 else '314f74',[(*pt,.008) for pt in rings[1]],n=6,steps=1)
    for side in (-1,1):
        cast.ell(p,'Gold',(side*.162,-.037,.195),(.016,.016,.016),n=8,m=5)


def soldier_cuff(p):
    _loft(p,'314f74',[(-.46,.111,.123,0),(-.395,.127,.143,0),
                       (-.344,.142,.158,0),(-.271,.131,.146,0),
                       (-.108,.148,.164,0),(-.045,.151,.17,0)])
    _loft(p,'98b6c2',[(-.308,.133,.149,0),(-.291,.146,.164,0),
                       (-.157,.163,.18,0),(-.09,.17,.19,0),(-.054,.16,.177,0)])
    _welt(p,'Gold',-.29,.146,.164,.009)
    _loft(p,'314f74',[(-.135,.16,.177,0),(-.123,.177,.195,0),
                       (.016,.168,.184,0),(.038,.152,.17,0)])
    for y,w,d in [(-.112,.176,.194),(.015,.168,.184)]:
        _welt(p,'Gold',y,w,d,.011)
    # Raised knee boss echoes the red clasp on the plumed helm.
    for color,w,h,z in [('Gold',.072,.076,.189),('a72731',.044,.047,.205)]:
        cast.ell(p,color,(0,-.049,z),(w,h,.019),n=12,m=6)
    for side in (-1,1):
        cast.ell(p,'Gold',(side*.149,-.049,.099),(.016,.016,.016),n=8,m=5)


def diviner_boot(p):
    _shoe(p,'44377c','Gold')
    # The long front ray curves down around the toe so the star remains
    # legible even when the robe hides the top of the foot.
    for ux,uy in ((0,.067),(0,-.089),(-.114,0),(.114,0)):
        points=[]
        for t,r in ((0,.023),(.27,.021),(.58,.013),(.83,.007),(1,0)):
            x,y=ux*t,.027+uy*t
            points.append((x,y,_face(x,y)+.006,r))
        cast.sweep(p,'Gold',points,n=8,steps=2,flat=.62,axis=(0,.72,.69))
    for color,r,z in [('Gilt',.038,.346),('Jade',.027,.358)]:
        cast.ell(p,color,(0,.028,z),(r,r,.016),(-.82,0,0),n=12,m=6)


def diviner_cuff(p):
    _loft(p,'44377c',[(-.46,.115,.124,0),(-.401,.132,.147,0),
                       (-.363,.143,.155,0),(-.325,.132,.144,0),
                       (-.275,.136,.149,0),(-.142,.155,.168,0),
                       (-.068,.158,.177,0)])
    _loft(p,'6555a8',[(-.159,.151,.165,0),(-.137,.166,.183,0),
                       (-.073,.174,.19,0),(.026,.163,.178,0),(.043,.151,.167,0)])
    _welt(p,'Gold',-.136,.166,.183,.009)
    _welt(p,'Gold',.023,.164,.178,.009)
    _loft(p,'291f51',[(-.363,.14,.155,0),(-.35,.148,.163,0),
                       (-.267,.144,.159,0),(-.259,.132,.145,0)])
    _welt(p,'Gold',-.347,.148,.163,.009)
    _welt(p,'Gold',-.272,.144,.159,.007)
    for side in (-1,1):
        cast.ell(p,'Gold',(side*.146,-.31,0),(.012,.037,.037),n=10,m=6)
        cast.ell(p,'Jade',(side*.157,-.31,0),(.011,.025,.025),n=10,m=6)


def trail_boot(p):
    _shoe(p,'97522b','Hide')
    cast.running_stitch(p,lambda f:(.178*sin(tau*f),-.091,.092+.276*cos(tau*f)),30,'Cream')
    # A raised moccasin seam fits around the toe.
    path=[(-.151,-.064,.229),(-.128,.016,.26),(-.087,.043,.276),
          (0,.055,.299),(.087,.043,.276),(.128,.016,.26),(.151,-.064,.229)]
    cast.sweep(p,'Honey',[(*v,.01) for v in path],n=8,steps=3)
    for s in (-1,1):
        points=[]
        for i in range(7):
            x=.096*(i/3-1)
            y=.079+s*.17*x-.019*(x/.096)**2
            points.append((x,y,_face(x,y)+.006,.01))
        cast.sweep(p,'Cordovan',points,n=7,steps=2)


def trail_cuff(p):
    cast.gathered(p,'Honey',[(-.466,.116,.124,0,0),(-.375,.131,.145,.006,0),
        (-.359,.146,.157,.006,.01),(-.344,.135,.153,.007,.01),
        (-.321,.141,.16,.006,.01),(-.265,.134,.144,.009,0),
        (-.2,.147,.162,.007,.013),(-.169,.139,.157,.005,0),
        (-.1,.157,.171,.004,.012),(-.065,.151,.169,0,0)],.91)
    _loft(p,'Cordovan',[(-.32,.14,.155,.006),(-.312,.151,.169,.007),
                        (-.226,.157,.17,.007),(-.217,.143,.156,.008)])
    cast.buckle(p,(0,-.269,.184),.063,.042,.011)
    cast.gathered(p,'Trim',[(-.154,.151,.163,0,0),(-.147,.171,.185,.005,.018),
        (-.119,.178,.196,.004,.02),(-.04,.168,.184,.006,.009),
        (.018,.173,.189,.005,.01),(.043,.15,.167,0,0)],-.86)
    _welt(p,'TrimShade',.017,.173,.189,.01)
    for s in (-1,1):
        cast.ell(p,'Gold',(s*.159,-.088,.086),(.017,.018,.016),n=8,m=6)
