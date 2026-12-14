"""Shared scale, modeling tools and paints for the Gion street models."""
from math import *
import random
import bpy
import bmesh
from mathutils import Vector
from contextlib import contextmanager

OAK, WOOD, DARK, HONEY = '945136', '673826', '402524', 'c67a41'
GOLD, IVORY, CLAY, JADE = 'd99b45', 'f4dfb4', 'b44d34', '28746c'
IRON, GLASS, STONE = '55535a', 'ffbf50', '95796a'


def linear(hex_color):
    values = bytes.fromhex(hex_color.lstrip('#'))
    return tuple(((v / 255 + .055) / 1.055) ** 2.4 for v in values) + (1.,)


def paint(key):
    if isinstance(key, bpy.types.Material):
        return key
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    nodes, link = m.node_tree.nodes, m.node_tree.links.new
    bsdf = nodes.get('Principled BSDF')
    base = linear(key)
    m.diffuse_color = base
    bsdf.inputs['Base Color'].default_value = base
    bsdf.inputs['Roughness'].default_value = .67
    if key == GLASS:
        bsdf.inputs['Emission Color'].default_value = (1, .38, .055, 1)
        bsdf.inputs['Emission Strength'].default_value = 1.9
    elif key in (GOLD, IRON, JADE):
        bsdf.inputs['Metallic'].default_value = .45 if key != JADE else .18
        bsdf.inputs['Roughness'].default_value = .31
    else:
        # Broader patches on limewash and clay, long strokes following the timbers.
        wood = key in (OAK, WOOD, HONEY, DARK)
        coord = nodes.new('ShaderNodeTexCoord')
        mapping = nodes.new('ShaderNodeVectorMath')
        mapping.operation = 'MULTIPLY'
        mapping.inputs[1].default_value = (3.5, 3.5, .32) if wood else (1, 1, 1)
        link(coord.outputs['Object'], mapping.inputs[0])
        noise = nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value = 3.3 if wood else 4.3
        noise.inputs['Detail'].default_value = 1.85
        noise.inputs['Distortion'].default_value = .24
        link(mapping.outputs[0], noise.inputs[0])
        ramp = nodes.new('ShaderNodeValToRGB')
        t = .43 if wood else .26
        for stop, f, p in zip(ramp.color_ramp.elements, [1-t, 1+t], [.28, .72]):
            stop.position = p
            stop.color = tuple(c*f for c in base[:3]) + (1.,)
        link(noise.outputs[0], ramp.inputs[0])
        link(ramp.outputs[0], bsdf.inputs['Base Color'])
        coord.location, mapping.location = (-1100, 300), (-900, 300)
        noise.location, ramp.location = (-700, 300), (-460, 300)
    return m


def link_object(data, name):
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def mesh(verts, faces, mat, bevel=0):
    data = bpy.data.meshes.new('Surface')
    data.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    ob = link_object(data, 'Carving')
    data.materials.append(paint(mat))
    if bevel > 0:
        edge = ob.modifiers.new('Worn edges', 'BEVEL')
        edge.width, edge.segments = bevel, 3
        edge.harden_normals = True
        edge.angle_limit = .45
        normal = ob.modifiers.new('Face normals', 'WEIGHTED_NORMAL')
        normal.keep_sharp = True
    return ob


def box(pos, size, mat, bevel=.025, rot=(0, 0, 0)):
    x, y, z = (v / 2 for v in size)
    pts = [(a,b,c) for c in (-z,z) for a,b in [(-x,-y),(x,-y),(x,y),(-x,y)]]
    faces = [(3,2,1,0),(4,5,6,7)] + [(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)]
    ob = mesh(pts, faces, mat, min(bevel, .92*min(x,y,z)))
    ob.location, ob.rotation_euler = pos, rot
    return ob


def rod(a, b, r, mat, r2=None, n=16, bevel=.008):
    axis = Vector(b) - Vector(a)
    h = axis.length * .5
    pts = [(s*cos(t*tau/n), s*sin(t*tau/n), z) for s,z in
           ((r,-h), (r if r2 is None else max(r2,.0001),h)) for t in range(n)]
    faces = [(i, (i+1)%n, (i+1)%n+n, i+n) for i in range(n)]
    ob = mesh(pts, faces + [tuple(range(n)), tuple(range(n,2*n))], mat, min(h*.8,bevel))
    ob.location = Vector(a) + axis*.5
    ob.rotation_euler = axis.to_track_quat('Z', 'Y').to_euler()
    for i in range(n):
        ob.data.polygons[i].use_smooth = n > 8
    return ob


def ball(pos, r, mat, rot=(0, 0, 0)):
    data = bpy.data.meshes.new('Round')
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=18, v_segments=12, radius=1)
    bm.to_mesh(data)
    bm.free()
    for f in data.polygons:
        f.use_smooth = True
    ob = link_object(data, 'Round')
    data.materials.append(paint(mat))
    ob.location, ob.rotation_euler = pos, rot
    ob.scale = (r,r,r) if isinstance(r,(float,int)) else r
    return ob


def ring(pos, r, t, mat, rot=(pi/2, 0, 0)):
    n, m = 32, 10
    pts, faces = [], []
    for i in range(n):
        u = tau*i/n
        for j in range(m):
            v = tau*j/m
            pts.append(((r+t*cos(v))*cos(u), (r+t*cos(v))*sin(u), t*sin(v)))
            a, b = i*m, ((i+1)%n)*m
            faces.append((a+j,b+j,b+(j+1)%m,a+(j+1)%m))
    ob = mesh(pts, faces, mat)
    for f in ob.data.polygons:
        f.use_smooth = True
    ob.location, ob.rotation_euler = pos, rot
    return ob


def panel(points, y, depth, mat, bevel=.01):
    n = len(points)
    pts = [(x,v,z) for v in (y-depth/2,y+depth/2) for x,z in points]
    faces = [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(pts, faces + [tuple(range(n)),tuple(range(n,2*n))], mat, bevel)


def tube(points, r, mat):
    path = bpy.data.curves.new('Bend', 'CURVE')
    path.dimensions = '3D'
    path.bevel_depth, path.bevel_resolution = r, 2
    path.use_fill_caps = True
    spline = path.splines.new('POLY')
    spline.points.add(len(points)-1)
    for p, xyz in zip(spline.points,points):
        p.co = (*xyz,1.)
    path.materials.append(paint(mat))
    return link_object(path, 'Bend')


@contextmanager
def group(name, pos=(0,0,0), angle=0, scale=1):
    parent = link_object(None, name)
    before = set(bpy.data.objects)
    yield parent
    for ob in set(bpy.data.objects)-before:
        if ob.parent is None:
            ob.parent = parent
    parent.location, parent.rotation_euler.z = pos, angle
    parent.scale = (scale,)*3 if isinstance(scale,(int,float)) else scale
