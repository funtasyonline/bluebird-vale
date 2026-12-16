extends "res://tests/playtest.gd"
## Complete the introduction through the same buttons and navigation as a player.
func run() -> void:
	test_dir = OS.get_temp_dir().path_join("gion-basement-%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	var p := Data.new()
	p.hero_name = "Rowan"
	p.starter_pool = ["wood_rat"]
	p.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	for race in Data.RACES:
		p.race = race
		check(Areas.npc_for("head",p)[0] == {"Elf":"Pra","Dwarf":"Mulim","Human":"Jeff"}[race],"Host for "+race)
	p.race = "Human"
	await _reach("head")
	check(press(game.modal,"Accept quest"),"Agree to help")
	await shot("quiz-ring")
	await click_control(game.modal.get_node("VillageQuiz/Answer2"))
	await shot("quiz-weapon")
	check(p.quest == "new" and not Areas.can_travel(p,"stairs"),"No partial quiz unlock")
	press(game.modal,"Back")
	await tap(KEY_ESCAPE)
	check(p.quest=="new" and p.village_kit.is_empty(),"Cancel without changing rewards")
	await _reach("head")
	await answer_head(2,2)
	if not check(p.quest=="active" and _resume().village_kit==[2,2,2],"Save quiz"):
		finish()
		return
	await _reach("stairs")
	check(p.area=="dungeon" and game.world.area.points.has("naco"),"Enter at Naco")
	p.hp = 1
	p.mp = 0
	await _reach("naco")
	check(p.hp==p.max_hp() and p.mp==p.max_mp() and _resume().hp==p.hp,"Naco heals and saves")
	await shot("naco")
	await tap(KEY_ESCAPE)
	# A walking victory must be loadable before the first chest or hatch.
	var world = game.world
	var den: Vector2 = world.area.points.water_spider.pos
	check("water_spider" not in world.units and world._at(den)=="","No dungeon pet or hidden click target")
	check(p.set_encounter_percent("dungeon_percent",0),"Disable dungeon encounters")
	world.roaming = 20
	check(world.navigate(den),"Walk into dungeon encounter territory")
	await until_still()
	check(not game.arena and world.hero.position.distance_to(den)<1 and world.roaming==20,"Dungeon Off pauses automatic battles")
	check(p.set_encounter_percent("dungeon_percent",-1),"Resume dungeon encounters")
	check(world.navigate(world.area.points.water_spider.landing),"Resume walking in the dungeon")
	await until_still()
	await until_revealed()
	if not check(game.arena != null,"Walking dungeon encounter"):
		finish()
		return
	var battle = game.arena
	check(battle.fight.enemies[0].level == 1 and battle.fight.species in Areas.DUNGEON_PETS,"Tutorial battle is level one")
	battle.pace = .1
	battle.fight.rng.seed = 13
	battle.fight.enemy_hp = 1
	await click_control(battle.target_button)
	await until_acted()
	await until_revealed()
	if not check(game.receipt != null and _resume().quest=="active","Victory leaves introduction intact"):
		finish()
		return
	press(game.receipt,"Continue")
	game.world.relocate(Areas.HOME.dungeon)
	check(not p.claim("storeroom") and not p.claim("hatchery"),"Top chest first")
	game.hud.set_map(1)
	await process_frame
	await process_frame
	await shot("dungeon-map")
	var map = game.hud.map_view
	check(map.dungeon_rows.size()==5 and not map.dungeon_rows.has("water_spider"),"Dungeon map lists only milestones")
	if not check(map.dungeon_rows.has("armory"),"Armory route on map"):
		finish()
		return
	var where: Vector2 = map.get_global_rect().position + map.dungeon_rows.armory.get_center()
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = where
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		root.push_input(ev,true)
	await _walk_path()
	if not check(game.modal != null and "armory" in p.claimed and p.bag_count("gion_axe")==1,"Upper armory via map"):
		finish()
		return
	await shot("armory")
	await tap(KEY_ESCAPE)
	await _reach("storeroom")
	check(p.bag_count("gion_str")==1 and p.bag_count("gion_armor")==1,"Matching ring and armor")
	await shot("middle-vault")
	await tap(KEY_ESCAPE)
	await _reach("hatchery")
	press(game.modal,"Inventory")
	var panels = game.hud.panels
	await process_frame
	var before := p.stats()
	for id in p.starter_equipment().values():
		await click_control(panels.bag_grid.get_child(p.bag_slots[id]),MOUSE_BUTTON_RIGHT)
	check(p.stats()[0]==before[0]+5 and p.equipment.size()==3,"Wear three items")
	panels.select_item("egg")
	await shot("egg")
	await click_control(panels._drop_egg)
	press(game.modal,"Back")
	check(p.egg,"Cancel drop")
	await click_control(panels._drop_egg)
	press(game.modal,"Destroy egg")
	var saved := _resume()
	check(not saved.egg and saved.discarded_egg and saved.claimed==["armory","storeroom"],"Drop only the egg")
	panels.close_all()
	p.starter_pool = ["metal_slug"]
	await _reach("hatchery")
	press(game.modal,"Inventory")
	await process_frame
	await click_control(panels.bag_grid.get_child(p.bag_slots.egg),MOUSE_BUTTON_RIGHT)
	check(p.hatched_species=="wood_rat" and p.pet!="" and p.quest=="ready" and not p.egg,"Right-click hatches the same hidden roll")
	await shot("hatched")
	panels.close_all()
	await _reach("up")
	await _reach("head")
	press(game.modal,"Report success")
	check(p.quest=="complete" and _resume().equipment==p.equipment,"Village head registers the new companion")
	_matrix()
	_save_cases()
	finish()

func _walk_path() -> void:
	var w = game.world
	for i in 5000:
		if w != game.world or w.path.is_empty(): break
		w._physics_process(1./60)
	await process_frame
	game.world.camera.position = game.world.hero.position
	game.world.camera.force_update_scroll()
	await process_frame

func _reach(key: String) -> void:
	check(game.world.approach(key),"Route to "+key)
	await _walk_path()
	check(game.world.path.is_empty(),"Arrived at "+key)

func _matrix() -> void:
	var outfits := {}
	var i := 0
	for race in Data.RACES:
		for trait_id in range(1,5):
			for weapon in range(1,5):
				var p := Data.new()
				p.local_profile = "Quiz%d" % i
				p.race = race
				p.job = Data.JOBS[i%3]
				i += 1
				p.rest()
				check(p.accept_quest(trait_id,weapon),"Commit answer pair")
				p.area = "dungeon"
				var kit := p.village_kit.duplicate()
				var chosen: String = ["gion_wand","gion_axe","gion_blade","gion_sword"][weapon-1]
				check(p.claim("armory") and p.load_profile(0) and p.village_kit==kit,"No reroll")
				check(p.equip(chosen) and p.claim("storeroom"),"Equip choice regardless of job")
				var outfit: String = p.rewards_for("storeroom")[0]
				var ring: String = p.rewards_for("storeroom")[1]
				if trait_id < 4: check(outfit == ["gion_robe","gion_armor","gion_leather"][trait_id-1],"Guaranteed outfit")
				else: outfits[outfit] = true
				var expected := p.stats()
				expected[[2,0,1,5][trait_id-1]] += 2
				check(p.equip(outfit) and p.equip(ring) and p.stats()==expected and p.load_profile(0),"Exact ring stat survives equip and save")
				check(p.claim("hatchery") and p.egg_roll in Data.PetStats.GION,"Gion egg")
	for outfit in outfits: check(outfit in Data.Quiz.OUTFITS,"Random armor is a chest piece")
	var p := Data.new()
	p.area = "dungeon"
	p.level = 72
	for species in Areas.DUNGEON_PETS:
		var c := Combat.new(p,species,0)
		check(c.enemies.size()==1 and c.enemies[0].level==1 and c.enemies[0].species==species,"Level 1 "+species)

func _save_cases() -> void:
	var p := Data.new()
	p.local_profile = "Older dungeon"
	p.rest()
	check(p.accept_quest(),"Original class kit")
	p.area = "dungeon"
	p.spot = Vector2(1152,804)
	check(p.claim("armory"),"Original armory")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	cfg.set_value("traveler","version",9)
	for key in ["village_kit","discarded_egg"]: cfg.erase_section_key("traveler",key)
	cfg.save(p.file_path())
	check(p.load_profile(0) and p.spot==Areas.HOME.dungeon and p.bag_count("weapon")==1,"Migrate old map position and existing gear")
	check(p.claim("storeroom") and p.bag_count("ring")==1 and p.load_profile(0),"Old quest retains legacy rewards")
	p = Data.new()
	p.local_profile = "Interrupted quiz"
	check(not p.accept_quest(0,3) and not p.accept_quest(3,5) and p.quest=="new","Reject incomplete answers")
	Data.save_root = test_dir.path_join("missing")
	check(not p.accept_quest(4,4) and p.quest=="new" and p.village_kit.is_empty(),"Failed save rolls back the outfit roll")
	Data.save_root = test_dir
	check(p.accept_quest(4,4),"Retry quiz")
	p.area = "dungeon"
	for chest in Data.CHESTS: check(p.claim(chest),"Open "+chest)
	var state := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not p.discard_egg() and state==p._snapshot(),"Failed discard keeps the egg")
	Data.save_root = test_dir
	cfg.load(p.file_path())
	cfg.set_value("traveler","village_kit",[2,4,3])
	cfg.save(p.file_path())
	check(not p.load_profile(0),"Reject a changed armor choice")
