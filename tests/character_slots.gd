extends "res://tests/playtest.gd"
## Only operate on fixtures in a fresh, isolated save folder.
const Post = preload("res://scripts/post.gd")

func seed_slot(i: int, title: String, testing := false, account := "Guest") -> Data:
	var p := Data.new(testing)
	p.slot = i
	p.local_profile = account
	p.hero_name = title
	p.job = Data.JOBS[i]
	p.rest()
	if testing: p.prepare_skill_test()
	check(p.save_profile() == OK, "Make fixture " + title)
	return p

func sign_in(testing: bool) -> void:
	if game.entry.test_all_skills != testing:
		press(game.entry,"On" if not testing else "Off")
	press(game.entry,"Server 01")

func click_button(parent: Node, caption: String) -> void:
	for b in parent.find_children("*","Button",true,false):
		if b.text == caption and b.is_visible_in_tree() and not b.disabled:
			await click_control(b)
			return
	check(false,"Missing button " + caption)

func card(i: int) -> Control:
	return game.entry.slot_buttons[i].get_parent()

func check_prompt() -> void:
	var found := false
	for label in game.entry.find_children("*","Label",true,false):
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF: continue
		found = true
		check(label.position.x + label.size.x <= label.get_parent().size.x and label.size.y <= 74,"Warning stays inside confirmation card")
	check(found,"Show confirmation warning")

func regular() -> void:
	var first := seed_slot(0,"Willow")
	var middle := seed_slot(1,"Rowan")
	var third := seed_slot(2,"Maple")
	var test_copy := seed_slot(1,"Fern",true)
	var neighbor := seed_slot(1,"Rowan",false,"Other profile")
	var before := {}
	for p in [first,middle,third,test_copy,neighbor]:
		before[p.file_path()] = FileAccess.get_sha256(p.file_path())
	sign_in(false)
	await process_frame
	await shot("slots")
	await click_button(card(1),"Delete")
	check(game.entry.stage == "delete","Ask before deletion")
	check(root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text == "Cancel","Cancel has focus")
	check_prompt()
	await shot("deletion")
	await tap(KEY_ESCAPE)
	check(game.entry.stage == "slots","Escape cancels")
	await click_button(card(1),"Delete")
	await click_button(game.entry,"Cancel")
	for path in before:
		check(before[path] == FileAccess.get_sha256(path),"Cancellation preserves every file")
	await click_button(card(1),"Delete")
	await click_button(game.entry,"Delete character")
	check(not FileAccess.file_exists(middle.file_path()),"Only the selected save is removed")
	check(game.entry.pages[1] == null and game.entry.slot_buttons[1].text == "Create","Slot reusable")
	check(Post.new(first).directory().size() == 1,"Deleted character leaves the mail directory")
	await shot("empty-slot")
	for path in before:
		if path != middle.file_path():
			check(before[path] == FileAccess.get_sha256(path),"Other slots, other profile and test copy unchanged")
	press(game.entry,"Back")
	press(game.entry,"Server 01")
	check(game.entry.pages[1] == null,"Deletion persists")
	await click_button(card(1),"Create")
	game.entry.name_edit.text = "Linden"
	press(game.entry,"START")
	await process_frame
	check(game.profile and game.profile.hero_name == "Linden" and game.profile.slot == 1,"Create replacement in same slot")
	game.to_entry()
	await process_frame

func testing() -> void:
	sign_in(true)
	await process_frame
	var regular_save := Data.new()
	check(regular_save.load_profile(1) and regular_save.hero_name == "Linden","Replacement loads")
	var before := FileAccess.get_sha256(regular_save.file_path())
	var path: String = game.entry.pages[1].file_path()
	check(game.entry.pages[1].hero_name == "Fern","Original test copy still present")
	await click_button(card(1),"Delete")
	check_prompt()
	await shot("test-deletion")
	await click_button(game.entry,"Delete character")
	check(not FileAccess.file_exists(path) and game.entry.pages[1] == null,"Do not automatically repopulate from regular save")
	check(before == FileAccess.get_sha256(regular_save.file_path()),"Regular save unchanged")
	check(regular_save.load_profile(0) and regular_save.hero_name == "Willow","Regular character available")
	before = FileAccess.get_sha256(regular_save.file_path())
	await click_button(card(0),"Clear")
	check_prompt()
	await click_button(game.entry,"Clear test slot")
	check(game.entry.pages[0] == null and FileAccess.get_sha256(regular_save.file_path()) == before,"Clear preview with original intact")
	press(game.entry,"Back")
	press(game.entry,"Server 01")
	check(game.entry.pages[0] == null and game.entry.pages[1] == null,"Both cleared test slots stay empty after sign in")
	await click_button(card(1),"Create")
	game.entry.name_edit.text = "Spruce"
	press(game.entry,"START")
	await process_frame
	check(Data.new(true).load_profile(1) and not FileAccess.file_exists(path + ".empty"),"Reusing a test slot clears its marker")
	game.to_entry()
	await process_frame

func changed_save() -> void:
	sign_in(false)
	await process_frame
	await click_button(card(0),"Delete")
	var replacement := seed_slot(0,"Beech")
	await click_button(game.entry,"Delete character")
	check(game.entry.pages[0] != null and game.entry.pages[0].hero_name == "Beech","Changed save is reloaded instead of deleted")
	var bad := FileAccess.open(replacement.file_path(),FileAccess.WRITE)
	bad.store_string("[unknown]\nversion=999\n")
	bad.close()
	game.entry.slots()
	check(0 in game.entry.blocked_slots and game.entry.slot_buttons[0].disabled,"Unreadable save protected")
	check(card(0).find_children("*","Button",true,false).size() == 1,"No Delete for unreadable files")
	var blocked := Data.new()
	check(not blocked.load_slot(0) and not blocked.delete_character() and FileAccess.file_exists(replacement.file_path()),"Rejected save cannot be deleted")
	var blank := Data.new()
	blank.local_profile = "Never created"
	check(not blank.load_slot(0) and not blank.delete_character(),"Empty slot has nothing to delete")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("character-slots-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.entry.layout = 1
	await login_for_test()
	await regular()
	await testing()
	await changed_save()
	finish()
