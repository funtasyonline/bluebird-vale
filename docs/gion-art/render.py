"""Render a horizontal strip of orthographic Gion buildings with Blender 5.2."""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from studio import *
import numpy as np

# Four columns in each sheet. Angles show the side nearest the street.
ROWS = {
    "homes": [("leaf", 20), ("rose", 17), ("moss", 14), ("acorn", 23)],
    "square": [("council", 10), ("deli", 19), ("healer", 17), ("wares", 6)],
    "market": [("butcher", -24), ("farm", -34), ("tailor", -26), ("tavern", -20)],
    "craft": [("carpenter", -31), ("armorer", -33), ("fish", 29), ("willow", 17)]
}
ELEVATION = radians(23)


def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.compression = 80
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.transparent_max_bounces = 4
    prefs = bpy.context.preferences.addons['cycles'].preferences
    if 'OPTIX' in [item[0] for item in prefs.get_device_types(bpy.context)]:
        prefs.compute_device_type = 'OPTIX'
        prefs.get_devices()
        for device in prefs.devices:
            device.use = device.type == 'OPTIX'
        if any(device.use for device in prefs.devices):
            scene.cycles.device = 'GPU'
    scene.world = bpy.data.worlds.new('Spring sky')
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.32,.37,.48,1)
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    scene.view_settings.exposure = -.48
    # Parallel lights keep identical exposure across all four models.
    for name, vector, color, energy, angle in [
        ('Morning', (-5,-6,11), (1,.87,.71), 5.6, 21),
        ('Sky', (8,-6,7), (.78,.87,1), 1.8, 38),
        ('Roof rim', (3,6,8), (1,.77,.56), 3.6, 24),
        ('Bounce', (0,-7,1), (1,.86,.72), 1.28, 48),
    ]:
        data = bpy.data.lights.new(name, 'SUN')
        data.energy, data.color, data.angle = energy, color, radians(angle)
        ob = link_object(data, name)
        ob.location = vector
        ob.rotation_euler = (-Vector(vector)).to_track_quat('-Z','Y').to_euler()
    cam = bpy.data.cameras.new("Gion")
    cam.type = 'ORTHO'
    cam.ortho_scale = 4
    scene.camera = link_object(cam, 'Street view')
    scene.camera.location = (0, -20*cos(ELEVATION), 20*sin(ELEVATION))
    scene.camera.rotation_euler = (pi/2-ELEVATION, 0, 0)
    return scene


def bounds(objects):
    # Fit to vertices, including the sign bracket, crooked chimneys and gable tips.
    bpy.context.view_layer.update()
    up = Vector((0, sin(ELEVATION), cos(ELEVATION)))
    start, end = np.full(2, 1e6), np.full(2, -1e6)
    for ob in objects:
        if ob.type != 'MESH':
            continue
        v = np.empty(len(ob.data.vertices)*3, np.float32)
        ob.data.vertices.foreach_get('co',v)
        m = np.array(ob.matrix_world, np.float32)
        p = v.reshape(-1,3) @ m[:3,:3].T + m[:3,3]
        screen = np.stack([p[:,0],p @ up], axis=1)
        start = np.minimum(start, screen.min(axis=0))
        end = np.maximum(end, screen.max(axis=0))
    return start,end


def place(kind, degrees, col):
    random.seed(kind)
    before = set(bpy.data.objects)
    with group(kind, angle=radians(degrees)) as root:
        if kind == 'council':
            import council
            council.council()
        else:
            import houses
            houses.build(kind)
    lo,hi = bounds(set(bpy.data.objects)-before)
    scale = min(.936/(hi[0]-lo[0]), 1.09/(hi[1]-lo[1]))
    root.scale = (scale,)*3
    # 768 x 896 cells. Each modeled footprint ends 32 pixels above its cell edge.
    lift = (-448+32)/768 - lo[1]*scale
    depth = (col%2)*1.6
    root.location = (col-1.5-(lo[0]+hi[0])*scale/2,
                     lift*sin(ELEVATION)+depth*cos(ELEVATION),
                     lift*cos(ELEVATION)-depth*sin(ELEVATION))
    print(kind, 'size', (hi-lo)*scale*768, 'model scale', scale, 'origin', root.location.x-col+1.5,flush=True)


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--')+1:]
    row = args[0]
    scene = setup()
    for col, (kind, angle) in enumerate(ROWS[row]):
        place(kind, angle, col)
    scene.render.resolution_x, scene.render.resolution_y = 3072, 896
    preview = len(args) > 1
    folder = HERE.parents[1] / ('.godot/gion-style' if preview else 'assets/gion')
    folder.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(folder / (row+'.png'))
    scene.render.resolution_percentage = 50 if preview else 100
    scene.cycles.samples = 6 if preview else 24
    if 'save' in args:
        bpy.ops.wm.save_as_mainfile(filepath=str(folder / (row+'.blend')),compress=True)
    bpy.ops.render.render(write_still=True)
