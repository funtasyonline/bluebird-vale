"""Two class headpieces in the shared player's local Head coordinates."""
from math import cos, sin, tau, pi

import build as cast


def _edge(p, color, ring, radius):
    cast.sweep(p, color, [(*pt, radius) for pt in ring + ring[:1]],
               n=8, steps=1, axis=(0, 1, 0))


def diadem(p):
    # The brim lifts above the forehead. Two shallower waves let the edge
    # droop over the back while leaving the eyes visible in the field.
    def brim(radius, y):
        row = []
        for i in range(56):
            a = tau * i / 56
            r = radius * (1 + .027 * sin(3*a + .35))
            lift = radius * (.11 * sin(a) + .067 * sin(2*a - .35) - .025 * cos(3*a))
            row.append((-.022 + r*cos(a), y+lift, -.035 + .91*r*sin(a)))
        return row

    cast.surface(p, '44377c', [brim(r, y) for r, y in (
        (.413, .532), (.55, .511), (.687, .506), (.742, .511),
        (.751, .523), (.745, .542), (.676, .562), (.519, .605), (.432, .616))])
    _edge(p, 'Gold', brim(.749, .526), .013)
    _edge(p, '6555a8', brim(.681, .563), .008)

    # Collapsing fabric folds lean into the crook at the end. Rotate each
    # section around the curve to keep a soft, round point even from above.
    def crown(h, r, x, z, lean, fold=0):
        ring = []
        for i in range(48):
            a = tau*i/48
            ripple = fold * (.6*cos(5*a + .7) + .4*sin(9*a - .32))
            u, v = (r + ripple)*cos(a), (.96*r + ripple)*sin(a)
            ring.append((x + u*cos(lean), h + u*sin(lean) + .076*v, z + v))
        return ring

    cast.surface(p, '6555a8', [crown(*row) for row in (
        (.522, .515, -.023, -.024, 0), (.628, .531, -.022, -.019, 0),
        (.744, .463, -.018, -.009, .013, .009), (.786, .451, -.016, -.006, .044, .022),
        (.81, .433, -.017, -.006, .064, .019), (.834, .39, -.023, -.007, .069, .008),
        (.867, .388, -.029, -.008, .085, .013), (.946, .321, -.04, -.025, .128, .018),
        (1.035, .227, -.069, -.046, .279, .011), (1.104, .159, -.131, -.077, .688, .008),
        (1.142, .112, -.216, -.113, 1.217, .006), (1.14, .082, -.307, -.14, 1.747),
        (1.108, .063, -.399, -.16, 1.974), (1.061, .035, -.497, -.185, 2.062),
        (1.047, .009, -.548, -.207, 1.871))])
    cast.ell(p, 'Gold', (-.548, 1.047, -.207), (.035, .035, .035))
    sash = [crown(h, r, -.022, -.018, 0) for h, r in (
        (.598, .525), (.61, .548), (.639, .544), (.701, .511), (.731, .489), (.74, .461))]
    cast.surface(p, 'Linen', sash)
    for loop in (sash[1], sash[-2]):
        _edge(p, 'Gold', loop, .014)

    # A faceted gold star sets the stone slightly to one side of the face.
    a = -.48
    def mount(u, v, depth):
        return (-.022 + u*cos(a) + depth*sin(a), .706+v,
                -.018 - u*sin(a) + depth*cos(a))
    outline = [(sin(i*pi/4)*r, cos(i*pi/4)*r) for i, r in
               enumerate((.159, .068, .142, .068, .148, .068, .142, .068))]
    cast.surface(p, 'Gold', [[mount(u*k, v*k, d - .37*v*k) for u, v in outline]
                            for d, k in ((.472, .85), (.508, 1), (.527, .95), (.555, .44))])
    for shade, r, depth in [('Gilt', .068, .549), ('Jade', .053, .57)]:
        cast.ell(p, shade, mount(0, 0, depth), (r, 1.13*r, .025), (-.32, a, 0), n=20)
    cast.ell(p, 'Glint', mount(-.013, .022, .588), (.009, .011, .008))


def helm(p):
    # The blue steel skull and brass rim curve up over the forelocks.
    def ring(y, r):
        return [(r*cos(a), y + .112*r*sin(a), -.031 + .965*r*sin(a))
                for a in (tau*i/48 for i in range(48))]

    shell = [(.426, .495), (.486, .554), (.564, .563), (.637, .545),
             (.714, .512), (.798, .445), (.861, .369), (.91, .256),
             (.945, .145), (.952, .026)]
    cast.surface(p, '7899b6', [ring(*s) for s in shell])
    cast.surface(p, '314f74', [ring(*s) for s in (
        (.414, .517), (.423, .564), (.459, .567), (.533, .577), (.566, .564))])
    _edge(p, 'Gold', ring(.435, .565), .022)
    _edge(p, 'Gold', ring(.548, .575), .012)
    for i in range(12):
        a = tau*i/12
        cast.ell(p, 'Gold', (.576*cos(a), .488 + .064*sin(a), -.031 + .553*sin(a)),
                 (.021, .021, .021), n=10, m=6)
    for sign in (-1, 1):
        cast.sweep(p, '426588', [(sign*r, y, -.031, .016) for y, r in shell[2:]],
                   n=8, steps=2)
    # Crest rail travels over the whole crown. Its fore end meets a gilt boss.
    rail = [(0, y+.112*r, -.031+.965*r, w) for y, r, w in (
        (.468, .579, .056), (.557, .566, .058), (.688, .534, .049),
        (.818, .425, .048), (.918, .235, .052), (.949, 0, .056),
        (.918, -.235, .052), (.818, -.425, .045), (.688, -.534, .04), (.537, -.571, .034))]
    cast.sweep(p, 'Gold', rail, n=14, steps=4, axis=(1, 0, 0), flat=1.33)
    cast.ell(p, 'Gold', (0, .592, .544), (.089, .089, .032))
    cast.ell(p, 'a72731', (0, .592, .569), (.054, .054, .026))
    cast.loft(p, 'Antique', [(.951, .104, .148, 0, -.064),
                             (1.03, .079, .106, 0, -.064)])
    cast.loft(p, 'Gold', [(1.003, .087, .119, 0, -.064),
                          (1.043, .095, .132, 0, -.064)])
    # Three overlapping locks form a short, swept horsehair plume.
    for color, side in [('922033', 0), ('b52336', 1), ('c43338', -1)]:
        cast.sweep(p, color, [(side*x, y, z, r) for x, y, z, r in (
            (.025, 1.016, -.07, .034), (.059, 1.111, -.089, .084),
            (.083, 1.151, -.248, .101), (.084, 1.119, -.444, .095),
            (.06, 1.016, -.612, .063), (.032, .926 + .073*abs(side), -.72, 0))],
            n=14, steps=4, axis=(1, 0, 0), flat=.76)
