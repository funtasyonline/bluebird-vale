extends "res://tests/skill_drag.gd"
## godot --headless --fixed-fps 60 --script res://tests/skill_testing_ui.gd

func _search(menu: Panel, query: String) -> void:
	var input := menu.find_children("*","LineEdit",true,false)
	if not check(input.size() == 1,"The long list has a search field"): return
	var edit: LineEdit = input[0]
	await click_control(edit)
	edit.select_all()
	for i in query.length():
		var key := InputEventKey.new()
		key.pressed = true
		key.unicode = query.unicode_at(i)
		key.keycode = query.to_upper().unicode_at(i) as Key
		root.push_input(key,true)
		key.pressed = false
		root.push_input(key,true)
	check(edit.text == query,"Enter search text")
	await process_frame
	await process_frame

func _browse(p: Data) -> void:
	await tap(KEY_X,true)
	var book = game.hud.panels.skill_book
	check(book.selected_class == p.current_class(),"Start with the traveler’s own class")
	var viewed := 0
	for family in Data.JOBS:
		var branches: Dictionary = Data.Skills.PATHS[family]
		for path in [family]+branches.keys()+branches.values():
			if path != book.selected_class: await _click(book,path)
			var first: Dictionary = p.skill_book().filter(func(row): return row.job == path)[0]
			check(book.selected_class == path and _button(book,first.name) != null,"Browse " + path)
			check(_button(book,"Choose this class") == null,"No promotion in test mode")
			viewed += 1
	check(viewed == 23 and p.current_class() == "Soldier","Browse every class without changing jobs")
	await _click(book,"Diviner")
	await _click(book,"Mage")
	await _choose(book,"Fireball")
	await shot("test-book")
	var bar = game.hud.bar
	await _drag_skill(_detail(book),bar.slots[0])
	check(p.bindings[0][0] == "cast:fireball" and bar.slots[0].tooltip_text.contains("Free"),"Drag a free off-class spell")
	await tap(KEY_ESCAPE)
	await click_control(bar.slots[1])
	await _click(bar.picker,"Class skills")
	await _search(bar.picker,"Mage")
	check(_button(bar.picker,"Fireball · Free") != null and _button(bar.picker,"Impact · Free") == null,"Filter shortcuts by class")
	await _search(bar.picker,"No such skill")
	check(_button(bar.picker,"Fireball · Free") == null,"Empty search hides previous results")
	await _search(bar.picker,"METEOR")
	await shot("test-picker")
	await _click(bar.picker,"Meteor Blast · Free")
	check(p.bindings[0][1] == "cast:meteor_blast","Assign a high-rank spell through search")

func _battle(p: Data) -> void:
	game.encounter_size = 2
	if game.profile.area=="gion": game.world.relocate(game.world.area.points.wood_rat.landing)
	await game.start_battle("fox")
	var arena = game.arena
	if not check(arena != null,"Enter test battle"): return
	arena.use_clock(func(): return 0.)
	arena.dispatch("magic")
	await process_frame
	var menu = arena.command_menu
	check(menu.choices.size() == arena.fight.available_skills("spell").size() and _button(menu,"Fireball") != null,"Start with all spells")
	await _search(menu,"fireball")
	check(_button(menu,"Blizzard") == null and _detail(menu) != null,"Preview follows the filtered spell")
	await tap(KEY_ENTER)
	check(root.gui_get_focus_owner() == _button(menu,"Fireball"),"Enter focuses the first matching spell")
	await _drag_skill(_detail(menu),arena.quick.slots[2])
	check(p.bindings[0][2] == "cast:fireball" and arena.pending == "","Drop search preview without casting")
	await tap(KEY_ESCAPE)
	arena.dispatch("skills")
	await _search(menu,"merchant prince")
	await shot("test-skills")
	var cash := _button(menu,"Cash")
	check(cash != null and not cash.disabled and cash.accessibility_description.begins_with("Free"),"Use Merchant Prince skills without coins")
	check(_button(menu,"Prayer") == null and _button(menu,"Impact") == null,"Other jobs are hidden")
	check(p.mp == 0 and p.gion_coins == 0 and p.level == 1,"No changes to resources or level")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-test-menu-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Could not create disposable save directory.")
		quit(1)
		return
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var p := Data.new(true)
	p.rest()
	p.mp = 0
	p.gion_coins = 0
	game.enter_world(p)
	await process_frame
	await _browse(p)
	await _battle(p)
	finish()
