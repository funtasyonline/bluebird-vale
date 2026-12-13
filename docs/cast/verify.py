"""Compare the current Blender cast, including the turntable, to the preserved original."""
from pathlib import Path
import bpy

HERE = Path(__file__).resolve().parent
KINDS = ('rowan', 'fox', 'hare', 'slime')

def capture():
    studio = bpy.data.scenes['Market • cast']
    rig = {}
    for kind in KINDS:
        for obj in studio.collection.children['Cast • '+kind].objects:
            action = obj.animation_data and obj.animation_data.action
            rig[obj.name] = (obj.type, obj.parent and obj.parent.name,
                             obj.hide_render, obj.hide_viewport, action and action.name)
    curves = {}
    for action in bpy.data.actions:
        for layer in action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for f in bag.fcurves:
                        key = action.name, layer.name, bag.slot_handle, f.data_path, f.array_index
                        curves[key] = tuple((tuple(p.co), p.interpolation) for p in f.keyframe_points)
    return rig, curves

def main():
    if not bpy.app.background:
        raise RuntimeError('Use background Blender to keep the open workshop intact.')
    subject = bpy.data.filepath
    history = HERE/'refinement'/'00-original.blend'
    bpy.ops.wm.open_mainfile(filepath=str(history), load_ui=False)
    rig, curves = capture()
    bpy.ops.wm.open_mainfile(filepath=subject, load_ui=False)
    revised, animation = capture()
    assert revised == rig, 'Changed pivot hierarchy, visibility or animation binding'
    assert curves and animation == curves, 'Changed motion curves'
    scene = bpy.data.scenes['Fairyland • Comparison']
    assert scene.camera.data.type == 'ORTHO'
    assert scene.camera.data.background_images[0].image.packed_file
    assert scene.render.engine == 'CYCLES'
    assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1,192,24)
    for kind in KINDS:
        collection = 'Cast • '+kind
        assert scene.collection.children[collection] == bpy.data.scenes['Market • cast'].collection.children[collection]
    styles = {m['Finish'] for o in scene.objects if o.type == 'MESH'
              for m in o.data.materials if m and 'Finish' in m}
    assert {'Skin','Hair','Cloth','Leather','Gold','Wood','Gemstone','Fur','Slime'} <= styles
    bpy.context.window.scene = scene
    def positions(frame):
        scene.frame_set(frame)
        return {k: scene.objects[k.title()+' • Body'].matrix_world.to_3x3().col[0].copy() for k in KINDS}
    start, reverse, loop = map(positions, (1,97,193))
    for k in KINDS:
        assert start[k].dot(reverse[k]) < 0 and (start[k]-loop[k]).length < .0001, k
    print('Verified',len(rig),'objects,',len(curves),'curves,',len(styles),'finishes, both scenes and 192-frame loop')

if __name__ == '__main__':
    main()
