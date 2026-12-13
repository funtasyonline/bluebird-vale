"""Dew Slime. All features follow the surface as the body stretches."""

def _dew_glass(parent, color, profile, ratio, sides=64):
    """Revolve a cubic profile, retaining its rings for the inset face details."""
    from bisect import bisect_left
    rings = []
    for offset in range(0, len(profile)-1, 3):
        controls = profile[offset:offset+4]
        for i in range(0 if not offset else 1, 19):
            t = i / 18
            u = 1 - t
            weights = (u**3, 3*u*u*t, 3*u*t*t, t**3)
            y,r,x,z = [sum(w*c for w,c in zip(weights, values)) for values in zip(*controls)]
            rings.append((y,r,ratio*r,x,z))
    loft(parent, color, rings, n=sides)
    heights = [ring[0] for ring in rings]

    def front(x, y):
        j = min(len(rings)-1, max(1, bisect_left(heights, y)))
        t = (y-heights[j-1]) / (heights[j]-heights[j-1])
        _,w,d,cx,cz = [a + t*(b-a) for a,b in zip(rings[j-1],rings[j])]
        return cz + d*sqrt(max(0, 1-((x-cx)/w)**2))
    return front


def _dew_oval(parent, pigment, project, x, y, w, h, depth, curve=0, slope=0):
    # Conforming ovals avoid the straight edges of intersecting ellipsoids.
    v, f = [], []
    n = 28
    for j, r in enumerate((1,.95,.8,.56,.31)):
        for i in range(n):
            a = i*tau/n
            dx,dy = w*cos(a)*r, h*sin(a)*r
            v.append(project(x+dx, y+dy+slope*dx, depth+curve*sqrt(1-r*r)))
            k, q = j*n+i, j*n+(i+1)%n
            if j: f.append((k-n,q-n,q,k))
    center = len(v)
    v.append(project(x,y,depth+curve))
    for i in range(n):
        f.append((center-n+i,center-n+(i+1)%n,center))
    poly(parent,pigment,v,f)


def _dew_ribbon(parent, pigment, project, cross_section, count=32):
    vertices, faces = [], []
    for i in range(count+1):
        x,y,w = cross_section(i/count)
        for j in range(5):
            vertices.append(project(x,y+w*(j/4-.5)))
            k = i*5+j
            if i and j: faces.append((k-6,k-1,k,k-5))
    poly(parent, pigment, vertices, faces)


def _dew_drop(base):
    # Sink the meniscus into the raised crown and curl the tip to one side.
    front = _dew_glass(base, 'Droplet', [
        (.65,0,.078,-.015), (.66,.131,.081,-.015),
        (.729,.18,.085,-.011), (.814,.18,.085,-.011),
        (.933,.179,.085,-.011), (.975,.063,.105,-.021),
        (1.069,.017,.123,-.035), (1.090,.010,.127,-.036),
        (1.091,.006,.129,-.036), (1.091,0,.129,-.036)
    ], .952, 56)

    def rim(t):
        u = 2*t-1
        return .084+.131*u, .748+.033*u*u, .001+.009*(1-u*u)**.56
    def caustic(t):
        u = 2*t-1
        return .095+.12*u, .756+.034*u*u, .001+.016*(1-u*u)**.59
    def shine(t):
        return -.023+.106*t, .854+.164*t**1.46, .001+.029*sin(pi*t)**.66*(1.39-t)
    def glass(x,y,z=.003):
        return x,y,front(x,y)+z
    _dew_ribbon(base,'30f6db',glass,caustic)
    _dew_ribbon(base,'89ffed',lambda x,y: glass(x,y,.005),rim)
    _dew_ribbon(base,'Glint',glass,shine)


def slime():
    base = joint(None,'Body')
    front = _dew_glass(base,'Dew',[
        (0,.166,0,0), (0,.423,0,0), (.084,.558,0,0), (.274,.558,0,0),
        (.522,.558,0,0), (.739,.343,.022,-.017), (.739,.192,.058,-.015),
        (.739,.143,.062,-.015), (.776,.12,.075,-.015), (.776,0,.078,-.015)
    ], .904)
    _dew_drop(base)

    def glass(x,y,z=.003):
        return x,y,front(x,y)+z
    _dew_oval(base,'cbfff3',glass,-.195,.602,.048,.012,.002,slope=.32)

    eye_y = .498
    eyes = joint(base,'Eyes',(0,eye_y,.396))
    for side in (-1,1):
        ex = side*.171
        def lens(x,y,z):
            return x,y-eye_y,front(x,y)+z-.396
        _dew_oval(eyes,'Ink',lens,ex,eye_y,.047,.073,.002,.025)
        _dew_oval(eyes,'Glint',lens,ex-.011,eye_y+.027,.011,.015,.027,.003)
        _dew_oval(base,'bcba8a',glass,side*.283,.348,.017,.01,.001)
        _dew_oval(base,'94c89d',glass,side*.317,.348,.008,.006,.001)

    # The lower arc and the tongue share a boundary around the smile.
    def lip(u):
        return .226+.124*(1-sqrt(1-u*u))
    def mouth(t):
        u = sin((t-.5)*pi)
        top = .344+.019*u*u-.0128*(1-sqrt(1-u**24))
        return u*.109, (top+lip(u))*.5, top-lip(u)
    def tongue(t):
        u = sin((t-.5)*pi)
        h = .001+.062*sqrt(1-u*u)*(1-.4*u*u)
        return u*.071, lip(u*.651)+.002+h*.5, h
    # Clearance for triangles simplified by the live portrait's mesh LOD.
    _dew_ribbon(base,'411625',lambda x,y: glass(x,y,.008),mouth)
    _dew_ribbon(base,'ff6468',lambda x,y: glass(x,y,.013),tongue)
