extends "res://scripts/miniature.gd"
## Model space faces +Z. Every hierarchy starts at ground level, with
## separate pivots for the head, hands, knees and carried equipment.
const LocalPets = preload("res://scripts/gion_pet.gd")
var local_pet: LocalPets
const ROWAN = preload("res://assets/cast/rowan.glb")
const BOOT_SOLE := Vector3(0, -0.14, 0.08)
const PETS = {
	"fox": preload("res://assets/cast/fox.glb"),
	"hare": preload("res://assets/cast/hare.glb"),
	"slime": preload("res://assets/cast/slime.glb"),
}
const Models = preload("res://scripts/traveler_models.gd")
var model_id := ""
const Gear = preload("res://scripts/traveler_gear.gd")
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
const EARTH_ROBE := Color("24764f")
const FIRE_ROBE := Color("ba352c")
const MOORE_ROBE := Color("5d398d")

var kind: String
var role: String
var body: Node3D
var chest: Node3D
var head: Node3D
var eyes: Node3D
var tail: Node3D
var ears: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var armed := false
var using_tool := false
var carry_hand := 0
var off_hand := -1
var holds_book := false
var robe_hem: MeshInstance3D
var skirt: Node3D
var _hem_materials: Array[ShaderMaterial] = []
var mantle: Node3D
var pouch: Node3D
var is_rowan := false
var traveler := false
var long_skirt := false

func build(id: String, coat: Color, hair: Color, skin: Color, look: int, feminine: bool, persona: String, job: String, equipment: Dictionary, dyes: Dictionary = {}) -> void:
	kind = id
	role = persona
	if kind in LocalPets.IDS:
		local_pet=LocalPets.new()
		add_child(local_pet)
		local_pet.build(kind)
		body=local_pet.body
		head=local_pet.head
		eyes=local_pet.eyes
		return
	if kind in PETS:
		_pet()
		return
	armed = equipment.has("weapon") or role == "head"
	if role.is_empty() and kind in ["human", "elf", "dwarf"]:
		traveler = true
		is_rowan = kind == "human" and look == 0 and not feminine
		_traveler(coat, hair, skin, look, feminine, job, equipment, dyes.duplicate())
		return
	body = joint(self, Vector3.ZERO)
	var dwarf := kind == "dwarf"
	if dwarf:
		body.scale = Vector3(1.15, 0.87, 1.06)
	elif kind == "elf":
		body.scale.x = 0.95
	var armour: bool = equipment.get("chest") == "armour"
	long_skirt = role in ["head", "guide","witch","nurse"] or (role == "resident" and not dwarf)
	match role:
		"witch":
			feminine=true
			hair=Color("a74f2e") if coat==EARTH_ROBE else Color("ffd891") if coat==FIRE_ROBE else Color("462854")
			if coat==EARTH_ROBE: look=1
		"nurse":
			feminine=true
			coat=Color("f1fffa")
			hair=Color("70343e")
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
	var sage:=role=="witch" and coat!=MOORE_ROBE
	var shirt := coat if role=="head" or sage else IVORY
	taper(chest, Vector3(0, 0.259, 0), Vector3(0.645, 0.58, 0.43), 0.53, 0.399, shirt)
	oval(chest, 0, 0.485, 0, 0.70, 0.30, 0.45, shirt)
	taper(chest, Vector3(0, 0.61, 0.01), Vector3(0.385, 0.22, 0.36), 0.38, 0.54, coat)
	if long_skirt:
		var trim := BRASS if role=="head" or sage else IVORY
		taper(chest, Vector3(0, -0.38, 0), Vector3(0.9, 1.02, 0.74), 0.29, 0.548, coat)
		taper(chest, Vector3(0, -0.866, 0), Vector3(1, 0.05, 0.83), 0.49, 0.50, trim)
		taper(chest, Vector3(0, -0.901, 0), Vector3(0.958, 0.061, 0.78), 0.49, 0.5, coat.darkened(0.3))
		if role=="head" or sage:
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
	var sleeve := coat if role in ["guide", "head"] or (role=="witch" and coat!=MOORE_ROBE) else IVORY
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

func _weapon(hand: Node3D, job: String, tint := Color.TRANSPARENT, finish: Dictionary = {}) -> Node3D:
	var hilt := joint(hand, Vector3(0, 0.018, 0.038))
	hilt.name = "Hilt"
	if role == "head" or job == "Diviner":
		hilt.rotation = Vector3(0.738, 0, 0.361)
		stripe(hilt, Vector3.DOWN * 0.868, Vector3.UP * 0.888, 0.081, LEATHER)
		for level in [-0.81, 0.27, 0.745]:
			taper(hilt, Vector3(0, level, 0), Vector3(0.104, 0.088, 0.104), 0.53, 0.48, BRASS)
		taper(hilt, Vector3(0, 0.865, 0), Vector3(0.252, 0.181, 0.252), 0.53, 0.14, BRASS, 6)
		oval(hilt, 0, 1.01, 0, 0.24, 0.28, 0.24, EMERALD if job == "Diviner" else GOLD)
		oval(hilt, -0.033, 1.068, 0.085, 0.052, 0.052, 0.052, Color.WHITE)
		return hilt
	hilt.rotation = Vector3(1.48, -0.36, 0.274)
	var trim: Color = finish.get("trim",BRASS)
	var steel: Color = tint if tint.a > 0.0 else finish.get("edge",SILVER)
	if job in ["axe","blade"]:
		stripe(hilt,Vector3.DOWN*.21,Vector3.UP*.73,.072,finish.get("wood",LEATHER))
		oval(hilt,0,-.19,0,.13,.11,.13,trim)
		if job == "axe":
			var plate: Color = tint if tint.a > 0.0 else finish.get("plate",SILVER)
			for side: float in [-1.,1.]:
				var wing := joint(hilt,Vector3(0,.63,0))
				wing.rotation.z = PI*.5*side
				taper(wing,Vector3.UP*.135,Vector3(.44,.26,.13),.56,.21,plate,6)
				oval(wing,0,.25,0,.51,.095,.09,finish.get("edge",IVORY))
			oval(hilt,0,.63,0,.19,.2,.16,finish.get("trim",GOLD))
		else:
			oval(hilt,0,.15,0,.33,.10,.17,trim)
			for n in 5:
				var curve := joint(hilt,Vector3(n*n*.006,.24+n*.15,0))
				curve.rotation.z = -.08*n
				taper(curve,Vector3.ZERO,Vector3(.24,.20,.094),.04 if n==4 else .53,.47,steel,4)
		return hilt
	var length := 0.853 if job == "Soldier" else 0.46
	stripe(hilt, Vector3.DOWN * 0.181, Vector3.UP * 0.175, 0.08, finish.get("leather",SOLE))
	oval(hilt, 0, -0.164, 0, 0.131, 0.138, 0.131, trim)
	oval(hilt, 0, 0.167, 0, 0.446, 0.073, 0.121, trim)
	taper(hilt, Vector3(0, 0.184 + length * 0.37, 0), Vector3(0.198, length * 0.74, 0.098), 0.381, 0.56, steel, 4)
	taper(hilt, Vector3(0, 0.184 + length * 0.87, 0), Vector3(0.198, length * 0.26, 0.098), 0, 0.381, steel, 4)
	return hilt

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
	if role == "head" or (kind == "dwarf" and not feminine and not traveler):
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
	if role=="witch":
		var earth:=coat==EARTH_ROBE
		var fire:=coat==FIRE_ROBE
		var cap := joint(head,Vector3(0,.49,-.02))
		cap.rotation.z=-.13 if earth else .12
		if earth: cap.scale=Vector3(1.08,.79,1.)
		if fire: cap.scale=Vector3(.90,.86,.96)
		var underside:=coat.darkened(.41) if earth or fire else Color("392858")
		var ribbon:=Color("bc792e") if earth else Color("6d202c") if fire else Color("c35350")
		var stone:=Color("bff650") if earth else Color("ff9b1a") if fire else Color("64ffe4")
		taper(cap,Vector3.ZERO,Vector3(1.35,.072,1.24),.48,.50,underside)
		taper(cap,Vector3(0,.034,0),Vector3(1.36,.022,1.24),.48,.48,GOLD)
		taper(cap,Vector3(0,.31,0),Vector3(.96,.59,.87),.14,.5,coat)
		taper(cap,Vector3(.056,.68,0),Vector3(.9,.27,.82),.01,.16,coat).rotation.z=-.46
		taper(cap,Vector3(0,.132,0),Vector3(.90,.106,.84),.42,.5,ribbon)
		oval(cap,0,.13,.39,.17,.17,.08,GOLD)
		oval(cap,0,.13,.434,.10,.11,.043,stone)
		if earth:
			for i in 3:
				oval(cap,-.31-i*.054,.39-i*.084,.23,.128,.38,.079,Color("91cc52").darkened(.16*i)).rotation.z=.28+.51*i
			oval(cap,-.258,.19,.32,.162,.16,.118,GOLD)
		elif fire:
			for i in 3:
				taper(cap,Vector3(.28+i*.048,.39-i*.078,.208),Vector3(.148,.45-i*.055,.11),.01,.54,Color("ffbd31").lerp(Color("f5531a"),i*.49)).rotation.z=-.18-i*.39
			oval(cap,.239,.185,.313,.15,.164,.113,GOLD)
	if role=="nurse":
		taper(head,Vector3(0,.53,.025),Vector3(.89,.32,.76),.42,.5,IVORY)
		taper(head,Vector3(0,.46,.025),Vector3(.9,.068,.79),.49,.5,Color("348681"))
		stripe(head,Vector3(-.095,.57,.41),Vector3(.095,.57,.41),.066,ROSE)
		stripe(head,Vector3(0,.47,.41),Vector3(0,.67,.41),.066,ROSE)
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

# Blender empties are the same local pivots used by the procedural cast.
# Bind them once so walk, combat, gestures and blinking share the pose code.
func _traveler(coat: Color, hair: Color, skin: Color, look: int, feminine: bool, job: String, equipment: Dictionary, dyes: Dictionary) -> void:
	# Juniper and the default complexion and hair retain the GLB's full palette.
	if not coat.is_equal_approx(Color("#286653")): dyes["Trim"] = coat
	var look_data := Models.variant(kind,feminine,look)
	model_id = look_data[0]
	if model_id!="Rowan" or not hair.is_equal_approx(Color(look_data[1])): dyes["Hair"] = hair
	if not skin.is_equal_approx(Color("#efbd95")): dyes["Skin"] = skin
	var rig := ROWAN.instantiate() as Node3D
	body = rig.get_node("Body")
	chest = body.get_node("Chest")
	head = chest.get_node("Head")
	var portrait: PackedScene = look_data[2]
	if portrait:
		# Mount the sculpt at the authored neck, before tinting or fitting hats.
		var socket := head.transform
		head.free()
		var source := portrait.instantiate()
		head = source.get_node("Head")
		source.remove_child(head)
		# Free the import wrapper first to release ownership of the subtree.
		source.free()
		chest.add_child(head)
		head.transform = socket
	if model_id!="Rowan":
		Models.fit(body,head,kind,feminine,model_id)
		if not equipment.has("chest"):
			dyes["Linen"] = Color(look_data[3])
			dyes["Cream"] = Color(look_data[3]).lerp(Color("#8b5a32"),.29)
	eyes = head.get_node("Eyes")
	_paint_model(rig,dyes)
	add_child(rig)
	for side in ["L", "R"]:
		var leg := body.get_node("Leg" + side)
		var knee := leg.get_node("Knee" + side)
		legs.append(leg)
		knees.append(knee)
		feet.append(knee.get_node("Foot" + side))
		var arm := chest.get_node("Arm" + side)
		arms.append(arm)
		elbows.append(arm.get_node("Elbow" + side))
	Gear.apply(self,equipment,job,dyes)
	Models.tailor(self,look_data,coat,skin,equipment,hair)
	# Only the hem needs animation. Do not reserve renderer instance slots
	# on every mesh in a crowded village. Isolate the imported swatches
	# from other travelers. Tailored panels already have their own dyes.
	if robe_hem:
		for i in robe_hem.mesh.get_surface_count():
			var paint:=robe_hem.get_surface_override_material(i).duplicate() as ShaderMaterial
			robe_hem.set_surface_override_material(i,paint)
			_hem_materials.append(paint)
	elif skirt:
		for panel:MeshInstance3D in skirt.get_children():
			_hem_materials.append(panel.get_surface_override_material(0))

func _pet() -> void:
	body = _model(PETS[kind])
	if kind == "slime":
		eyes = body.get_node("Eyes")
		return
	chest = body.get_node("Chest")
	head = chest.get_node("Head")
	eyes = head.get_node("Eyes")
	tail = chest.get_node("Tail")
	ears.assign([head.get_node("EarL"), head.get_node("EarR")])
	for i in 4:
		legs.append(body.get_node("Leg%d" % i))

func pose(stride: float, walking: bool, time: float, hit: float, walk_progress := float(walking), run := 0.) -> void:
	var travel:=smoothstep(0.,1.,walk_progress)
	if local_pet:
		local_pet.pose(stride,walking,time,hit,run,travel)
		return
	if traveler:
		var blink_time := fmod(time + 0.55, 4.17)
		var blink := smoothstep(0.0, 0.07, blink_time) * (1.0 - smoothstep(0.14, 0.25, blink_time))
		eyes.scale.y = lerpf(1.0, 0.106, blink)
		if painted_face:
			painted_face.set_shader_parameter("blink", blink)
		_traveler_pose(stride, travel, time, hit, run)
		return
	var eyelid:=fposmod(time+.55,4.17)
	eyes.scale.y=1.-.894*smoothstep(0.,.069,eyelid)*(1.-smoothstep(.114,.225,eyelid))
	if kind == "slime":
		var bounce := lerpf(pow(maxf(0, sin(time * 2.18)), 4.0) * 0.32,maxf(0.,sin(stride)),travel)
		var squash := lerpf(sin(time * 3.3) * 0.31,maxf(0.,-sin(stride)),travel)
		var stretch := 0.103 * bounce - 0.148 * squash - 0.23 * absf(hit)
		body.scale = Vector3(1 - stretch * 0.6, 1 + stretch, 1 - stretch * 0.6)
		body.position.y = bounce * (.24+.18*run*travel)
		body.rotation.x = .15*run*travel*sin(stride-.6)
		body.position.z = hit * 0.193
	elif kind in ["fox", "hare"]:
		_pet_pose(stride, travel, time, hit, run*travel)
	else:
		_villager_pose(stride, walking, time, hit)

func _pet_pose(stride: float, travel: float, time: float, hit: float, run: float) -> void:
	var fox := kind == "fox"
	var wave := sin(stride)*travel
	var hop := maxf(0.0,wave)+(1.-travel)*.47*pow(maxf(0.,sin(time*2.02)),8.)
	body.position.y = absf(wave) * 0.091 if fox else hop * 0.274 + maxf(0.0, -wave) * 0.104
	body.position.y += run*hop*(.149 if fox else .13)
	chest.position.y = 0.523 + sin(time * 3.16) * 0.019
	body.position.z = hit * 0.155
	chest.rotation.x = (wave * 0.132 if not fox else 0.0) + hit * 0.32 + run*.18*cos(stride)
	head.rotation.y = (0.21 * sin(time * 1.84) - .075)*(1.-travel)
	head.rotation.x = (-.11 if fox else -.065) + .088 * sin(time * 2.915) + hit * .33
	tail.rotation.x = -0.91 + 0.147 * sin(time * 4.27) + run*(.38+.22*sin(stride-.48))
	tail.rotation.z = sin(time * 4.01) * (0.557-.32*run) + 0.19 + .18*wave
	for i in range(2):
		var side := i * 2 - 1
		ears[i].rotation.z = -side * ((0.271 if fox else 0.215) + 0.18 * pow(maxf(0, sin(time * 3.13 + i)), 6))
		ears[i].rotation.x = (-0.23 if fox else -0.465) - 0.36 * hop + 0.105 * sin(time * 2.17 + i) - run*(.32+.24*sin(stride-.46))
	for i in legs.size():
		var direction := (1 if i in [0, 3] else -1) if fox else (-1 if i < 2 else 1)
		# Change from a diagonal trot to a bound with staggered landing.
		var phase := stride + (0. if i<2 else PI) + .27*(i%2)
		var extension := lerpf(direction*wave*.53,sin(phase)*.84*travel,run)
		var lift := travel*lerpf(maxf(0.,direction*cos(stride))*.118,maxf(0.,cos(phase))*.196,run)
		legs[i].rotation.x = -extension
		legs[i].position.y = .483
		if travel>0.:
			var foot := body.transform*(legs[i].transform*Vector3(0,-.483,.08))
			legs[i].position.y += lift + run*hop*.09 - foot.y*travel

func _place_foot(i: int, offset: Vector3, pitch: float, yaw: float) -> void:
	var thigh := -knees[i].position.y
	var shin := -feet[i].position.y
	var cos_knee := (offset.length_squared() - thigh * thigh - shin * shin) / (2.0 * thigh * shin)
	var bend := acos(clampf(cos_knee, -1.0, 1.0))
	var forward := atan2(offset.z, Vector2(offset.x, offset.y).length())
	var flex := atan2(shin * sin(bend), thigh + shin * cos(bend))
	legs[i].basis = Basis(Vector3.BACK, atan2(offset.x, -offset.y)) * Basis(Vector3.RIGHT, -forward - flex)
	knees[i].rotation.x = bend
	feet[i].basis = (legs[i].basis * knees[i].basis).transposed() * Basis.from_euler(Vector3(pitch, yaw, 0))

func _traveler_pose(stride: float, walk: float, time: float, hit: float, run: float) -> void:
	var sprint := walk*run
	var idle := 1.0 - walk
	var wave := sin(stride) * walk
	var passing := cos(stride)
	var breath_phase := time * 2.02 + 0.26 * sin(time * 0.73)
	var breath := sin(breath_phase) * idle
	var shift := sin(time * 0.93) * idle
	var glance := sin(time * 0.81 + 0.33 * sin(time * 0.52))
	glance *= smoothstep(0.55, 0.97, absf(glance)) * idle
	var sway := 0.0 if using_tool else 0.044 * shift - 0.042 * passing * walk
	var travel := wave * (1.0 - 0.26 * passing * passing)
	var drop := 0.018 + 0.104 * travel * travel
	# The running center of mass dips on the supporting leg, then rises
	# through the brief flight between one foot leaving and the next landing.
	drop = lerpf(drop,.114*passing*passing-.033,sprint)
	body.position = Vector3(sway * body.scale.x, -drop * body.scale.y, hit * 0.116)
	var turn := (0.106+.085*run) * wave + 0.049 * shift - 0.005
	var windup := hit * (0.28 if carry_hand == 1 else -0.28)
	chest.position.y = 1.1 + 0.018 * breath
	chest.rotation = Vector3(0.056 * walk + sprint*(.186+.04*cos(2.*stride)) - 0.022 * breath + hit * 0.337, turn + windup, 0.42 * sway)
	var nod := 0.037 * sin(breath_phase - 0.42) * idle + 0.018 * wave * wave
	head.rotation = Vector3(-0.15 - 0.036 * walk - .146*sprint + nod, 0.134 * idle - turn * 0.77 + 0.24 * glance,
			-0.28 * sway - 0.047 * glance)
	if mantle:
		# Delay the light cloth behind the shoulders. The leather bag moves
		# only a little around its loop on the belt.
		mantle.rotation=Vector3(.38+.038*breath+.116*walk+.154*sprint+.062*walk*sin(2.*stride-.6),-.09*wave,.034*wave)
		pouch.rotation.x=-.13-.053*walk*(1.+cos(2.*stride-.42))
		pouch.rotation.z=-.09+.1*wave
	if robe_hem or skirt:
		# The torso leans over the belt while the hem hangs from the hips.
		# Counter the upper body's twist so the hem leads with the knee.
		var hem:Node3D=robe_hem if robe_hem else skirt
		hem.basis=chest.basis.transposed()*Basis.from_euler(Vector3(-.036*walk,-.097*wave,0.))
		var flare:=.12*walk+.22*sprint
		if robe_hem and not long_skirt: flare+=.145*sprint
		for paint in _hem_materials:
			paint.set_shader_parameter("hem_flare",flare)
	var arm_swing := sin(stride - 0.19) * walk
	for i in 2:
		var side := i * 2 - 1
		var lift := maxf(0.0, side * passing)
		lift *= lift * walk
		var offset := Vector3(
			side * 0.09 * idle - sway,
			drop - legs[i].position.y - BOOT_SOLE.y + lift * (0.129 - 0.031 * side * wave),
			side * (0.405 * travel - 0.055 * idle) - lift * 0.046
		)
		var toe_roll := lift * (0.11 - 0.29 * side * wave)
		if sprint>0.:
			var phase := passing*side
			var airborne := smoothstep(-.55,.85,phase)
			# Draw the heel under the seat on recovery, then reach forward
			# below the hem rather than lifting the knee through the belt.
			var draped:=robe_hem!=null or skirt!=null
			var reach:=.399 if draped else .48
			var rise := .092*smoothstep(-.52,.22,phase)+airborne*(.145-.095*side*wave)
			if draped:
				# Tuck the raised boot before it would cross the back seam.
				offset.z+=sprint*.137*airborne*maxf(0.,-side*wave)
				rise-=.019*airborne
			else:
				rise+=.058*airborne
			offset.z += sprint*(side*(reach*wave-.405*travel)-.085*airborne-.04*lift)
			offset.y += sprint*(rise-lift*(.129-.031*side*wave))
			toe_roll=lerpf(toe_roll,airborne*(.53-.52*side*wave),sprint)
		_place_foot(i, offset, toe_roll, (-0.64 if i == 0 else 0.36) * idle)
		if robe_hem:
			robe_hem.set_blend_shape_value(i, clampf(side*wave+.69*lift,0.,1.)*(1.-.16*sprint))

		var swing := side * arm_swing
		var rest := sin(breath_phase - 0.64 + side * 0.24) * idle
		var arm := arms[i]
		var elbow := elbows[i]
		if armed and i == carry_hand:
			var carry := -0.118 if i == 1 else 0.0
			arm.rotation = Vector3(carry + 0.092 * swing + 0.018 * rest, 0, side * (0.168 + 0.012 * rest))
			elbow.rotation = Vector3(-0.717 if i == 1 else -0.572, 0, 0)
		elif i == off_hand and holds_book:
			arm.rotation = Vector3(-0.12 + 0.045 * swing, 0, side * 0.21)
			elbow.rotation = Vector3(-0.895 - 0.18 * maxf(hit, 0.0), 0, 0)
		elif i == off_hand:
			arm.rotation = Vector3(-0.085 + 0.072 * swing, 0, side * 0.225)
			elbow.rotation = Vector3(-0.65, 0, 0)
		else:
			arm.rotation = Vector3(0.074 * idle + 0.39 * swing + 0.028 * rest, 0,
					side * ((0.216 if model_id in ["Kilroy","Teddy","Faye"] else 0.157) + 0.047 * walk + 0.022 * rest))
			elbow.rotation = Vector3(-0.31 + 0.12 * swing - 0.035 * rest, 0, 0)
		if sprint>0.:
			if (armed and i==carry_hand) or i==off_hand:
				arm.rotation.x+=sprint*(.11*swing-.13)
			else:
				arm.rotation.x+=sprint*(.41+.36*swing)
				elbow.rotation.x-=sprint*(.94+.13*swing)
		if i == carry_hand:
			arm.rotation.x -= maxf(0, hit) * 1.08

func _villager_pose(stride: float, walking: bool, time: float, hit: float) -> void:
	var wave := sin(stride) if walking else 0.0
	var breath := sin(time * 2.57)
	var gesture := pow(maxf(0, sin(time * 1.31)), 4)
	var twist := wave * 0.12 if walking else sin(time * 1.07) * 0.076
	var hip_swing := wave * 0.543
	var reach := absf(knees[0].position.y) + absf(feet[0].position.y)
	body.position.y = (cos(hip_swing) - 1.0) * reach * body.scale.y
	body.position.z = hit * 0.116
	chest.position.x = wave * 0.038 if walking else breath * 0.009
	chest.position.y = 1.1 + breath * 0.012
	var windup := hit * (0.28 if carry_hand == 1 else -0.28)
	chest.rotation = Vector3(0.072 if walking else 0.0, -twist + windup, 0.015 * breath)
	chest.rotation.x += hit * 0.337
	head.rotation.y = -twist if walking else 0.167 * sin(time * 1.21)
	head.rotation.x = -0.235 + breath * 0.025
	head.rotation.z = 0
	for i in range(2):
		var side := i * 2 - 1
		var swing := side * wave
		var lift := maxf(0, cos(stride) * side) if walking else 0.0
		# A bent trailing knee lifts the sole. Counterrotation keeps the
		# planted boot level at the opposite end of the same stride.
		legs[i].rotation.x = -side * hip_swing - lift * 0.33
		knees[i].rotation.x = lift * 0.679
		feet[i].rotation.x = -legs[i].rotation.x - knees[i].rotation.x + lift * 0.231
		var carry := armed and i == carry_hand
		arms[i].rotation = Vector3(swing * (0.132 if carry else 0.467), 0, side * (0.157 + 0.028 * breath))
		elbows[i].rotation = Vector3(-0.572 if carry else -0.205 - 0.19 * absf(wave), 0, 0)
		if i == carry_hand:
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
