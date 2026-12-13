"""Geometry for the market cast. Model points are in Godot axes (+Y up, +Z forward)."""
import bpy
from math import *
from mathutils import Vector, Euler, Matrix
from collections import defaultdict

# The swatch names double as dye channels when loaded in Figure.
swatches = {
    'Skin': 'f8b581', 'SkinGrip':'df9059', 'SkinBlush': 'ec8065', 'Hair': '823b23', 'HairShade': '60251a',
    'HairDeep': '3e1713', 'HairLight': 'a74b25', 'HairGlint': 'cb6a34', 'HairRidge':'a65430',
    'Walnut':'633721', 'SkinLid':'d18362', 'SkinLip':'de775b',
    'Trim': '145338', 'TrimLight': '18a278', 'TrimShade': '063426',
    'Gold': 'd9a139', 'Gilt': 'ffe390', 'Antique': '915520',
    'Jade': '049777', 'Ink': '241728', 'Glint': 'fffdfa',
    'Honey': '904a23', 'Hide': '5c351f', 'Cordovan': '46251b', 'Sole': '321d20',
    'Linen': 'ead8b1', 'Cream': 'd3b881', 'Seam': 'a77e58',
    'Dew': '11b198', 'Droplet': '31d5c7'
}

def linear(channel):
    c = channel / 255.
    return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4

def color(code):
    return tuple(linear(int(code[i:i+2],16)) for i in range(0,6,2)) + (1.,)

def material(key):
    if key in palette:
        return palette[key]
    code = swatches.get(key,key).lstrip('#').lower()
    tint = color(code)
    name = key if key in swatches else 'Pigment_' + code
    m = bpy.data.materials.new(name)
    if not m.node_tree:
        m.use_nodes = True
    bs = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    m.diffuse_color = tint
    bs.inputs['Base Color'].default_value = tint
    if key in ('Gold','Gilt','Antique'):
        rough,metal = .32,.48
    elif key in ('Glint','Jade','Ink','Dew','Droplet') or max(tint[:3]) < .029:
        rough,metal = (.155 if key in ('Jade','Droplet') else .255),.1
    elif key in ('Hair','HairLight','HairShade','HairDeep','HairGlint','Honey','Hide','Cordovan'):
        rough,metal = .5,0
    else:
        rough,metal = .68,0
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Metallic'].default_value = metal
    if key in ('Glint','Jade','Droplet'):
        bs.inputs['Emission Color'].default_value = tint
        bs.inputs['Emission Strength'].default_value = .75 if key=='Glint' else .18
    palette[key] = m
    return m

def xyz(p):
    return (p[0],-p[2],p[1])

def joint(parent, name, pos=(0,0,0)):
    pivot = bpy.data.objects.new(prefix + name, None)
    collection.objects.link(pivot)
    pivot.parent = parent
    pivot.location = xyz(pos)
    pivot.empty_display_size = .035
    pivots[name] = pivot
    return pivot

def poly(parent, color, verts, faces):
    if parent not in pieces:
        pieces[parent] = ([],[],[],{})
    v,f,indices,mats = pieces[parent]
    idx = mats.setdefault(color,len(mats))
    off = len(v)
    v.extend(xyz(p) for p in verts)
    for face in faces:
        f.append(tuple(i+off for i in face))
        indices.append(idx)

def finish():
    for pivot,(verts,faces,indices,mats) in pieces.items():
        name = pivot.name + '_Art'
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts, [], faces)
        for key in mats:
            mesh.materials.append(material(key))
        mesh.polygons.foreach_set('material_index',indices)
        mesh.polygons.foreach_set('use_smooth',[len(f) < 6 for f in faces])
        mesh.update()
        obj = bpy.data.objects.new(name,mesh)
        obj.parent = pivot
        collection.objects.link(obj)
    return pivots.copy()

def surface(parent, col, loops):
    # Each horizontal loop runs clockwise as seen from its top.
    v, f, prev = [], [], []
    for ring in loops:
        now = list(range(len(v),len(v)+len(ring)))
        v.extend(ring)
        if not prev:
            if len(now)>2: f.append(now)
        else:
            for i in range(max(len(prev),len(now))):
                a,b = i-1,i
                if len(now)==1: f.append((prev[a],now[0],prev[b]))
                elif len(prev)==1: f.append((prev[0],now[a],now[b]))
                else: f.append((prev[a],now[a],now[b],prev[b]))
        prev = now
    if len(prev)>2: f.append(prev[::-1])
    poly(parent,col,v,f)

def ell(parent, color, center_xyz, radii_xyz, rot=(0,0,0), n=16, m=10):
    origin = Vector(center_xyz)
    xf = Euler(rot).to_matrix() @ Matrix.Diagonal(Vector(radii_xyz))
    loops = [[origin - xf.col[1]]]
    for j in range(1,m):
        phi = pi*(j/m-.5)
        loops.append([origin + xf @ Vector((cos(a*tau/n)*cos(phi),sin(phi),sin(a*tau/n)*cos(phi))) for a in range(n)])
    loops.append([origin + xf.col[1]])
    surface(parent,color,loops)

def loft(parent, color, rings, n=20):
    surface(parent,color,[[(x + cos(i*tau/n)*rx,y,z + sin(i*tau/n)*rz) for i in range(n)]
                          if rx > 0 and rz > 0 else [(x,y,z)] for y,rx,rz,x,z in rings])

def spline(data, steps):
    points = [Vector(p) for p in data]
    out = []
    for i in range(len(points)-1):
        a,b,c,d = points[max(i-1,0)],points[i],points[i+1],points[min(i+2,len(points)-1)]
        for j in range(steps):
            t = j/steps
            out.append(.5*(2*b + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (3*(b-c)+d-a)*t*t*t))
    return out+[points[-1]]

def sweep(parent, color, points, n=12, steps=3, flat=1., axis=(0,0,1)):
    pts = spline(points,steps)
    loops = []
    old = None
    for i,p in enumerate(pts):
        pos = p.xyz
        t = (pts[min(len(pts)-1,i+1)].xyz - pts[max(0,i-1)].xyz).normalized()
        u = t.cross(Vector(axis))
        if u.length < .015: u = t.orthogonal()
        u.normalize()
        if old is not None and u.dot(old)<0: u.negate()
        old = u
        v = u.cross(t)*flat
        if p[3]<=0 and i in (0,len(pts)-1): loops.append([pos])
        else: loops.append([pos+max(.0001,p[3])*(u*cos(j*tau/n)+v*sin(j*tau/n)) for j in range(n)])
    surface(parent,color,loops)

def start(kind, prefix_name=''):
    global collection, pieces, palette, pivots, prefix
    prefix = prefix_name
    collection = bpy.data.collections.new('Cast • '+kind)
    scene.collection.children.link(collection)
    pieces,pivots,palette = {},{},{}
