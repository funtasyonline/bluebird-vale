"""Build four meter-scale props. Run Blender with -b --factory-startup -P docs/lane/props.py."""
from math import cos, sin, tau, pi
from pathlib import Path
from random import Random

import bpy
import bmesh
from mathutils import Vector


PALETTE = {
    'Heartwood':'71391e', 'Cedar':'995128', 'Ochre':'bd7138', 'Bark':'49251d',
    'Grain':'da9451', 'Iron':'38313a', 'Brass':'d59337', 'GoldLeaf':'ffda70',
    'Flax':'e4b567', 'Cord':'b67535', 'Tassel':'b43422', 'RicePaper':'ffdb87',
    'PineGlaze':'206466', 'SeaGlaze':'308080', 'TileEdge':'559891', 'TileShade':'193e4e',
    'Granite':'87857a', 'Limestone':'b2aa94', 'Slate':'615f57',
    'Moss':'59823a', 'Lichen':'98ac4c', 'ShadeMoss':'426037'
}
MATERIALS = {}
rng = Random(195)

def material(name):
    if name not in MATERIALS:
        code = PALETTE[name]
        channels = [int(code[i:i+2], 16)/255 for i in (0,2,4)]
        rgb = tuple(((c+.055)/1.055)**2.4 if c>.04045 else c/12.92 for c in channels)
        m = bpy.data.materials.new(name)
        if not m.node_tree:
            m.use_nodes = True
        bs = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        m.diffuse_color = (*rgb, 1.)
        bs.inputs['Base Color'].default_value = m.diffuse_color
        bs.inputs['Roughness'].default_value = .51 if 'Glaze' in name else .76
        MATERIALS[name] = m
    return MATERIALS[name]


def ring(x, y, z, a, b, count, phase=0):
    return [(x+a*cos(tau*i/count+phase), y, z+b*sin(tau*i/count+phase)) for i in range(count)]

def shell(color, rows, smooth=False):
    """Join and cap a series of equal-size profile rings in Godot coordinates."""
    n = len(rows[0])
    start = len(vertices)
    for row in rows:
        vertices.extend((x,-z,y) for x,y,z in row)
    def face(ids, soft=False):
        faces.append(ids)
        colors.append(slots.setdefault(color, len(slots)))
        smooth_faces.append(soft)
    face(list(range(start, start+n)))
    for j in range(len(rows)-1):
        a = start+j*n
        for i in range(n):
            b = (i+1)%n
            face((a+i,a+i+n,a+b+n,a+b), smooth)
    face(list(reversed(range(len(vertices)-n, len(vertices)))))

def lathe(color, profile, count=12, x=0, z=0, phase=0):
    shell(color, [ring(x,y,z,r,r,count,phase) for y,r in profile], count>=14)

def pebble(color, center, radii, n=8):
    x,y,z = center
    a,h,b = radii
    shell(color,[ring(x,y+h*sin(t),z,a*cos(t),b*cos(t),n)
                 for t in (-1.51,-.79,0,.79,1.51)], True)

def octagon(x,y,z,a,b,r):
    return [(x+u,y,z+v) for u,v in ((a,b-r),(a-r,b),(-a+r,b),(-a,b-r),
                                    (-a,-b+r),(-a+r,-b),(a-r,-b),(a,-b+r))]

def timber(color, center, size, edge=.008):
    x,y,z = center
    a,h,b = (s*.5 for s in size)
    e = min(edge, .44*min(a,h,b))
    shell(color, [octagon(x,y+dy,z,a-d,b-d,e) for dy,d in
                  [(-h,e),(-h+e,0),(h-e,0),(h,e)]])

def wire(color, points, width, sides=7, taper=False):
    p = list(map(Vector,points))
    rows = []
    for i,c in enumerate(p):
        t = (p[min(i+1,len(p)-1)] - p[max(0,i-1)]).normalized()
        if not i:
            u = t.orthogonal().normalized()
        u = (u-t*t.dot(u)).normalized()
        v = u.cross(t)
        r = width * (.08 if taper and i in (0,len(p)-1) else 1.)
        rows.append([c+r*(u*cos(j*tau/sides)+v*sin(j*tau/sides)) for j in range(sides)])
    shell(color,rows,True)

def side(face, x, y, z):
    return ((x,y,z), (z,y,-x), (-x,y,-z), (-z,y,x))[face]

def post(x, h, width):
    a = width/2
    timber('Cedar',(x,h/2,0),(width,h,width),.013)
    for face in range(4):
        for i in range(5):
            u = (i-2)*a*.36
            level = rng.uniform(.04,.39)
            line = [side(face,u+.004*sin(j*1.3+i),h*(level+j*.091),a) for j in range(7)]
            wire('Heartwood' if i%2 else 'Ochre', [(x+dx,y,z) for dx,y,z in line],.003,4,True)
    for r in (.026, .04):
        wire('Heartwood',[(x+r*cos(i*tau/12),h-.0018,r*.82*sin(i*tau/12)) for i in range(13)],.0018,4)

def roof(stone=False):
    # Each face rises at its outer corners, with a swept hip shared by two faces.
    eave, peak, size = (.804,.993,.342) if stone else (1.579,1.825,.41)
    def surface(f,u,t,lift=0):
        r = .036+(size-.036)*t
        y = eave + (peak-eave)*(1-t)**2 + (.055 if stone else .085)*t**3*abs(u)**3
        return side(f,u*r,y+lift,r)
    for f in range(4):
        for i in range(8):
            u = i/4-1
            sections = []
            for j in range(9):
                t = j/8
                sections.append([surface(f,u,t,-.045),surface(f,u+.25,t,-.045),
                                 surface(f,u+.25,t),surface(f,u,t)])
            shell('Granite' if stone else ('PineGlaze' if i%3 else 'SeaGlaze'),sections)
            if i and not stone:
                wire('SeaGlaze',[surface(f,u,j/8,.003) for j in range(9)],.012,8)
                end = surface(f,u,1,.003)
                pebble('TileEdge',end,(.016,.016,.016),6)
        for lift,col,r in [(-.039,'Slate' if stone else 'Heartwood',.011),
                           (-.019,'Limestone' if stone else 'Brass',.007)]:
            wire(col,[surface(f,i/4-1,1,lift) for i in range(9)],r)
        if not stone:
            for t in (.58,.81):
                wire('TileShade',[surface(f,i/4-1,t,.001) for i in range(9)],.004,5)
        ridge = [surface(f,1,j/8,.009) for j in range(9)]
        if not stone:
            ridge += [side(f,size+.019,eave+.128,size+.019),side(f,size+.014,eave+.163,size+.014)]
        wire('Granite' if stone else 'TileEdge',ridge,.018 if stone else .023,9)
        if stone:
            # Uneven mats cling to the grooves where rainwater collects.
            for u,t in [(-.49,.93),(.57,.71),(.27,.95)]:
                for j in range(6):
                    v = u + .085*(j-2.5)
                    at = surface(f,v,t+rng.uniform(-.069,.022),-.004)
                    pebble('ShadeMoss' if j%2 else 'Moss',at,(.048,.021,.044),7)
                    if j in (1,2,4):
                        at = surface(f,v-.016,t-.062,.01)
                        pebble('Lichen',at,(.027,.013,.024),6)
        else:
            pebble('Brass',ridge[-1],(.025,.031,.025))
            # Paired brass beads and cinnabar silk tassel.
            x,y,z = surface(f,1,1,-.035)
            wire('Cord',[(x,y,z),(x,y-.14,z)],.005)
            pebble('Brass',(x,y-.127,z),(.023,.026,.023))
            lathe('Tassel',[(y-.224,.033),(y-.211,.035),(y-.15,.016),(y-.144,.012)],9,x,z)
            lathe('GoldLeaf',[(y-.17,.022),(y-.16,.021)],9,x,z)
    if stone:
        lathe('Limestone',[(.959,.08),(.991,.102),(1.014,.087),(1.024,.043),
                           (1.044,.063),(1.073,.039),(1.10,.006)],10)
    else:
        lathe('Brass',[(1.778,.076),(1.81,.10),(1.841,.09),(1.865,.05),
                       (1.879,.06),(1.913,.038),(1.95,.006)],12)

def paper_lantern():
    lathe('Granite',[(0,.202),(.05,.202),(.076,.17),(.245,.15),(.267,.171),(.298,.171),(.31,.15)],8,phase=pi/8)
    lathe('Slate',[(.072,.179),(.091,.179)],8,phase=pi/8)
    post(0,1.14,.175)
    for y in (.32,.46,.868,1.028):
        timber('Iron',(0,y,0),(.195,.044,.195))
        timber('Brass',(0,y+.014,0),(.199,.012,.199))
    for f in range(4):
        wire('Heartwood',[side(f,0,.89,.068),side(f,0,1.016,.146),side(f,0,1.095,.232)],.039,8)
    for y,w,col in [(1.082,.49,'Heartwood'),(1.119,.554,'Ochre'),(1.146,.525,'Heartwood'),
                    (1.515,.53,'Heartwood'),(1.548,.596,'Ochre')]:
        timber(col,(0,y,0),(w,.041,w))
    timber('RicePaper',(0,1.33,0),(.432,.345,.432))
    for f in range(4):
        timber('Cedar',side(f,.215,1.33,.215),(.049,.363,.049))
        for u in (-.148,.148):
            wire('Heartwood',[side(f,u,1.15,.221),side(f,u,1.51,.221)],.009,6)
        for h in (1.207,1.456):
            wire('Heartwood',[side(f,-.2,h,.221),side(f,.2,h,.221)],.01,6)
        wire('Cedar',[side(f,x,y,.226) for x,y in [(0,1.453),(.102,1.331),(0,1.21),(-.102,1.331),(0,1.453)]],.011,6)
        pebble('Brass',side(f,0,1.331,.221),(.03,.03,.03))
    roof()

def stone_lantern():
    lathe('Granite',[(0,.273),(.055,.273),(.081,.245),(.113,.23),(.159,.17),
                     (.185,.184),(.206,.14),(.412,.114),(.445,.192),(.49,.223)],8,phase=pi/8)
    for y,r in [(.172,.185),(.396,.146),(.453,.216)]:
        lathe('Slate',[(y-.012,r*.94),(y,r),(y+.014,r*.94)],8,phase=pi/8)
    timber('Limestone',(0,.494,0),(.528,.083,.528),.032)
    timber('Slate',(0,.546,0),(.425,.034,.425))
    timber('RicePaper',(0,.669,0),(.25,.235,.25))
    for f in range(4):
        timber('Granite',side(f,.144,.673,.144),(.09,.262,.09),.012)
        for x in (-.044,.044):
            wire('Slate',[side(f,x,.552,.144),side(f,x,.781,.144)],.012,6)
        wire('Granite',[side(f,-.115,.666,.148),side(f,.115,.666,.148)],.014,6)
        for i in range(9):
            angle = f*pi/2+.36+i*.086
            h = .071+.023*sin(i*1.5+f)
            p = (.223*cos(angle),h,.223*sin(angle))
            pebble('Moss' if i%3 else 'ShadeMoss',p,(.049,.026,.047))
        # Four carved lotus petals on the tapered stone pedestal.
        for s in (-1,1):
            wire('Slate',[side(f,u*s,y,z) for u,y,z in
                          [(0,.231,.127),(.043,.284,.121),(.037,.313,.119),(0,.361,.114)]],.007)
        pebble('Limestone',side(f,0,.294,.118),(.021,.042,.021))
    timber('Granite',(0,.772,0),(.468,.056,.468),.019)
    roof(True)

def knot(x,y,z):
    for i, color in enumerate(['Bark','Ochre','Heartwood']):
        wire(color,[(x+(.022+.021*i)*cos(t),y+(.009+.006*i)*sin(t),z)
                    for t in (j*tau/15 for j in range(16))],.0035,5)

def fence():
    for x in (-1.1,1.1):
        post(x,.90,.156)
        timber('Heartwood',(x,.82,0),(.163,.028,.163))
        for y in (.278,.657):
            # Rope goes behind the upright and over the face of each rail.
            for i in range(4):
                u=x+(i-1.5)*.024
                wrap=[(u,y+a,b) for a,b in [(-.075,.087),(-.064,.153),(-.048,.165),
                    (.05,.165),(.065,.152),(.075,.08),(.111,-.064),(.116,-.09)]]
                wrap += [(u,y+.122,-.091),(u,y-.092,-.091),(u,y-.093,-.068),wrap[0]]
                wire('Flax' if i%2 else 'Cord',wrap,.013,7)
            for s in (-1,1):
                wire('Flax',[(x+s*.056,y-.067,.158),(x-s*.056,y+.067,.17)],.013)
            pebble('Cord',(x,y,.177),(.022,.021,.017))
    for y in (.278,.657):
        timber('Cedar',(0,y,.111),(2.54,.13,.092),.013)
        for s in (-1,1):
            z = .111+.046*s
            for i in range(6):
                x = rng.uniform(-1.23,-.91)
                wire(['Heartwood','Ochre','Grain'][i%3],
                     [(x+.09*j,y-.046+i*.018+.005*sin(i+j*.87),z) for j in range(25)],.0035,5,True)
            knot(-.51 if y>.4 else -.79,y-.011,z)
            knot(.645 if y>.4 else .273,y+.019,z)
            for x in (-1.205,1.205):
                pebble('Iron',(x,y,z),(.014,.014,.008))

def waypost():
    post(0,1.58,.138)
    for y in (.12,.826,1.485):
        timber('Iron',(0,y,0),(.154,.044,.154))
        timber('Brass',(0,y+.014,0),(.158,.013,.158))
    timber('Ochre',(0,1.564,0),(.19,.072,.19),.018)
    outline=[(-.577,-.155),(.313,-.155),(.313,-.244),(.701,0),
             (.313,.244),(.313,.155),(-.577,.155),(-.545,.042),(-.564,-.022)]
    shell('Heartwood',[[(x*k,1.159+y*k,z) for x,y in outline]
                       for k,z in [(.957,.063),(1,.078),(1,.145),(.957,.159)]])
    for k,z,color in [(.927,.16,'Ochre'),(.895,.163,'Brass')]:
        wire(color,[(x*k,1.159+y*k,z) for x,y in outline+[outline[0]]],.005,6)
    for i in range(6):
        wire('Cedar',[(-.451+j*.044,1.066+i*.036+.006*sin(i+j*.8),.159)
                       for j in range(18)],.004,4,True)
    # Folded petals, gilt heart and trailing stems inlaid into the cedar.
    for x,y,r in [(-.173,1.167,.104),(.132,1.219,.05),(.365,1.164,.067)]:
        for i in range(5):
            a = i*tau/5
            path = [(x+r*d*sin(a+t),y+r*d*cos(a+t),.171) for d,t in
                    [(.14,0),(.62,-.40),(.91,-.27),(1,0),(.91,.27),(.62,.40),(.14,0)]]
            wire('GoldLeaf',path,r*.086,6)
        pebble('Brass',(x,y,.172),(r*.217,r*.217,.012))
    wire('Brass',[(-.404,1.086,.168),(-.221,1.153,.168),(-.04,1.112,.168),
                  (.105,1.115,.168),(.164,1.189,.168),(.275,1.153,.168),(.37,1.16,.168)],.009)
    for s in (-1,1):
        wire('GoldLeaf',[(.421,1.159+s*.106,.166),(.579,1.159,.166)],.009)
    for x in (-.447,.012):
        for h in (1.068,1.25):
            pebble('Iron',(x,h,.164),(.015,.015,.011))

def build(name, draw):
    global vertices, faces, slots, colors, smooth_faces
    vertices, faces, slots, colors, smooth_faces = [], [], {}, [], []
    draw()
    root = bpy.data.objects.new(name,None)
    mesh = bpy.data.meshes.new(name+'Craft')
    mesh.from_pydata(vertices,[],faces)
    for color in slots:
        mesh.materials.append(material(color))
    mesh.polygons.foreach_set('material_index',colors)
    mesh.polygons.foreach_set('use_smooth',smooth_faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(mesh.name,mesh)
    obj.parent = root
    for item in (root,obj):
        bpy.context.scene.collection.objects.link(item)
        item.select_set(True)
    print(name,len(mesh.loop_triangles),'triangles')
    return root

def main():
    if not bpy.app.background:
        raise RuntimeError('Use a separate Blender background process')
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj,do_unlink=True)
    models = [build('PaperLantern',paper_lantern),build('StoneLantern',stone_lantern),
              build('Fence',fence),build('Waypost',waypost)]
    dest = Path(__file__).resolve().parents[2]/'assets/lane/props.glb'
    dest.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(dest),use_selection=True,export_animations=False,
                              export_yup=True,export_cameras=False,export_lights=False)
    return models

if __name__ == '__main__':
    main()
