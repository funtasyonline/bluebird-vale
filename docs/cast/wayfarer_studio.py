"""Assemble the shipped GLBs in a non-destructive fitting studio in Blender."""
import sys
from pathlib import Path
import bpy
from mathutils import Euler

HERE = Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from wayfarer import cast, PAINT, ASSETS
from travelers import frame_view


def load(path, group, anchor=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    created = set(bpy.data.objects)-before
    for obj in created:
        for previous in list(obj.users_collection):
            previous.objects.unlink(obj)
        group.objects.link(obj)
        if obj.parent is None and anchor:
            obj.parent = anchor
    return {obj.name:obj for obj in created}


def main(path):
    if not bpy.app.background:
        raise RuntimeError('Assemble in background Blender.')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cast.load_scripts()
    scene = cast.scene = bpy.context.scene
    scene.name = 'Rowan • Wayfarer'
    cast.start('Rowan')
    controls = cast.joint(None,'Rowan • Outfit')
    controls.empty_display_size = .28
    controls.empty_display_type = 'CIRCLE'

    def group(name):
        layer = bpy.data.collections.new(name)
        scene.collection.children.link(layer)
        return layer

    def follows(obj, rule):
        for key in ('hide_viewport','hide_render'):
            driver = obj.driver_add(key).driver
            for toggle in ['tunic','boots','gloves','staff']:
                if toggle not in rule:
                    continue
                variable = driver.variables.new()
                variable.name = toggle
                variable.type = 'SINGLE_PROP'
                variable.targets[0].id = controls
                variable.targets[0].data_path = '["'+toggle+'"]'
            driver.expression = rule

    def layer(pivot, rule):
        for part in pivot.children_recursive:
            if part.type == 'MESH':
                follows(part,rule)

    for toggle in ['tunic','boots','gloves','staff']:
        controls[toggle] = True
        controls.id_properties_ui(toggle).update(description='Show the Wayfarer '+toggle)
    body_group = group('Base • linen, sandals and joints')
    rig = load(ASSETS/'cast'/'rowan.glb', body_group, controls)
    old = rig['Head']
    socket = old.matrix_basis.copy()
    for key in ['Head','Doublet','Armour','BootL','BootR','BootCuffL','BootCuffR',
                'BracerL','BracerR','Staff','Ring','GripL']:
        for part in list(rig[key].children_recursive)[::-1]+[rig[key]]:
            bpy.data.objects.remove(part,do_unlink=True)
    portrait = load(PAINT.with_name('rowan_wayfarer.glb'),group('Rowan • portrait'),rig['Chest'])
    rig['Head'] = portrait['Head']
    rig['Head'].matrix_basis = socket
    layer(rig['Shirt'],'tunic')
    for side in 'LR':
        for name in ('Calf','Sandal'):
            layer(rig[name+side],'boots')
    for slot, parts in {
        'tunic':[('tunic','Chest'),('sleeve','ArmL'),('sleeve','ArmR')],
        'gloves':[('gloves','ElbowL'),('gloves','ElbowR')],
        'boots':[('boot','FootL'),('cuff','KneeL'),('boot','FootR'),('cuff','KneeR')],
        'staff':[('staff','GripR')],
    }.items():
        collection = group('Wayfarer • '+slot)
        for item, pivot in parts:
            meshes = load(ASSETS/'gear'/'models'/('wayfarer_'+item+'.glb'),collection,rig[pivot])
            for obj in meshes.values():
                if obj.type == 'MESH':
                    follows(obj,'not '+slot)
        if slot == 'gloves':
            for pose, hidden in [('GripR','not staff'),('RestR','staff'),('RestL','False')]:
                hand = rig[pose+'_Art']
                leather = hand.copy()
                leather.name = 'Gloved • '+pose
                leather.data = hand.data.copy()
                leather.data.materials[0] = cast.material('944c27')
                collection.objects.link(leather)
                follows(leather,'not gloves or '+hidden)
                follows(hand,'gloves or '+hidden)

    # Use the same neutral rest and standing offsets as the live sockets.
    for name, angles in {
        'Body':(0,.38,0),'Chest':(0,-.105,0),'Head':(-.15,.134,0),
        'LegL':(-.068,0,-.129),'LegR':(.068,0,.129),
        'ArmL':(.075,0,-.113),'ArmR':(-.118,0,.16),
        'ElbowL':(-.31,0,0),'ElbowR':(-.717,0,0),
        'FootL':(.068,-.70,.129),'FootR':(-.068,.38,-.129)
    }.items():
        x,y,z = angles
        rig[name].rotation_mode = 'XYZ'
        rig[name].rotation_euler = Euler((x,-z,y))

    atlas = bpy.data.images.load(str(PAINT))
    atlas.pack()
    for material in bpy.data.materials:
        if not material.name.startswith('Wayfarer'):
            continue
        if not material.node_tree:
            material.use_nodes = True
        tree = material.node_tree
        bs = next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
        img = tree.nodes.new('ShaderNodeTexImage')
        img.image = atlas
        img.location = (bs.location.x-340,bs.location.y)
        bs.inputs['Roughness'].default_value = .67
        tree.links.new(img.outputs['Color'],bs.inputs['Base Color'])
    cast.studio(scene,(0,0,1.26),3.22,(960,1024))
    scene.render.filepath = '//wayfarer.png'
    bpy.ops.object.select_all(action='DESELECT')
    controls.select_set(True)
    bpy.context.view_layer.objects.active = controls
    for area in bpy.context.screen.areas:
        if area.type == 'VIEW_3D':
            space = area.spaces.active
            frame_view(space,scene.camera)
            space.region_3d.view_location = (0.,0.,1.26)
            space.shading.color_type = 'TEXTURE'
            space.shading.type = 'MATERIAL'
    for equipped in (False,True):
        for slot in ('tunic','boots','gloves','staff'):
            controls[slot] = equipped
        controls.update_tag()
        bpy.context.view_layer.update()
        assert rig['Shirt'].children[0].hide_viewport == equipped
        assert rig['SandalR'].children[0].hide_viewport == equipped
        assert rig['RestR_Art'].hide_viewport == equipped
        assert rig['GripR_Art'].hide_viewport
    path.parent.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(path.resolve()),compress=True)


if __name__=='__main__':
    main(Path(sys.argv[sys.argv.index('--')+1]))
