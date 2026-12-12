extends SceneTree
## Run after the editor has imported the project. See project.md.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var game
var errors := 0
var checks := 0
var shots := ""
var test_dir := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		push_error("FAIL: " + message)
	return ok

func press(parent: Node, caption: String) -> bool:
	for node in parent.find_children("*","Button",true,false):
		if node.text == caption and node.is_visible_in_tree() and not node.disabled:
			node.pressed.emit()
			return true
	check(false,"Accessible button: " + caption)
	return false

func shot(name_of_shot: String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	check(im.save_png(shots.path_join(name_of_shot+".png")) == OK,"Render " + name_of_shot)

func until_still() -> void:
	for i in range(900):
		await physics_frame
		if game.world.path.is_empty():
			return
	check(false,"Movement arrived within 900 ticks")

func until_acted() -> void:
	for i in range(300):
		await process_frame
		if not game.arena.busy:
			return
	check(false,"Combat resolved within 300 frames")

func click_control(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var at := control.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
	await process_frame

func floor_click(point: Vector2) -> void:
	# Deliver the click through Godot's viewport, including GUI hit testing.
	var screen: Vector2 = game.world.get_global_transform_with_canvas() * point
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = screen
		event.global_position = screen
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await physics_frame

func rules() -> void:
	for race in Data.RACES:
		for job in Data.JOBS:
			var p := Data.new()
			p.race = race
			p.job = job
			p.rest()
			var encounter := Combat.new(p,"fox")
			var initial_mana := p.mp
			check(encounter.resolve("skill","Guard") and p.mp == initial_mana-3,"Class skill: %s %s" % [race,job])
			check(encounter.enemy_hp < encounter.enemy_max and p.hp < p.max_hp(),"Skill and retaliation")
			p.mp = 0
			check(not encounter.resolve("skill","Assist"),"Insufficient MP")
	var p := Data.new()
	p.rest()
	var battle := Combat.new(p,"fox")
	check(not battle.resolve("seal","Guard"),"Healthy foe cannot be sealed")
	check(not battle.resolve("herb","Guard"),"Full HP cannot waste a herb")
	p.hp = 1
	check(battle.resolve("guard","Guard") and battle.outcome=="Defeated","Defeat")
	check(not battle.resolve("attack","Guard"),"Finished combat locked")
	p.rest()
	p.hatch()
	battle = Combat.new(p,"hare")
	p.hp -= 10
	check(battle.resolve("herb","Guard") and p.herbs == 2,"Battle herb")
	while battle.outcome.is_empty():
		battle.resolve("attack","Assist")
	check(battle.outcome=="Victory" and p.xp==12,"Victory rewards")
	battle = Combat.new(p,"hare")
	battle.resolve("flee","Guard")
	check(battle.outcome=="Escaped" and p.xp==12,"Flee gives no XP")
	p.reward()
	check(p.level == 2 and p.xp == 0,"Level-up threshold")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("bluebird-playtest-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	rules()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await shot("realm")
	press(game.entry,"SnowWhite")
	check(game.entry.stage=="login","Realm leads to local sign-in")
	press(game.entry,"Sign in")
	press(game.entry,"Create")
	game.entry.cycle("Race",1)
	game.entry.cycle("Apprenticeship",1)
	game.entry.cycle("Cloak dye",1)
	game.entry.cycle("Sex",1)
	game.entry.cycle("Looks",1)
	game.entry.nick.text="Finch"
	game.entry.select_tint("Hair")
	game.entry.sliders[0].value=160
	game.entry.sliders[1].value=85
	game.entry.sliders[2].value=49
	game.entry.spend(0,1)
	game.entry.spend(2,1)
	game.entry.spend(5,1)
	game.entry.spend(4,1)
	check(game.entry.draft.bonus == [1,0,1,0,0,1],"Creation enforces the three-point budget")
	game.entry.name_edit.text = "  "
	game.entry.confirm()
	check(game.entry.stage=="create","Reject empty traveler name")
	game.entry.name_edit.text = "Rowan"
	game.entry.name_edit.text_changed.emit("Rowan")
	await shot("creation")
	press(game.entry,"START")
	await process_frame
	if not check(is_instance_valid(game.world),"Enter the field"):
		finish()
		return
	var p: Data = game.profile
	check(p.race=="Elf" and p.job=="Diviner" and p.dye==1,"Creator selections survive entry")
	check(p.area=="basement" and p.feminine and p.nickname=="Finch" and p.hair_color.a==1,"Creator appearance and starting area")
	game.toggle_map()
	check(not game.map_panel.visible,"Minimap hides")
	game.toggle_map()
	game.open_menu("bag")
	await shot("inventory")
	game.bag_click(1,"herb")
	game.change_page(1)
	game.bag_click(17,"")
	check(p.bag_slots.herb==17,"Move an item to a second inventory page")
	game.change_page(0)
	game.select_item("egg")
	await click_control(game.bag_grid.get_child(0), MOUSE_BUTTON_RIGHT)
	check(not p.egg and p.pet=="slime" and game.world.ally.visible,"Hatch and follow")
	check(not p.hatch(),"Egg cannot hatch twice")
	await shot("bag")
	game.close_modal()
	await process_frame
	await shot("field")
	await floor_click(Vector2(530,501))
	await until_still()
	check(p.spot.distance_to(Vector2(530,501)) <= 10,"Viewport click moves traveler")
	check(not game.world.navigate(Vector2(200,55)),"Blocked building rejects movement")
	# This route would cross the fountain if the pathfinder used a straight segment.
	check(game.world.navigate(Vector2(730,601)),"Store detour exists")
	var previous:Vector2=game.world.hero.position
	for point in game.world.path:
		check(game.world.clear_segment(previous,point),"Every segment clears the supplies")
		previous=point
	await until_still()
	check(game.world.ally.position.distance_to(game.world.hero.position)<70,"Follower stays close")
	await shot("walk-start")
	game.world.navigate(Vector2(799,635))
	for i in range(9):
		await physics_frame
		await physics_frame
		if not shots.is_empty(): await shot("walk_%02d"%i)
	await until_still()
	game.world.click_world(Vector2(1032,535))
	await until_still()
	if not check(is_instance_valid(game.arena),"Wild pet interaction enters battle"):
		finish()
		return
	game.arena.pace = 0.05
	game.arena.toggle_order()
	check(game.arena.order=="Guard","Change companion order")
	await shot("battle")
	game.arena.dispatch("skill")
	press(game.arena,"Fire Bolt")
	check(game.arena.pending=="skill" and game.arena.fight.round_no==1,"Skill waits for a target")
	await click_control(game.arena.target_button)
	await until_acted()
	game.arena.dispatch("strike")
	await click_control(game.arena.target_button)
	await until_acted()
	check(game.arena.fight.allowed("seal"),"Weakened target can be sealed")
	game.arena.dispatch("skill")
	press(game.arena,"Seal stone")
	await click_control(game.arena.target_button)
	await until_acted()
	check(game.arena.fight.outcome=="Sealed" and p.stones==4 and p.roster.has("fox"),"Sealing consumes stone and collects pet")
	press(game.arena,"Return to field")
	game.open_menu("book")
	game.choose_pet("fox")
	game.close_modal()
	check(p.pet=="fox","Equip captured companion")
	var resumed := Data.new()
	check(resumed.load_profile(0) and resumed.roster==p.roster and resumed.pet=="fox" and resumed.hp==p.hp and resumed.xp==p.xp and resumed.spot==p.spot,"Save and reload full traveler")
	check(resumed.bag_slots.herb==17 and resumed.nickname=="Finch" and resumed.look==1 and resumed.feminine and resumed.hair_color==p.hair_color,"Inventory layout and appearance persist")
	check(resumed.bonus == p.bonus,"Attribute allocation persists")
	var another_profile := Data.new()
	another_profile.local_profile = "Another profile"
	check(not another_profile.load_profile(0),"Profile names isolate traveler slots")
	game.world.roaming = 5.0
	game.world.navigate(Vector2(1176,612))
	await until_still()
	check(is_instance_valid(game.arena),"Walking in the meadow triggers an encounter")
	if is_instance_valid(game.arena):
		game.arena.pace = 0.05
		game.arena.dispatch("flee")
		await until_acted()
		press(game.arena,"Return to field")
	game.world.click_world(game.world.keeper_at-Vector2(0,30))
	await until_still()
	check(p.hp == p.max_hp() and p.mp==p.max_mp() and p.stones>=5,"Fountain restores and restocks")
	game.world.click_world(game.world.door)
	await until_still()
	await process_frame
	check(p.area=="village" and game.world.walkable(p.spot),"Door reaches Bluebird Village")
	await shot("village")
	game.world.click_world(game.world.door)
	await until_still()
	await process_frame
	check(p.area=="basement" and game.world.walkable(p.spot),"Return downstairs")
	game.to_entry()
	game.entry.slots()
	press(game.entry,"Continue")
	check(game.profile.hero_name=="Rowan" and game.profile.pet=="fox","Continue from traveler picker")
	finish()

func finish() -> void:
	if is_instance_valid(game):
		game.free()
	for file in DirAccess.get_files_at(test_dir):
		DirAccess.remove_absolute(test_dir.path_join(file))
	DirAccess.remove_absolute(test_dir)
	print("PLAYTEST: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

