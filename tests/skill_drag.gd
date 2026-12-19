extends "res://tests/skill_field.gd"
## Run with --headless --fixed-fps 60 --script res://tests/skill_drag.gd
## Exercise native GUI hit testing, drag recognition and release over the dock.

func _mouse_button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event,true)

func _drag_skill(source: Control, slot: Button, draggable := true, screenshot := false) -> void:
	if not check(source != null,"Drag source exists for " + slot.accessibility_name): return
	var start := source.get_global_rect().get_center()
	var end := slot.get_global_rect().get_center()
	var previous := start
	for at: Vector2 in [start,start + Vector2(14,0),start.lerp(end,.5),end]:
		var move := InputEventMouseMotion.new()
		move.position = at
		move.global_position = at
		move.relative = at - previous
		move.button_mask = 0 if at == start else MOUSE_BUTTON_MASK_LEFT
		root.push_input(move,true)
		if at == start: _mouse_button(at,true)
		previous = at
		await process_frame
	check(root.gui_is_dragging() == draggable,"Correct drag state over " + slot.accessibility_name)
	if screenshot: await shot("skill-drag")
	_mouse_button(end,false)
	await process_frame
	check(not root.gui_is_dragging(),"Release ends the drag")

func _detail(panel: Control) -> TextureRect:
	for icon in panel.find_children("*","TextureRect",true,false):
		if icon.size.x >= 60 and icon.texture and icon.texture == preload("res://scripts/skill_icons.gd").texture("fireball"):
			return icon
	return null

func _field_drops(p: Data) -> void:
	var bar = game.hud.bar
	var hp := p.hp
	var herbs := p.herbs
	await tap(KEY_X,true)
	var book: Control = game.hud.panels.skill_book
	var locked := _button(book,"Spiritual Lance")
	check(locked!=null and locked.tooltip_text=="Requires Element Control rank 36.","Show the next school requirement")
	await _drag_skill(locked,bar.slots[0],false)
	check(p.bindings[0][0] == "","Cannot drag a rank-locked spell")
	await _drag_skill(_button(book,"Element Control"),bar.slots[0],false)
	check(p.bindings[0][0] == "","Cannot drag a learned passive")
	await _click(book,"›")
	await _drag_skill(_button(book,"Blizzard"),bar.slots[5])
	check(p.bindings[0][5] == "cast:blizzard","A learned spell can be assigned at low mana")
	await _choose(book,"Fireball")
	await click_control(bar.tabs[1])
	await _drag_skill(_button(book,"Fireball"),bar.slots[0])
	check(bar.bar == 1 and p.bindings[1][0] == "" and p.bindings[0][0] == "","Pet bar rejects traveler spells")
	await click_control(bar.tabs[0])
	await _drag_skill(_detail(book),bar.slots[0],true,true)
	check(p.bindings[0][0] == "cast:fireball" and bar.slots[0].tooltip_text.contains("Fireball"),"Book artwork fills an empty slot")
	await _choose(book,"Home Portal")
	await _drag_skill(_button(book,"Use in field"),bar.slots[6])
	check(p.bindings[0][6] == "cast:home_portal" and p.area == "village","Dragging the use button does not teleport")
	await _click(book,"Diviner")
	await _drag_skill(_button(book,"Prayer"),bar.slots[1])
	check(p.bindings[0][1] == "cast:prayer" and bar.get_child_count()==3,"Skill row replaces a filled slot")
	await tap(KEY_ESCAPE)
	await click_control(bar.slots[2])
	check(bar.get_child_count()==3,"Empty slot stays empty on click")
	game.dispatch("status")
	var status: Panel = game.hud.panels.windows.status
	await click_control(status.find_child("StatusTab2",true,false))
	await _drag_skill(status.find_child("Skill_spiritual_blade",true,false),bar.slots[7])
	check(p.bindings[0][7] == "cast:spiritual_blade" and p.bindings[0][2] == "" and bar.get_child_count()==3,"Spell list drop uses the destination slot")
	check(p.hp == hp and p.mp == 25 and p.herbs == herbs and p.prayer_ticks == 0,"No field command runs on drop")

func _shortcuts(p: Data) -> void:
	game.enter_world(p)
	await process_frame
	var hp := p.hp
	await tap(KEY_2)
	check(p.prayer_ticks == 6 and p.hp == hp-p.prayer_cost(),"Reloaded skill shortcut activates Prayer")
	game.encounter_size = 2
	await game.start_battle("fire_beetle")
	check(game.arena==null and not game.world.approach("hall"),"Prayer blocks travel and encounters")
	game._process(31.)
	await process_frame
	check(p.prayer_ticks==0 and p.mp>25,"Finish the entire prayer before moving")
	p.mp=25
	await game.start_battle("fire_beetle")
	var arena = game.arena
	if not check(arena != null,"Enter battle with the saved shortcuts"): return
	arena.pace = .08
	arena.use_clock(func(): return 0.)
	check(_prayer_casts().is_empty() and game.world.hero.prayer_pose == 0.,"Entering battle ends the field animation")
	check(arena.quick.slots[1].modulate.a < 1.,"Dim the saved field-only slot")
	var battle_hp := p.hp
	var field_minutes := p.minutes
	game._process(30.)
	check(p.minutes == field_minutes and p.prayer_ticks == 0 and p.mp == 25,"Prayer recovery pauses in battle")
	await tap(KEY_2)
	await click_control(arena.quick.slots[1])
	check(not arena.busy and arena.pending == "" and arena.hero_order == "" and arena.companion == "","Prayer cannot use a battle turn")
	check(p.hp == battle_hp and p.mp == 25 and p.prayer_ticks == 0 and _prayer_casts().is_empty(),"Neither key nor click can cast Prayer in combat")
	check(not arena.fight.resolve("cast:prayer","guard"),"Combat rejects Prayer directly")
	arena.dispatch("skills")
	check(_button(arena.command_menu,"Prayer") == null,"Prayer is absent from the battle skill list")
	await tap(KEY_F6)
	var menu: Control = arena.command_menu
	check(_button(menu,"Prayer") == null,"Only field menus offer Prayer")
	var fireball := _button(menu,"Fireball")
	var blizzard := _button(menu,"Blizzard")
	if not check(fireball and blizzard and blizzard.disabled,"Show learned spells, including unaffordable Blizzard"): return
	fireball.grab_focus()
	await process_frame
	await _drag_skill(_detail(menu),arena.quick.slots[2])
	await _drag_skill(fireball,arena.quick.slots[4])
	await _drag_skill(blizzard,arena.quick.slots[3])
	check(p.bindings[0].slice(2,5) == ["cast:fireball","cast:blizzard","cast:fireball"],"Assign battle preview, available and unavailable spell rows")
	check(arena.pending == "" and arena.hero_order == "" and p.mp == 25,"Battle drops don't stage or cast spells")
	check(_resume().bindings[0][2] == "","Battle drops preserve the encounter checkpoint")
	await click_control(arena.quick.slots[3],MOUSE_BUTTON_RIGHT)
	check(arena.quick.get_child_count()==3 and p.bindings[0][3]=="" and p.bindings[0][4]=="cast:fireball","Right-click clears an unaffordable spell without opening the picker")
	await click_control(fireball)
	check(arena.quick._halo.visible and arena.quick._halo.position == arena.quick.slots[0].position,"Menu targeting lights a matching slot")
	await tap(KEY_ESCAPE)
	await click_control(arena.quick.slots[4])
	check(arena.quick._halo.visible and arena.quick._halo.position == arena.quick.slots[4].position,"Targeting lights the clicked duplicate slot")
	await shot("targeting")
	await click_control(arena.quick.tabs[1])
	check(not arena.quick._halo.visible,"No stale outline on the other bar")
	await click_control(arena.quick.tabs[0])
	check(arena.quick._halo.visible and arena.quick._halo.position == arena.quick.slots[4].position,"Return to the chosen shortcut")
	await tap(KEY_ESCAPE)
	check(not arena.quick._halo.visible,"Cancel clears the spell outline")
	await tap(KEY_1)
	check(arena.quick._halo.visible and arena.quick._halo.position == arena.quick.slots[0].position,"Number key moves the outline to its slot")
	check(arena.pending == "cast:fireball" and p.mp == 25,"Saved battle shortcut starts targeting")
	await tap(KEY_2)
	check(arena.pending == "cast:fireball","Prayer cannot cancel battle targeting")
	await click_control(arena.target_button)
	check(not arena.quick._halo.visible,"Choosing a target clears the outline")
	await tap(KEY_F7)
	await until_acted()
	check(p.mp == 10,"Cast once after target and pet confirmation")
	run_roll(arena.fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	await until_revealed()
	check(game.receipt==null and not game.world.blocked,"Skip rewards after escape")
	check(_resume().bindings[0] == p.bindings[0],"Battle drops persist after returning to the field")
	check(game.hud.bar.slots[1].modulate == Color.WHITE,"The saved Prayer slot returns to normal in the field")
	game._process(5.)
	check(p.prayer_ticks == 0 and p.mp == 10,"A finished Prayer stays finished")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-drag-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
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
	var p := _traveler("Mage")
	p.level = 25
	p.rest()
	p.hp -= 5
	p.mp = 25
	check(p.assign_slot(0,1,"bag"),"Start with a usable shortcut")
	game.enter_world(p)
	await process_frame
	await _field_drops(p)
	var saved := _resume()
	check(saved.bindings == p.bindings,"Field drops save immediately")
	await _shortcuts(saved)
	finish()
