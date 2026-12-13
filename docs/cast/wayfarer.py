"""Blender build for the articulated pieces made from Rowan's Meshy sculpt."""
from pathlib import Path
import sys
import bpy
import bmesh
import numpy as np

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'assets'
PAINT = ASSETS / 'cast' / 'travelers' / 'wayfarer.webp'
sys.path.insert(0, str(HERE))
import build as cast


def painted(work, key, parent, lining):
    data = np.load(work / (key + '.npz'))
    verts, faces, uv = data['p'], data['f'], data['uv']
    verts = verts[:,[0,2,1]].copy()
    verts[:,1] *= -1
    mesh = bpy.data.meshes.new(key.title())
    mesh.from_pydata(verts.tolist(), [], faces.tolist())
    mesh.update()
    uv[:,1] = 1 - uv[:,1]
    mesh.uv_layers.new().data.foreach_set('uv', uv.flatten())
    # A single atlas is shared by the portrait and equipped pieces in Godot.
    # The special material name survives GLB import without duplicating it.
    name = 'WayfarerFace' if key == 'portrait' else 'WayfarerPaint'
    paint = bpy.data.materials.new(name)
    mesh.materials.append(paint)
    mesh.materials.append(cast.material(lining))
    if key == 'portrait':
        mesh.materials.append(cast.material('HairDeep'))
    bm = bmesh.new()
    bm.from_mesh(mesh)
    # Simplification can leave a folded pair of coincident triangles.
    # Remove both halves before adding a separate inside to each cut.
    seen, folds = {}, []
    for face in bm.faces:
        corners = frozenset(face.verts)
        if corners in seen:
            folds.extend((seen[corners], face))
        seen[corners] = face
        face.smooth = True
    if folds:
        bmesh.ops.delete(bm, geom=list(set(folds)), context='FACES')
    # Cap each boundary separately, with consistent winding. Straight
    # re-triangulation across the uneven rim can duplicate the outer shell.
    rim = [edge for edge in bm.edges if edge.is_boundary]
    while rim:
        first = rim[0]
        loop = set([first])
        todo = [first]
        while todo:
            for vertex in todo.pop().verts:
                for edge in vertex.link_edges:
                    if edge.is_boundary and edge not in loop:
                        loop.add(edge)
                        todo.append(edge)
        rim = [edge for edge in rim if edge not in loop]
        center = sum((e.verts[0].co + e.verts[1].co for e in loop), cast.Vector())/(2*len(loop))
        inner = bm.verts.new(center)
        for edge in loop:
            outer = edge.link_loops[0]
            side = bm.faces.new([outer.link_loop_next.vert,outer.vert,inner])
            # In Blender coordinates the nape is behind the ears (+Y).
            side.material_index = 2 if key=='portrait' and sum(v.co.y for v in edge.verts)>.004 else 1
    print(key, 'open edges after lining', sum(edge.is_boundary for edge in bm.edges))
    bm.to_mesh(mesh)
    bm.free()
    mesh.validate(verbose=True)
    mesh.update()
    obj = bpy.data.objects.new(key.title() + '_Paint',mesh)
    obj.parent = parent
    cast.collection.objects.link(obj)


def wood(grip):
    # GripR sits at the center of the curled fingers, along local Y.
    def turn(color, rings):
        cast.loft(grip, color, [(y,r,r,0,0) for y,r in rings], n=18)
    turn('Walnut',[(-.544,0),(-.523,.037),(-.40,.042),(-.17,.04),
                   (.165,.04),(.524,.049),(.57,.054),(.61,.042),(.613,0)])
    for y in (-.158,.13):
        turn('Cordovan',[(y,.04),(y+.006,.048),(y+.026,.048),(y+.031,.04)])
        turn('Antique',[(y+.008,.048),(y+.012,.049),(y+.018,.049),(y+.022,.048)])
    turn('Antique',[(.53,.048),(.543,.058),(.581,.06),(.596,.051)])
    turn('Gold',[(.54,.056),(.55,.062),(.583,.064),(.599,.052)])
    turn('Gold',[(-.624,0),(-.612,.033),(-.582,.052),(-.52,.058),(-.494,.049),(-.483,.04)])
    turn('Antique',[(-.53,.054),(-.521,.065),(-.5,.064),(-.496,.045)])
    turn('Gilt',[(-.519,.065),(-.515,.067),(-.51,.065)])
    cast.ell(grip,'Jade',(0,-.567,.048),(.022,.029,.012),n=12,m=8)


def suede(base):
    from math import cos, sin, tau
    def row(y, radius, fold=0):
        result = []
        for i in range(32):
            a = tau*i/32
            r = radius + fold*(.65*sin(3*a+y*8)+.35*cos(6*a-y*12))
            result.append((r*cos(a),y-.024*cos(a)+.005*sin(3*a),r*sin(a)*1.11))
        return result
    cast.surface(base,'Hide',[row(-.29,.124),row(-.258,.129),row(-.19,.148),row(-.1,.151)])
    cast.surface(base,'936343',[row(-.199,.153),row(-.187,.175,.003),
                 row(-.163,.179,.003),row(-.104,.166,.008),row(-.048,.171,.008),
                 row(.002,.174,.003),row(.016,.165),row(.017,.145)])
    cast.surface(base,'ab7447',[row(-.191,.168),row(-.183,.18),row(-.172,.181),row(-.165,.174)])
    cast.surface(base,'ab7447',[row(-.012,.167),row(-.004,.176,.002),row(.012,.173,.002),row(.017,.161)])
    cast.ell(base,'Gold',(0,-.135,.196),(.016,.016,.008),n=10,m=6)


def export(work, name, pivot, key, lining):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cast.scene = bpy.context.scene
    cast.start(name)
    cast.OUT = PAINT.parent if key == 'portrait' else ASSETS/'gear'/'models'
    base = cast.joint(None, pivot)
    if key == 'portrait':
        cast.joint(base, 'Eyes', (0,.216,.296))
    elif key == 'crown':
        wood(base)
    elif key == 'boot':
        # Conceal the independent ankle seam throughout the foot roll.
        cast.ell(base,'Hide',(0,.01,.01),(.132,.089,.153),n=22,m=10)
    elif key == 'cuff':
        # A closed return beneath the rolled suede rim and a soft leather ankle.
        cast.ell(base,'Hide',(0,-.41,.002),(.129,.07,.148),n=20,m=10)
        suede(base)
    cast.finish()
    if cast.pieces:
        cast.glaze('rowan',{})
        cast.paint_contact(cast.collection)
    painted(work,key,base,lining)
    cast.export(name)


def main(work):
    if not bpy.app.background:
        raise RuntimeError('Run the model build in background Blender.')
    cast.load_scripts()
    atlas = bpy.data.images.load(str(work/'paint.jpg'))
    atlas.scale(2048,2048)
    settings = bpy.context.scene.render.image_settings
    settings.file_format = 'WEBP'
    settings.color_mode = 'RGB'
    settings.quality = 96
    bpy.context.scene.view_settings.view_transform = 'Standard'
    atlas.save_render(str(PAINT))
    export(work, 'rowan_wayfarer', 'Head', 'portrait', 'Skin')
    export(work, 'wayfarer_staff', 'Jadewood', 'crown', 'Walnut')
    export(work, 'wayfarer_boot', 'WayfarerBoot', 'boot', 'Hide')
    export(work, 'wayfarer_cuff', 'WayfarerCuff', 'cuff', 'Hide')


if __name__ == '__main__':
    main(Path(sys.argv[sys.argv.index('--')+1]))
