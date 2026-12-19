extends "res://tests/playtest.gd"
## Exercise both modes from the actual launch screen, including the first fork
## of a regular traveler and a brand new character that only exists in testing.
const Post = preload("res://scripts/post.gd")

func _sign_in() -> void:
	press(game.entry,"Server 01")

func _seed(slot: int, hero: String) -> Data:
	var p := Data.new()
	p.slot = slot
	p.hero_name = hero
	p.rest()
	check(p.save_profile() == OK,"Created traveler " + hero)
	return p

func _return_to_title() -> void:
	game.to_entry()
	await process_frame
	check(game.entry != null and game.entry.stage == "realm","Return to realm selection")

func _check_live_battle() -> void:
	game.encounter_size = 3
	game.dispatch("cast:dark_ritual")
	await until_revealed()
	if not check(game.arena != null,"Start a battle with Dark Ritual"): return
	var arena = game.arena
	var fight: Combat = arena.fight
	var seconds := [0.]
	arena.use_clock(func(): return seconds[0])
	arena.dispatch("magic")
	seconds[0] = 90.
	arena.tick_clock()
	check(arena.panel_key == "magic" and fight.round_no == 1 and is_inf(arena.time_left()),"Take time to browse the spell list")
	await shot("spell-list")
	await tap(KEY_ESCAPE)
	await tap(KEY_1)
	check(arena.pending == "" and not is_instance_valid(game.prayer),"A saved Prayer cannot cast in battle")
	await tap(KEY_2)
	check(arena.pending == "cast:blizzard","A level-one Soldier can aim Blizzard from the traveler bar")
	await tap(KEY_ESCAPE)
	arena.pace = .08
	run_roll(fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	check(fight.outcome == "Escaped","Finish the test battle")
	await until_revealed()
	check(game.receipt == null and not game.world.blocked,"Escapes return directly to the field")

func _check_fork() -> void:
	var original := _seed(0,"Rowan")
	var neighbor := _seed(1,"Finch")
	var before := FileAccess.get_sha256(original.file_path())
	var before_neighbor := FileAccess.get_sha256(neighbor.file_path())
	check(not game.entry.test_all_skills,"Regular progression by default")
	press(game.entry,"Off")
	check(game.entry.test_all_skills,"Opt in to test all skills")
	await shot("realm-on")
	_sign_in()
	check(game.entry.pages[0].hero_name == original.hero_name and game.entry.pages[0].testing_skills(),"Existing traveler appears in test mode")
	check(not FileAccess.file_exists(game.entry.pages[0].file_path()),"Viewing a slot does not write a copy")
	press(game.entry,"Continue")
	await process_frame
	var p: Data = game.profile
	check(p.testing_skills() and p.level == 1 and p.current_class() == "Soldier" and p.skill_book().size() == 180,"Unpromoted traveler can test every class")
	check(not p.field_error("dark_ritual").is_empty(),"Cannot challenge inside the gates")
	game.world.relocate(game.world.area.points.wood_rat.landing)
	check(p.area == "gion" and p.pet != "" and p.field_error("dark_ritual").is_empty(),"Battle, pet and travel skills ready immediately")
	check(p.file_path() != original.file_path(),"Use a separate filename")
	check(p.assign_slot(0,0,"cast:prayer") and p.assign_slot(0,1,"cast:blizzard"),"Bind across classes")
	check(p.mark_waypoint(1) and p.cast_field("magnet"),"Save cross-class effects")
	check(Post.new(p).send(neighbor.hero_name,"Testing") == "","Mail from a test traveler goes to a separate copy")
	await tap(KEY_1)
	check(is_instance_valid(game.prayer),"Start field Prayer via slot 1")
	game._process(31.)
	await process_frame
	await _check_live_battle()
	await _return_to_title()
	check(FileAccess.get_sha256(original.file_path()) == before and FileAccess.get_sha256(neighbor.file_path()) == before_neighbor,"Both regular saves unchanged")
	_sign_in()
	var copy: Data = game.entry.pages[0]
	check(copy.testing_skills() and copy.bindings[0].slice(0,2) == ["cast:prayer","cast:blizzard"],"Test shortcuts survive switching travelers")
	check(copy.waypoints.has("1") and copy.encounter_charm == "magnet" and copy.prayer_ticks == 0,"Keep waypoints, charm and completed prayer on reload")
	check(game.entry.pages[1].inbox.size() == 1,"Test recipient can see test mail")
	press(game.entry,"Back")
	press(game.entry,"On")
	check(not game.entry.test_all_skills,"Switch off testing")
	await shot("realm-off")
	_sign_in()
	press(game.entry,"Continue")
	await process_frame
	var normal: Data = game.profile
	check(not normal.testing_skills() and normal.quest == "new" and normal.area == "town","Reopen original tutorial and normal rules")
	check(not normal.knows("prayer") and not normal.can_bind(0,"cast:blizzard") and normal.bindings[0][0] == "","Test unlocks stay out of regular saves")
	await _return_to_title()
	check(not game.entry.test_all_skills,"Keep the active choice when switching travelers")

func _check_creation() -> void:
	press(game.entry,"Off")
	_sign_in()
	press(game.entry,"Create")
	game.entry.name_edit.text = "Ash"
	press(game.entry,"START")
	await process_frame
	var p: Data = game.profile
	check(p.testing_skills() and p.slot == 2 and p.quest == "complete","Create a new test-only traveler")
	check(p.pet_species(p.pet) in Data.PetStats.GION and p.can_recruit() and p.knows("fireball") and p.knows("haymaker"),"New traveler has a starter and multiple skill trees")
	await _return_to_title()
	var test_copy := Data.new(true)
	check(test_copy.load_profile(2) and test_copy.pet == p.pet and test_copy.area == "gion","New traveler test save is valid")
	var normal := Data.new()
	check(not normal.load_profile(2) and normal.error_message == "","Original empty slot is still empty")
	check(test_copy.load_profile(0),"Use a test copy with a valid original for damage checks")
	var file := FileAccess.open(test_copy.file_path(),FileAccess.WRITE)
	file.store_string("[traveler]\nversion=999\n")
	file.close()
	_sign_in()
	check(0 in game.entry.blocked_slots and normal.load_profile(0),"Keep an unreadable test save safe even when the original is available")

func _check_partial_quest() -> void:
	var source := _seed(2,"Brooke")
	source.job = "Diviner"
	source.starter_pool = ["fire_beetle"]
	check(source.accept_quest(),"Start regular tutorial")
	source.area = "dungeon"
	for chest in Data.CHESTS:
		check(source.claim(chest),"Claim " + chest)
	var copy := Data.new(true)
	copy.local_profile = "Partial"
	source.local_profile = copy.local_profile
	check(source.save_profile() == OK and copy.load_profile(2),"Read an unhatched egg from the regular slot")
	copy.prepare_skill_test()
	var starter := copy.pet
	check(copy.pet_species(starter) == "fire_beetle" and not copy.egg and copy.quest == "complete","Use existing egg roll in test copy")
	check(copy.save_profile() == OK and copy.load_profile(2) and copy.pet == starter and copy.pet_species(starter) == "fire_beetle","Existing tutorial equipment and hatched pet reload")
	check(source.load_profile(2) and source.egg and source.quest == "active","Original retains tutorial progress")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("vale-test-mode-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.entry.layout = 1
	await login_for_test()
	await _check_fork()
	await _check_creation()
	_check_partial_quest()
	finish()
