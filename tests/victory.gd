extends "res://tests/formation.gd"
## Exercise the entire last attack, cheering party, blackout and field reveal.
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-victory-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	var p:=traveler(0,"fire_beetle")
	traveler(1,"wood_rat")
	traveler(2,"water_spider")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	game.party_slots.assign([1,2])
	game.encounter_size=1
	await game.start_battle("fire_beetle")
	var arena=game.arena
	var fade=game.battle_fade
	arena.pace=.3
	var headings := {}
	for key in arena.actors: headings[key]=arena.actors[key].facing
	arena.fight.enemy_hp=1
	arena.fight.rng.seed=13
	check(not fade.fanfare.playing and fade.fanfare.bus=="Music","Fanfare is idle and respects music settings")
	await click_control(arena.target_button)
	await tap(KEY_F7)
	await until_acted()
	if not check(arena.fight.outcome=="Victory" and fade.visible,"Final blow starts the victory transition"):
		finish()
		return
	if DisplayServer.get_name()!="headless": check(fade.fanfare.playing,"Fanfare starts immediately")
	check(fade.cover.color.a==0. and game.world.blocked and not game.receipt,"Keep the stage visible while celebrating")
	for i in 15: await process_frame
	for key in ["hero","ally0","ally1"]:
		check(arena.actors[key]._gesture=="Cheer" and arena.actors[key].facing==headings[key],"Cheering traveler "+key)
	for key in ["pet","buddy0","buddy1"]:
		check(arena.actors[key].facing==headings[key] and arena.actors[key].art.position.y<0,"Hopping pet "+key)
	for i in 21: await process_frame
	await shot("victory")
	await tap(KEY_I)
	check(game.hud.panels.windows.is_empty(),"No input during victory")
	for i in 140:
		if fade.cover.color.a>0.: break
		await process_frame
	check(game.arena and game.arena.actors.hero._gesture=="Cheer","Cheer through the fade")
	for i in 40:
		if not game.arena: break
		await process_frame
	check(fade.cover.color==Color.BLACK and game.world.hero.visible,"Switch under full black")
	await until_revealed()
	check(game.receipt!=null and not fade.fanfare.playing and game.hud.visible,"Music ends with the field reveal")
	var dest: Vector2 = game.world.hero.position + Vector2(195,0)
	var click := InputEventMouseButton.new()
	click.position = game.world.get_global_transform_with_canvas()*dest
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(not game.receipt.get_global_rect().has_point(click.position),"Click outside the receipt")
	var card_click:=click.duplicate() as InputEventMouseButton
	card_click.position=game.receipt.get_global_rect().get_center()
	card_click.global_position=card_click.position
	root.push_input(card_click,true)
	card_click.pressed=false
	root.push_input(card_click,true)
	check(game.receipt!=null and game.world.blocked,"Looking at the receipt does not dismiss it")
	var save_result: Callable = game.receipt._save
	game.receipt._saved=false
	game.receipt._save=func():return false
	root.push_input(click,true)
	var release:=click.duplicate() as InputEventMouseButton
	release.pressed=false
	root.push_input(release,true)
	check(game.receipt!=null and game.world.blocked and game.world.path.is_empty(),"Do not leave unsaved rewards")
	game.receipt._save=save_result
	check(game.receipt.ensure_saved(),"Retry keeps the original rewards")
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	check(game.receipt==null and game.modal==null and not game.world.blocked,"Click on the field dismisses saved rewards")
	check(not game.world.path.is_empty() and game.world.path[-1].distance_to(dest)<4.,"The same click starts walking to the destination")
	game.world.freeze(true)
	game.world.freeze(false)
	await process_frame
	await game.start_battle("fire_beetle")
	arena=game.arena
	arena.pace=.1
	arena.stage._show_life("ally0",false,.1)
	for i in 8: await process_frame
	arena.stage.celebrate()
	check(arena.actors.ally0.down==1. and arena.actors.ally0._gesture=="" and not arena.actors.buddy0.visible,"Fallen allies stay down")
	check(arena.actors.foe0._gesture=="","The opponent never joins the cheer")
	finish()
