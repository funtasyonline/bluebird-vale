extends "res://tests/cast.gd"
## godot --resolution 1600x900 --fixed-fps 60 --script res://tests/wardrobe.gd -- --shots=path
## Reuse the live Actor through inventory changes, then compare all playable looks.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create wardrobe screenshot directory")
		quit(1)
		return
	test_dir = OS.get_temp_dir().path_join("vale-wardrobe-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create isolated wardrobe profile")
		quit(1)
		return
	Data.save_root = test_dir
	var wardrobe := _exercise_inventory()
	if not wardrobe.is_empty():
		for look in 2: await _sheet(look)
	finish()

func _exercise_inventory() -> Dictionary:
	var p := Data.new()
	p.local_profile = "Wardrobe"
	p.job = "Diviner"
	var actor := Actor.new()
	root.add_child(actor)
	check(p.equipment.is_empty(),"A new player starts without equipment")
	_refresh(actor,p)
	check(p.accept_quest(),"Begin the introductory quest")
	p.area = "dungeon"
	for chest in ["armory","storeroom"]: check(p.claim(chest),"Claim " + chest)
	check(p.equipment.is_empty(),"New items stay in the bag until equipped")
	for item in ["hat","necklace","gloves","boots","armour","ring","book","weapon"]:
		check(p.equip(item),"Put on " + item)
		_refresh(actor,p)
	var wardrobe := p.equipment.duplicate()
	var saved := Data.new()
	saved.local_profile = p.local_profile
	check(saved.load_profile(p.slot) and saved.equipment == wardrobe,"All eight choices survive reload")
	_refresh(actor,saved)
	p.race = "Dwarf"
	p.feminine = true
	p.look = 1
	_refresh(actor,p)
	# Wrong-class items may be stored but must never replace the wearer's kit.
	for id: String in ["oak_sword","trail_dagger","scout_armour","trail_jerkin","scout_helm","scout_hat",
			"shield","soldier_gloves","soldier_boots","trail_gloves","trail_boots"]:
		p.bag_slots[id] = p._empty_slot(p.bag_slots)
		check(not p.equip(id) and p.equipment == wardrobe and p.bag_slots.has(id),"Class restriction for " + id)
		_refresh(actor,p)
	for id: String in ["willow_staff","starlight_robes","starlight_hat","diviner_gloves","diviner_boots"]:
		p.bag_slots[id] = p._empty_slot(p.bag_slots)
	for id: String in ["willow_staff","starlight_robes","starlight_hat","diviner_gloves","diviner_boots",
			"weapon","armour","hat","gloves","boots"]:
		check(p.equip(id),"Exchange the current item for " + id)
		_refresh(actor,p)
	for item in ["boots","hat","necklace","weapon","gloves","ring","armour","book"]:
		check(p.unequip(item),"Take off " + item)
		_refresh(actor,p)
	check(p.equipment.is_empty(),"All starter gear is removable")
	var reach := 0.0
	for job in ["Soldier","Journeyman"]:
		var wearer := Data.new()
		wearer.job = job
		wearer.equipment = wearer.starter_equipment()
		_refresh(actor,wearer)
		if job == "Soldier": reach = _held_length(actor)
		else: check(_held_length(actor) > 0 and _held_length(actor) < reach,"The dagger is shorter than the sword")
	actor.free()
	return wardrobe

func _held_length(actor: Actor) -> float:
	var hilt := actor.figure.body.find_child("Hilt",true,false) as Node3D
	if not hilt or not hilt.is_visible_in_tree(): return 0.0
	var bounds := AABB()
	for part: MeshInstance3D in hilt.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree(): continue
		var local := hilt.global_transform.affine_inverse() * part.global_transform
		bounds = bounds.merge(local * part.get_aabb())
	return bounds.size.y

func _refresh(actor: Actor, p: Data) -> void:
	var id := p.race.to_lower()
	actor.setup(id,Actor.field_height(id),p.dye,p)
	_pose(actor,1)
	_check_layers(actor,p)

func _check_layers(actor: Actor, p: Data) -> void:
	var slots := p.equipment
	var staff := Data.gear_visual(slots.get("weapon",""),p.job) == "staff"
	var chest := Data.gear_visual(slots.get("chest",""),p.job)
	var head := Data.gear_visual(slots.get("head",""),p.job)
	var book := Data.gear_visual(slots.get("offhand",""),p.job) == "book"
	var kit: String = {"Diviner":"Diviner","Soldier":"Soldier","Journeyman":"Trail"}[p.job]
	var layers := {
		"Shirt": not slots.has("chest"), "Doublet": chest == "armour",
		"Armour": chest == "armour", "Ring": slots.has("ring"),
		"Staff": staff, "GripR": staff, "GripL": slots.has("weapon") and not staff
	}
	for side: String in ["L","R"]:
		layers["Leg" + side + "_Art"] = chest != "robe" and (slots.has("chest") or actor.figure.model_id not in ["Rose","Faith","Hazel","Ariel","Lucee"])
		for part in ["Calf","Sandal"]: layers[part + side] = not slots.has("feet")
		for part in ["BootCuff","Boot","Bracer"]: layers[part + side] = false
		for part in ["Boot","Cuff","Gloves"]:
			var bone: String = {"Boot":"Foot","Cuff":"Knee","Gloves":"Elbow"}[part]
			var anchor := actor.figure.body.find_child(bone + side,true,false)
			var piece := anchor.find_child(kit+"_"+part+"_Art",true,false) as MeshInstance3D
			var equipped := slots.has("hands" if part=="Gloves" else "feet")
			check((piece != null and piece.is_visible_in_tree()) == equipped,kit + " " + part + " follows " + bone + side)
		var hand := ("Grip" if layers["Grip" + side] else "Rest") + side
		if side == "L":
			layers["RestL"] = not book and not layers["GripL"]
			if book: hand = "BookGripL"
		var mesh := actor.figure.body.find_child(hand + "_Art",true,false) as MeshInstance3D
		if not check(mesh != null and mesh.is_visible_in_tree(),hand + " shows its active sculpt"): continue
		var brush := mesh.get_surface_override_material(0) as ShaderMaterial
		check(brush != null and brush.get_shader_parameter("leather") == slots.has("hands"),
			hand + " switches between skin and leather")
	for part: String in layers:
		var piece := actor.figure.body.find_child(part,true,false) as Node3D
		check(piece != null and piece.is_visible_in_tree() == layers[part],
			"%s %s visibility with %s" % [p.race,part,slots.keys()])
	check(actor.figure.armed == slots.has("weapon"),"Weapon updates the carry pose")
	for visual in ["hat","diadem","helm","jerkin","robe","skirt","necklace","book","shield"]:
		var piece := actor.figure.body.find_child(visual.capitalize() + "_Art",true,false) as MeshInstance3D
		var expected: bool = visual in [chest,head] or (visual == "skirt" and chest == "robe")
		if visual in ["necklace","book","shield"]:
			expected = Data.gear_visual(slots.get("necklace" if visual=="necklace" else "offhand",""),p.job) == visual
		check((piece != null and piece.is_visible_in_tree()) == expected,
			"Only equipped accessories are visible: " + visual)
		if piece and visual in ["book","shield"]:
			var hand := "HandR" if actor.figure.off_hand == 1 else "HandL"
			check(actor.figure.off_hand != actor.figure.carry_hand and actor.figure.body.find_child(hand,true,false).is_ancestor_of(piece),
				"Accessory follows the free hand when the weapon changes")
	check(not actor.figure.body.find_child("Cloak",true,false),"No back garment in the player rig")
	check(actor.figure.body.find_children("Sleeve_Art","MeshInstance3D",true,false).size() == (2 if chest == "robe" else 0),
		"Both robe sleeves follow their arms")

func _sheet(look: int) -> void:
	var stage := _studio()
	stage.color = Color("#f2e7d4")
	var actors: Array[Actor] = []
	var width := stage.size.x / Data.RACES.size()
	var scale_factor := minf(width * .51,stage.size.y * .34) / Actor.field_height("human")
	for column in Data.RACES.size():
		var race: String = Data.RACES[column]
		var id := race.to_lower()
		S.label(stage,Rect2(width*column,4,width,30),race,18,S.INK,true,true)
		for row in 2:
			var p := Data.new()
			p.race = race
			p.feminine = row == 1
			p.look = look
			p.job = ["Diviner","Soldier","Journeyman"][(column+row+look)%3]
			p.dye = (column+row+1)%3
			for dressed in [false,true]:
				p.equipment = p.starter_equipment() if dressed else {}
				var actor := Actor.new()
				stage.add_child(actor)
				actor.position = Vector2(width*(column+(.71 if dressed else .27)),stage.size.y*(.433+.45*row))
				actor.setup(id,Actor.field_height(id)*scale_factor,p.dye,p)
				_enlarge_portrait(actor,2)
				_pose(actor,1 if p.job == "Diviner" else 7)
				_check_layers(actor,p)
				actors.append(actor)
	await _capture("wardrobe-" + ("i" if look == 0 else "ii"),actors)
	stage.free()
