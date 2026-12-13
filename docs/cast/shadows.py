"""Bake short-range contact shadows into the cast's glTF vertex colors."""
from math import cos, sin, sqrt, tau

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def _contact_tree(objects):
    points, triangles = [], []
    for obj in objects:
        mesh, transform = obj.data, obj.matrix_world
        offset = len(points)
        points.extend(transform @ v.co for v in mesh.vertices)
        triangles.extend(tuple(offset + i for i in face.vertices) for face in mesh.loop_triangles)
    return BVHTree.FromPolygons(points, triangles, all_triangles=True)


def _contact_samples(count, phase):
    # A cosine-weighted spiral over a hemisphere. Rotate it between adjacent
    # vertices so small folds don't receive the same sampling error throughout.
    directions = []
    for i in range(count):
        u = (i + .5) / count
        angle = (i * .61803398875 + phase) * tau
        directions.append(Vector((sqrt(u) * cos(angle), sqrt(u) * sin(angle), sqrt(1 - u))))
    return directions


def _contact_values(obj, tree, directions):
    radius = .15
    mesh, transform = obj.data, obj.matrix_world
    normals = transform.to_3x3().inverted().transposed()
    values = []
    for vertex in mesh.vertices:
        normal = (normals @ vertex.normal).normalized()
        origin = transform @ vertex.co + normal * .0015
        frame = normal.to_track_quat('Z', 'Y')
        blocked = 0.
        samples = directions[vertex.index % len(directions)]
        for sample in samples:
            ray = frame @ sample
            _, face_normal, _, distance = tree.ray_cast(origin, ray, radius)
            if distance is not None:
                # A ray leaving an overlapping solid starts under its surface.
                # Don't darken protruding details like irises and boot buckles.
                weight = .28 if face_normal.dot(ray) > 0 else 1.
                blocked += weight * (1 - distance / radius)
        values.append(max(.4, 1. - 1.05 * blocked / len(samples)))

    # One light smoothing pass along actual mesh edges keeps the contact
    # narrow and prevents bleeding between intersecting locks of hair.
    total, degree = [0.] * len(values), [0] * len(values)
    for edge in mesh.edges:
        a, b = edge.vertices
        total[a] += values[b]
        total[b] += values[a]
        degree[a] += 1
        degree[b] += 1
    return [v + .32 * (s / n - v) if n else v for v, s, n in zip(values, total, degree)]


def paint_contact(collection):
    """Run in the rest pose after finish(), before posing or exporting."""
    bpy.context.view_layer.update()
    objects = [obj for obj in collection.objects if obj.type == 'MESH']
    # Equipment receives shadows, but unequipping it must reveal clean cloth,
    # hands and skin. The cast groups each accessory under its own pivot.
    # Each hand has two mutually exclusive sculpts. Isolate them during baking.
    options = {'Staff','Ring','Armour','GripL','GripR','RestL','RestR',
               'Doublet','BootL','BootR','BootCuffL','BootCuffR','BracerL','BracerR'}
    body = [o for o in objects if not o.parent or o.parent.name not in options]
    bare = _contact_tree(body)
    directions = [_contact_samples(32, i / 7) for i in range(7)]
    for obj in objects:
        tree = bare if obj in body else _contact_tree([obj])
        values = _contact_values(obj, tree, directions)
        colors = obj.data.color_attributes
        layer = colors.get('Contact') or colors.new(name='Contact', type='FLOAT_COLOR', domain='POINT')
        wash = colors.get('Wash')
        layer.data.foreach_set('color', [c for i,v in enumerate(values)
            for c in (v, v*wash.data[i].color[1], v*wash.data[i].color[2], wash.data[i].color[3])] if wash
            else [c for v in values for c in (v,v,v,1.)])
