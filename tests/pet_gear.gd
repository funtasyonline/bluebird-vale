extends "res://tests/cast.gd"
## godot --headless --script res://tests/pet_gear.gd
## godot --resolution 1440x960 --fixed-fps 60 --script res://tests/pet_gear.gd -- --shots=<folder>

const KITS := {
	"Soldier":["Blade","Armour_Art/Pigment_98b6c2"],
	"Diviner":["Staff_Art/Jade","Skirt_Art/Pigment_6555a8"],
	"Journeyman":["Blade","Jerkin_Art/Honey"],
	"Wayfarer":["Jadewood_Art/Jade","Wayfarer_Tunic_Art/Linen"],
}

func _wearer(kit: String) -> Data:
	var p := Data.new()
	p.job = "Diviner" if kit == "Wayfarer" else kit
	p.equipment = p.starter_equipment()
	if kit == "Wayfarer":
		p.look = 2
		p.equipment.clear()
		for id in Data.WAYFARER: p.equipment[Data.GEAR_ITEMS[id].slot] = id
	if kit == "Journeyman":
		p.suit_color = Color("#9c2267")
		p.hair_color = Color("#5c3924")
		p.skin_color = Color("#ca9364")
	p.hatched_species = "fire_beetle"
	for id in Data.PetStats.GION + ["fire_beetle","wood_rat"]:
		p.recruit(id)
		p.pet_progress[p.roster.back()].bond = 100
	return p

# Compare visible surface overrides, including swatches shared by multiple
# garments. The sword and dagger are each two procedural steel facets.
func _colors(actor: Actor) -> Dictionary:
	var colors := {}
	for mesh: MeshInstance3D in actor.figure.body.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree() or not mesh.mesh is ArrayMesh: continue
		for i in mesh.mesh.get_surface_count():
			var swatch := mesh.mesh.surface_get_material(i).resource_name
			var brush := mesh.get_surface_override_material(i) as ShaderMaterial
			if brush.shader == actor.figure.PAINT:
				colors[str(mesh.name) + "/" + swatch] = brush.get_shader_parameter("pigment")
			else:
				colors[str(mesh.name) + "/" + swatch] = brush.get_shader_parameter("staff_jewel")
	var hilt := actor.figure.body.find_child("Hilt",true,false)
	if hilt:
		colors.Guard = hilt.get_child(2).material_override.get_shader_parameter("pigment")
		colors.Blade = hilt.get_child(3).material_override.get_shader_parameter("pigment")
		colors.Tip = hilt.get_child(4).material_override.get_shader_parameter("pigment")
	return colors

func _assign(p: Data, actor: Actor, arms: String, armor: String) -> Dictionary:
	check(p.set_pet_role(p.first_pet(arms),"arms",false) and p.set_pet_role(p.first_pet(armor),"armor",false),"Assign both pets")
	actor.setup("human",actor._height,p.dye,p)
	return _colors(actor)

func _inspect(kit: String, p: Data, normal: Actor, active: Actor) -> void:
	var initial := _colors(normal)
	var weapon: String = KITS[kit][0]
	var chest: String = KITS[kit][1]
	var ids := Data.PetStats.GION
	for i in ids.size():
		var arms: String = ids[i]
		var armor: String = ids[(i+1)%ids.size()]
		var colors := _assign(p,active,arms,armor)
		var blade: Color = Data.PetStats.TINTS[Data.PETS[arms].element]
		var coat: Color = Data.PetStats.TINTS[Data.PETS[armor].element]
		check(colors.get(weapon) == blade,kit + " weapon with " + arms)
		check(colors.get(chest) == coat,kit + " garment with " + armor)
		if weapon == "Blade": check(colors.Tip == blade,kit + " blade matches the tip")
		else: check(colors[weapon.get_slice("/",0) + "/Walnut"] == blade.darkened(.16),"Tint the staff shaft")
		if kit == "Diviner":
			check(colors["Robe_Art/Pigment_44377c"] == coat.darkened(.17)
				and colors["Sleeve_Art/Pigment_6555a8"] == coat,"Keep the bodice, sleeves and skirt coordinated")
		if kit == "Wayfarer":
			check(colors["Crown_Paint/WayfarerPaint"] == blade,"Tint the painted staff jewel")
	var combined := _assign(p,active,"fire_beetle","wood_rat")
	check(_colors(normal) == initial,"No shared material changes on another " + kit)
	for key: String in initial:
		if key == "Guard" or key.ends_with("/Gold") or key.ends_with("/Trim") or key in [
			"Portrait_Paint/WayfarerFace","Boot_Paint/WayfarerPaint","Cuff_Paint/WayfarerPaint",
			"Chest_Art/Skin","Head_Art/Hair","Necklace_Art/Jade","Diadem_Art/Pigment_44377c",
			"Diviner_Boot_Art/Pigment_44377c","Soldier_Gloves_Art/Pigment_98b6c2","Trail_Gloves_Art/Honey"]:
			check(combined.get(key) == initial[key],kit + " keeps " + key)
	active.setup("human",active._height,p.dye,p,p.first_pet("wood_rat"))
	var arms_only := _colors(active)
	check(arms_only[weapon] == combined[weapon] and arms_only[chest] == initial[chest],
		"Calling the armor pet restores just the clothing")
	active.prayer_pose = 1.
	active.setup("human",active._height,p.dye,p)
	var praying := _colors(active)
	check(weapon not in praying and praying[chest] == combined[chest],"Prayer hides weapons and keeps garment color")
	active.prayer_pose = 0.
	active.setup("human",active._height,p.dye,p)
	check(_colors(active) == combined,"Restore pet colors after Prayer")
	p.set_pet_role(p.first_pet("fire_beetle"),"rest",false)
	active.setup("human",active._height,p.dye,p)
	var coat_only := _colors(active)
	check(coat_only[weapon] == initial[weapon] and coat_only[chest] == combined[chest],"Restore just the weapon")
	p.set_pet_role(p.first_pet("wood_rat"),"rest",false)
	active.setup("human",active._height,p.dye,p)
	check(_colors(active) == initial,"Restore the entire original " + kit + " palette")
	_assign(p,active,"fire_beetle","wood_rat")

func _mixed_workshop_gear(studio: Control) -> void:
	const Finish = preload("res://scripts/gear_finish.gd")
	var p := _wearer("Diviner")
	p.level = 10
	p.equipment = {"weapon":"shop_wand_10","ring":"shop_ring_1","necklace":"shop_pendant_5",
		"chest":"shop_robe_5","head":"shop_hat_10"}
	var actor := _actor(studio,"human",Vector2.ZERO,120,p)
	var initial := _colors(actor)
	var tiers := {"Ring_Art":1,"Necklace_Art":5,"Robe_Art":5,"Staff_Art":10,"Hat_Art":10}
	for mesh in tiers:
		check(initial.get(mesh + "/Gold") == Finish.palette(tiers[mesh]).trim,mesh + " has its own trim")
	var active := _assign(p,actor,"fire_beetle","wood_rat")
	check(active["Staff_Art/Jade"] == Data.PetStats.TINTS[p.pet_element("arms")],"Pet tints the wand jewel")
	check(active["Robe_Art/Pigment_6555a8"] == Data.PetStats.TINTS[p.pet_element("armor")],"Pet tints the robe")
	for key in initial:
		if key.ends_with("/Gold") or key in ["Ring_Art/Jade","Necklace_Art/Jade","Hat_Art/Jade"]:
			check(active.get(key) == initial[key],"Pet keeps workshop finish on " + key)
	actor.free()

func _element_sheet() -> void:
	var studio := _studio()
	var ids := Data.PetStats.GION
	var cell := studio.size / Vector2(ids.size(),2)
	var height := minf(cell.x,cell.y*.7)
	var actors: Array[Actor] = []
	for i in ids.size():
		var id: String = ids[i]
		var column := cell.x*i
		S.label(studio,Rect2(column,cell.y-14,cell.x,28),Data.PETS[id].element,12,S.INK,true,true)
		for row in 2:
			var p := _wearer("Soldier" if row == 0 else "Diviner")
			check(p.set_pet_role(p.first_pet(id),"arms" if row == 0 else "armor",false),"Show " + id)
			# Leave room on the left for the drawn sword.
			var at := Vector2(column+cell.x*(.59 if row == 0 else .5),cell.y*(.59 if row == 0 else 1.45)+height*.44)
			var actor := _actor(studio,"human",at,height,p)
			_enlarge_portrait(actor,2)
			_pose(actor,7 if row == 0 else 1)
			actors.append(actor)
	await _capture("pet-elements",actors)
	studio.free()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create gear screenshot directory")
		quit(1)
		return
	var studio := _studio()
	_mixed_workshop_gear(studio)
	var cell := studio.size / Vector2(KITS.size(),2)
	var height := minf(cell.x*.91,cell.y*.62)
	var actors: Array[Actor] = []
	for i in KITS.size():
		var kit: String = KITS.keys()[i]
		var p := _wearer(kit)
		var pos := cell * Vector2(i+.5,.84)
		var normal := _actor(studio,"human",pos,height,p)
		var active := _actor(studio,"human",pos+Vector2(0,cell.y),height,p)
		_inspect(kit,p,normal,active)
		for actor in [normal,active]:
			_enlarge_portrait(actor,2)
			_pose(actor,1 if p.job == "Diviner" else 7)
			actors.append(actor)
	await _capture("pet-gear",actors)
	studio.free()
	if not shots.is_empty(): await _element_sheet()
	print("Pet gear: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
