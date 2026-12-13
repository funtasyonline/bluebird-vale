"""Render the active version of the cast in a second scene. Run in background Blender."""
from pathlib import Path
import sys, argparse, bpy
from math import radians, tan
from mathutils import Vector
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
KINDS = ['rowan', 'fox', 'hare', 'slime']

def lightbox(studio):
    scene = bpy.data.scenes.new('Fairyland • Comparison')
    scene.frame_end = studio.frame_end
    scene.render.fps = studio.render.fps
    for kind in KINDS:
        scene.collection.children.link(studio.collection.children['Cast • '+kind])
    bpy.context.window.scene = scene
    scene.frame_set(1)
    def aim(data, origin, target):
        obj = bpy.data.objects.new(data.name, data)
        scene.collection.objects.link(obj)
        obj.location = origin
        obj.rotation_euler = (Vector(target)-Vector(origin)).to_track_quat('-Z','Y').to_euler()
        return obj
    camera = bpy.data.cameras.new('Lane • 24.5° orthographic')
    camera.type = 'ORTHO'
    camera.ortho_scale = 4.17
    point = Vector((-.016,-.56,.76))
    scene.camera = aim(camera, point + Vector((0,-10,10*tan(radians(24.5)))), point)
    ref = camera.background_images.new()
    ref.image = bpy.data.images.load(str(HERE/'refinement'/'target.webp'), check_existing=True)
    ref.image.pack()
    ref.display_depth = 'FRONT'
    ref.alpha = .5
    camera.show_background_images = False
    scene['Reference'] = 'Use the camera Background Images checkbox for the packed 50% target overlay.'
    for name, power, size, pos, tint in [
        ('Daylight through trees', 1580, 1.37, (-5.4,-2.7,6.8),(1,.88,.73)),
        ('Sky bounce', 172, 5., (4,-2,4), (.76,.87,1.)),
        ('Copper edge', 508, 2.6, (1.8,3.8,5.5),(1,.79,.54)),
        ('Face card', 82, 3., (-.4,-4,1.85),(1,.93,.84))]:
        data = bpy.data.lights.new(name, 'AREA')
        data.shape = 'DISK'
        data.size = size
        data.energy = power
        data.color = tint
        lamp=aim(data,pos,(0,0,.85))
        lamp.visible_glossy = name in ('Daylight through trees','Copper edge')
    scene.world = bpy.data.worlds.new('Pale sky')
    scene.world.color = (.28,.32,.46)
    scene.render.engine = 'CYCLES'
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.sample_clamp_indirect = 3
    scene.render.resolution_x, scene.render.resolution_y = 1600,1188
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - High Contrast'
    scene.view_settings.exposure = -.46
    ground = studio.objects['Sandstone'].copy()
    scene.collection.objects.link(ground)
    ground.name = 'Plain warm ground'
    ground.data = ground.data.copy()
    ground.data.materials[0] = ground.data.materials[0].copy()
    shader = next(n for n in ground.data.materials[0].node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    shader.inputs['Base Color'].default_value=(.46,.342,.226,1)
    return scene

def accelerate(scene):
    try:
        p = bpy.context.preferences.addons['cycles'].preferences
        p.compute_device_type = 'OPTIX'
        p.get_devices()
        if any(d.type=='OPTIX' for d in p.devices):
            for d in p.devices: d.use = d.type=='OPTIX'
            scene.cycles.device = 'GPU'
    except (TypeError, KeyError):
        pass

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('output',type=Path)
    ap.add_argument('--samples', type=int, default=16)
    ap.add_argument('--size', type=int, default=1200)
    ap.add_argument('--apply',nargs='+',choices=KINDS)
    ap.add_argument('--lane',action='store_true')
    ap.add_argument('--portrait',action='store_true')
    ap.add_argument('--save',action='store_true')
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    if not bpy.app.background or not bpy.data.filepath:
        raise RuntimeError('Open a copy of the original cast file in background Blender.')
    studio = bpy.data.scenes['Market • cast']
    if args.apply:
        from transfer import refine
        refine(studio,args.apply)
    scene = lightbox(studio)
    if args.lane:
        from courtyard import courtyard
        courtyard(scene)
        plane=scene.objects['Plain warm ground']
        plane.hide_render=plane.hide_viewport=True
    scene.cycles.samples = args.samples
    out = args.output.resolve()
    out.parent.mkdir(exist_ok=True,parents=True)
    scene.render.filepath = '//'+out.name
    if not args.portrait:
        scene.render.resolution_x,scene.render.resolution_y = args.size,round(args.size*297/400)
    if args.save:
        for area in bpy.context.screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.overlay.show_overlays = False
                view.shading.color_type = 'MATERIAL'
                view.region_3d.view_perspective = 'CAMERA'
        bpy.ops.wm.save_as_mainfile(filepath=str(out.with_suffix('.blend')),compress=True)
    if args.portrait:
        for kind in KINDS[1:]:
            scene.collection.children.unlink(studio.collection.children['Cast • '+kind])
        scene.camera.data.ortho_scale = 2.12
        scene.camera.location += Vector((-.50,.72,.17))
        scene.render.resolution_x,scene.render.resolution_y = round(args.size*.84),args.size
    accelerate(scene)
    scene.render.filepath = str(out)
    bpy.ops.render.render(write_still=True,scene=scene.name)

if __name__ == '__main__':
    main()
