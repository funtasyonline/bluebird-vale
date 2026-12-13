"""Build the modular playable heads and a separate, editable Blender studio."""
import argparse
from pathlib import Path
import sys

import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build as cast


def sculpt(name):
    cast.start(name)
    tones = cast.HAIR_TONES[name]
    channels = ('Hair','HairShade','HairDeep','HairLight','HairRidge')
    cast.swatches.update(dict(zip(channels, tones)))
    head = cast.joint(None,'Head')
    marks = cast.portrait(head,name)
    cast.finish()
    warmth={'Elias':.06,'Faye':.39,'Lucee':.28,'Hazel':.42,'Tarano':.52,
            'Kale':.56,'Rose':.47,'Kilroy':.8}.get(name,.87)
    cast.glaze('rowan',marks,hair_warmth=warmth)
    return head


def rename_parts(name):
    # Clear the canonical names for the next independent Godot export.
    for obj in cast.collection.objects:
        obj.name = name+' • '+obj.name
        if obj.data:
            obj.data.name = obj.name
    for mat in cast.palette.values():
        mat.name = name+' • '+mat.name


def pose_in_row(body,index):
    # Rows correspond to the race and model order on the character screen.
    row,col=divmod(index,4)
    body.location=((col-1.5)*2.13,(1-row)*2.62,(2-row)*2.50)
    body.rotation_euler.z=(.42,.19,-.21,-.47)[col]


def dress(master,head,name,index):
    # Linked body geometry and independent joints for posing each traveler.
    original=master['Body']
    copies={}
    def duplicate(obj,parent):
        if obj==master['Head']:
            return
        part=obj.copy()
        part.name=obj.name.replace('Rowan • ',name+' • ')
        cast.collection.objects.link(part)
        part.parent=parent
        copies[obj]=part
        for child in obj.children:
            duplicate(child,part)
    duplicate(original,None)
    body=copies[original]
    head.parent=copies[master['Chest']]
    head.matrix_basis=master['Head'].matrix_basis
    head.delta_rotation_euler=master['Head'].delta_rotation_euler
    is_elf=name in cast.ELVES
    short=name in cast.DWARVES
    female=name in cast.WOMEN
    width=(1.12 if short else .94 if is_elf else 1.)*(.89 if female else 1.)
    depth=(1.06 if short else 1.)*(.95 if female else 1.)
    body.scale=(width,depth,.88 if short else 1.)
    head.scale=((1.09 if short else .98 if is_elf else 1.)/width,1./depth,1.12 if short else 1.)
    pose_in_row(body,index)


def arrange(master):
    pose_in_row(master['Body'],0)
    scene=cast.scene
    cast.studio(scene,(0,0,3.75),9.46,(1800,1800))
    terraces(scene.objects['Sandstone'])
    for obj in scene.objects:
        if obj.type=='LIGHT':
            obj.location=(obj.location-cast.Vector((0,0,3.75)))*2.2+cast.Vector((0,0,3.75))
            obj.data.energy*=4.84
            obj.data.size*=2.4
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                frame_view(area.spaces.active,scene.camera)


def terraces(ground):
    # A continuous sweep catches the shadows behind each row, including
    # the two rises that are seen straight on in the studio camera.
    profile=[(-30,-.008)]
    for tier in range(3):
        for i in range(17):
            t=i/16
            rise=t*t*(3.-2.*t)
            profile.append(((tier-1)*2.62+.58+1.29*t,2.5*(tier+rise)-.008))
    profile.append((30,7.492))
    vertices=[(x,y,z) for y,z in profile for x in (-20,20)]
    quads=[(i,i+1,i+3,i+2) for i in range(0,len(vertices)-2,2)]
    mesh=ground.data
    mesh.clear_geometry()
    mesh.from_pydata(vertices,[],quads,shade_flat=False)
    mesh.update()


def frame_view(space,camera):
    def choose(o,prop,value):
        if value in [item.identifier for item in o.bl_rna.properties[prop].enum_items]:
            setattr(o,prop,value)
    space.camera=camera
    space.overlay.show_overlays=False
    choose(space.region_3d,'view_perspective','CAMERA')
    choose(space.shading,'color_type','MATERIAL')
    region=space.region_3d
    region.view_location=(0.,0.,3.75)
    region.view_rotation=camera.rotation_euler.to_quaternion()
    region.view_distance=space.lens*22.6/72
    region.view_camera_zoom=-6.


def main():
    if not bpy.app.background:
        raise RuntimeError('Use a separate background process with factory settings.')
    cast.load_scripts()
    cast.read_module('portraits')
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--only', nargs='+',choices=list(cast.HAIR_TONES))
    parser.add_argument('--studio', type=Path)
    parser.add_argument('--export',action='store_true')
    args = parser.parse_args(sys.argv[sys.argv.index('--')+1:])
    if args.studio and args.only:
        parser.error('The studio needs the whole cast.')
    if not args.studio and not args.export:
        parser.error('Choose --studio or --export.')
    cast.scene=bpy.context.scene
    for obj in list(cast.scene.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    cast.OUT=cast.OUT/'travelers'
    cast.scene.name='Vale • Travelers'
    if args.studio:
        master=cast.assemble(['rowan'],base=True)['rowan']
    for index,name in enumerate(args.only or cast.HAIR_TONES,1):
        head=sculpt(name)
        if args.export:
            cast.paint_contact(cast.collection)
            cast.export(name.lower())
        if args.studio:
            cast.studio_finishes()
        rename_parts(name)
        if args.studio:
            dress(master,head,name,index)
    if args.studio:
        arrange(master)
        args.studio.parent.mkdir(parents=True,exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(args.studio.resolve()),compress=True)


if __name__=='__main__':
    main()
