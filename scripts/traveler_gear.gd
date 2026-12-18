extends RefCounted
## Art bindings for all playable bodies. Profile saves item IDs only.
const Data = preload("res://scripts/profile.gd")
const Finish = preload("res://scripts/gear_finish.gd")

# A visual can span several pivots. Source names are shared with the Blender kit.
const LAYERS := {
	"armour": ["Doublet","Armour"],
	"boots": ["BootCuffL","BootCuffR","BootL","BootR"],
	"gloves": ["BracerL","BracerR"],
	"ring": ["Ring"],
}
const BASE := {
	"chest": ["Shirt"],
	"feet": ["CalfL","CalfR","SandalL","SandalR"],
}
const PALMS := {
	"wayfarer_gloves":Color("#944c27"),
	"soldier_gloves":Color("#283552"),
	"diviner_gloves":Color("#fae7c5"),
	"trail_gloves":Color("#ab6233"),
}
# New standalone scenes can use the same pivots without re-exporting the player.
# Keys are catalog visuals. Values map a pivot name to a preloaded PackedScene.
# Attach a held item to GripL or GripR, with its handle centered along local Y.
const ATTACHMENTS := {
	"wayfarer_tunic": {
		"Chest": preload("res://assets/gear/models/wayfarer_tunic.glb"),
		"ArmL": preload("res://assets/gear/models/wayfarer_sleeve.glb"),
		"ArmR": preload("res://assets/gear/models/wayfarer_sleeve.glb"),
	},
	"wayfarer_gloves": {"Elbow": preload("res://assets/gear/models/wayfarer_gloves.glb")},
	"wayfarer_boots": {
		"Knee": preload("res://assets/gear/models/wayfarer_cuff.glb"),
		"Foot": preload("res://assets/gear/models/wayfarer_boot.glb"),
	},
	"wayfarer_staff": {"GripR": preload("res://assets/gear/models/wayfarer_staff.glb")},
	"hat": {"Head": preload("res://assets/gear/models/hat.glb")},
	"helm": {"Head": preload("res://assets/gear/models/helm.glb")},
	"diadem": {"Head": preload("res://assets/gear/models/diadem.glb")},
	"jerkin": {"Chest": preload("res://assets/gear/models/jerkin.glb")},
	"robe": {
		"Chest": preload("res://assets/gear/models/robe.glb"),
		"Waist": preload("res://assets/gear/models/skirt.glb"),
		"ArmL": preload("res://assets/gear/models/sleeve.glb"),
		"ArmR": preload("res://assets/gear/models/sleeve.glb"),
	},
	"necklace": {"Chest": preload("res://assets/gear/models/necklace.glb")},
	"shield": {"OffHand": preload("res://assets/gear/models/shield.glb")},
	"book": {"HandL": preload("res://assets/gear/models/book.glb")},
	"soldier_gloves": {"Elbow": preload("res://assets/gear/models/soldier_gloves.glb")},
	"diviner_gloves": {"Elbow": preload("res://assets/gear/models/diviner_gloves.glb")},
	"trail_gloves": {"Elbow": preload("res://assets/gear/models/trail_gloves.glb")},
	"soldier_boots": {
		"Knee": preload("res://assets/gear/models/soldier_cuff.glb"),
		"Foot": preload("res://assets/gear/models/soldier_boot.glb"),
	},
	"diviner_boots": {
		"Knee": preload("res://assets/gear/models/diviner_cuff.glb"),
		"Foot": preload("res://assets/gear/models/diviner_boot.glb"),
	},
	"trail_boots": {
		"Knee": preload("res://assets/gear/models/trail_cuff.glb"),
		"Foot": preload("res://assets/gear/models/trail_boot.glb"),
	},
}

# Restrict elemental colors to the item that owns each swatch. Linen and
# Jade are also used on the base body, hats, jewelry and other equipment.
static func _item_dyes(visual: String, dyes: Dictionary, level: int) -> Dictionary:
	if level:
		dyes = dyes.merged(Finish.swatches(visual,level),true)
	var arms: Color = dyes.get("arms",Color.TRANSPARENT)
	var armor: Color = dyes.get("armor",Color.TRANSPARENT)
	if arms.a > 0.0 and visual in ["staff","wayfarer_staff"]:
		return dyes.merged({"Walnut":arms.darkened(.16),"Jade":arms},true)
	if armor.a > 0.0:
		match visual:
			"armour":
				return dyes.merged({"Pigment_425775":armor.darkened(.38),"Pigment_98b6c2":armor,
					"Linen":armor.darkened(.19)},true)
			"robe":
				return dyes.merged({"Pigment_44377c":armor.darkened(.17),"Pigment_6555a8":armor,
					"Pigment_291f51":armor.darkened(.42)},true)
			"jerkin":
				return dyes.merged({"Honey":armor,"Pigment_ab7447":armor.lightened(.12)},true)
			"wayfarer_tunic":
				return dyes.merged({"Linen":armor})
	return dyes

static func apply(figure, equipment: Dictionary, job: String, dyes: Dictionary) -> void:
	var body: Node3D = figure.body
	var worn := {}
	var levels := {}
	for slot: String in equipment:
		var id := Data.base_id(equipment[slot])
		var visual := Data.gear_visual(id,job)
		if visual.is_empty(): continue
		worn[slot] = visual
		levels[visual] = Data.ShopGear.ITEMS.get(id,{}).get("equip_level",0)
	var weapon: String = worn.get("weapon","")
	var right_hand: bool = weapon == "staff" or ATTACHMENTS.get(weapon,{}).has("GripR")
	figure.armed = not weapon.is_empty()
	figure.holds_book = worn.get("offhand") == "book"
	figure.carry_hand = 1 if right_hand else 0
	if worn.has("offhand"):
		if not figure.armed: figure.carry_hand = 1 if job == "Diviner" else 0
		figure.off_hand = 1 - figure.carry_hand
	var active := worn.values()
	for visual: String in LAYERS:
		for part: String in LAYERS[visual]:
			var layer := body.find_child(part,true,false) as Node3D
			layer.visible = visual in active
			if layer.visible and (levels[visual] or (visual == "armour" and dyes.has("armor"))):
				figure._paint_model(layer,_item_dyes(visual,dyes,levels[visual]))
				if part != "Doublet": Finish.decorate(figure,layer,visual,levels[visual])
	for slot: String in BASE:
		for part: String in BASE[slot]:
			body.find_child(part,true,false).visible = not worn.has(slot)
	for visual: String in active:
		var mounts: Dictionary = ATTACHMENTS.get(visual,{})
		if mounts.is_empty(): continue
		var colors := _item_dyes(visual,dyes,levels[visual])
		for pivot: String in mounts:
			if pivot in ["Elbow","Knee","Foot"]:
				for label in ["L","R"]:
					_mount(figure,visual,pivot+label,mounts[pivot],colors,worn,levels[visual])
			else:
				_mount(figure,visual,pivot,mounts[pivot],colors,worn,levels[visual])
	for side: String in ["L","R"]:
		# Cull just the trouser mesh under the full skirt, keeping the
		# animated knee, ankle, and independent footwear visible.
		var trouser:=body.find_child("Leg"+side+"_Art",true,false) as Node3D
		trouser.visible = worn.get("chest") != "robe"
		# The shorter Wayfarer coat exposes the trouser knees. Tuck the
		# fabric inside the belt without changing any joint or footwear.
		if worn.get("chest")=="wayfarer_tunic":
			trouser.scale=Vector3(.88,1.,.79)
		var hand := body.find_child("Hand"+side,true,false) as Node3D
		var grip := hand.get_node("Grip"+side) as Node3D
		var rest := hand.get_node("Rest"+side) as Node3D
		var book_hand := hand.find_child("BookGripL",true,false) as Node3D
		grip.visible = (side == "R") if figure.using_tool else figure.armed and (right_hand == (side == "R"))
		rest.visible = not grip.visible and book_hand == null
		if book_hand:
			var ring := hand.get_node("Ring") as Node3D
			ring.reparent(hand.find_child("BookRing",true,false),false)
			ring.transform = Transform3D.IDENTITY
		var glove: String = worn.get("hands","")
		if glove in PALMS:
			# Preserve the shape of the active grasp when changing gloves.
			var palm := grip if grip.visible else rest
			if book_hand: palm = book_hand
			var mesh := palm.get_node(String(palm.name)+"_Art") as MeshInstance3D
			var finish := Finish.palette(levels[glove])
			var leather: ShaderMaterial = figure._brush(finish.get("leather",PALMS[glove]),.55,"Honey")
			mesh.set_surface_override_material(0,leather)
		if side == "R":
			var staff := hand.get_node("Staff") as Node3D
			staff.visible = weapon == "staff"
			staff.transform = grip.transform
			if staff.visible and (levels[weapon] or dyes.has("arms")):
				figure._paint_model(staff,_item_dyes(weapon,dyes,levels[weapon]))
				Finish.decorate(figure,staff,weapon,levels[weapon])
		elif grip.visible:
			if weapon in ["sword","dagger","axe","blade"]:
				var hilt: Node3D = figure._weapon(hand,{"sword":"Soldier","dagger":"Journeyman"}.get(weapon,weapon),
					dyes.get("arms",Color.TRANSPARENT),Finish.palette(levels[weapon]))
				Finish.decorate(figure,hilt,weapon,levels[weapon])
				hilt.transform = grip.transform
			var ring := hand.get_node("Ring") as Node3D
			ring.transform = grip.transform * Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-.079,-.026,.027))

static func _mount(figure, visual: String, pivot: String, scene: PackedScene, dyes: Dictionary, worn: Dictionary, level: int) -> void:
	var part := scene.instantiate() as Node3D
	var anchor := pivot
	if pivot == "OffHand":
		anchor = "HandR" if figure.off_hand == 1 else "HandL"
		var side := 1.0 if figure.off_hand == 1 else -1.0
		part.position = Vector3(side * .112, .014, .082)
		part.rotation = Vector3(.65, side * .93, -.04 * side)
	elif pivot == "Waist":
		anchor = "Chest"
		figure.robe_hem = part.find_child("Skirt_Art",true,false)
		figure.long_skirt = true
	elif visual == "wayfarer_tunic" and pivot == "Chest":
		figure.robe_hem = part.find_child("Skirt_Art",true,false)
	elif visual == "necklace":
		# The pendant rests against the outer surface of each garment.
		part.position.z = {"armour":.071,"robe":.062,"jerkin":.072,"wayfarer_tunic":.061}.get(worn.get("chest",""),0.0)
	elif visual == "hat":
		part.scale = Vector3(1.028,1.014,1.028)
		part.position.y = .016
	figure._paint_model(part,dyes)
	if not pivot.begins_with("Foot"):
		Finish.decorate(figure,part,visual,level)
	if visual == "wayfarer_staff" and dyes.has("Jade"):
		# The large jewel is painted into the same atlas as the face and boots.
		var crown := part.find_child("Crown_Paint",true,false) as MeshInstance3D
		var paint := crown.get_surface_override_material(0).duplicate() as ShaderMaterial
		paint.set_shader_parameter("staff_jewel",dyes.Jade)
		crown.set_surface_override_material(0,paint)
	figure.body.find_child(anchor,true,false).add_child(part)
