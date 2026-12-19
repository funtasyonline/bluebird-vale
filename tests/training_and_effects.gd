extends "res://tests/playtest.gd"
## Exercise the real field and combat stage. Add --shots=<directory> for
## samples of the same frames under a graphical Godot display.
const Warrior = preload("res://scripts/warrior_cast.gd")
const Technique = preload("res://scripts/technique_fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Stage = preload("res://scripts/battle_stage.gd")
var contacts: Array[int] = []
var records: Array[Dictionary] = []
var stage: Stage

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("funtasy-training-%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	_training()
	var p := Data.new()
	p.race = "Elf"
	p.hero_name = "Reed"
	p.level = 36
	p.legacy = true
	p.equipment = p.starter_equipment()
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion"
	p.spot = Areas.HOME.gion
	p.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	for hour in [12,18,22]:
		p.minutes = hour*60
		game.hud.refresh()
		await process_frame
		await process_frame
		check((game.world.daylight.night>.9)==(hour==22),"Field lighting follows game time")
		await shot("gion-%02d"%hour)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	var here: Vector2 = game.world.hero.position
	mouse.position = game.world.get_global_transform_with_canvas()*(here+Vector2.LEFT*92)
	game.world._unhandled_input(mouse)
	check(game.world.hero.facing==6 and game.world.path.is_empty(),"Turn toward ground without walking")
	mouse.position = game.world.get_global_transform_with_canvas()*game.world.area.points.mentor.pos
	game.world._unhandled_input(mouse)
	check(game.world.hero.facing==2 and game.world.path.is_empty() and not game.modal,"Turn toward NPC without interacting")
	check(game.hud.conversation.icons.size()==9 and game.hud.bar.tabs.size()==2,"Nine field controls and two shortcut bars")
	game.world.relocate(game.world.area.points.earth_slime.landing)
	game.encounter_size = 3
	await game.start_battle("earth_slime")
	game.arena.use_clock(func(): return 0.)
	stage = game.arena.stage
	stage.child_entered_tree.connect(_spawned)
	stage.impact.connect(func(e: Dictionary): records.append(e))
	for id in ["double_combo","triple_combo","quadruple_combo","impact"]:
		await _combo(id,p,false)
	await _combo("quadruple_combo",p,true)
	stage.child_entered_tree.disconnect(_spawned)
	for i in 12: await process_frame
	stage._show_life("foe1",true,1.)
	stage.indicator.hide()
	await _gallery()
	finish()

func _training() -> void:
	for path in Data.JOBS:
		var p := Data.new()
		p.begin_traveler()
		p.legacy = true
		p.quest = "complete"
		p.claimed.assign(Data.CHESTS)
		check(p.skill_book().is_empty() and not Combat.new(p,"fire_beetle").allowed("skill"),"Untrained travelers cannot cast")
		check(not p.enroll(path),"No remote enrollment")
		check(p.save_profile()==OK,"Save before training")
		var preview := Data.new(true)
		check(preview.load_profile(p.slot) and preview.current_class() in Data.JOBS and preview.knows("prayer") and p.job=="","All-skills preview leaves regular traveler untrained")
		p.area="gion"
		p.spot=Areas.NPCS.mentor[3]+Vector2(0,48)
		check(p.enroll(path) and p.apprentice and not p.enroll(path),"One apprentice path")
		check(preview.load_profile(p.slot) and not preview.apprentice and p.apprentice,"All-skills preview of an apprentice")
		var c := Combat.new(p,"fire_beetle")
		var basic: String = {"Soldier":"impact","Diviner":"timber_strike","Journeyman":"hide"}[path]
		check(not c.allowed("skill") and c.allowed("cast:"+basic),"Use the first learned action for "+path)
		check(p.skill_book().size()==(2 if path=="Soldier" else 3),"Only first lessons during apprenticeship")
		var branch: String = Data.Skills.PATHS[path].keys()[0]
		p.area="village"
		p.spot=Areas.NPCS.guildmaster[3]+Vector2(0,48)
		check(not p.promote(branch),"No early class change")
		p.level=10
		check(p.promote(branch) and not p.apprentice and p.current_class()==branch,"City promotion "+path)
		var copy := Data.new()
		check(copy.load_profile(p.slot) and copy.current_class()==branch,"Save official class")
		p.add_stack("Fish Fillet",2)
		p.hp = 1
		check(not p.consume_work_item("Fish Fillet") and p.quantity("Fish Fillet")==2,"No eating when full, even if injured")
		p.satiety = 70
		check(p.consume_work_item("Fish Fillet") and copy.load_profile(p.slot) and copy.food_ticks==30,"Save active meal")
		var before := copy.hp
		var con: int = copy.stats()[5]
		copy.advance_time(75)
		check(copy.hp==before+6+int(con*1.6) and copy.food_ticks==15 and copy.food_healing==6,
			"First half of the serving and one full-satiety recovery")
		copy.advance_time(75)
		check(copy.food_ticks==0 and copy.hp==before+12+int(con*1.6)+int(con*1.594) and copy.satiety==98,
			"Finish the serving and recover again at 99 satiety after reload")

func _spawned(node: Node) -> void:
	if node is Warrior:
		node.contact.connect(func(index: int):
			contacts.append(index)
			check(node.fighter.position.distance_to(stage.home.foe1)<47.,"Contact with the selected enemy")
		)

func _combo(id: String, p: Data, lethal: bool) -> void:
	var c := Combat.new(p,"earth_slime",3)
	c.rng.seed = 13
	p.rest()
	c.enemies[1].hp = 1 if lethal else 100000
	c.enemies[1].maximum = c.enemies[1].hp
	c.enemies[1].attributes = [8,8,1,8,1,8]
	contacts.clear()
	records.clear()
	check(c.resolve("cast:"+id,"",1),"Resolve "+id)
	var hits: Array[Dictionary] = c.events.filter(func(e): return e.get("skill_id","")==id)
	if not check(not hits.is_empty(),"A physical strike has results"): return
	await stage.play_events(hits,.27)
	check(contacts.size()==Warrior.Physical.COMBOS.get(id,1),id+" swing count")
	check(records==hits and hits.all(func(e): return e.target=="foe1"),"No invented or retargeted damage")
	check(stage.actors.hero.position==stage.home.hero and not stage.actors.hero.walk,"Return to formation")
	if lethal: check(hits.size()==1,"Complete the visual combo after a lethal first hit")

func _gallery() -> void:
	var hero: Actor = stage.actors.hero
	for row in Data.Skills.all().values():
		if row.use == "passive": continue
		if Warrior.supports(row):
			var cut := Warrior.new()
			stage.add_child(cut)
			var victim: Actor = hero if row.target=="self" else stage.actors.foe0
			cut.setup(hero,row,[victim])
			cut.seek(.247)
			check(hero.position.distance_to(victim.position)<48.,"Melee range "+row.id)
			if row.id in ["impact","phoenix"]: await shot(row.id)
			hero.position = stage.home.hero
			hero.walk = false
			hero.swing = 0.
			hero.windup = 0.
			hero.facing = 5
			hero._hit = 0.
			hero._pose()
			cut.free()
		elif row.kind=="spell" and row.id not in ["blizzard","fireball"]:
			var fx := Technique.new()
			stage.add_child(fx)
			var base: Vector2 = stage.home.foe0 if row.target in ["enemy","row","all","near"] else stage.home.hero
			fx.setup(row,hero.position+Vector2.UP*50.,[base+Vector2.UP*30.])
			check(fx.spell_art!=null and fx.duration<1.1,"Short school cast "+row.id)
			fx.seek(.34 if row.id=="meteor_blast" else .49)
			if row.id in ["angels_call","death_toll","ice_spike","force_of_nature","meteor_blast","holy_word","pine_forest","atlas","whirlpool","ares"]:
				await shot(row.id)
			elif not shots.is_empty(): await process_frame
			fx.free()
