"""Build Gion's nine original woodland miniatures as one orthographic Blender render.

From the checkout, run
blender --background --factory-startup --python docs/gion-art/foliage.py
Append -- --draft for the smaller inspection render under .godot/gion-style/trees.
The console reports pixel regions and the offset of each root relative to its cell.
"""
from math import cos, sin, pi, tau, radians
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector as V

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import studio

ROOT = Path(__file__).resolve().parents[2]
DRAFT = "--draft" in sys.argv
CELL = 384 if DRAFT else 576
UP = V((0, 0, 1))
X = V((1, 0, 0))
VIEW = V((0, -cos(radians(23)), sin(radians(23))))
VERTICAL = VIEW.cross(X)
rand = random.Random(108)
r = rand.uniform
pick = rand.choice


def paint(name, swatches):
    result = []
    for rgb in swatches.split():
        material = studio.paint(rgb)
        shader = material.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = .83
        shader.inputs["Specular IOR Level"].default_value = .14
        shader.inputs["Emission Color"].default_value = material.diffuse_color
        shader.inputs["Emission Strength"].default_value = .105 if name=="Chestnut" else .03
        noise = material.node_tree.nodes.get("Noise Texture")
        noise.inputs["Scale"].default_value = 2.6 if name=="Chestnut" else 4.9
        result.append(material)
    return result


class Model:
    """Collect surfaces in local XYZ with the centre of the stem on the origin."""
    def __init__(self):
        self.verts, self.faces, self.paint = [], [], []
        self.materials = {}

    def ring(self, points):
        start = len(self.verts)
        self.verts.extend(points)
        return list(range(start, len(self.verts)))

    def face(self, corners, material):
        self.faces.append(corners)
        self.paint.append(self.materials.setdefault(material, len(self.materials)))

    def shell(self, rows, materials, closed=True):
        first = last = self.ring(rows[0])
        n = len(last)
        for row in rows[1:]:
            ring = self.ring(row)
            for i in range(n if closed else n-1):
                j = (i+1) % n
                self.face((last[i], last[j], ring[j], ring[i]), materials[i % len(materials)])
            last = ring
        if closed:
            self.face(first[::-1], materials[0])
            self.face(last, materials[0])

    def mount(self, index, name):
        # Centre the *visible* silhouette, retaining the root coordinate separately.
        xx = [p.x for p in self.verts]
        yy = [p.dot(VERTICAL) for p in self.verts]
        mid = V(((max(xx)+min(xx))/2, (max(yy)+min(yy))/2))
        span = V((max(xx)-min(xx), max(yy)-min(yy)))
        scale = .89 / max(span)
        center = (index % 3 - 1)*X + (1-index // 3)*VERTICAL
        origin = center - (mid.x*X + mid.y*VERTICAL)*scale
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        for m in self.materials:
            mesh.materials.append(m)
        mesh.polygons.foreach_set("material_index", self.paint)
        mesh.polygons.foreach_set("use_smooth", [True]*len(mesh.polygons))
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.location = origin
        obj.scale = (scale,)*3
        w, h = [2*round(v*scale*CELL*.5)+12 for v in span]
        left = (index%3)*CELL + (CELL-w)//2
        top = (index//3)*CELL + (CELL-h)//2
        # Keep a narrow overlap between the front roots and their contact shadow.
        print("REGION", name, (left, top, w, h), "x shift", round(mid.x*scale*CELL),
              "base", round(6+.024*(w-12)), "stem center", round(h/2 - mid.y*scale*CELL), flush=True)


def polar(a):
    return V((cos(a), sin(a), 0))


def oval(p, size, material, n=12, tilt=0):
    p = V(p)
    rows = []
    for j in range(9):
        a = (j / 8 - .5) * 3.1
        row = []
        for i in range(n):
            angle = tau*i/n
            u = cos(angle)*cos(a)*size[0]
            v = sin(angle)*cos(a)*size[1]
            row.append(p + V((u*cos(tilt)-v*sin(tilt), u*sin(tilt)+v*cos(tilt), sin(a)*size[2])))
        rows.append(row)
    model.shell(rows, [material])


def limb(points, mat=None, segments=16):
    """Cubic tapered boughs, with shallow, spiralling bark ridges."""
    pts = [V(v) for v in points]
    samples = []
    for i in range(len(pts)-1):
        a, b, c, d = pts[max(0,i-1)], pts[i], pts[i+1], pts[min(i+2,len(pts)-1)]
        for j in range(4):
            t = j/4
            samples.append(b + .5*t*((c-a) + t*((2*a-5*b+4*c-d) + t*(3*b-a-3*c+d))))
    samples.append(pts[-1])
    rings = []
    axis = V((0, -1, .1))
    for j, pt in enumerate(samples):
        along = (samples[min(j+1,len(samples)-1)]-samples[max(0,j-1)]).xyz.normalized()
        right = axis.cross(along).normalized()
        axis = along.cross(right)
        row = []
        for k in range(segments):
            a = tau*k/segments + .38*sin(j*.3)
            fluting = 1 + .095*cos(6*a-.29*j) + .048*cos(9*a+.15*j)
            row.append(pt.xyz + (right*cos(a)+axis*sin(a))*pt.w*fluting)
        rings.append(row)
    model.shell(rings, mat or [bark[2]])


def tree(path, branches, width=.38):
    limb([(0,0,0,width*1.27), (0,0,.24,width)] + path, segments=24)
    for i in range(7):
        a = tau*i/7 - .34
        length = r(1.6,2.5)*width
        pts = []
        for j,(t,z,w) in enumerate(((.04,1.42,.48),(.44,.56,.54),(.74,.3,.31),(1,.035,.065))):
            p = polar(a+.22*sin(j*1.18))*t*length
            pts.append((p.x,p.y,z*width,w*width))
        limb(pts,segments=10)
    for branch in branches:
        limb(branch,segments=12)


def leaf(p, heading, length, width, slope, curve, material):
    """Scalloped, folded leaf blades. Arc descends from a central spine."""
    axis = polar(heading)
    across = polar(heading + pi/2)
    rows = []
    roll = r(-.32,.32)
    for t,w in ((0,.045),(.17,.65),(.33,.91),(.5,1),(.67,.926),(.80,.75),(.91,.445),(.966,.21),(1,.015)):
        center = p + axis * (length*t) + UP * (slope*t + curve*4*t*(1-t))
        rows.append([center + across*(u*width*w) + UP*(roll*u+v)*w*width
                     for u,v in ((1,-.36),(.81,-.17),(.4,-.052),(.096,-.032),(.03,.06),(0,.072),
                                 (-.03,.06),(-.096,-.032),(-.4,-.052),(-.81,-.17),(-1,-.36),
                                 (-.8,-.38),(0,-.24),(.8,-.38))])
    model.shell(rows, [material])


def tuft(x,y,z,radius, shades, squash=.86, loft=.79, count=12):
    """Three overlapping, staggered sprays form each of the major canopy masses."""
    center = V((x,y,z))
    a = r(0,tau)
    oval(center, (radius*.57, radius*squash*.56, radius*loft*.56), shades[0], n=16)
    for layer,(start, height, distance, slope, arc) in enumerate((
            (.22,.08,.81,-.66,.21), (.14,.48,.84,-.70,.23), (.00,.761,.79,-.52,.25))):
        n = count-layer*2
        for i in range(n):
            angle = tau*i/n + a + layer*.77 + r(-.09,.09)
            scale = radius*(1-(1-squash)*abs(sin(angle)))
            h = radius*loft
            p = center + polar(angle)*(start*scale) + UP*(height*h)
            shade = shades[pick([layer,layer+1,layer+1])]
            if shades is spruce and layer==2:
                # Higher whorls overlap the following tier of branches.
                shade = shades[2]
            # Stagger neighbouring blades to avoid coplanar patches on each crown.
            rise = arc + (.062 if i%2 else -.015)
            leaf(p,angle,scale*distance*r(.89,1.15),scale*2.85/n,
                 h*slope*r(.81,1.19),rise*h,shade)


def blossom(at, size, petal, petals=5):
    p = V(at)
    a = r(0,tau)
    for i in range(petals):
        angle = a+tau*i/petals
        along = X*cos(angle)+VERTICAL*sin(angle)
        across = VERTICAL*cos(angle)-X*sin(angle)
        # Cup each petal around the pollen, widening towards its outer lip.
        rows = []
        for t,w in ((.1,.03),(.36,.24),(.62,.36),(.78,.39),(.93,.285),(1.07,.04)):
            center = p + size*(along*t + VIEW*(.06+.17*t*t))
            rows.append([center + size*w*(cos(j*pi/4)*across + .44*sin(j*pi/4)*VIEW) for j in range(8)])
        model.shell(rows,[petal])
    oval(p+VIEW*size*.27,(size*.345,)*3,gold[0],n=8)


def oak():
    tree([(-.17,0,.9,.39),(-.08,0,1.6,.37),(.25,0,2.38,.25),(.04,0,3.7,.11)], [
        [(-.08,0,1.14,.30),(-.71,-.02,1.61,.23),(-1.12,0,1.83,.18),(-1.55,0,2.54,.11)],
        [(-.63,0,1.66,.18),(-.84,0,2.4,.125),(-.55,.2,3.05,.074)],
        [(0,0,1.39,.32),(.58,0,1.74,.22),(1.23,0,1.82,.16),(1.82,0,2.69,.08)],
        [(.88,0,1.8,.16),(.74,0,2.63,.14),(1.24,0,3.38,.08)]
    ], .49)
    oval((-.11,-.35,1.07),(.218,.126,.31),bark[3])
    oval((-.11,-.4,1.07),(.168,.106,.251),bark[1])
    oval((-.11,-.44,1.07),(.128,.090,.201),bark[0])
    for patch in [(-1.56,0,2.58,1.05),(-.67,.54,2.77,1.18),(.45,.48,2.5,1.07),
                  (1.62,0,2.75,1.04),(-1.09,-.24,3.39,1.12),(.53,-.53,3.07,1.1),
                  (.98,.05,3.54,1.22),(-.04,.12,4.08,1.29)]:
        tuft(*patch,oak_green)


def orchard():
    tree([(.18,0,1.01,.32),(-.13,.02,1.87,.25),(.15,0,3.21,.06)],[
        [(.08,0,.77,.24),(.66,0,1.22,.18),(1.24,0,1.53,.10),(1.52,0,2.43,.06)],
        [(.08,0,1.07,.21),(-.58,0,1.54,.18),(-1.4,0,2.25,.114)]
    ])
    for patch in [(-1.35,0,2.17,1.08),(1.32,.2,2.38,1.09),(.15,.41,2.32,1.21),
                  (-.85,.1,2.99,1.14),(.77,-.14,2.95,1.16),(-.1,-.8,2.26,1.08),
                  (-.05,.13,3.58,1.12)]:
        tuft(*patch, apple_green)
    for x,y,z in [(-1.68,-.96,2.23),(-.78,-1.03,2.98),(-.31,-1.72,2.27),
                  (1.45,-.81,2.21),(.87,-1.16,3.1),(.32,-.96,3.78),(-1.14,-.97,2.17)]:
        p = V((x,y,z))
        size = r(.148,.21)
        for side in [-1,1]:
            oval(p+X*side*size*.24,(size*.88,size,size),pick(fruit))
        limb([(x,y,z+size*.5,.027),(x+.07,y,z+size*1.46,.018)], [bark[1]],6)
        leaf(p+UP*size, pick([0,pi]), .25,.089,.1,.06,oak_green[3])


def pine():
    tree([(.02,0,1.26,.27),(-.03,0,3.12,.165),(0,0,5.58,.03)],[],.36)
    for layer in range(5):
        z = 1.94 + layer*.77
        radius = 2.07-layer*.33
        tuft(.0,.0,z,radius, spruce, squash=.86,loft=.56+layer*.21,count=16-layer)
    for i in range(7):
        leaf(V((0,0,5.92)),tau*i/7,.38,.18,-.89,.06,spruce[2])
    limb([(0,0,5.29,.27),(-.045,0,5.81,.13),(.03,0,6.14,.012)],spruce[2:4],10)


def cherry_tree():
    tree([(-.27,0,.94,.26),(.26,0,1.78,.24),(.1,0,2.66,.15),(.93,0,3.64,.06)],[
        [(-.25,0,.81,.21),(-.74,0,1.31,.16),(-1.46,.04,1.62,.11),(-1.77,0,2.55,.045)],
        [(-.15,0,1.21,.21),(.62,0,1.64,.16),(1.39,0,1.61,.12),(1.88,0,2.11,.05)],
        [(.76,0,1.66,.09),(1.28,-.14,2.34,.055)],
        [(.25,.04,1.8,.17),(-.31,.1,2.38,.14),(-.91,0,2.67,.08),(-.8,0,3.4,.05)],
        [(-.57,0,2.53,.093),(-1.21,0,2.4,.053),(-1.55,0,2.77,.025)],
        [(.11,0,2.45,.15),(.79,0,2.8,.108),(1.81,.1,2.88,.065),(2.16,0,3.34,.012)]
    ],.385)
    for x,y,z,w in [(-1.6,0,2.41,.96),(-1.09,.1,3,.87),(-.52,-.1,3.49,1.05),(.38,0,3.76,1),
                    (1.29,.13,3.61,1.08),(2,.13,3.12,.91),(1.96,0,2.09,.75),
                    (1.16,-.25,2.33,.82),(.16,-.46,3.08,.79)]:
        tuft(x,y,z,w, blossom_pink,loft=.63)
        for _ in range(3):
            blossom((x+r(-.58,.58)*w,y-.76*w,z+r(.0,.32)),r(.086,.158),pick(petals))


def flowering_tree():
    tree([(.34,0,.88,.31),(.21,.1,1.47,.29),(-.32,0,1.96,.23),(.39,0,3.03,.16)],[
        [(.27,0,.83,.21),(-.31,0,1.36,.16),(-1.34,0,1.59,.12),(-1.53,0,2.65,.05)],
        [(.24,0,1.31,.19),(.89,0,1.64,.16),(1.24,0,2.28,.11),(1.75,0,2.57,.08)],
        [(-.15,0,1.91,.18),(-.63,0,2.21,.118),(-1.11,.15,3.54,.04)]
    ],.43)
    for x,y,z,w in [(-1.36,0,2.48,1.08),(-.71,.36,3.23,1.24),(1.35,.12,2.57,1.03),
                    (.87,0,3.17,1.17),(.0,-.42,2.72,1.27),(-.02,0,3.84,1.21)]:
        tuft(x,y,z,w,lime)
    for p in [(-1.76,-.76,2.36),(-1.47,-.86,2.58),(-.28,-1.52,2.69),(.1,-1.4,2.87),(1.6,-.82,2.59)]:
        blossom(p,r(.155,.207),petals[0])


def elm():
    tree([(.09,0,1.15,.269),(-.02,.03,2.23,.213),(-.39,0,3.25,.155),(.12,0,4.64,.07)],[
        [(.08,0,.96,.187),(-.46,0,1.57,.15),(-1.28,0,1.94,.11),(-1.57,0,2.55,.045)],
        [(.05,0,1.57,.17),(.69,0,2.18,.12),(1.25,0,2.37,.086),(1.52,0,2.72,.053)],
        [(-.11,0,2.68,.154),(.51,.1,3.17,.115),(1.18,-.01,3.92,.06)],
        [(-.35,0,3.05,.135),(-.92,-.01,3.19,.113),(-1.46,0,3.66,.05)]
    ],.34)
    for patch in [(-1.53,0,2.41,1.19),(-.65,-.14,2.63,.77),(1.48,0,2.81,1.16),
                  (-1.45,0,3.71,.96),(1.16,0,3.92,1.32),(.04,0,4.68,1.25),(-.53,-.24,4.44,.84)]:
        tuft(*patch,jade,loft=.6)


def shrub(kind):
    shades = [oak_green,apple_green,jade][kind]
    for x,y,z,s in [(-.32,.08,.31,.43),(.22,.1,.238,.39),(-.52,-.08,.18,.31),(.57,-.07,.18,.295),
                    (.04,-.32,.158,.34),(.09,.03,.46 if kind!=1 else .35,.39)]:
        tuft(x,y,z,s,shades,count=11)
    for k in range(18):
        angle = r(-pi,0)
        p = V((.62*cos(angle),.44*sin(angle),.04))
        leaf(p,angle+r(-.9,.9),.19,.08,r(.11,.25),r(.02,.07),pick(shades[1:]))
    if kind==1:
        return
    for x,y,z in [(-.54,-.31,.28),(-.39,-.35,.34),(-.13,-.37,.54),(.13,-.55,.22),
                  (.49,-.32,.254),(.56,-.34,.19)]:
        blossom((x,y,z),r(.062,.106),petals[0 if kind==0 else 2],5 if kind==0 else 7)


def sun(direction, strength, color, spread):
    data = bpy.data.lights.new("Skylight","SUN")
    data.energy, data.color, data.angle = strength,color,radians(spread)
    source = bpy.data.objects.new("Skylight", data)
    source.rotation_euler = V(direction).to_track_quat('Z','Y').to_euler()
    bpy.context.collection.objects.link(source)


bpy.ops.wm.read_factory_settings(use_empty=True)
bark = paint("Chestnut", " ".join((studio.DARK,studio.WOOD,studio.OAK,studio.HONEY)))
oak_green = paint("Oak", "255642 46723D 648F44 8FA94B")
apple_green = paint("Apple", "335C34 557B36 74943C A0B143")
jade = paint("Water jade", "205944 386C49 548B52 7CA558")
spruce = paint("Spruce", "194447 245D50 417855 61965E")
blossom_pink = paint("Cherry", "983C57 C95B77 E18491 F2B3A7")
lime = paint("Lime", "3D6638 5A813A 89A647 B5BD57")
petals = paint("Petal", "EF7182 F7B0A4 FFEED0")
fruit = paint("Fruit", "BC2222 D63320 D13B26")
gold = paint("Pollen", "FFB31A")

for index, draw in enumerate([oak,orchard,pine,cherry_tree,flowering_tree,elm,lambda:shrub(0),lambda:shrub(1),lambda:shrub(2)]):
    model = Model()
    draw()
    model.mount(index, ("old_oak","apple","fir","sakura","crown","elm","azalea","hedge","daisy")[index])

scene = bpy.context.scene
camera = bpy.data.objects.new("Street",bpy.data.cameras.new("Street"))
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 3
camera.location = VIEW*10
camera.rotation_euler = VIEW.to_track_quat('Z','Y').to_euler()
bpy.context.collection.objects.link(camera)
scene.camera = camera
scene.world = bpy.data.worlds.new("Blue sky")
scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.32,.37,.48,1)
sun((-5,-6,12),5.2,(1,.86,.69),23)
sun((8,-6,8),1.8,(.75,.87,1),35)
sun((4,6,9),3.6,(1,.75,.52),21)
sun((-.3,-7,2),.92,(1,.82,.68),44)

scene.render.engine = 'CYCLES'
devices = bpy.context.preferences.addons["cycles"].preferences
if any(entry[0]=='OPTIX' for entry in devices.get_device_types(bpy.context)):
    devices.compute_device_type='OPTIX'
    devices.refresh_devices()
    if any(d.type=='OPTIX' for d in devices.devices):
        for device in devices.devices:
            device.use = device.type=='OPTIX'
        scene.cycles.device = 'GPU'
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.view_settings.exposure = -.48
scene.cycles.samples = 5 if DRAFT else 28
scene.cycles.max_bounces = 3
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 3*CELL
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.color_depth = '8'
target = ".godot/gion-style/trees/draft.png" if DRAFT else "assets/gion/woodland.png"
scene.render.filepath = str(ROOT / target)
bpy.ops.render.render(write_still=True)
