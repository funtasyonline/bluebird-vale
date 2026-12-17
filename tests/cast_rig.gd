extends SceneTree
## godot --headless --script res://tests/cast_rig.gd
## Exercise the runtime meshes without needing a display or a save slot.
const Actor = preload("res://scripts/actor.gd")
const Data = preload("res://scripts/profile.gd")
const Figure = preload("res://scripts/figure.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _actor(p: Data) -> Actor:
	var actor := Actor.new()
	root.add_child(actor)
	actor.setup("human", Actor.field_height("human"), p.dye, p)
	return actor

func _palette(figure: Figure, original := false) -> Dictionary:
	var result := {}
	for piece: MeshInstance3D in figure.body.find_children("*", "MeshInstance3D", true, false):
		if not piece.mesh is ArrayMesh: continue
		for i in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(i) as BaseMaterial3D
			var brush := piece.get_surface_override_material(i) as ShaderMaterial
			if not brush:
				_check(false, figure.kind + " lost its miniature lighting")
				continue
			var tint: Color = brush.get_shader_parameter("pigment")
			# Cloth, iris and hair are fitted to the selected portrait at runtime.
			var fitted := figure.traveler and (source.resource_name.begins_with("Hair") or source.resource_name in ["Linen","Cream","TailoredCloth","Pigment_225065","Pigment_55a2a6"])
			if original and not fitted and not source.albedo_color.is_equal_approx(tint):
				_check(false, "Changed original swatch " + source.resource_name)
			result[source.resource_name] = tint
	_check(not result.is_empty(), figure.kind + " uses imported geometry")
	return result

func _poses(model: Figure) -> void:
	var label := model.model_id if model.traveler else model.kind
	if model.painted_face:
		_check(model.head.is_ancestor_of(model.eyes) and model.painted_face.get_shader_parameter("atlas") is Texture2D,
			label + " has the painted portrait at the blink pivot")
	elif model.traveler:
		var parts := model.eyes.find_children("*", "MeshInstance3D", true, false)
		_check(model.head.is_ancestor_of(model.eyes) and parts.any(
			func(part): return part.is_visible_in_tree() and part.mesh is ArrayMesh
		), label + " has modeled eyes attached to the blink pivot")
	model.pose(0.0, false, 3.72, 0.0)
	_check(model.eyes.scale.y < 0.2, label + " blinks")
	if model.painted_face:
		_check(model.painted_face.get_shader_parameter("blink") > 0.9,label + " closes the painted eyes")
	model.pose(PI * 0.5, true, 0.3, 1.0)
	if model.traveler and model.kind in ["elf","dwarf"]:
		_check(model.head.global_basis.is_conformal(),label + " keeps its face and hat proportions during a strike")
		_check(model.eyes.get_node("Eyes_Art").scale.is_equal_approx(Vector3(1.055,.984,1.04) if model.kind=="elf" else Vector3(1.025,1.,1.035)),label + " keeps its sculpted eye shape")
	if model.painted_face:
		_check(model.painted_face.get_shader_parameter("blink") < 0.1,label + " opens the painted eyes")
	_check(model.eyes.scale.y > 0.9 and model.body.position.z > 0, label + " opens eyes and moves on impact")
	if model.local_pet:
		var creature := model.local_pet
		if creature.legs.is_empty():
			_check(model.body.position.y > 0,model.kind + " bobs on its stride")
		else:
			_check(absf(creature.legs[0].rotation.x) > .1, model.kind + " moves its legs")
	elif model.kind == "slime":
		_check(model.body.position.y > 0 and model.body.scale.y < 1, "Slime bounces and squashes")
	else:
		_check(absf(model.legs[0].rotation.x) > 0.2 and absf(model.legs[-1].rotation.x) > 0.2, label + " moves its legs")
	model.pose(0, false, 0.0, -1.0)
	_check(model.body.position.z < 0, label + " recoils")

# A visible sandal parent can still have hidden artwork. Compare the actual
# foot meshes before and after changing only the chest slot.
func _footwear(foot: Node3D) -> Array:
	var pieces := []
	for part: MeshInstance3D in foot.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			pieces.append([part.mesh.resource_name, part.get_aabb(), part.transform])
	return pieces

func _locomotion(actor: Actor) -> void:
	var rig := actor.figure
	var label := rig.model_id
	rig.pose(0, false, 0, 0)
	var left := rig.feet[0].global_transform
	var right := rig.feet[1].global_transform
	var hips := rig.body.position
	rig.pose(0, false, 1.6, 0)
	_check(absf(rig.body.position.x - hips.x) > 0.01, label + " shifts weight at rest")
	_check(rig.feet[0].global_transform.is_equal_approx(left) and rig.feet[1].global_transform.is_equal_approx(right),
		label + " keeps both feet planted through the idle")
	rig.pose(0, false, 3.655, 0)
	var blink: float = rig.painted_face.get_shader_parameter("blink") if rig.painted_face else 1.0 - rig.eyes.scale.y
	_check(blink > 0.2 and blink < 0.8, label + " eases the eyelids shut")

	var lift := Vector2.ZERO
	var support_error := 0.0
	for sample in 24:
		rig.pose(TAU * sample / 24.0, true, 0, 0)
		var a := rig.feet[0].to_global(Vector3(0, -0.14, 0.08)).y
		var b := rig.feet[1].to_global(Vector3(0, -0.14, 0.08)).y
		support_error = maxf(support_error, absf(minf(a, b)))
		lift = lift.max(Vector2(a, b))
	_check(support_error < 0.01 and lift.x > 0.07 and lift.y > 0.07, label + " lifts each foot with the other on the ground")

	actor.walk = true
	actor._process(1.0 / 60.0)
	_check(rig.feet[0].global_position.distance_to(left.origin) < 0.03 and rig.feet[1].global_position.distance_to(right.origin) < 0.03,
		label + " eases into the first step")
	actor._process(0.25)
	var moving := rig.feet[0].global_position
	_check(moving.distance_to(left.origin) > 0.05, label + " reaches a full stride")
	actor.walk = false
	actor._process(1.0 / 60.0)
	_check(rig.feet[0].global_position.distance_to(moving) < 0.13, label + " eases out of a step")
	actor._process(0.25)
	_check(rig.feet[0].global_transform.is_equal_approx(left) and rig.feet[1].global_transform.is_equal_approx(right),
		label + " settles back into the idle stance")

func _fitting(plain: Actor, equipped: Actor, p: Data) -> void:
	var kind := p.race.to_lower()
	var height := Actor.field_height(kind)
	for job in Data.JOBS:
		p.job = job
		p.equipment = {}
		plain.setup(kind, height, p.dye, p)
		var base := plain.figure
		p.equipment = {"chest": p.starter_equipment().chest}
		equipped.setup(kind, height, p.dye, p)
		var dressed := equipped.figure
		var label := "%s with %s chest gear" % [base.model_id, job]
		if kind in ["elf","dwarf"]:
			_check(base.head.global_basis.is_conformal(),label + " starts with an undistorted face")
			_check(dressed.head.global_basis.is_conformal(),label + " keeps the same head proportions when dressed")
		_check(base.is_ancestor_of(base.body), base.model_id + " keeps its body on the active rig")
		_check(dressed.model_id == base.model_id, label + " keeps the selected model")
		if dressed.model_id == "Rowan":
			_check(dressed.painted_face != null and dressed.painted_face != base.painted_face,
				label + " keeps a separate facial material")
			_check(dressed.painted_face.get_shader_parameter("hair") == p.hair_color and
				dressed.painted_face.get_shader_parameter("skin") == p.skin_color, label + " keeps both dyes")
		elif job == Data.JOBS[0]:
			var palette := _palette(dressed)
			_check(palette.get("Hair") == p.hair_color, label + " keeps the selected hair dye")
			_check(palette.get("Skin") == p.skin_color, label + " keeps the selected skin tone")
			_check(palette.has_all(["HairLight","HairShade","HairDeep","SkinBlush","SkinLip"]),
				label + " retains the modeled facial and hair swatches")
		for side in 2:
			var shoes := _footwear(base.feet[side])
			_check(dressed.arms[side].scale.is_equal_approx(base.arms[side].scale), label + " keeps arm proportions")
			_check(is_equal_approx(dressed.legs[side].position.x, base.legs[side].position.x), label + " keeps leg spacing")
			_check(not shoes.is_empty() and _footwear(dressed.feet[side]) == shoes, label + " keeps footwear")
		_poses(dressed)
	_locomotion(plain)

func _grip(rig: Figure, side: String, tool: String) -> void:
	var index := 0 if side == "L" else 1
	var hand := rig.elbows[index].get_node("Hand" + side)
	var grip := hand.get_node("Grip" + side) as Node3D
	var rest := hand.get_node("Rest" + side) as Node3D
	_check(grip.visible == (tool != "") and rest.visible == (tool == ""), side + " has exactly the intended hand pose")
	if tool.is_empty(): return
	var equipment := hand.get_node(tool) as Node3D
	for phase in [0.0, PI*0.5, PI, PI*1.5]:
		rig.pose(phase,true,phase,sin(phase))
		_check(equipment.global_transform.is_equal_approx(grip.global_transform), tool + " follows the palm through the stride and strike")

func _book_pose() -> void:
	var p := Data.new()
	p.job = "Diviner"
	p.skin_color = Color("#9b5632")
	var actor := _actor(p)
	for gloved in [false,true]:
		for staff in [false,true]:
			p.equipment = {"offhand":"book","ring":"ring"}
			if gloved: p.equipment.hands = "gloves"
			if staff: p.equipment.weapon = "weapon"
			actor.setup("human",Actor.field_height("human"),p.dye,p)
			var rig := actor.figure
			var wrist := rig.elbows[0].get_node("HandL") as Node3D
			var hold := wrist.find_child("BookHold",true,false) as Node3D
			_check(hold != null and rig.off_hand == 0,"Spellbook has a dedicated left-hand socket")
			if not hold: continue
			_check(not wrist.get_node("RestL").visible and not wrist.get_node("GripL").visible,
				"Only the supporting hand is visible")
			var palm := hold.get_node("BookGripL/BookGripL_Art") as MeshInstance3D
			var cover := hold.get_node("Book/Book_Art") as MeshInstance3D
			var brush := palm.get_surface_override_material(0) as ShaderMaterial
			_check(brush.get_shader_parameter("leather") == gloved,"Spellbook follows glove changes")
			if not gloved:
				_check(brush.get_shader_parameter("pigment") == p.skin_color,"Bare book hand uses the selected skin")
			_check(hold.get_node("BookRing/Ring").is_visible_in_tree(),"Ring follows the curled finger")
			var relative := palm.global_transform.affine_inverse() * cover.global_transform
			for phase in [0.0,PI*.5,PI,PI*1.5]:
				rig.pose(phase,true,phase,sin(phase))
				var held := palm.global_transform.affine_inverse() * cover.global_transform
				_check(held.is_equal_approx(relative),"No slip between cover and palm during movement")
			_grip(rig,"R","Staff" if staff else "")
	p.equipment.erase("offhand")
	actor.setup("human",Actor.field_height("human"),p.dye,p)
	var left := actor.figure.elbows[0].get_node("HandL")
	_check(left.get_node("RestL").visible and left.get_node("Ring").visible and not left.find_child("BookHold",true,false),
		"Removing the book restores the rest pose and ring")
	actor.free()

func _run() -> void:
	_book_pose()
	for id in Data.PETS:
		var pet := Actor.new()
		root.add_child(pet)
		pet.setup(id, Actor.field_height(id))
		if pet.figure.local_pet:
			_check(not pet.figure.local_pet.find_children("*","MeshInstance3D",true,false).is_empty(), id + " has modeled parts")
		else: _palette(pet.figure,true)
		_poses(pet.figure)
		pet.free()

	var p := Data.new()
	p.dye = 1
	p.job = "Diviner"
	var plain := _actor(p)
	_grip(plain.figure,"L","")
	_grip(plain.figure,"R","")
	_poses(plain.figure)
	var original := _palette(plain.figure, true)
	_check(original.get("Hair")==Figure.Models.default_hair("human",false,0),"Tobi uses his natural hair pigment")
	_check(original.get("Linen")==Color(Figure.Models.LOOKS.human[0][3]),"Tobi uses his undyed linen swatch")
	_check(original.has("TailoredCloth"),"The plain outfit is fitted to the character")
	for part in ["Cape", "Cloak", "Capelet", "Harness"]:
		_check(plain.figure.body.find_child(part, true, false) == null, "Removed mesh absent from player rig: " + part)
	var hand := plain.figure.elbows[0].get_node("HandL")
	_check(not plain.figure.elbows[1].get_node("HandR/Staff").visible, "Unarmed Diviner has no staff")
	_check(not plain.figure.chest.get_node("Armour").visible, "Armour starts hidden")
	_check(not hand.get_node("Ring").visible, "Ring starts hidden")

	p.equipment = {"weapon":"weapon", "chest":"armour", "ring":"ring"}
	p.suit_color = Color("#6194b5")
	p.hair_color = Color("#3d5691")
	p.skin_color = Color("#9b5632")
	var dressed := _actor(p)
	var rig := dressed.figure
	_grip(rig,"R","Staff")
	_grip(rig,"L","")
	_check(rig.elbows[1].get_node("HandR/Staff").visible, "Diviner can equip the imported staff")
	_check(not rig.chest.get_node("Armour").visible and rig.chest.find_child("Robe_Art",true,false) != null,
		"Diviner wears robes in place of plate")
	_check(rig.robe_hem != null and rig.robe_hem.get_blend_shape_count() == 2,"Both stride folds are imported")
	for side in [0,1]:
		rig.pose(-PI/2 if side == 0 else PI/2,true,0.0,0.0)
		_check(rig.robe_hem.get_blend_shape_value(side) > .99 and rig.robe_hem.get_blend_shape_value(1-side) < .01,
			"Robe follows each advancing leg")
	_check(rig.elbows[0].get_node("HandL/Ring").visible, "Ring follows the hand")
	rig.pose(0.0, false, 0.0, 1.0)
	_check(rig.arms[1].rotation.x < -1 and absf(rig.arms[0].rotation.x) < 0.1, "Diviner strikes with the staff")
	dressed.perform("Wave")
	dressed._gesture_time = 0.675
	dressed._pose()
	_check(rig.arms[0].rotation.z < -1 and absf(rig.arms[1].rotation.z) < 0.3, "Wave uses the free hand")
	var dyed := _palette(rig)
	var expected := {"Hair":p.hair_color, "Skin":p.skin_color, "Trim":p.suit_color}
	for group in expected:
		_check(dyed.get(group) == expected[group], group + " dye")
	for swatch in ["HairShade", "HairLight", "SkinBlush", "SkinGrip", "TrimShade"]:
		_check(dyed.get(swatch) != original.get(swatch), swatch + " follows dye")
	_check(dyed.get("Gold") == original.get("Gold"), "Dyes leave the trim alone")
	_check(_palette(plain.figure, true) == original, "Changing one actor preserves the other")

	for job in ["Soldier", "Journeyman"]:
		p.job = job
		p.equipment = {"weapon":"weapon"}
		dressed.setup("human", Actor.field_height("human"), p.dye, p)
		var armed := dressed.figure.elbows[0].get_node("HandL")
		_grip(dressed.figure,"L","Hilt")
		_grip(dressed.figure,"R","")
		_check(not dressed.figure.elbows[1].get_node("HandR/Staff").visible, job + " hides the staff")
		_check(armed.get_child_count() == hand.get_child_count() + 1, job + " carries its own equipment")
		dressed.figure.pose(0.0, false, 0.0, 1.0)
		_check(dressed.figure.arms[0].rotation.x < -1, job + " strikes with the correct hand")

	for job in Data.JOBS:
		p.job = job
		p.look = 1
		p.feminine = job != "Soldier"
		dressed.setup("human", Actor.field_height("human"), p.dye, p)
		if job == "Diviner":
			_grip(dressed.figure,"R","Staff")
			_grip(dressed.figure,"L","")
		else:
			_grip(dressed.figure,"L","Hilt")
			_grip(dressed.figure,"R","")
	p.look = 0
	p.feminine = false
	p.equipment.clear()
	p.suit_color = Color.TRANSPARENT
	p.dye = 0
	dressed.setup("human", Actor.field_height("human"), p.dye, p)
	_check(_palette(dressed.figure).get("Trim") == Actor.SUITS[0], "Sapphire dye preset on Rowan")
	for race in Data.RACES:
		p.race = race
		for feminine in [false, true]:
			p.feminine = feminine
			for look in p.look_count():
				p.look = look
				_fitting(plain, dressed, p)
	dressed.persona = "head"
	dressed.setup("human", Actor.field_height("human"), p.dye, Data.new())
	_check(not dressed.figure.traveler and dressed.figure.body.get_parent() == dressed.figure, "Preserve the Village Head rig")
	plain.free()
	dressed.free()
	await process_frame
	print("Cast rigs: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
