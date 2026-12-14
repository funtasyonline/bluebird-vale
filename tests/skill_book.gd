extends "res://tests/playtest.gd"
## Exercise the class book at the smallest supported field size.
const Panels = preload("res://scripts/panels.gd")
var panels: Panels

func _button(caption: String) -> Button:
	for b in panels.windows.work.find_children("*","Button",true,false):
		if b.text == caption and b.is_visible_in_tree(): return b
	return null

func _click(caption: String) -> void:
	var b := _button(caption)
	if check(b != null and not b.disabled,"Click " + caption):
		await click_control(b)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-skills-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	var player := Data.new()
	player.job = "Diviner"
	player.level = 9
	player.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(player)
	await process_frame
	panels = game.hud.panels
	await tap(KEY_I)
	await tap(KEY_X,true)
	check(not panels.windows.work.get_rect().intersects(panels.windows.bag.get_rect()),"Class book fits beside inventory")
	check(panels.skill_book.selected_class == "Diviner","Start on the current class")
	await _click("Mage")
	check(_button("Choose this class") == null,"Cannot specialize early")
	await _click("›")
	check(panels.skill_book.selected_index == 5 and _button("Blizzard") != null,"Second page of Mage spells")
	await _click("Blizzard")
	await shot("skills-preview")
	await _click("Archmage")
	check(_button("Ares") != null and _button("Choose this class") == null,"Preview advanced quest spells")
	player.level = 10
	player.rest()
	player.hp -= 8
	game.hud.refresh()
	check(game.hud.conversation.icons[1].tooltip_text.contains("Class change"),"Toolbar offers class advancement")
	panels.refresh()
	await _click("Acolyte of Light")
	await _click("Choose this class")
	await _click("Back")
	check(player.current_class() == "Diviner","Cancel leaves class untouched")
	await _click("Choose this class")
	await _click("Confirm")
	check(player.current_class() == "Acolyte of Light" and _button("Mage") == null,"Commit one branch")
	check(not game.hud.conversation.icons[1].tooltip_text.contains("Class change"),"Clear promotion cue")
	var saved := Data.new()
	check(saved.load_profile(0) and saved.current_class() == "Acolyte of Light","Class choice saved")
	await _click("Recovery")
	await shot("skills-field")
	var mana := player.mp
	await _click("Use in field")
	check(player.hp == player.max_hp() and player.mp == mana-20,"Map Recovery spends 20 MP in one transaction")
	check(_button("Use in field") == null,"Full health stops another cast")
	await _click("Architect of Light")
	check(_button("Choose this class") == null,"Prevent early advancement")
	player.level = 60
	player.rest()
	panels.refresh()
	await _click("Choose this class")
	await _click("Confirm")
	check(player.current_class() == "Architect of Light" and _button("Choose this class") == null,"Advance at level 60")
	await _click("Holy Star")
	check(_button("Holy Star").tooltip_text.contains("Holy Ghost"),"Skill quest identifies the move to practice")
	await _click("Diviner")
	check(_button("Prayer") != null,"Keep base skills after both promotions")
	await _click("Status")
	check(panels.windows.has_all(["status","bag"]) and panels.skill_book == null,"Leave the skill book without closing inventory")
	check(not game.hud.map_panel.get_rect().intersects(panels.windows.status.get_rect()),"Status returns below the minimap")
	await tap(KEY_X,true)
	check(panels.skill_book.selected_class == "Architect of Light","Reopen on the promoted class")
	finish()
