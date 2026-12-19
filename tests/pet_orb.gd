extends "res://tests/cast.gd"
## godot --resolution 1280x960 --fixed-fps 60 --script res://tests/pet_orb.gd -- --shots=<folder>

func _mage() -> Data:
	var p := Data.new()
	p.legacy = true
	p.claimed.assign(Data.CHESTS)
	p.quest = "complete"
	p.area = "village"
	p.spot = Areas.HOME.village
	p.job = "Diviner"
	p.level = 10
	p.specialization = "Mage"
	p.equipment = p.starter_equipment()
	for id in Data.PETS:
		p.recruit(id)
		p.pet_progress[p.roster.back()].bond = 80
	p.set_pet_role(p.pet,"rest",false)
	p.set_pet_role(p.first_pet("wood_rat"),"armor",false)
	p.set_pet_role(p.first_pet("dark_sheep"),"magic",false)
	p.rest()
	return p

func _lineup_orbs() -> void:
	var studio := _studio()
	var grid := studio.size / Vector2(5,2)
	var p := _mage()
	var orbs := []
	for i in Data.PETS.size():
		var id: String = Data.PETS.keys()[i]
		check(p.set_pet_role(p.first_pet(id),"magic",false),"Assign " + id)
		var orb := Actor.MagicOrb.new()
		studio.add_child(orb)
		orb.setup(id,Data.PetStats.TINTS[p.pet_element("magic")],Actor.HEIGHTS[id],grid.x * 1.8)
		orb.position.x = grid.x * (i % 5 + .5)
		orb.set_process(false)
		orb.position.y = grid.y * (floori(i / 5.) + .47)
		orbs.append(orb)
		S.label(studio,Rect2(orb.position + Vector2(-grid.x*.5,orb.radius+12.),Vector2(grid.x,25)),Data.PETS[id].name,14,S.INK,true)
	await process_frame
	await shot("magic-orbs")
	for orb in orbs:
		check(orb._pet.kind == orb.species and orb._stage.world_3d != null,"Use real 3D companion " + orb.species)
		if DisplayServer.get_name()=="headless": continue
		var bounds: Rect2i = orb.texture.get_image().get_used_rect()
		check(bounds.has_area() and bounds.size.x < orb.texture.get_width() and bounds.size.y < orb.texture.get_height(),"Visible model for " + orb.species)
	studio.free()

func _examples() -> void:
	var studio := _studio()
	var width := studio.size.x
	var center := width * .5
	var bg := S.tex(studio,Rect2(Vector2.ZERO,studio.size),preload("res://assets/creation.webp"),true)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var actors: Array[Actor] = []
	for i in 2:
		var p := _mage()
		if i == 0:
			p.job = "Soldier"
			p.specialization = ""
			p.equipment = p.starter_equipment()
			p.set_pet_role(p.first_pet("wood_rat"),"rest",false)
			p.set_pet_role(p.first_pet("dark_sheep"),"rest",false)
			p.set_pet_role(p.first_pet("fire_beetle"),"arms",false)
		var x := center + (-145 if i == 0 else 145)
		var actor := Actor.new()
		studio.add_child(actor)
		actor.show_magic_orb = true
		actor.position = Vector2(x,434)
		actor.setup("human",252,p.dye,p)
		_enlarge_portrait(actor,2)
		_pose(actor,7 if i == 0 else 1)
		actors.append(actor)
		var plaque := S.plate(studio,Rect2(x-137,491,274,71),"indigo")
		S.label(plaque,Rect2(0,6,274,28),p.current_class(),19,S.GOLD,true,true)
		var roles := "Fire Beetle in Arms" if i == 0 else "Wood Rat in Armor · Dark Sheep in Magic"
		S.label(plaque,Rect2(0,34,274,24),roles,12,S.CREAM,true)
	await _capture("pet-bindings",actors)
	studio.free()

func _party() -> void:
	var studio := _studio()
	var stage := preload("res://scripts/battle_stage.gd").new()
	studio.add_child(stage)
	var team := [_mage(),_mage(),_mage()]
	for i in 3:
		var p: Data = team[i]
		p.hero_name = ["Renn","Sora","Win"][i]
		p.race = Data.RACES[i]
		p.set_pet_role(p.first_pet(["water_spider","light_bull","fire_beetle"][i]),"combat",false)
	var fight := Combat.new(team[0],"metal_slug",8,team.slice(1))
	stage.build(fight)
	stage.choose("hero")
	await process_frame
	for pair in [["hero","buddy0"],["ally1","pet"]]:
		var orb: Actor.MagicOrb = stage.actors[pair[0]].magic_orb
		var pet: Actor = stage.actors[pair[1]]
		check(absf(orb.global_position.x-pet.global_position.x) > (orb.radius+38.)*stage.scale.x,"Orb clears the next pet in formation")
	await shot("party-orbs")
	studio.free()

func _live() -> void:
	var p := _mage()
	p.set_pet_role(p.first_pet("fire_beetle"),"arms",false)
	var sheep := p.first_pet("dark_sheep")
	var beetle := p.first_pet("fire_beetle")
	check(p.save_profile() == OK,"Save equipped companions")
	p = Data.new()
	check(p.load_profile(0) and p.active_pet("magic") == sheep,"Restore Magic from the traveler save")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.enter_world(p)
	await process_frame
	var hero: Actor = game.world.hero
	check(p.active_pet("magic") == sheep and not hero.magic_orb and not hero.show_magic_orb,"Magic stays active without a field orb")
	check(hero.overhead_height() == hero._height and game.world.signs.hero.position.y + game.world.signs.hero.size.y <= -hero._height,"Name clears the traveler without reserving orb space")
	check(not game.hud.portrait.magic_orb,"Skip the cropped HUD portrait")
	var body := hero.figure
	game.world.refresh()
	check(hero.figure == body and not hero.magic_orb,"A field refresh preserves the traveler alone")
	await shot("orb-field")
	check(p.set_pet_role(p.first_pet("metal_slug"),"magic"),"Swap Magic")
	game.world.refresh()
	await process_frame
	check(p.active_pet("magic") == p.first_pet("metal_slug") and not hero.magic_orb and hero.figure == body,"Changing Magic leaves the field model intact")
	check(p.set_pet_role(sheep,"magic"),"Restore Dark Sheep")
	game.world.refresh()
	game.encounter_size = 2
	await game.start_battle("fire_beetle")
	var a = game.arena
	if not check(a != null,"Start test encounter"): return
	var actor: Actor = a.actors.hero
	var orb := actor.magic_orb
	if not check(orb != null and orb.species == "dark_sheep","The assigned Magic pet appears in battle"): return
	check(a.stage.indicator.position.y < actor.position.y - actor.overhead_height(),"Turn marker clears the orb")
	var y := orb.position.y
	for i in 12: await process_frame
	check(orb.position.y != y and orb.position.y + orb.radius < -actor._height,"Battle orb hovers above the hat")
	await shot("orb-battle")
	a.select_action("call:"+sheep)
	check(not actor.magic_orb and a.actors.pet.visible and p.active_pet("magic") == sheep,"Hide a Magic pet while previewing a call")
	await tap(KEY_ESCAPE)
	check(actor.magic_orb != null and actor.magic_orb.species == "dark_sheep" and not a.actors.pet.visible,"Undo restores the orb")
	a.select_action("call:"+beetle)
	check(not actor.appearance.back().has("arms") and actor.magic_orb != null,"Calling Arms suspends the blade tint alone")
	await tap(KEY_ESCAPE)
	check(actor.appearance.back().get("arms") == Data.PetStats.TINTS.Fire,"Undo restores Arms")
	a.pace = .06
	a.select_action("call:"+sheep)
	await tap(KEY_F7)
	await until_acted()
	check(actor.magic_orb == null and p.active_pet("magic") == "" and p.pet == sheep,"A committed call clears Magic")
	run_roll(a.fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	check(a.fight.outcome=="Escaped","Finish the encounter after calling the pet")
	await until_revealed()
	check(hero.visible and not hero.magic_orb and p.active_pet("combat") == sheep,"Return with the Combat assignment and a clear field view")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("vale-pet-orb-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	await _lineup_orbs()
	await _examples()
	await _party()
	await _live()
	finish()
