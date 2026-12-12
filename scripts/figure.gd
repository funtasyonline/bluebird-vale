extends Node3D
## A foot-anchored, jointed miniature, projected as an eight-direction sprite.
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var body := Node3D.new()
var tail: Node3D
var kind := ""
var materials := {}
static var round_mesh: SphereMesh
static var tapered_meshes := {}

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func part(parent: Node3D, shape: Mesh, at: Vector3, dims: Vector3, col: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	if not materials.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.69
		materials[col] = m
	piece.material_override = materials[col]
	parent.add_child(piece)
	piece.position = at
	piece.scale = dims
	return piece

func ball(p: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, c: Color) -> MeshInstance3D:
	if not round_mesh:
		round_mesh = SphereMesh.new()
		round_mesh.radial_segments = 16
		round_mesh.rings = 10
	return part(p, round_mesh, Vector3(x, y, z), Vector3(w, h, d), c)

func cone(p: Node3D, at: Vector3, dims: Vector3, top: float, bottom: float, c: Color) -> MeshInstance3D:
	var radii := Vector2(top, bottom)
	if not tapered_meshes.has(radii):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 12
		mesh.height = 1
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		tapered_meshes[radii] = mesh
	return part(p, tapered_meshes[radii], at, dims, c)

func build(id: String, coat: Color, hair: Color, skin: Color, look: int, feminine: bool) -> void:
	kind = id
	add_child(body)
	if id in ["dwarf", "human", "elf"]:
		person(coat, hair, skin, look, feminine)
	else:
		animal()

func person(coat: Color, hair: Color, skin: Color, look: int, feminine: bool) -> void:
	var leather := Color("#684027")
	var gold := Color("#db9b43")
	var cream := Color("#f3dda6")
	var dwarf := kind == "dwarf"
	body.scale = Vector3(1.13, 0.87, 1) if dwarf else Vector3(0.94, 1, 1) if kind == "elf" else Vector3.ONE
	for s in [-1, 1]:
		var leg := joint(body, Vector3(s * 0.155, 0.71, 0))
		legs.append(leg)
		ball(leg, 0, -0.17, 0, 0.28, 0.50, 0.30, Color("#4c455c"))
		cone(leg, Vector3(0, -0.40, 0), Vector3(0.32, 0.24, 0.35), 0.54, 0.48, leather)
		cone(leg, Vector3(0, -0.32, 0), Vector3(0.35, 0.065, 0.37), 0.53, 0.49, gold)
		ball(leg, 0, -0.54, 0.085, 0.38, 0.29, 0.54, leather)
		ball(leg, 0, -0.63, 0.09, 0.385, 0.10, 0.55, Color("#3e2c2d"))
		for lace in range(2):
			ball(leg, 0, -0.44 - lace * 0.07, 0.205 + lace * 0.022, 0.17, 0.031, 0.065, cream.darkened(0.2)).rotation.z = 0.15 if lace == 0 else - 0.15
	cone(body, Vector3(0, 0.76, 0), Vector3(0.78, 0.34, 0.63), 0.37, 0.52, coat)
	cone(body, Vector3(0, 0.62, 0), Vector3(0.78, 0.06, 0.63), 0.50, 0.53, coat.lightened(0.27))
	ball(body, 0, 1.02, 0, 0.70, 0.7, 0.5, coat)
	cone(body, Vector3(0, 0.855, 0), Vector3(0.67, 0.105, 0.55), 0.49, 0.49, leather)
	ball(body, 0, 0.85, 0.27, 0.14, 0.115, 0.04, gold)
	cone(body, Vector3(0, 1.28, 0), Vector3(0.67, 0.15, 0.55), 0.35, 0.55, cream)
	ball(body, 0, 1.23, 0.26, 0.12, 0.13, 0.06, gold)
	ball(body, 0, 1.06, 0.24, 0.075, 0.57, 0.047, leather).rotation.z = -0.6
	ball(body, -0.30, 0.83, -0.10, 0.25, 0.29, 0.26, leather)
	# The short mantle and its embroidered hem are visible on the way uphill.
	var cape := joint(body, Vector3(0, 1.20, -0.15))
	cape.rotation.x = -0.14
	cone(cape, Vector3(0, -0.26, -0.065), Vector3(0.68, 0.63, 0.20), 0.37, 0.52, coat.darkened(0.19))
	cone(cape, Vector3(0, -0.55, -0.065), Vector3(0.68, 0.055, 0.21), 0.51, 0.52, gold)
	ball(cape, 0, -0.24, -0.16, 0.15, 0.25, 0.027, cream).rotation.z = 0.30
	ball(cape, 0.04, -0.17, -0.17, 0.10, 0.15, 0.027, gold).rotation.z = -0.30
	for s in [-1, 1]:
		var arm := joint(body, Vector3(s * 0.32, 1.23, 0))
		arms.append(arm)
		arm.rotation.z = s * 0.15
		ball(arm, 0, -0.10, 0, 0.29, 0.32, 0.29, coat.lightened(0.17))
		ball(arm, 0, -0.27, 0, 0.19, 0.28, 0.21, skin)
		cone(arm, Vector3(0, -0.36, 0), Vector3(0.24, 0.11, 0.24), 0.53, 0.48, leather)
		ball(arm, 0, -0.46, 0.01, 0.23, 0.205, 0.24, skin)
	var head := joint(body, Vector3(0, 1.65, 0))
	ball(head, 0, 0, 0, 0.83, 0.82, 0.73, skin)
	for s in [-1, 1]:
		ball(head, s * 0.385, 0, 0, 0.18, 0.26, 0.17, skin)
		if kind == "elf":
			cone(head, Vector3(s * 0.455, 0.08, -0.03), Vector3(0.22, 0.34, 0.17), 0, 0.5, skin).rotation.z = -s * 1.03
		ball(head, s * 0.157, 0.01, 0.307, 0.174, 0.167, 0.099, Color("#fff3d8")).rotation.y = s * 0.35
		ball(head, s * 0.151, 0.016, 0.358, 0.088, 0.135, 0.05, Color("#382e30"))
		ball(head, s * 0.15 - 0.013, 0.052, 0.378, 0.035, 0.041, 0.021, Color.WHITE)
		ball(head, s * 0.15, 0.125, 0.31, 0.19, 0.047, 0.07, hair.darkened(0.28)).rotation.z = s * 0.14
	ball(head, 0, -0.074, 0.359, 0.145, 0.15, 0.14, skin.lightened(0.055))
	ball(head, 0, -0.19, 0.317, 0.11, 0.025, 0.036, Color("#965443"))
	ball(head, 0, 0.17, -0.075, 0.87, 0.64, 0.756, hair.darkened(0.15))
	# Overlapping swept locks give the hair a readable profile from behind.
	for i in range(11):
		var a := TAU * i / 11.0
		var lock := ball(head, sin(a) * 0.295, 0.26 + 0.055 * cos(a), cos(a) * 0.207 - 0.07, 0.245, 0.48, 0.26, hair.lightened(0.045 * (i % 3)))
		lock.rotation = Vector3(0.35 * cos(a), -a, 0.38 * sin(a) + 0.17)
	for i in range(7):
		var a := TAU * i / 7
		var lock := cone(head, Vector3(sin(a) * 0.26, 0.39 + 0.03 * cos(2 * a), cos(a) * 0.17), Vector3(0.29, 0.32, 0.27), 0, 0.5, hair.lightened(0.03 * (i % 3)))
		lock.rotation = Vector3(cos(a) * 0.78, 0.1, -sin(a) * 0.78)
	for i in range(4):
		var x := (i - 1.5) * 0.15
		cone(head, Vector3(x, 0.18 + 0.025 * i, 0.29 - absf(x) * 0.12), Vector3(0.24, 0.31, 0.21), 0, 0.5, hair).rotation = Vector3(PI - 0.22, 0, 0.32)
	if look == 1 or feminine:
		for s in [-1, 1]:
			ball(head, s * 0.34, -0.14, -0.12, 0.23, 0.57, 0.26, hair)
	if feminine:
		ball(head, 0, 0.12, -0.39, 0.46, 0.57, 0.4, hair)
	if dwarf:
		ball(head, 0, -0.26, 0.15, 0.72, 0.47, 0.45, hair)
		for s in [-1, 1]:
			ball(head, s * 0.12, -0.15, 0.35, 0.32, 0.13, 0.15, hair.lightened(0.08))

func animal() -> void:
	var slime := kind == "slime"
	var fox := kind == "fox"
	var fur := Color("#38a9da") if slime else Color("#df742d") if fox else Color("#d5c39a")
	var ivory := Color("#fff1cf")
	var head: Node3D
	if slime:
		ball(body, 0, 0.47, 0, 1.32, 0.93, 1.11, fur)
		for i in range(3):
			ball(body, -0.32 + i * 0.18, 0.71 + 0.035 * i, -0.33, 0.12 + 0.025 * i, 0.077, 0.091, fur.lightened(0.45))
		ball(body, -0.29, 0.79, 0.27, 0.21, 0.065, 0.09, Color("#b2f4ff")).rotation.z = 0.43
		cone(body, Vector3(0.12, 0.94, -0.04), Vector3(0.45, 0.53, 0.43), 0, 0.5, fur).rotation.z = -0.46
		for s in [-1, 1]:
			ball(body, s * 0.46, 0.13, 0.19, 0.43, 0.23, 0.53, fur)
		head = joint(body, Vector3(0, 0.47, 0.46))
	else:
		ball(body, 0, 0.61, -0.09, 0.86, 0.83, 1.03, fur)
		for z in [-0.36, 0.23]:
			for s in [-1, 1]:
				var leg := joint(body, Vector3(s * 0.25, 0.45, z))
				legs.append(leg)
				ball(leg, 0, -0.17, 0.04, 0.31, 0.46, 0.41, fur)
				ball(leg, 0, -0.33, 0.12, 0.32, 0.20, 0.43, ivory)
		head = joint(body, Vector3(0, 1.07, 0.24))
		ball(head, 0, 0, 0, 1, 0.83, 0.80, fur)
		if fox:
			for s in [-1, 1]:
				var cheek := cone(head, Vector3(s * 0.32, -0.12, 0.18), Vector3(0.41, 0.32, 0.28), 0, 0.5, ivory)
				cheek.rotation.z = -s * 1.6
			cone(body, Vector3(0, 0.77, 0.33), Vector3(0.64, 0.47, 0.28), 0.48, 0.12, ivory)
		else:
			ball(body, 0, 0.64, 0.36, 0.49, 0.46, 0.18, ivory)
		for s in [-1, 1]:
			var ear := joint(head, Vector3(s * 0.29, 0.30, -0.04))
			ear.rotation.z = -s * 0.23
			if fox:
				cone(ear, Vector3(0, 0.19, 0), Vector3(0.43, 0.6, 0.32), 0, 0.5, fur)
				cone(ear, Vector3(0, 0.18, 0.08), Vector3(0.24, 0.39, 0.20), 0, 0.5, Color("#8f4035"))
			else:
				ball(ear, 0, 0.30, 0, 0.3, 0.82, 0.25, fur)
				ball(ear, 0, 0.31, 0.08, 0.18, 0.62, 0.13, Color("#d9948c"))
		tail = joint(body, Vector3(0, 0.53, -0.46))
		tail.rotation.x = -0.75
		ball(tail, 0, 0.30, -0.1, 0.49, 0.92 if fox else 0.42, 0.53, fur if fox else ivory)
		if fox:
			ball(tail, 0, 0.68, -0.1, 0.38, 0.39, 0.36, ivory)
	var z := 0.08 if slime else 0.34
	for s in [-1, 1]:
		ball(head, s * 0.21, 0.07, z, 0.14, 0.20, 0.091, Color("#352c38"))
		ball(head, s * 0.21 - 0.02, 0.12, z + 0.04, 0.046, 0.054, 0.027, Color.WHITE)
		ball(head, s * 0.102, -0.095, z + 0.024, 0.28, 0.18, 0.18, ivory)
	ball(head, 0, -0.05, z + 0.13, 0.13, 0.086, 0.075, Color("#533438"))

func pose(angle: float, walking: bool) -> void:
	var wave := sin(angle) if walking else 0.0
	body.position.y = absf(wave) * 0.06
	for i in legs.size():
		legs[i].rotation.x = wave * (0.54 if i in [0, 3] else - 0.54)
	for i in arms.size():
		arms[i].rotation.x = wave * (-0.5 if i == 0 else 0.5)
	if kind == "slime":
		body.scale = Vector3(1 - absf(wave) * 0.06, 1 + absf(wave) * 0.17, 1 - absf(wave) * 0.06)
	if tail:
		tail.rotation.z = wave * 0.26
