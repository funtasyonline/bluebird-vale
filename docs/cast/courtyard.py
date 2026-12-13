"""A low-contrast village lane for the orthographic comparison camera."""


def courtyard(scene):
    from math import cos, sin, sqrt, tau
    from random import Random
    import bpy

    rng = Random(5793)
    rand = rng.uniform
    garden = bpy.data.collections.new("Courtyard • stone and wildflowers")
    scene.collection.children.link(garden)

    def tint(code):
        return tuple(((v / 255 + .055) / 1.055) ** 2.4
                     for v in bytes.fromhex(code)) + (1.,)

    def paint(name, code, variation=None, scale=8., grain=False):
        mat = bpy.data.materials.new("Lane • " + name)
        if not mat.node_tree:
            mat.use_nodes = True
        mat.diffuse_color = tint(code)
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        clay = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
        clay.inputs["Base Color"].default_value = tint(code)
        clay.inputs["Roughness"].default_value = .89
        if variation:
            coord = nodes.new("ShaderNodeTexCoord")
            coord.location = (-930, 230)
            cloud = nodes.new("ShaderNodeTexNoise")
            cloud.location = (-715, 230)
            cloud.inputs["Scale"].default_value = scale
            cloud.inputs["Detail"].default_value = 5
            cloud.inputs["Roughness"].default_value = .665
            links.new(coord.outputs["Object"], cloud.inputs["Vector"])
            ramp = nodes.new("ShaderNodeValToRGB")
            ramp.location = (-475, 230)
            for stop, value, rgb in zip(ramp.color_ramp.elements, (.29, .71), (code, variation)):
                stop.position = value
                stop.color = tint(rgb)
            links.new(cloud.outputs["Fac"], ramp.inputs["Fac"])
            base = ramp.outputs["Color"]
            if grain:
                ambient = nodes.new("ShaderNodeAmbientOcclusion")
                ambient.inputs["Distance"].default_value = .84
                ambient.samples = 8
                ambient.location = (-490,-440)
                shade = nodes.new("ShaderNodeMixRGB")
                shade.blend_type = 'MULTIPLY'
                shade.inputs[0].default_value = .67
                shade.location = (-183,280)
                links.new(base,shade.inputs[1])
                links.new(ambient.outputs["AO"],shade.inputs[2])
                base = shade.outputs[0]
                clay.location = (60,160)
                next(n for n in nodes if n.type=="OUTPUT_MATERIAL").location=(410,165)
            links.new(base, clay.inputs["Base Color"])
            if grain:
                pores = nodes.new("ShaderNodeTexNoise")
                pores.location = (-680, -130)
                pores.inputs["Scale"].default_value = 42
                pores.inputs["Detail"].default_value = 2.0
                links.new(coord.outputs["Object"], pores.inputs["Vector"])
                bump = nodes.new("ShaderNodeBump")
                bump.location = (-430, -120)
                bump.inputs["Strength"].default_value = .24
                bump.inputs["Distance"].default_value = .003
                links.new(pores.outputs["Fac"], bump.inputs["Height"])
                links.new(bump.outputs["Normal"], clay.inputs["Normal"])
        return mat

    # Group the paving and each type of vegetation into a single mesh.
    verts, faces, slots = [], [], []

    def face(points, index):
        faces.append(tuple(range(len(verts), len(verts) + len(points))))
        verts.extend(points)
        slots.append(index)

    def finish(name, palette, smooth=False):
        data = bpy.data.meshes.new(name)
        data.from_pydata(verts, [], faces)
        for mat in palette:
            data.materials.append(mat)
        data.polygons.foreach_set("material_index", slots)
        if smooth:
            data.polygons.foreach_set("use_smooth", [True] * len(faces))
        data.update()
        garden.objects.link(bpy.data.objects.new(name, data))
        verts.clear()
        faces.clear()
        slots.clear()

    face([(-8, -8, -.021), (8, -8, -.021), (8, 10, -.021), (-8, 10, -.021)], 0)
    finish("Warm mortar", [paint("Mortar", "947858", "bca478", 13., True)])

    # Nearest-centre cells meet cleanly at the edge of each irregular flagstone.
    def clip(poly, x, y, dx, dy):
        limit = x * dx + y * dy + (dx * dx + dy * dy) * .5
        result = []
        a, b = poly[-1]
        before = a * dx + b * dy - limit
        for u, v in poly:
            after = u * dx + v * dy - limit
            if (before > 0) != (after > 0):
                t = before / (before - after)
                result.append((a + t * (u - a), b + t * (v - b)))
            if after <= 0:
                result.append((u, v))
            a, b, before = u, v, after
        return result

    seeds = {(i, j): ((i + .44 * (j % 2) + rand(-.315, .315)) * .297,
                      (j + rand(-.312, .312)) * .296)
             for i in range(-12, 13) for j in range(-14, 24)}
    cracks = []
    for i in range(-9, 10):
        for j in range(-10, 20):
            x, y = seeds[i, j]
            edge = [(x-1, y-1), (x+1, y-1), (x+1, y+1), (x-1, y+1)]
            for a in range(i-2, i+3):
                for b in range(j-2, j+3):
                    u, v = seeds[a, b]
                    edge = clip(edge, x, y, u-x, v-y)
            rim = []
            for k, (u, v) in enumerate(edge):
                # Round the corners with a quadratic arc, keeping the natural outline.
                a, b = edge[k-1]
                c, d = edge[(k+1) % len(edge)]
                if rng.random() < .25:
                    cracks.append((u, v))
                r = rand(.14, .36)
                for t in (0, .5, 1):
                    rim.append((u + r*((a-u)*(1-t)**2 + (c-u)*t*t),
                                v + r*((b-v)*(1-t)**2 + (d-v)*t*t)))
            top = rand(-.009, -.004)
            material = rng.randrange(5)
            offset, n = len(verts), len(rim)
            wear = [max(0., rand(-.06, .061)) for _ in rim]
            for scale, z in ((.998, -.023), (.963, top-.003), (.875, top)):
                for (u,v), chip in zip(rim, wear):
                    r = scale - chip
                    verts.append((x + r*(u-x), y + r*(v-y), z+rand(-.001,.001)))
            for k in range(n):
                p, q = offset + k, offset + (k+1) % n
                faces.extend([(p, q, q+n, p+n), (p+n, q+n, q+2*n, p+2*n),
                              (p+2*n, q+2*n, offset+3*n)])
                slots.extend([5, material, material])
            verts.append((x, y, top + .0008))
    finish("Tumbled limestone", [
        paint("Oat", "a58a71", "d9cab2", 12, True),
        paint("Ivory", "af9381", "e0d5c0", 12, True),
        paint("Shell", "96837b", "d3c5c0", 12, True),
        paint("Honey", "9f7854", "d9be98", 12, True),
        paint("Rose", "a18377", "dec4aa", 12, True),
        paint("Weathered edge", "927958", "c0a989", 16, True)], smooth=True)

    def verge(x, y):
        # Positive values are inside one of the four curved grass margins.
        return max(y - 2.95 - (2.9 + 1.41*x)**2,
                   y - 2.69 - (1.96 - .96*x)**2,
                   -y - .97 - (2.46 + 1.15*x)**2,
                   -y - 1.58 - (2.13 - x)**2) + .12*sin(9*x + 3*y) + .082*sin(12*y)

    def disk(x, y, z, w, h, idx, count=7):
        face([(x+w*cos(tau*i/count), y+h*sin(tau*i/count), z)
              for i in range(count)], idx)

    # Creeping moss and tiny stones collect where several pavers meet.
    for x,y in cracks:
        density = 1.0 if verge(x,y) > -.45 else .65
        if rng.random() > density: continue
        for k in range(rng.randrange(3,10)):
            angle, r = rand(0,tau), rand(.006,.048)
            w = rand(.007,.023)
            u,v = x + r*cos(angle), y + r*sin(angle)
            disk(u, v, rand(-.017,-.007), w, w*.85, rng.randrange(3), 6)
    tufts = []
    for i in range(-34, 35):
        for j in range(-42, 78):
            x, y = i*.07 + rand(-.027,.027), j*.07 + rand(-.027,.027)
            depth = verge(x, y)
            if depth > rand(-.14,.09):
                disk(x,y,rand(-.003,-.001),rand(.046,.09),rand(.05,.098),0)
                tufts.append((x,y,1))
            elif depth > -.33 and rng.random() < .54:
                tufts.append((x,y,rand(.36,.76)))
    finish("Moss", [paint("Moss", "526c22", "94aa3b", 8.),
                    paint("Lichen", "72802a", "b3b64b", 12.),
                    paint("Grit", "876848", "b4936a", 16.)])

    def leaf(x, y, z, angle, length, rise, w, idx):
        u, v = cos(angle), sin(angle)
        bend = rand(-.23,.23)
        p = len(verts)
        for t, h, f in [(0,0,.88), (.24,.68,1.), (.59,1.,.53)]:
            a, b = x+t*length*(u+t*v*bend), y+t*length*(v-t*u*bend)
            for d in (w*f,-w*f):
                verts.append((a+d*v,b-d*u,z+h*rise))
        verts.append((x+length*(u+v*bend),y+length*(v-u*bend),z+rand(.82,1.16)*rise))
        faces.extend([(p,p+2,p+3,p+1), (p+2,p+4,p+5,p+3), (p+4,p+6,p+5)])
        slots.extend([idx]*3)

    for x, y, scale in tufts:
        for k in range(6):
            leaf(x, y, -.007, k*2.4 + rand(-.65,.65), scale*rand(.043,.12),
                 scale*rand(.022,.083), scale*rand(.003,.008), rng.randrange(4))
    bushes = [(-2.05, -.82, .235, True), (-1.94, -1.33, .255, True),
              (-1.80, -1.69, .255, True), (-1.98, -2.19, .285, True),
              (-1.69, -2.29, .22, True), (-1.55, -2.65, .202, True),
              (-1.96, -2.69, .25, True), (1.79, 3.69, .225, False),
              (1.65, 4.07, .195, False), (1.46, 3.52, .115, False),
              (2.01, 3.45, .115, False), (1.88, 3.93, .145, False)]
    for x, y, size, pink in bushes:
        for k in range(54):
            angle = k * 2.4
            d = sqrt(rng.random())
            leaf(x+size*d*cos(angle), y+size*d*sin(angle), 0, angle,
                 .11, size*(1.19-.77*d), .023, rng.randrange(3))
    finish("Meadow leaves", [paint("Olive", "486118"), paint("Chive", "658322"),
                             paint("Lime", "91ad34"), paint("Straw", "b7bb49")], True)

    for x, y, size, pink in bushes:
        for k in range(26 if pink else 7):
            angle, d = k*2.4, sqrt(rng.random())
            u, v = x+size*d*cos(angle), y+size*d*sin(angle)
            z = size*(1.31-.74*d) + rand(.015,.044)
            radius = rand(.042,.079) if pink else rand(.028,.058)
            idx = rng.randint(0,2) if pink else (3 if rng.random()>.24 else 4)
            # A fine stem connects the higher flowers to the foliage.
            face([(u-.004,v,-.008), (u+.004,v,-.008), (u+.003,v,z), (u-.003,v,z)], 5)
            tilt = rand(.12,.66)
            for j in range(5):
                a = j*tau/5 + angle
                face([(u+r*radius*cos(a+f), v+r*radius*sin(a+f),
                       z+radius*(h+tilt*r*sin(a+f)))
                      for r,f,h in [(.04,0,0), (.59,-.54,.17), (.91,-.31,.29),
                                    (1,0,.3), (.92,.34,.27), (.59,.53,.16)]], idx)
            disk(u, v, z+.16*radius, radius*.235, radius*.235, 4)
    finish("Spring blossoms", [paint("Azalea", "c33566"), paint("Blossom", "e35c85"),
                               paint("Petal", "f997b0"), paint("Daisy", "fff7dd"),
                               paint("Pollen", "eba523"), paint("Stem", "596e24")])
    return garden
