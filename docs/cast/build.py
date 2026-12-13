"""Build from a clean background Blender process; see README.md next to this file."""
import sys
from pathlib import Path
from math import *
import bpy
from mathutils import Vector, Euler

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1]/'assets'/'cast'
def read_module(name):
    f = HERE/(name+'.py')
    exec(compile(f.read_text(encoding='utf8'),str(f),'exec'),globals())

def create(kind):
    highlights={}
    if kind=='rowan': highlights=rowan()
    elif kind=='slime': slime()
    else: pet(kind)
    parts=finish()
    glaze(kind,highlights)
    return parts

def export(kind):
    # An isolated factory scene keeps the user's open .blend untouched.
    for obj in bpy.context.selected_objects: obj.select_set(False)
    for obj in collection.objects: obj.select_set(True)
    OUT.mkdir(exist_ok=True,parents=True)
    path = str(OUT/(kind+'.glb'))
    bpy.context.view_layer.update()
    mesh = [o for o in collection.objects if o.type=='MESH']
    print('CAST',kind, sum(len(f.vertices)-2 for o in mesh for f in o.data.polygons),'triangles',len(mesh),'mesh nodes')
    # Blender 5.2 can emit solid white COLOR_0 when both the studio Wash
    # and the game Contact attribute are present. Export a single layer
    # on temporary mesh copies, keeping the original studio data intact.
    originals={}
    try:
        for obj in mesh:
            if 'Wash' in obj.data.color_attributes:
                originals[obj]=obj.data
                obj.data=obj.data.copy()
                colors=obj.data.color_attributes
                colors.remove(colors['Wash'])
        bpy.context.view_layer.update()
        bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_animations=False,
                                  export_vertex_color='NAME', export_vertex_color_name='Contact',
                                  export_yup=True,export_cameras=False,export_lights=False)
    finally:
        for obj,original in originals.items():
            copy=obj.data
            obj.data=original
            bpy.data.meshes.remove(copy)

def pose(parts,kind,base=False):
    def rotate(name,x=0,y=0,z=0):
        if name in parts: parts[name].rotation_euler=Euler((x,-z,y))
    if kind=='rowan':
        rotate('Head',-.158,.052)
        rotate('Chest',0,-.105)
        rotate('LegL',-.068,0,-.087)
        rotate('LegR',.068,0,.087)
        rotate('ArmL',.075,0,-.113)
        rotate('ArmR',-.118,0,.16)
        rotate('ElbowL',-.31)
        rotate('ElbowR',-.665)
        rotate('FootL',.068,-.33,.087)
        rotate('FootR',-.068,.21,-.087)
        if base:
            rotate('ArmR',.075,0,.113)
            rotate('ElbowR',-.31)
            hidden=('Armour','Ring','Doublet','BracerL','BracerR',
                    'BootL','BootR','BootCuffL','BootCuffR','Staff','GripR','GripL')
        else:
            hidden=('Ring','GripL','RestR','Shirt','CalfL','CalfR','SandalL','SandalR')
            for key in ('RestL','GripR'):
                parts[key].children[0].data.materials[0]=palette['Honey']
        for key in hidden:
            for piece in parts[key].children_recursive:
                piece.hide_render=piece.hide_viewport=True
    elif kind!='slime':
        rotate('Head',-.18,-.08)
        rotate('EarL',-.475 if kind=='hare' else -.2,0,.234 if kind=='hare' else .28)
        rotate('EarR',-.525 if kind=='hare' else -.28,0,-.201 if kind=='hare' else -.27)
        rotate('Tail',-.96,0,-.22)
    adjust_pose(parts,kind)
    if kind=='rowan' and base: parts['ElbowR'].delta_rotation_euler.x=0

def adjust_pose(parts,kind):
    # Delta channels keep all 192 frames of the turntable editable.
    if kind=='rowan':
        parts['Chest'].delta_rotation_euler.z=.10
        parts['Head'].delta_rotation_euler.z=.082
        parts['Head'].delta_rotation_euler.x=.008
        parts['FootL'].delta_rotation_euler.z=-.37
        parts['FootR'].delta_rotation_euler.z=.17
        parts['LegL'].delta_rotation_euler.y=.042
        parts['LegR'].delta_rotation_euler.y=-.042
        parts['ElbowR'].delta_rotation_euler.x=-.052
    elif kind=='slime':
        parts['Body'].delta_location=(-.118,.091,0)
        parts['Body'].delta_rotation_euler.z=-.09
    elif kind=='fox':
        parts['Body'].delta_location=(.079,-.018,0)
        parts['Head'].delta_rotation_euler.x=.072
        parts['Head'].delta_rotation_euler.z=-.056
        parts['EarL'].delta_rotation_euler.y=.11
    elif kind=='hare':
        parts['Body'].delta_location=(.004,.17,0)
        parts['Head'].delta_rotation_euler.z=.028
        parts['Head'].delta_rotation_euler.x=.127
        parts['EarL'].delta_rotation_euler.y=-.132
        parts['EarR'].delta_rotation_euler.y=.066
        parts['EarR'].delta_rotation_euler.x=-.105

def studio(s,aim,span,res):
    where = Vector(aim)
    def add(data,pos,point):
        obj = bpy.data.objects.new(data.name,data)
        s.collection.objects.link(obj)
        obj.location = Vector(pos)
        obj.rotation_euler = (Vector(point)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
        return obj
    cam = bpy.data.cameras.new('Portrait')
    cam.type='ORTHO'
    cam.ortho_scale=span
    s.camera=add(cam,where+Vector((0,-10,3.24)),where)
    for label,power,size,loc,tint in (
        ('Peach key',970,1.8,(-3.4,-3.2,6),(1,.85,.7)),
        ('Softbox',235,4.5,(4,-2,4),(.82,.89,1)),
        ('Sun rim',710,2.3,(-1,3,5),(1.,.74,.42)),
        ('Eyes',76,3,(0,-5,1),(1,.85,.72))):
        src=bpy.data.lights.new(label,'AREA')
        src.energy=power
        src.shape='DISK'
        src.size=size
        src.color=tint
        add(src,Vector(loc)+where,where)
    mat=material('b59c7d')
    ground=bpy.data.meshes.new('Backdrop')
    ground.from_pydata([(-100,-100,-.008),(100,-100,-.008),(100,100,-.008),(-100,100,-.008)],[],[(0,1,2,3)])
    ground.materials.append(mat)
    s.collection.objects.link(bpy.data.objects.new('Sandstone',ground))
    s.world=bpy.data.worlds.new('Overcast')
    s.world.color=(.36,.325,.32)
    s.render.engine='CYCLES'
    s.cycles.samples=24
    s.cycles.use_denoising=True
    s.cycles.max_bounces=4
    s.render.resolution_x,s.render.resolution_y=res
    s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG'
    s.view_settings.view_transform='AgX'
    s.view_settings.look='AgX - Very High Contrast'
    s.view_settings.exposure=-.54

def assemble(kinds, publish=False, base=False):
    # Separate glTF exports retain unprefixed joint and material names.
    actors={}
    for kind in kinds:
        start(kind)
        parts=create(kind)
        actors[kind]=parts
        if publish:
            paint_contact(collection)
            export(kind)
        studio_finishes()
        for o in collection.objects: o.name=kind.title()+' • '+o.name
        for key,m in palette.items(): m.name=kind.title()+' • '+m.name
        pose(parts,kind,base)
    return actors

def stage(actors):
    groups={
        'rowan':(-.52,.36,.684, .8),
        'fox':(.658,.36,.485,.78),
        'hare':(-1.435,-.43,.45,.72),
        'slime':(1.475,-1.02,.62,-.225)
    }
    for key,parts in actors.items():
        x,y,size,angle=groups[key]
        place(parts['Body'],x,y,size,angle)

def place(root,x,y,size,angle):
    root.scale=(size,)*3
    root.location=(x,y,0)
    root.rotation_euler.z=angle

def load_scripts():
    # The modules share the same pivot, material and collection registries.
    for file in ['geometry','hands','sandals','rowan','dew','pets','motion','shadows','finishes']:
        read_module(file)

def background():
    global scene
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target',type=Path,help='Directory for the preview and optional Blender scene')
    parser.add_argument('which',choices=['all','rowan','fox','hare','slime'])
    parser.add_argument('--export',action='store_true',help='Replace the selected game GLBs')
    parser.add_argument('--save',action='store_true',help='Save the staged Blender scene')
    parser.add_argument('--base',action='store_true',help='Show the unequipped traveler in the solo studio')
    parser.add_argument('--skip-render',action='store_true')
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    if not bpy.app.background:
        raise RuntimeError('Build in a separate Blender process with --background --factory-startup.')
    target=args.target.resolve()
    target.mkdir(parents=True,exist_ok=True)
    scene=bpy.context.scene
    scene.name='Market • cast'
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    load_scripts()
    which=args.which
    kinds=['rowan','fox','hare','slime'] if which=='all' else [which]
    actors=assemble(kinds,args.export,args.base and which=='rowan')
    if which=='all':
        stage(actors)
        animate(scene,actors)
        studio(scene,(0,0,.742),4.58,(1920,1080))
    else:
        place(actors[which]['Body'],0,0,1.,.73 if which=='rowan' else .58)
        if which=='rowan':
            scene.name='Rowan • Base' if args.base else 'Rowan • Diviner'
            if not args.base:
                sys.path.insert(0,str(HERE))
                from accessories import dress_diviner
                dress_diviner(scene,actors['rowan'])
            animate(scene,actors,unarmed=args.base)
        h={'rowan':2.66 if args.base else 2.84,'fox':1.78,'hare':1.99,'slime':1.03}[which]
        studio(scene,(0,0,h*.485),h*1.20,(850,960))
    scene.render.filepath=str(target/(which+'.png'))
    if args.save:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.overlay.show_overlays=False
                space.shading.color_type='MATERIAL'
                space.region_3d.view_perspective='CAMERA'
        title='Rowan and companions' if which=='all' else which
        scene.render.filepath='//'+which+'.png'
        bpy.ops.wm.save_as_mainfile(filepath=str(target/(title+'.blend')),compress=True)
    if not args.skip_render:
        bpy.ops.render.render(write_still=True)

if __name__=='__main__':
    background()
