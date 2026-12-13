"""Replace mesh data on existing, animated pivots. Do not replace the original scene or actions."""
import bpy
import build as cast

def refine(studio, kinds):
    cast.scene = studio
    cast.load_scripts()
    for kind in kinds:
        prefix = kind.title()+' • '
        original = studio.collection.children['Cast • '+kind]
        cast.start(kind,'Transfer • ')
        cast.create(kind)
        cast.studio_finishes()
        pending = cast.collection
        # Keep the rig and all animation data in situ, including option visibility.
        def target(obj):
            return prefix+obj.name.removeprefix('Transfer • ')
        # Older comparison files have integral boots and clothing. Keep their
        # keyed pivots and add only the missing attachment points and meshes.
        for obj in sorted(pending.objects,key=lambda o:0 if not o.parent else 1 if o.type=='EMPTY' else 2):
            dest=original.objects.get(target(obj))
            if not dest:
                dest=obj.copy()
                dest.name=target(obj)
                original.objects.link(dest)
                if obj.parent:
                    dest.parent=original.objects[target(obj.parent)]
                if obj.type=='MESH' and obj.parent.name.removeprefix('Transfer • ') in ('Shirt','CalfL','CalfR','SandalL','SandalR'):
                    dest.hide_render=dest.hide_viewport=True
            if obj.type=='MESH':
                old = dest.data
                dest.data = obj.data
                if old.users==0:
                    bpy.data.meshes.remove(old)
                dest.data.name=dest.name
            elif obj.parent:
                dest.location=obj.location
        if kind=='rowan':
            # Old comparison files may contain accessories retired from the kit.
            for name in ('Cloak','Capelet','Harness'):
                obsolete=original.objects.get(prefix+name)
                if obsolete:
                    for part in obsolete.children_recursive:
                        part.hide_render=part.hide_viewport=True
            for side in ('L','R'):
                old_boot=original.objects.get(prefix+'Foot'+side+'_Art')
                if old_boot:
                    old_boot.hide_render=old_boot.hide_viewport=True
            for hand in ('RestL','GripR'):
                original.objects[prefix+hand+'_Art'].data.materials[0]=cast.palette['Honey']
        for obj in list(pending.objects):
            bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.collections.remove(pending)
        for mat in list(bpy.data.materials):
            if mat.name.startswith(prefix) and not mat.users:
                bpy.data.materials.remove(mat)
        for mat in cast.palette.values():
            mat.name=prefix+mat.name
        parts={o.name[len(prefix):]:o for o in original.objects if o.type=='EMPTY'}
        cast.adjust_pose(parts,kind)
    studio.frame_set(1)
    bpy.context.view_layer.update()
