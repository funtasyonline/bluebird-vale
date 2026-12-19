extends "res://tests/playtest.gd"
## A short, deterministic tour for Godot Movie Maker. No cheats or injected
## rewards. Everything after creation runs through real routes and commands.
const FPS := 30.0

func linger(seconds: float) -> void:
	for i in roundi(seconds*FPS):
		await process_frame

func walk_to(key: String) -> void:
	check(game.world.approach(key),"Walk to "+key)
	for i in 1100:
		await process_frame
		if game.world.path.is_empty(): break
	check(game.world.path.is_empty(),"Arrived at "+key)
	await linger(0.45)

func walk_to_floor(pos: Vector2) -> void:
	check(game.world.navigate(pos),"Walk to "+str(pos))
	for i in 500:
		await process_frame
		if game.world.path.is_empty(): break
	await linger(0.4)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("vale-film-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	seed(129)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await login_for_test()
	if game.entry.test_all_skills: press(game.entry,"On")
	await linger(1.25)
	press(game.entry,"Server 01")
	await linger(0.55)
	await linger(0.4)
	game.entry.name_edit.text="Rowan"
	await linger(1.3)
	press(game.entry,"START")
	await linger(1.4)
	game.profile.starter_pool=["wood_rat"]
	await walk_to("street")
	await linger(1.6)
	press(game.modal,"Back")
	await walk_to("head")
	await linger(3.2)
	await answer_head(1,1)
	await linger(0.9)
	Engine.time_scale=1.32
	await walk_to("stairs")
	await linger(1.0)
	for id in ["armory","storeroom","hatchery"]:
		await walk_to(id)
		await linger(1.45)
		press(game.modal,"Inventory" if id=="hatchery" else "Continue")
		await linger(0.6)
	var panels = game.hud.panels
	for id in game.profile.starter_equipment().values():
		await click_control(panels.bag_grid.get_child(game.profile.bag_slots[id]),MOUSE_BUTTON_RIGHT)
		await linger(0.75)
	await click_control(panels.bag_grid.get_child(game.profile.bag_slots.egg))
	await linger(1.1)
	await click_control(panels.item_action)
	await linger(2.5)
	var starter: String = game.profile.pet
	check(game.profile.pet_species(starter)=="wood_rat" and game.profile.quest=="ready","Hatched underground")
	panels.close_all()
	await walk_to("up")
	await walk_to("head")
	await linger(2.4)
	press(game.modal,"Report success")
	await linger(1.1)
	await walk_to("street")
	await walk_to("mentor")
	press(game.modal,"Diviner")
	press(game.modal,"Begin apprenticeship")
	await linger(1.7)
	await tap(KEY_N,true)
	await linger(1.6)
	await tap(KEY_ESCAPE)
	await walk_to("bluebird")
	press(game.modal,"Visit Bluebird")
	await linger(0.6)
	await walk_to("keeper")
	await linger(1.8)
	press(game.modal,"Thanks")
	await walk_to("trainer")
	await linger(2.2)
	press(game.modal,"Continue")
	await walk_to_floor(Vector2(2568,864))
	await walk_to_floor(Vector2(2976,864))
	Engine.time_scale=1.0
	game.encounter_size=1
	await walk_to("fire_beetle")
	await until_revealed()
	var a = game.arena
	a.use_clock(func(): return Engine.get_process_frames()/FPS)
	a.fight.rng.seed=13
	await linger(1.4)
	await tap(KEY_F5)
	await linger(0.9)
	await click_control(a.target_button)
	await linger(0.65)
	await click_control(a.target_button)
	await until_acted()
	await linger(0.75)
	await tap(KEY_F6)
	await linger(1)
	press(a.command_menu,"Timber Strike")
	await linger(0.6)
	await click_control(a.target_button)
	await linger(0.65)
	await click_control(a.target_button)
	await until_acted()
	if a.fight.outcome.is_empty():
		await linger(0.8)
		await click_control(a.commands[4])
		await linger(1.3)
		check(a.command_menu.choices.size()==2 and a.fight.allowed("seal"),"Diviner can use a capsule from Items")
		await linger(0.75)
		await tap(KEY_ESCAPE)
		await tap(KEY_F6)
		press(a.command_menu,"Timber Strike")
		await click_control(a.target_button)
		await linger(0.65)
		await click_control(a.target_button)
		await until_acted()
	check(a.fight.outcome=="Victory" and a.fight.player_xp==221 and game.profile.level==2
		and game.profile.xp==141 and game.profile.unspent_points()==3 and game.profile.pet_stats(starter).level==2 and game.profile.pet_stats(starter).xp==141,
		"Level up from the Fire Beetle and train the Wood Rat")
	await linger(1.7)
	await until_revealed()
	press(game.receipt,"Continue")
	await linger(0.6)
	await tap(KEY_P)
	await linger(0.9)
	check(game.profile.roster==[starter],"Show the hatched starter")
	await linger(1.2)
	game.dispatch("collection")
	await linger(1.2)
	await tap(KEY_ESCAPE)
	await walk_to_floor(Vector2(3108,900))
	await linger(1)
	check(game.profile.pet==starter and not game.arena,"Return with the starter pet")
	finish()
