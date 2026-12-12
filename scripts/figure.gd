extends "res://scripts/miniature.gd"
## Model space faces +Z. Every hierarchy starts at ground level, with
## separate pivots for the head, hands, knees and carried equipment.
const IVORY := Color("#f4e5c8")
const BRASS := Color("#d49a42")
const GOLD := Color("#ffe493")
const LEATHER := Color("#70402c")
const SOLE := Color("#39202a")
const INK := Color("#251825")
const SAGE := Color("#48834c")
const ROSE := Color("#d55672")
const SILVER := Color("#c5d6d8")
const EMERALD := Color("#30bfaa")

var kind: String
var role: String
var body: Node3D
var chest: Node3D
var head: Node3D
var eyes: Node3D
var cloak: Node3D
var tail: Node3D
var ears: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var armed := false
var long_skirt := false

func build(id: String, coat: Color, hair: Color, skin: Color, look: int, feminine: bool, persona: String, job: String, equipment: Dictionary) -> void:
	kind = id
	role = persona
	body = joint(self, Vector3.ZERO)
	if kind == "slime":
		_dew()
		return
	if kind in ["fox", "hare"]:
		_quadruped()
		return
	var dwarf := kind == "dwarf"
	if dwarf:
		body.scale = Vector3(1.15, 0.87, 1.06)
	elif kind == "elf":
		body.scale.x = 0.95
	var armour := equipment.has("armour")
	armed = equipment.has("weapon") or role == "head"
	long_skirt = role in ["head", "guide"] or (role == "resident" and not dwarf)
	match role:
		"head":
			coat = SAGE
			hair = Color("#e2dace")
			skin = Color("#d59463")
		"guide":
			feminine = true
			coat = ROSE if kind == "human" else Color("#9d527e")
			hair = Color("#332036")
		"keeper":
			coat = Color("#307966")
			hair = Color("#432736")
			skin = Color("#c28156")
		"merchant":
			coat = coat.lerp(Color("#d59742"), 0.48)
			hair = Color("#48252c")
			skin = Color("#e8ad75")
		"resident":
			feminine = not dwarf
			coat = Color("#9f4836") if kind == "human" else coat
			hair = Color("#532637")
	for side in [-1, 1]:
		_leg(side)
	chest = joint(body, Vector3(0, 1.1, 0))
	_outfit(coat, armour)
	for side in [-1, 1]:
		_arm(side, skin, coat, armour, job, equipment.has("ring"))
	# Keep the face readable without widening the shoulders or compressing the legs.
	body.scale *= Vector3(0.98, 1.02, 0.98)
	head = joint(chest, Vector3(0, 0.723, 0.035))
	head.scale = Vector3(1.02, 1.03, 1.02)
	oval(head, 0, -0.029, -0.009, 0.239, 0.231, 0.208, skin)
	_features(skin, hair, feminine)
	_hair(hair, look, feminine)
	_headwear(coat)

func _leg(side: int) -> void:
	var hip := joint(body, Vector3(0.155 * side, 1.02, 0))
	legs.append(hip)
	var linen := Color("#c59c66") if role != "keeper" else Color("#516238")
	oval(hip, 0, -0.19, 0, 0.283, 0.61, 0.32, linen)
	taper(hip, Vector3(0, -0.35, 0), Vector3(0.285, 0.2, 0.293), 0.51, 0.39, linen)
	var knee := joint(hip, Vector3(0, -0.45, 0))
	knees.append(knee)
	oval(knee, 0, -0.018, 0.012, 0.235, 0.222, 0.25, linen)
	taper(knee, Vector3(0, -0.234, 0), Vector3(0.26, 0.342, 0.282), 0.51, 0.4, LEATHER)
	taper(knee, Vector3(0, -0.125, 0), Vector3(0.29, 0.10, 0.313), 0.54, 0.46, LEATHER.lightened(0.12))
	taper(knee, Vector3(0, -0.175, 0), Vector3(0.28, 0.035, 0.30), 0.5, 0.5, SOLE)
	oval(knee, side * 0.08, -0.145, 0.119, 0.065, 0.064, 0.05, BRASS)
	var ankle := joint(knee, Vector3(0, -0.43, 0))
	feet.append(ankle)
	ankle.rotation.y = side * 0.14
	ankle.scale = Vector3(1.03, 1.02, 1.03)
	oval(ankle, 0, -0.024, 0.078, 0.269, 0.235, 0.461, LEATHER)
	oval(ankle, 0, -0.097, 0.078, 0.279, 0.089, 0.48, SOLE)
	for n in range(2):
		oval(ankle, 0, 0.093 - 0.024 * n, 0.135 + 0.056 * n, 0.19, 0.031, 0.046, Color("#b57641")).rotation.z = side * 0.12

func _outfit(coat: Color, armour: bool) -> void:
	# Simple straight layers give the small silhouette distinct cloth edges.
	var shirt := IVORY if role != "head" else coat
	taper(chest, Vector3(0, 0.259, 0), Vector3(0.645, 0.58, 0.43), 0.53, 0.399, shirt)
	oval(chest, 0, 0.485, 0, 0.70, 0.30, 0.45, shirt)
	taper(chest, Vector3(0, 0.61, 0.01), Vector3(0.385, 0.22, 0.36), 0.38, 0.54, coat)
	if long_skirt:
		var trim := BRASS if role == "head" else IVORY
		taper(chest, Vector3(0, -0.38, 0), Vector3(0.9, 1.02, 0.74), 0.29, 0.548, coat)
		taper(chest, Vector3(0, -0.866, 0), Vector3(1, 0.05, 0.83), 0.49, 0.50, trim)
		taper(chest, Vector3(0, -0.901, 0), Vector3(0.958, 0.061, 0.78), 0.49, 0.5, coat.darkened(0.3))
		if role == "head":
			for side in [-1, 1]:
				stripe(chest, Vector3(side * 0.16, 0, 0.17), Vector3(side * 0.29, -0.87, 0.35), 0.045, GOLD)
			for n in range(3):
				oval(chest, 0, -n * 0.148, 0.235 + n * 0.025, 0.066, 0.078, 0.044, GOLD)
		else:
			taper(chest, Vector3(0, -0.318, 0.312), Vector3(0.596, 0.79, 0.128), 0.32, 0.55, IVORY).rotation.x = -0.24
			taper(chest, Vector3(0, -0.681, 0.41), Vector3(0.61, 0.051, 0.111), 0.53, 0.53, coat.lightened(0.32))
	else:
		taper(chest, Vector3(0, -0.047, 0), Vector3(0.632, 0.34, 0.5), 0.42, 0.54, shirt)
		taper(chest, Vector3(0, -0.206, 0), Vector3(0.689, 0.056, 0.549), 0.49, 0.5, coat)
	if role == "merchant":
		taper(chest, Vector3(0, 0.068, 0.209), Vector3(0.592, 0.968, 0.18), 0.34, 0.56, LEATHER)
		oval(chest, 0, -0.205, 0.293, 0.32, 0.198, 0.061, LEATHER.lightened(0.14))
	if armour:
		taper(chest, Vector3(0, 0.264, 0), Vector3(0.702, 0.431, 0.53), 0.514, 0.4, Color("#4d6078"))
		oval(chest, 0, 0.354, 0.079, 0.694, 0.424, 0.46, SILVER)
		for n in range(2):
			taper(chest, Vector3(0, 0.187 - n * 0.095, 0.047), Vector3(0.617, 0.083, 0.43), 0.47, 0.52, Color("#94aabb"))
		oval(chest, 0, 0.36, 0.307, 0.12, 0.16, 0.04, BRASS)
	elif role.is_empty():
		stripe(chest, Vector3(-0.184, 0.45, 0.21), Vector3(0.211, 0.018, 0.19), 0.075, LEATHER)
		oval(chest, 0.022, 0.236, 0.244, 0.059, 0.076, 0.016, BRASS).rotation.z = -0.51
	if role in ["guide", "resident"] and long_skirt:
		oval(chest, 0, 0.231, 0.183, 0.434, 0.513, 0.184, IVORY)
		for side in [-1, 1]:
			oval(chest, 0.219 * side, 0.294, 0.16, 0.073, 0.533, 0.071, coat).rotation.z = -side * 0.171
			oval(chest, 0.092 * side, 0.037, 0.259, 0.194, 0.091, 0.077, coat).rotation.z = side * 0.34
		taper(chest, Vector3(0, 0.02, 0), Vector3(0.676, 0.078, 0.536), 0.48, 0.5, coat)
	else:
		taper(chest, Vector3(0, 0.015, 0.02), Vector3(0.629, 0.116, 0.482), 0.505, 0.5, LEATHER)
		oval(chest, 0, 0.013, 0.268, 0.153, 0.136, 0.058, BRASS)
		oval(chest, 0, 0.013, 0.3, 0.078, 0.066, 0.01, SOLE)
	if not long_skirt:
		oval(chest, 0.308, -0.066, -0.067, 0.176, 0.267, 0.307, LEATHER)
		oval(chest, 0.312, -0.008, -0.067, 0.207, 0.136, 0.32, LEATHER.lightened(0.11))
		oval(chest, 0.413, -0.036, -0.067, 0.036, 0.063, 0.06, BRASS)
	if role == "head":
		coat = Color("#986648")
	if not long_skirt and role.is_empty():
		cloak = joint(chest, Vector3(0, 0.54, -0.208))
		taper(cloak, Vector3(0, -0.372, 0), Vector3(0.92, 0.791, 0.262), 0.351, 0.515, coat)
		taper(cloak, Vector3(0, -0.751, 0), Vector3(0.96, 0.047, 0.273), 0.49, 0.5, BRASS)
		for side in [-1, 1]:
			stripe(cloak, Vector3(side * 0.321, 0.018, -0.015), Vector3(side * 0.472, -0.743, -0.018), 0.027, BRASS)
			oval(cloak, side * 0.245, -0.333, -0.106, 0.064, 0.623, 0.046, coat.darkened(0.115)).rotation.z = side * 0.181
			oval(cloak, side * 0.267, -0.378, -0.102, 0.046, 0.56, 0.04, coat.lightened(0.115)).rotation.z = side * 0.181
			stripe(cloak, Vector3(side * 0.168, -0.686, -0.128), Vector3(0, -0.584, -0.145), 0.026, GOLD)
			oval(cloak, side * 0.138, -0.566, -0.132, 0.168, 0.049, 0.041, GOLD).rotation.z = side * 0.44
		oval(cloak, 0, -0.603, -0.14, 0.069, 0.127, 0.031, GOLD)
	if role not in ["merchant", "keeper", "resident"]:
		taper(chest, Vector3(0, 0.536, 0.027), Vector3(0.79, 0.194, 0.568), 0.327, 0.542, coat)
		taper(chest, Vector3(0, 0.439, 0.027), Vector3(0.845, 0.035, 0.621), 0.49, 0.51, BRASS if role != "guide" else IVORY)
		for side in [-1, 1]:
			oval(chest, side * 0.147, 0.537, 0.198, 0.369, 0.071, 0.147, coat.lightened(0.093)).rotation = Vector3(-0.25, side * 0.421, side * 0.208)
		oval(chest, 0, 0.472, 0.31, 0.124, 0.122, 0.08, GOLD)
		oval(chest, 0, 0.476, 0.35, 0.073, 0.077, 0.036, EMERALD)
	else:
		for side in [-1, 1]:
			oval(chest, side * 0.177, 0.346, 0.164, 0.225, 0.54, 0.196, coat).rotation.z = side * -0.13

func _arm(side: int, skin: Color, coat: Color, armour: bool, job: String, ring: bool) -> void:
	var arm := joint(chest, Vector3(0.334 * side, 0.481, 0))
	arms.append(arm)
	var cuff := coat if long_skirt else LEATHER
	var sleeve := coat if role in ["guide", "head"] else IVORY
	oval(arm, 0, -0.117, 0, 0.257, 0.425, 0.283, sleeve)
	taper(arm, Vector3(0, -0.232, 0), Vector3(0.24, 0.089, 0.265), 0.52, 0.45, sleeve.darkened(0.18))
	if armour:
		oval(arm, 0, 0.018, 0, 0.37, 0.309, 0.42, SILVER)
		taper(arm, Vector3(0, -0.046, 0), Vector3(0.374, 0.053, 0.439), 0.48, 0.5, BRASS)
		oval(arm, side * 0.174, 0.015, 0, 0.052, 0.064, 0.072, GOLD)
	var elbow := joint(arm, Vector3(0, -0.31, 0))
	elbow.scale = Vector3(1.13, 1, 1.13)
	elbows.append(elbow)
	oval(elbow, 0, -0.074, 0, 0.172, 0.343, 0.19, sleeve if long_skirt else skin)
	taper(elbow, Vector3(0, -0.18, 0), Vector3(0.21, 0.185, 0.212), 0.51, 0.46, SILVER if armour else cuff)
	taper(elbow, Vector3(0, -0.245, 0), Vector3(0.211, 0.043, 0.213), 0.5, 0.5, GOLD if armour else BRASS)
	var hand := joint(elbow, Vector3(0, -0.34, 0))
	hand.scale = Vector3(1.09, 1.08, 1.09)
	oval(hand, 0, 0, 0, 0.171, 0.213, 0.19, skin)
	oval(hand, -side * 0.038, 0.008, 0.073, 0.092, 0.104, 0.094, skin)
	if side == 1 and ring:
		taper(hand, Vector3(0, -0.021, 0), Vector3(0.19, 0.058, 0.222), 0.52, 0.5, GOLD)
		oval(hand, 0.018, -0.015, 0.11, 0.097, 0.085, 0.092, EMERALD)
	if side == -1 and armed:
		_weapon(hand, job)

func _weapon(hand: Node3D, job: String) -> void:
	var hilt := joint(hand, Vector3(0, 0.018, 0.038))
	if role == "head" or job == "Diviner":
		hilt.rotation = Vector3(0.738, 0, 0.361)
		stripe(hilt, Vector3.DOWN * 0.868, Vector3.UP * 0.888, 0.081, LEATHER)
		for level in [-0.81, 0.27, 0.745]:
			taper(hilt, Vector3(0, level, 0), Vector3(0.104, 0.088, 0.104), 0.53, 0.48, BRASS)
		taper(hilt, Vector3(0, 0.865, 0), Vector3(0.252, 0.181, 0.252), 0.53, 0.14, BRASS, 6)
		oval(hilt, 0, 1.01, 0, 0.24, 0.28, 0.24, EMERALD if job == "Diviner" else GOLD)
		oval(hilt, -0.033, 1.068, 0.085, 0.052, 0.052, 0.052, Color.WHITE)
		return
	hilt.rotation = Vector3(1.48, -0.36, 0.274)
	var length := 0.853 if job == "Soldier" else 0.46
	stripe(hilt, Vector3.DOWN * 0.181, Vector3.UP * 0.175, 0.08, SOLE)
	oval(hilt, 0, -0.164, 0, 0.131, 0.138, 0.131, BRASS)
	oval(hilt, 0, 0.167, 0, 0.446, 0.073, 0.121, BRASS)
	taper(hilt, Vector3(0, 0.184 + length * 0.37, 0), Vector3(0.198, length * 0.74, 0.098), 0.381, 0.56, SILVER, 4)
	taper(hilt, Vector3(0, 0.184 + length * 0.87, 0), Vector3(0.198, length * 0.26, 0.098), 0, 0.381, SILVER, 4)

func _features(skin: Color, hair: Color, feminine: bool) -> void:
	oval(head, 0, 0.259, 0, 0.58, 0.629, 0.559, skin)
	oval(head, 0, 0.166, 0.051, 0.486, 0.438, 0.496, skin)
	var blush := skin.lerp(Color("#bc533b"), 0.32)
	eyes = joint(head, Vector3(0, 0.206, 0.259))
	for side in [-1, 1]:
		oval(head, side * 0.281, 0.174, 0.006, 0.124, 0.165, 0.113, skin)
		oval(head, side * 0.29, 0.169, 0.052, 0.059, 0.079, 0.03, blush)
		if kind == "elf":
			taper(head, Vector3(side * 0.343, 0.245, -0.018), Vector3(0.142, 0.29, 0.135), 0, 0.5, skin).rotation.z = -side * 1.05
		if feminine:
			oval(head, side * 0.289, 0.105, 0.028, 0.049, 0.07, 0.05, GOLD)
		var eye := joint(eyes, Vector3(side * 0.115, 0, 0))
		eye.rotation.y = side * 0.377
		oval(eye, 0, 0.007, -0.004, 0.129, 0.154, 0.05, INK)
		oval(eye, 0, -0.006, 0.001, 0.119, 0.137, 0.051, Color("#fff4da"))
		oval(eye, -side * 0.008, 0.006, 0.021, 0.085, 0.141, 0.041, INK)
		oval(eye, -side * 0.008, -0.026, 0.038, 0.056, 0.053, 0.018, Color("#934426") if kind != "elf" else Color("#38805a"))
		oval(eye, -0.021, 0.031, 0.038, 0.036, 0.039, 0.02, Color.WHITE)
		var brow := oval(head, side * 0.126, 0.308, 0.248, 0.164, 0.068 if role == "head" else 0.032, 0.046, hair)
		brow.rotation = Vector3(0, side * 0.38, side * (0.21 if not feminine else -0.087))
		oval(head, side * 0.164, 0.113, 0.224, 0.082, 0.029, 0.025, blush).rotation.y = side * 0.56
	oval(head, 0, 0.135, 0.293, 0.091 if role != "head" else 0.138, 0.084, 0.111, skin)
	oval(head, 0, 0.059, 0.277, 0.092, 0.021, 0.032, Color("#804131"))
	if role == "head" or (kind == "dwarf" and not feminine):
		oval(head, 0, 0.009, 0.149, 0.523, 0.355, 0.381, hair.darkened(0.15))
		for i in range(-2, 3):
			var strand := taper(head, Vector3(i * 0.072, -0.072 + abs(i) * 0.032, 0.287), Vector3(0.197, 0.357, 0.214), 0.51, 0.03, hair.lightened((i + 2) % 2 * 0.16))
			strand.rotation.x = -0.316
		for side in [-1, 1]:
			oval(head, side * 0.109, 0.067, 0.328, 0.27, 0.107, 0.121, hair.lightened(0.19)).rotation.z = -side * 0.38

func _hair(hair: Color, look: int, feminine: bool) -> void:
	if role == "head":
		oval(head, 0, 0.263, -0.171, 0.618, 0.497, 0.351, hair)
		for side in [-1, 1]:
			for i in range(3):
				oval(head, side * (0.268 - i * 0.027), 0.316, 0.01 - 0.097 * i, 0.108, 0.292, 0.163, hair.darkened(i * 0.075)).rotation.x = 0.3
		return
	var top := 0.429
	oval(head, 0, 0.309, -0.102, 0.66, 0.687, 0.53, hair.darkened(0.19))
	oval(head, 0, top, -0.021, 0.664, 0.459, 0.681, hair)
	var parting := 1 if look == 1 else -1
	for i in range(13):
		var a := i * TAU / 13.0
		var layer := hair.darkened((i % 4) * 0.068)
		var pos := Vector3(sin(a) * 0.251, 0.398 + 0.096 * cos(a), cos(a) * 0.238 - 0.036)
		var knot := joint(head, pos)
		knot.rotation = Vector3(0, a, 0)
		var strand := oval(knot, 0, 0, 0, 0.241, 0.344, 0.208, layer)
		strand.rotation = Vector3(-0.61, 0, 0.442 * parting)
		if not feminine and role not in ["keeper", "merchant"]:
			taper(knot, Vector3(0.066 * parting, -0.043, 0.081), Vector3(0.182, 0.274, 0.17), 0.025, 0.52, layer).rotation = Vector3(1.884, 0, parting * -0.52)
		oval(knot, -0.02, 0.047, 0.073, 0.068, 0.19, 0.029, hair.lightened(0.115)).rotation = Vector3(-0.61, 0, 0.442 * parting)
	for i in range(-2, 3):
		var fringe := taper(head, Vector3(0.101 * i, 0.403 + 0.022 * i * parting, 0.298 - i*i*0.015), Vector3(0.169, 0.236, 0.117), 0.55, 0.006, hair.lightened(0.026 * (i + 2)))
		fringe.rotation = Vector3(-0.133, 0.31 * i, -0.54 * parting)
	for side in [-1, 1]:
		oval(head, side * 0.252, 0.278, 0.136, 0.116, 0.367, 0.159, hair.darkened(0.1)).rotation.x = -0.17
	if role == "resident" and feminine:
		oval(head, 0, 0.388, -0.391, 0.408, 0.416, 0.404, hair)
		oval(head, 0, 0.379, -0.322, 0.435, 0.07, 0.42, BRASS)
	elif feminine and (look == 1 or role == "guide"):
		for side in [-1, 1]:
			for i in range(3):
				oval(head, side * (0.227 + 0.027 * i), 0.233 - 0.145 * i, -0.201, 0.243 - i * 0.039, 0.248, 0.268, hair.darkened(i * 0.084))
			oval(head, side * 0.29, 0.186, -0.13, 0.161, 0.102, 0.152, ROSE)
	elif feminine or look == 1:
		oval(head, 0, 0.263, -0.316, 0.315, 0.264, 0.215, BRASS)
		oval(head, 0, 0.095, -0.423, 0.37, 0.665, 0.298, hair).rotation.x = 0.39
	elif role not in ["merchant","keeper"]:
		for i in range(4):
			var lock := taper(head, Vector3(i * 0.06 - 0.09, 0.6, 0.063 - 0.068 * i), Vector3(0.191, 0.237, 0.195), 0, 0.5, hair.lightened(i * 0.028))
			lock.rotation = Vector3(-0.72, 0, 0.58 - 0.314 * i)
	if role not in ["guide", "keeper", "merchant"]:
		for i in range(6):
			var angle := i * PI / 3
			var tuft := oval(head, sin(angle) * 0.146, 0.566, cos(angle) * 0.156 - 0.024, 0.154, 0.24, 0.339, hair.lightened(i % 2 * 0.07))
			tuft.rotation = Vector3(0.563, angle + 0.355, -0.136)
		for i in range(-3,4):
			var color := hair.lightened(0.028 * (3 + i))
			var strand := oval(head, i * 0.067, 0.451 - i*i*0.009, -0.221, 0.166, 0.48, 0.254, color)
			strand.rotation = Vector3(0.67, i * -0.23, i * 0.16)
			taper(head, Vector3(i * 0.083, 0.265 - i*i*0.006, -0.303 + i*i*0.016), Vector3(0.17, 0.246, 0.143), 0.51, 0.011, color.darkened(0.076), 7).rotation = Vector3(0.55, -i * 0.18, i * 0.23)

func _headwear(coat: Color) -> void:
	if role == "head":
		# A small scholar's cap, with a brass band and a pair of lapis feathers.
		var cap := joint(head, Vector3(0, 0.506, -0.047))
		cap.rotation.z = -0.12
		oval(cap, 0, 0.036, 0, 0.761, 0.305, 0.728, coat.darkened(0.18))
		taper(cap, Vector3.ZERO, Vector3(0.694, 0.066, 0.677), 0.52, 0.50, BRASS)
		for i in 2:
			oval(cap, -0.302, 0.10 + i * 0.035, 0.129 - i * 0.064, 0.092, 0.266, 0.066, Color("#47c3ec") if i else Color("#2467b8")).rotation.z = 0.81 - i * 0.54
		oval(cap, -0.26, 0.02, 0.222, 0.102, 0.108, 0.076, GOLD)
	if role == "guide":
		oval(head, 0, 0.505, -0.036, 0.858, 0.483, 0.86, coat)
		taper(head, Vector3(0, 0.477, -0.047), Vector3(0.887, 0.129, 0.85), 0.461, 0.496, IVORY).rotation.x = 0.042
		oval(head, 0, 0.492, 0.38, 0.112, 0.117, 0.061, coat)
		oval(head, 0, 0.492, 0.408, 0.062, 0.062, 0.032, GOLD)
	if role == "keeper":
		taper(head, Vector3(0, 0.546, 0), Vector3(1.013, 0.101, 1.035), 0.365, 0.54, Color("#d59c40"))
		taper(head, Vector3(0, 0.641, 0), Vector3(0.76, 0.246, 0.821), 0.32, 0.5, Color("#ddad52"))
		taper(head, Vector3(0, 0.591, 0), Vector3(0.756, 0.061, 0.794), 0.47, 0.49, coat)
		oval(head, -0.264, 0.644, 0.302, 0.12, 0.3, 0.077, Color("#678bcb")).rotation.z = 0.62
	if role == "merchant":
		oval(head, 0, 0.489, -0.028, 0.831, 0.479, 0.811, coat)
		taper(head, Vector3(0, 0.441, -0.008), Vector3(0.872, 0.09, 0.868), 0.485, 0.476, Color("#963731")).rotation.z = 0.065
		oval(head, -0.275, 0.445, 0.285, 0.133, 0.128, 0.07, BRASS)

func _dew() -> void:
	var jade := Color("#22c8c1")
	oval(body, 0, 0.373, 0, 1.123, 0.752, 0.991, jade)
	oval(body, 0, 0.466, -0.062, 0.95, 0.754, 0.87, jade)
	oval(body, 0.096, 0.79, -0.049, 0.248, 0.383, 0.261, jade).rotation.z = -0.57
	oval(body, -0.22, 0.681, 0.235, 0.156, 0.061, 0.109, Color("#a9faff")).rotation.z = 0.554
	oval(body, -0.117, 0.736, 0.252, 0.068, 0.063, 0.061, Color.WHITE)
	eyes = joint(body, Vector3(0, 0.447, 0.445))
	for side in [-1, 1]:
		oval(eyes, 0.166 * side, 0, 0, 0.111, 0.215, 0.096, INK)
		oval(eyes, 0.166 * side - 0.009, 0.043, 0.042, 0.045, 0.057, 0.039, Color.WHITE)
		oval(body, 0.249 * side, 0.324, 0.444, 0.119, 0.048, 0.054, Color("#79f2de")).rotation.y = side * 0.37
		oval(body, 0.037 * side, 0.332, 0.495, 0.095, 0.028, 0.022, INK).rotation.z = side * 0.37

func _quadruped() -> void:
	var fox := kind == "fox"
	var fur := Color("#ec6c28") if fox else Color("#c1946e")
	var velvet := Color("#64332c") if fox else Color("#ebaf9c")
	chest = joint(body, Vector3(0, 0.523, -0.032))
	oval(chest, 0, 0.072, -0.078, 0.705, 0.744, 1.176 if fox else 0.918, fur)
	oval(chest, 0, 0.076, 0.241, 0.638, 0.652, 0.698, IVORY)
	for hind in [true, false]:
		for side in [-1, 1]:
			var leg := joint(body, Vector3(0.193 * side, 0.483, -0.331 if hind else 0.303))
			legs.append(leg)
			var stout: bool = hind and not fox
			oval(leg, 0, -0.073, 0.018, 0.422 if stout else 0.224, 0.568, 0.593 if stout else 0.272, fur)
			oval(leg, 0, -0.248, 0.059, 0.195, 0.313, 0.202, velvet if fox else IVORY)
			oval(leg, 0, -0.382, 0.12, 0.241, 0.209, 0.413 if stout else 0.306, IVORY if not fox else SOLE)
	tail = joint(chest, Vector3(0, 0.077, -0.474))
	if fox:
		oval(tail, 0, 0.431, -0.109, 0.493, 0.98, 0.518, fur)
		taper(tail, Vector3(0, 0.992, -0.135), Vector3(0.471, 0.524, 0.491), 0.015, 0.48, IVORY).rotation.x = -0.132
	else:
		oval(tail, 0, 0.053, -0.084, 0.415, 0.413, 0.416, IVORY)
	head = joint(chest, Vector3(0, 0.39, 0.443))
	oval(head, 0, 0, 0, 0.858, 0.775, 0.703, fur if fox else Color("#e4c5a8"))
	eyes = joint(head, Vector3(0, 0.035, 0.306))
	for side in [-1, 1]:
		oval(eyes, 0.185 * side, 0, 0, 0.125, 0.182, 0.093, INK)
		oval(eyes, 0.185 * side - 0.015, 0.033, 0.046, 0.048, 0.059, 0.03, Color.WHITE)
		oval(head, 0.091 * side, -0.098, 0.34, 0.239, 0.185, 0.219, IVORY)
		var ear := joint(head, Vector3(0.212 * side, 0.237, -0.049))
		ears.append(ear)
		if fox:
			taper(ear, Vector3(0, 0.205, 0), Vector3(0.33, 0.51, 0.289), 0.018, 0.51, velvet, 6)
			taper(ear, Vector3(0, 0.113, 0.008), Vector3(0.316, 0.362, 0.322), 0.167, 0.54, fur, 6)
			taper(ear, Vector3(0, 0.164, 0.082), Vector3(0.201, 0.28, 0.195), 0, 0.539, IVORY, 6)
			taper(head, Vector3(side * 0.304, -0.107, 0.083), Vector3(0.371, 0.407, 0.315), 0, 0.51, IVORY).rotation.z = -side * 1.32
		else:
			oval(ear, 0, 0.365, 0, 0.273, 0.97, 0.228, IVORY)
			oval(ear, 0, 0.387, 0.061, 0.148, 0.746, 0.143, Color("#e8837e"))
	oval(head, 0, -0.06, 0.447, 0.109, 0.085, 0.066, INK if fox else Color("#af584f"))
	if not fox:
		for i in range(3):
			var angle := i * TAU / 3
			oval(head, 0.23 + sin(angle) * 0.066, 0.288 + cos(angle) * 0.057, 0.168, 0.137, 0.151, 0.1, Color("#61a654"))
		oval(head, 0.23, 0.288, 0.223, 0.067, 0.062, 0.039, GOLD)

func pose(stride: float, walking: bool, time: float, hit: float) -> void:
	var blink := fmod(time + 0.47, 4.17)
	eyes.scale.y = 0.106 if blink < 0.122 else 1.0
	if kind == "slime":
		var bounce := maxf(0, sin(stride)) if walking else pow(maxf(0, sin(time * 2.18)), 4.0) * 0.32
		var squash := maxf(0, -sin(stride)) if walking else sin(time * 3.3) * 0.31
		var stretch := 0.103 * bounce - 0.148 * squash - 0.23 * absf(hit)
		body.scale = Vector3(1 - stretch * 0.6, 1 + stretch, 1 - stretch * 0.6)
		body.position.y = bounce * 0.24
		body.position.z = hit * 0.193
	elif kind in ["fox", "hare"]:
		_pet_pose(stride, walking, time, hit)
	else:
		_traveler_pose(stride, walking, time, hit)

func _pet_pose(stride: float, walking: bool, time: float, hit: float) -> void:
	var fox := kind == "fox"
	var wave := sin(stride) if walking else 0.0
	var hop := maxf(0.0, wave) if walking else 0.47 * pow(maxf(0.0, sin(time * 2.02)), 8.0)
	body.position.y = absf(wave) * 0.069 if fox else hop * 0.274
	chest.position.y = 0.523 + sin(time * 3.16) * 0.019
	body.position.z = hit * 0.155
	chest.rotation.x = (wave * 0.132 if not fox else 0.0) + hit * 0.32
	head.rotation.y = 0.24 * sin(time * 1.84) if not walking else 0.0
	head.rotation.x = -0.104 + 0.127 * sin(time * 2.915) + hit * 0.33
	tail.rotation.x = -0.91 + 0.147 * sin(time * 4.27)
	tail.rotation.z = sin(time * 4.01) * 0.557 + 0.19
	for i in range(2):
		var side := i * 2 - 1
		ears[i].rotation.z = -side * (0.271 + 0.206 * pow(maxf(0, sin(time * 3.13 + i)), 6))
		ears[i].rotation.x = -0.23 - 0.36 * hop + 0.105 * sin(time * 2.17 + i)
	for i in legs.size():
		var direction := (1 if i in [0, 3] else -1) if fox else (-1 if i < 2 else 1)
		legs[i].rotation.x = direction * wave * 0.643
		legs[i].position.y = 0.483 + maxf(0, direction * cos(stride)) * 0.118 if walking else 0.483

func _traveler_pose(stride: float, walking: bool, time: float, hit: float) -> void:
	var wave := sin(stride) if walking else 0.0
	var breath := sin(time * 2.57)
	var gesture := pow(maxf(0, sin(time * 1.31)), 4)
	var twist := wave * 0.12 if walking else sin(time * 1.07) * 0.076
	var hip_swing := wave * 0.543
	# The two planted leg segments total 0.88 units. Lower the pelvis by
	# the loss in vertical reach at full stride to keep that boot grounded.
	body.position.y = (cos(hip_swing) - 1.0) * 0.88 * body.scale.y
	body.position.z = hit * 0.116
	chest.position.x = wave * 0.038 if walking else breath * 0.009
	chest.position.y = 1.1 + breath * 0.012
	chest.rotation = Vector3(0.072 if walking else 0.0, -twist - hit * 0.28, 0.015 * breath)
	chest.rotation.x += hit * 0.337
	head.rotation.y = -twist if walking else 0.167 * sin(time * 1.21)
	head.rotation.x = -0.235 + breath * 0.025
	head.rotation.z = 0
	if cloak:
		cloak.rotation.x = 0.27 + 0.26 * absf(wave) + 0.044 * sin(time * 3.13)
	for i in range(2):
		var side := i * 2 - 1
		var swing := side * wave
		var lift := maxf(0, cos(stride) * side) if walking else 0.0
		# A bent trailing knee lifts the sole. Counterrotation keeps the
		# planted boot level at the opposite end of the same stride.
		legs[i].rotation.x = -side * hip_swing - lift * 0.33
		knees[i].rotation.x = lift * 0.679
		feet[i].rotation.x = -legs[i].rotation.x - knees[i].rotation.x + lift * 0.231
		var carry := armed and i == 0
		arms[i].rotation = Vector3(swing * (0.132 if carry else 0.467), 0, side * (0.157 + 0.028 * breath))
		elbows[i].rotation = Vector3(-0.572 if carry else -0.205 - 0.19 * absf(wave), 0, 0)
		if i == 0:
			arms[i].rotation.x -= maxf(0, hit) * 1.08
	if walking:
		return
	match role:
		"head":
			head.rotation.x += gesture * 0.274
			chest.rotation.x += gesture * 0.086
			elbows[1].rotation.x -= gesture * 1.13
		"guide":
			arms[1].rotation.z += 0.853 * gesture
			elbows[1].rotation.x -= 1.68 * gesture
			elbows[1].rotation.z += (0.74 + sin(time * 10.5) * 0.371) * gesture
			head.rotation.z += gesture * 0.153
		"keeper":
			head.rotation.y += sin(time * 1.28) * 0.433
			arms[0].rotation.x -= 0.37 * gesture
			elbows[0].rotation.x -= 1.009 * gesture
		"merchant":
			head.rotation.x += gesture * 0.281
			elbows[1].rotation.x -= 0.74
			elbows[0].rotation.x -= 0.77 + gesture * 0.29
			arms[1].rotation.z -= 0.57
			arms[0].rotation.z += 0.5
		"resident":
			head.rotation.z = sin(time * 1.78) * 0.147
			for i in range(2):
				elbows[i].rotation.x = -0.92
				arms[i].rotation.z = (1 - i * 2) * 0.18
				elbows[i].rotation.z = (1 - i * 2) * 0.69
