"""Cinder Fox and Clover Hare. Run after geometry.py in the cast builder."""

def _pet_skin(parent, pigment, rings, closed=True):
    """Join successive contours. The first two tangents point right and up."""
    width = len(rings[0])
    faces = []
    for j in range(len(rings) - 1):
        for i in range(width if closed else width - 1):
            a, b = j * width + i, j * width + (i + 1) % width
            faces.append((a, b, b + width, a + width))
    poly(parent, pigment, [point for row in rings for point in row], faces)


def _pet_head(head, eyes, fox, coat, milk):
    # The mask and crown share a sculpted seam. A small lift in the muzzle
    # keeps the smile visible from the field's elevated camera.
    rx, ry, rz = (.471,.393,.401) if fox else (.497,.418,.433)
    snout = .166 if fox else .084

    def radii(y):
        v = (y - .015) / ry
        k = sqrt(max(0., 1 - v*v))
        return rx * k * (1 - .118*v), rz * k

    def point(x, y, lift=0, back=False):
        w, d = radii(y)
        t = sqrt(max(0., 1 - (x / max(.0001, w))**2))
        # Paired whisker pads swell toward the cheekbones and taper back
        # under the chin. The smile is mapped to this same surface.
        pad = (.088 if fox else .103) * exp(-((abs(x)-.252)/.145)**2)
        bridge = snout * t**4 * exp(-((y+.128) / .176)**2)
        z = -d*t if back else d*t + bridge + pad*t**2 * exp(-((y+.196)/.122)**2)
        return (x, y + .191*z, z + lift)

    def shell(a, h, upper):
        seam = -.067 - .119*(1 - cos(a)) + .087 * exp(-17*(1-cos(a)))
        seam -= (.060 if fox else .021) * exp(-((cos(a)-.277)/.38)**2)
        angle = asin((seam - .015) / ry)
        y = .015 + ry * sin(angle*(1-h) + h*(pi/2 if upper else -pi/2))
        x, height, z = point(sin(a)*radii(y)[0], y, back=cos(a)<0)
        if upper:
            # Grow the pointed cheek locks out of the skull itself. Keeping
            # them above the mask avoids intersections on the three-quarter view.
            shoulder = max(0, 1-((cos(a)-.293)/.415)**2)**1.5
            high = exp(-((y-seam-.167)/.071)**2)
            low = exp(-((y-seam-.066)/.049)**2)
            reach = (.117*high+.135*low if fox else .041*exp(-((y-seam-.135)/.121)**2))
            reach *= min(1,(y-seam)/.048)
            x += sin(a)*reach*shoulder
            z -= reach*shoulder*.31
        else:
            # A softer, wider round at the white cheek below the swept tips.
            x += sin(a)*sin(pi*h)*(.021 if fox else .035)
        return (x,height,z)

    sides = 64
    for upper, pigment in [(True, coat), (False, milk)]:
        samples = [(j/33)**1.46 for j in range(33)] if upper else [j/16 for j in range(16)]
        rings = [[shell(i*tau/sides, h, upper) for i in range(sides)] for h in samples]
        pole_y = .015 + (ry if upper else -ry)
        _pet_skin(head, pigment, rings if upper else rings[::-1])
        cap = rings[-1] if upper else rings[-1][::-1]
        poly(head, pigment, cap + [(0, pole_y, 0)], [(i, (i+1)%sides, sides) for i in range(sides)])

    for s in (-1, 1):
        # Flush, convex enamel eyes. The iris, lids and glints share the
        # blink pivot. Nested contours keep the far eye clean in profile.
        ex = s * (.213 if fox else .221)
        ey = .013 if fox else .002
        ez = point(ex,ey)[2]
        def lens(x,y,d):
            # Round the lens out of the muzzle toward a shallower tangent
            # plane so the far eye remains legible at the diagonal headings.
            px,_,surface = point(ex+x, ey+y)
            plane = ez - .39*s*x - .295*y
            depth = max(surface+.002, surface + min(1,d/.031)*(plane-surface) + d*.76)
            return px,ey+y+.191*depth-.035,depth-.306

        def ring(w,h,dx,dy,d):
            return [lens(w*cos(i*tau/28)-s*dx,
                         h*sin(i*tau/28)*(.91 if fox else .84)+dy, d) for i in range(28)]
        contours = [
            ring(.057,.084,0,0,.001), ring(.056,.083,0,-.001,.008),
            ring(.054,.080,0,-.002,.015), ring(.050,.076,.004,0,.023),
            ring(.047,.072,.006,.004,.034), ring(.028,.044,.008,.008,.046),
            ring(.013,.02,.008,.008,.051)
        ]
        _pet_skin(eyes, '341919', contours[:3])
        _pet_skin(eyes, 'fff8ed', contours[2:4])
        _pet_skin(eyes, '49251b', contours[3:5])
        _pet_skin(eyes, '19111b', contours[4:])
        poly(eyes, '19111b', contours[-1], [tuple(range(28))])
        tilt = (.04, s*.37, .08*s)
        ell(eyes, 'Glint', lens(-.014-.005*s,.034,.052), (.016,.020,.011), tilt, 12, 8)
        ell(eyes, 'fff3de', lens(.011-.005*s,-.024,.046), (.006,.007,.006), tilt, 8, 6)
        if fox:
            brow = [(.147,.141,0),(.183,.157,.016),(.219,.153,.015),(.259,.129,0)]
            sweep(head, '71311b', [(*point(x*s, h, .002), r) for x,h,r in brow], n=8)
        else:
            ell(head, '764125', point(s*.195,.123,.002), (.013,.012,.007), tilt, 10, 7)

    # Both patches conform to the projecting muzzle, including in profile.
    half = .136 if fox else .103
    def mouth(u):
        v = max(0, 1-u*u)
        upper = -.089 - .043*v**.64 + .014*exp(-15*u*u)
        lower = -.089 - (.147 if fox else .129)*v**.61
        return lower, upper

    for tongue in (False, True):
        rings = []
        for j in range(8):
            row = []
            for i in range(25):
                t = (i/12-1)*.999
                u = t*.535 if tongue else t
                low, high = mouth(u)
                if tongue:
                    low += .004
                    high = low + (.054 if fox else .042)*(1-t*t)**.66
                row.append(point(u*half, low+(high-low)*j/7, .016 if tongue else .009))
            rings.append(row)
        _pet_skin(head, 'fc5362' if tongue else '491722', rings, False)
    sweep(head, '391721', [(*point(u*half, mouth(u)[1], .011), .008)
                            for u in (i/6 for i in range(-6,7))], n=7, steps=1)
    _, ny, nz = point(0, -.037)
    loft(head, '2a161a', [
        (ny-.042,0,0,0,nz+.011), (ny-.031,.031,.023,0,nz+.018),
        (ny-.005,.056,.035,0,nz+.019), (ny+.017,.056,.033,0,nz+.014),
        (ny+.031,.042,.025,0,nz+.012), (ny+.036,0,0,0,nz+.008)
    ], n=16)
    ell(head, 'ae7760', (-.013,ny+.02,nz+.044), (.018,.006,.006), n=10, m=6)


def _pet_ear(ear, s, fox, milk):
    # Nested rings from the convex back over the curved rim and down into
    # the ear bowl. They follow the same contour, including at the apex.
    def contour(f, depth):
        row = []
        for i in range(40):
            v = sin(i*tau/40)
            t = f * v
            if fox:
                x = s*(.027 + .058*t) + .18*f*cos(i*tau/40)*(1-.70*t)
                y = .208 + .311*t
                z = depth*(1-.36*t) - .048*t*t
            else:
                x = s*(.033 + .047*t-.036*t*t) + .121*f*cos(i*tau/40)*(1+.18*t)
                y = .354 + .423*t
                z = 1.13*depth*(1-.20*t) - .093*t + .053*t*t*t
            row.append((x,y,z))
        return row

    outer = '46211b' if fox else 'efb377'
    rim = '381918' if fox else milk
    bands = [
        (outer, [(.002,-.112),(.32,-.108),(.65,-.088),(.88,-.056),(.97,-.032),(1,0)]),
        (rim, [(1,0),(.967,.036),(.88,.067),(.767,.081),(.72,.077)]),
        ('ffc19a' if fox else 'ff9b94', [(.72,.077),(.666,.061),(.58,.043)]),
        ('e98758' if fox else 'ee7280', [(.58,.043),(.413,.025),(.217,.015),(.002,.009)])
    ]
    for pigment, rings in bands:
        _pet_skin(ear, pigment, [contour(f, depth) for f,depth in rings])
    poly(ear, outer, contour(.002,-.112), [tuple(reversed(range(40)))])
    poly(ear, bands[-1][0], contour(.002,.009), [tuple(range(40))])
    if fox:
        for side in (-1,1):
            sweep(ear, milk, [
                (.014*side,.036,.10,.068), (.036*side,.1,.108,.039),
                (.057*side,.171,.082,0)
            ], n=10, flat=.62)
        sweep(ear, 'e86706', [(-s*.085,.021,.07,.071),(-s*.133,.11,.066,.053),
                               (-s*.119,.224,.027,0)], n=12)
        sweep(ear, 'e86706', [(s*.088,-.022,-.028,.091),(s*.147,.038,-.026,.072),
                               (s*.178,.149,-.07,0)], n=12)
    else:
        sweep(ear, milk, [(-s*.05,.008,.075,.06),(-s*.067,.095,.086,.031),
                          (-s*.076,.216,.066,0)], n=10)


def _pet_clover(head):
    # Three folded leaves with heart-shaped notches and a raised midrib.
    sweep(head, '407517', [(0,.287,.24,.019),(.008,.347,.272,.014),
                           (.004,.412,.245,.009)], n=8)
    for a in (1.32, 3.35, 5.94):
        def leaf(x,y,z):
            h = sin(a)*y + cos(a)*x
            return (.008 + cos(a)*y - sin(a)*x, .419+h, .288-.34*h+z)

        def blade(f, depth):
            ring = []
            for i in range(24):
                angle = -i*tau/24
                w = .069*f*cos(angle)*(1+.31*f*sin(angle))
                length = .081 + .079*f*sin(angle) - .025*max(0,f*sin(angle))**32
                ring.append(leaf(w, length, depth + .18*abs(w)))
            return ring
        rings = [blade(f,z) for f,z in [(.002,-.024),(.55,-.019),(.86,-.012),
                                        (1,0),(.89,.019),(.52,.03),(.002,.034)]]
        _pet_skin(head, '407517', rings[:4])
        _pet_skin(head, '63ac18', rings[3:])
        sweep(head, '99d135', [(*leaf(0,.004,.003),.009), (*leaf(0,.072,.037),.006),
                               (*leaf(0,.125,.028),0)], n=6)
    ell(head, '82b91c', (.008,.419,.297), (.029,.026,.022), n=10, m=7)


def _pet_brush(tail, coat, milk):
    # Sweep a pear-shaped brush along an arch. The two coats share a
    # scalloped border, with the cream tip bending back toward the rump.
    def point(a, t):
        r = sin(t*pi)**.83 * (.451-.186*t) + .08*(1-t)**8
        r *= 1 + .027*sin(a*5-t*4) + .013*cos(a*8+t)
        r += .021*max(0,cos(6*a-3*t+sin(a)))**3*exp(-((t-.49)/.19)**2)
        bend = atan2(-.19*pi*cos(t*pi)-.41*t, 1.055)
        return (-.026*sin(pi*t) - .182*t**3 + sin(a)*r,
                1.055*t - r*cos(a)*sin(bend) - .09*(1-t)**4,
                -.19*sin(pi*t) - .207*t*t - .06 + r*cos(a)*cos(bend))

    for tip in (False, True):
        rings = []
        count = 72
        for j in range(17):
            row = []
            for i in range(count):
                a = i*tau/count
                edge = .486 + .03*sin(8*a+.5*sin(4*a)) + .017*cos(4*a)
                t = edge + (.9998-edge)*j/16 if tip else edge*j/16
                row.append(point(a,t))
            rings.append(row)
        _pet_skin(tail, milk if tip else coat, rings)
        if tip:
            poly(tail, milk, rings[-1], [tuple(range(count))])
        else:
            poly(tail, coat, rings[0], [tuple(reversed(range(count)))])


def _pet_pom(tail, milk):
    # Sculpt little swept points directly into the puff, including its back.
    loops = []
    for j in range(21):
        if j in (0,20):
            loops.append([(0,.065+.252*(-1 if j==0 else 1),-.212)])
            continue
        v = pi*(j/20-.5)
        row = []
        for i in range(48):
            a = tau*i/48
            tuft = max(0,cos(8*a+.9*sin(3*a)-v))**2
            lift = tuft * exp(-((v-.47)/.38)**2)
            r = cos(v) * (1 + .021*sin(6*a+v*2) + .053*lift)
            row.append((.233*r*cos(a), .065+.252*sin(v)+.04*lift, -.212+.263*r*sin(a)))
        loops.append(row)
    surface(tail, milk, loops)


def _pet_leg(leg, s, hind, fox, coat, milk):
    offset = (.049 if fox else .037)*s if hind else 0
    stout = hind and not fox
    if hind:
        ell(leg, coat, (offset, -.135, .043),
            (.232,.312,.325) if stout else (.191,.236,.243), n=28,m=18)
    else:
        sweep(leg, coat, [(0,.142,-.137,.091),(0,.036,-.085,.152),
                          (0,-.099,-.045,.134),(0,-.247,.004,.098)], n=18)
    sock = '542b20' if fox else milk
    if not stout:
        loft(leg, sock, [
            (-.424,.096,.092,offset,.079), (-.355,.106,.107,offset,.047),
            (-.298,.106,.109,offset,.018), (-.228,.106,.108,offset,-.004),
            (-.162,.088,.084,offset,-.029), (-.135,.08,.074,offset,-.046)
        ], n=14)
    # A shallow sole keeps the paw planted, with a slight fan of toe tips.
    if stout: offset += .052*s
    z = .146 if stout else .11
    rz = .197 if stout else .132
    rx = .137 if stout else .114
    paw = '422018' if fox else milk
    loft(leg, paw, [
        (-.483,rx*.72,rz*.78,offset,z), (-.463,rx*.93,rz*.94,offset,z),
        (-.425,rx,rz,offset,z), (-.38,rx*.96,rz*.95,offset,z),
        (-.343,rx*.78,rz*.77,offset,z-.011), (-.313,0,0,offset,z-.028)
    ], n=16)
    for toe in (-1,0,1):
        ell(leg, paw, (offset + toe*rx*.49, -.419, z+rz*.75-.014*abs(toe)),
            (.048,.056,.064), n=10, m=7)


def pet(kind):
    fox = kind == 'fox'
    coat = 'e86805' if fox else 'dc9b63'
    milk = 'fff0d3'
    body = joint(None,'Body')
    chest = joint(body,'Chest',(0,.523,-.032))
    ell(chest, coat, (0,-.083,-.094), (.331,.346,.52) if fox else (.396,.403,.519),
        (-.181,0,0), n=28,m=18)
    # The throat and bib are one continuous surface with soft radial folds.
    rings=[]
    for j in range(25):
        v=pi*(j/24-.5)
        if j in (0,24):
            rings.append([(0,-.01+.305*sin(v),.266)])
            continue
        ring=[]
        for i in range(44):
            a=tau*i/44
            fold=cos(7*a+.48*sin(v))*cos(v)**2*(.048 if fox else .017)
            r=cos(v)*(1+fold)
            ring.append((.256*cos(a)*r,-.01+.296*sin(v)-.19*fold,.29+.296*sin(a)*r))
        rings.append(ring)
    surface(chest,milk,rings)
    for i in range(4):
        s = -1 if i%2 == 0 else 1
        hind = i < 2
        leg = joint(body,'Leg'+str(i),(.193*s,.483,-.331 if hind else .303))
        _pet_leg(leg,s,hind,fox,coat,milk)
    tail = joint(chest,'Tail',(0,.077,-.474))
    if fox:
        _pet_brush(tail,coat,milk)
    else:
        _pet_pom(tail, milk)
    head = joint(chest,'Head',(0,.386,.443) if fox else (0,.332,.465))
    eyes = joint(head,'Eyes',(0,.035,.306))
    _pet_head(head,eyes,fox,coat,milk)
    for side,s in [('L',-1),('R',1)]:
        ear = joint(head,'Ear'+side,(s*.212,.237,-.049))
        _pet_ear(ear,s,fox,milk)
    if not fox:
        _pet_clover(head)
