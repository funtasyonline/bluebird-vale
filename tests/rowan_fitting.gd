extends "res://tests/wardrobe.gd"
## godot --resolution 1600x900 --fixed-fps 60 --script res://tests/rowan_fitting.gd -- --shots=path
## Append --wayfarer after the separator for Rowan's third look and the Gion kit.
## Exercise an existing Actor through real inventory changes. The gallery shows
## independent slots side by side, then the complete outfits from saved profiles.

const WAYFARER_MOUNTS := {
	"wayfarer_tunic": ["Chest","ArmL","ArmR"],
	"wayfarer_gloves": ["Elbow"],
	"wayfarer_boots": ["Foot","Knee"],
	"wayfarer_staff": ["GripR"],
}

func run() -> void:
	var wayfarer := OS.get_cmdline_user_args().has("--wayfarer")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create the fitting gallery")
		quit(1)
		return
	test_dir = OS.get_temp_dir().path_join("rowan-fit-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create an isolated fitting profile")
		quit(1)
		return
	Data.save_root = test_dir
	var actor := Actor.new()
	root.add_child(actor)
	var classes: Array[Data] = []
	var layers: Array[Data] = []
	var outfit: Array[Data] = []
	for job in Data.JOBS:
		var p := Data.new()
		p.local_profile = "Rowan " + job
		p.hero_name = "Rowan"
		p.job = job
		p.dye = 1
		check(p.accept_quest(),"Start " + job)
		p.area = "dungeon"
		for id in ["armory", "storeroom"]: check(p.claim(id),"Receive " + id)
		if wayfarer:
			check(p.claim("hatchery") and p.hatch(),"Hatch the Beast Egg")
			p.area = "town"
			check(p.report(),"Complete the tutorial")
			p.area = "gion"
			p.spot = Areas.HOME.gion
			check(p.change_look(2),"Choose Rowan at the Gion Tailor")
			if job == "Diviner": check(p.claim_wayfarer(),"Receive the Wayfarer kit")
		_refresh(actor,p)
		check(p.equipment.is_empty(),"Start in plain clothes")
		if job == "Diviner":
			layers.append(_reload(p))
			if wayfarer:
				outfit.append(layers[0])
				for group in [["wayfarer_tunic"], ["wayfarer_gloves","wayfarer_boots"],
						["wayfarer_staff"], Data.WAYFARER]:
					outfit.append(_try_on(actor,p,group))
			for group in [["armour"], ["gloves","boots"], ["weapon","book"]]:
				layers.append(_try_on(actor,p,group))
		var kit := p.starter_equipment()
		for item in kit.values(): _change(actor,p,item,true)
		check(p.equipment == kit,job + " complete kit")
		classes.append(_reload(p))
		if job == "Diviner": layers.append(classes.back())
		if wayfarer and job == "Diviner":
			# Swap in both directions while all four other slots stay occupied.
			for item in Data.WAYFARER: _change(actor,p,item,true)
			var mixed := _reload(p)
			_refresh(actor,mixed)
			var expected := kit.duplicate()
			for item in Data.WAYFARER: expected[Data.gear_item(item,p.job).slot] = item
			check(mixed.equipment == expected,
				"Wayfarer pieces replace their slots with accessories intact")
			for item in ["armour","gloves","boots","weapon"]: _change(actor,p,item,true)
			check(_reload(p).equipment == kit and p.bag_slots.has_all(Data.WAYFARER),
				"Return all four Wayfarer items to the bag")
		for item in kit.values(): _change(actor,p,item,false)
		var cleared := _reload(p)
		_refresh(actor,cleared)
		check(cleared.equipment.is_empty() and cleared.bag_slots.has_all(kit.values()),
			job + " keeps every removed item in inventory")
	actor.free()
	if errors == 0 and DisplayServer.get_name() != "headless":
		await _gallery("fitting","Diviner equipment",layers,
			["Base","Robes only","Gloves and boots","Staff and book","Full outfit"])
		if wayfarer:
			await _gallery("wayfarer","Wayfarer equipment",outfit,
				["Base","Tunic only","Gloves and boots","Staff only","Full outfit"])
			await _gallery("kits","Diviner outfits",[layers[0],outfit[4],layers[4]],
				["Base","Wayfarer","Starlight"])
		await _gallery("classes","Class outfits",classes,Data.JOBS)
		await _portraits(layers[0],outfit[4] if wayfarer else layers[3],layers[4])
	finish()

func _check_layers(actor: Actor, p: Data) -> void:
	if p.look != 2:
		check(actor.figure.model_id == "Tobi","Keep the original human model")
		super._check_layers(actor,p)
		return
	check(actor.figure.model_id == "Rowan","Keep the selected human model")
	var wears_wayfarer := false
	var body := actor.figure.body
	# Inspect actual imported scenes on both sides of the rig, including stale
	# pieces that might be left behind after swapping individual slots.
	for item: String in WAYFARER_MOUNTS:
		var equipped := p.is_equipped(item)
		wears_wayfarer = wears_wayfarer or equipped
		var mounts: Dictionary = Actor.Figure.Gear.ATTACHMENTS.get(item,{})
		for pivot: String in WAYFARER_MOUNTS[item]:
			if not check(mounts.has(pivot),item + " binds to " + pivot): continue
			var scene: PackedScene = mounts[pivot]
			for side in (["L","R"] if pivot in ["Elbow","Foot","Knee"] else [""]):
				var anchor := body.find_child(pivot+side,true,false)
				if not check(anchor != null,"Find " + pivot + side): continue
				var count := 0
				for child in anchor.get_children():
					if child.scene_file_path != scene.resource_path: continue
					count += 1
					var meshes := child.find_children("*","MeshInstance3D",true,false)
					if child is MeshInstance3D: meshes.append(child)
					check(meshes.any(func(part): return part.mesh and part.is_visible_in_tree()),
						item + " has visible artwork on " + pivot + side)
				check(count == int(equipped),item + " follows " + pivot + side)
	if not wears_wayfarer:
		super._check_layers(actor,p)
		return
	var gear := p.equipment
	var visible := {
		"Shirt": not gear.has("chest"), "Staff": p.is_equipped("weapon"),
		"GripR": gear.has("weapon"), "GripL": false,
		"RestR": not gear.has("weapon"), "RestL": not p.is_equipped("book"),
		"BookGripL": p.is_equipped("book"), "Ring": gear.has("ring"),
		"Robe_Art": p.is_equipped("armour"),
		# Both garments use the animated hem pivot.
		"Skirt_Art": gear.has("chest"),
		"Diviner_Cuff_Art": p.is_equipped("boots"), "Diviner_Boot_Art": p.is_equipped("boots"),
		"Diviner_Gloves_Art": p.is_equipped("gloves"),
	}
	for side in ["L","R"]:
		for part in ["Calf","Sandal"]: visible[part+side] = not gear.has("feet")
	for name_of_part: String in visible:
		var node := body.find_child(name_of_part,true,false) as Node3D
		check((node != null and node.is_visible_in_tree()) == visible[name_of_part],
			name_of_part + " visibility with " + str(gear.values()))

func _try_on(actor: Actor, p: Data, items: Array) -> Data:
	for item in items: _change(actor,p,item,true)
	var snapshot := _reload(p)
	for item in items: _change(actor,p,item,false)
	return snapshot

func _change(actor: Actor, p: Data, item: String, wearing: bool) -> void:
	var changed := p.equip(item) if wearing else p.unequip(item)
	check(changed and p.is_equipped(item) == wearing,p.job + " changes " + item)
	_refresh(actor,p)

func _reload(p: Data) -> Data:
	var saved := Data.new()
	saved.local_profile = p.local_profile
	check(saved.load_profile(p.slot) and saved.equipment == p.equipment and saved.job == p.job and saved.look == p.look,
		p.job + " saves " + str(p.equipment.keys()))
	return saved

func _paper(title: String, labels: Array) -> ColorRect:
	var stage := _studio()
	stage.material = Actor._ink("""
		void fragment() {
			float falloff = smoothstep(.04,.83,length((UV-vec2(.5,.45))*vec2(.86,1.)));
			vec3 paper = mix(vec3(1.,.968,.881),vec3(.823,.739,.607),falloff);
			COLOR = vec4(paper,1.);
		}
	""")
	var w := stage.size.x
	var h := stage.size.y
	S.label(stage,Rect2(0,h*.035,w,22),"R O W A N",12,S.INK,true)
	S.label(stage,Rect2(0,h*.076,w,38),title,25,S.INK,true,true)
	for i in labels.size():
		var span := w/labels.size()
		var line := ColorRect.new()
		line.color = Color("#af804e")
		S.place(stage,line,Rect2(span*(i+.5)-13,h*.89,26,1))
		S.label(stage,Rect2(span*i,h*.897,span,30),labels[i],15,S.INK,true,true)
	return stage

func _gallery(suffix: String, title: String, people: Array[Data], labels: Array) -> void:
	var stage := _paper(title,labels)
	var step := stage.size.x/people.size()
	var height := minf(step*1.14,stage.size.y*.5)
	var actors: Array[Actor] = []
	for i in people.size():
		var p := people[i]
		var foot := Vector2(step*(i+.5),stage.size.y*.529+height*.51)
		var actor := _actor(stage,"human",foot,height,p)
		_enlarge_portrait(actor,3)
		_pose(actor,1 if p.job == "Diviner" else 7)
		# Center the complete silhouette, including the staff and sword.
		if p.equipment.has("weapon"): actor.position.x += height * (-.09 if p.job == "Diviner" else .07)
		actors.append(actor)
	await _capture("rowan-" + suffix,actors)
	for i in actors.size():
		actors[i].position.x = step*(i+.5)
		_pose(actors[i],0)
	await _capture("rowan-" + suffix + "-front",actors)
	for i in actors.size():
		if people[i].equipment.has("weapon") and people[i].job == "Diviner":
			actors[i].position.x += height*.04
		_pose(actors[i],5,PI*.5)
	await _capture("rowan-" + suffix + "-back",actors)
	stage.free()

func _portraits(plain: Data, armed: Data, reader: Data) -> void:
	var stage := _paper("Portrait and hand poses",["Face",armed.item_name(armed.equipment.weapon),"Spellbook"])
	var step := stage.size.x/3.
	var size := Vector2(step-12,stage.size.y*.67)
	for i in 3:
		var actor := _actor(stage,"human",Vector2(0,stage.size.y+150),120,[plain,armed,reader][i])
		_pose(actor,0)
		var rig := actor.figure
		rig.rotation.y = [.38,-.80,.91][i]
		var part: Node3D = rig.head
		if i == 1: part = rig.body.find_child("GripR",true,false)
		if i == 2: part = rig.body.find_child("BookHold",true,false)
		if not check(part and part.is_visible_in_tree(),"Detail view " + str(i)): continue
		var aim: Vector3 = part.global_position + Vector3.UP * [.34,-.05,-.075][i]
		var camera := actor.portrait.get_camera_3d()
		camera.look_at_from_position(aim + Vector3(0,1.5,8),aim,Vector3.UP)
		camera.size = [1.62,.91,.96][i]
		actor.shadow.hide()
		actor.portrait.size = Vector2i(size*2.)
		actor.portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
		actor.art.offset = Vector2.ZERO
		actor.art.position = Vector2(i*step+6,stage.size.y*.18)-actor.position
		actor.art.scale = size/Vector2(actor.portrait.size)
	await shot("rowan-details")
	stage.free()
