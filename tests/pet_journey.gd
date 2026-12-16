extends "res://tests/playtest.gd"
## godot --fixed-fps 60 --script res://tests/pet_journey.gd -- --shots=review

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if shots != "" and DirAccess.make_dir_recursive_absolute(shots) != OK:
		quit(1)
		return
	test_dir = OS.get_temp_dir().path_join("vale-companions-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await login_for_test()
	if game.entry.test_all_skills: press(game.entry,"On")
	press(game.entry,"SnowWhite")
	game.entry.name_edit.text = "Briar"
	press(game.entry,"START")
	await process_frame
	var p: Data = game.profile
	check(p.job == "" and not p.testing_skills(),"Start without a class")
	p.starter_pool = ["wood_rat"]
	p.pet_key = "00000000000000000000000000004824"
	game.encounter_size = 1
	await _introduction(p)
	if errors == 0: await _train(p)
	if errors == 0: await _promote(p)
	if errors == 0: await _family(p)
	finish()

func _click(parent: Node, caption: String) -> void:
	for b in parent.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and (b.text == caption or b.accessibility_name == caption):
			await click_control(b)
			return
	check(false,"Missing enabled control " + caption)

func _shows(parent: Node, title: String) -> bool:
	for label in parent.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and title in label.text: return true
	return false

func _introduction(p: Data) -> void:
	await _visit("head")
	await answer_head(3,3)
	await _visit("stairs")
	for chest in ["armory","storeroom","hatchery"]:
		await _visit(chest)
		press(game.modal,"Inventory" if chest == "hatchery" else "Continue")
	var panels = game.hud.panels
	for id in p.starter_equipment().values():
		await click_control(panels.bag_grid.get_child(p.bag_slots[id]),MOUSE_BUTTON_RIGHT)
	await click_control(panels.bag_grid.get_child(p.bag_slots.egg))
	await click_control(panels.item_action)
	if not check(p.quest == "ready" and p.pet_species(p.pet) == "wood_rat" and p.pet_stats(p.pet).bond == 30,"Hatch a Wood Rat"): return
	panels.close_all()
	await _visit("up")
	await _visit("head")
	press(game.modal,"Report success")
	await _visit("street")
	check(p.quest == "complete" and p.area == "gion" and _resume().pet == p.pet,"Enter Gion with the hatchling")

	await _visit("mentor")
	press(game.modal,"Journeyman")
	press(game.modal,"Begin apprenticeship")
	check(p.apprentice and p.job == "Journeyman","Learn Feint from Mae")
	await tap(KEY_X,true)
	check(_shows(game.hud.panels.windows.work,"Feint"),"Apprentice book explains the learned skill")
	await tap(KEY_ESCAPE)
	game.world.relocate(game.world.area.points.gion_12.landing)
	await _visit("gion_12")
	await _visit("gion_12")
	press(game.modal,"Thanks")
	await _visit("courtyard")

func _rename(book: Panel, id: String, nickname: String) -> void:
	await _click(book,"Care")
	var edit := book.find_child("PetNickname",true,false) as LineEdit
	if not check(edit != null,"Open individual name editor"): return
	await click_control(edit)
	edit.select_all()
	edit.insert_text_at_caret(nickname)
	await _click(book,"Rename")
	check(game.profile.pet_name(id) == nickname,"Rename " + nickname)

func _train(p: Data) -> void:
	var starter := p.pet
	var initial := p.pet_stats(starter)
	await tap(KEY_P)
	var book: Panel = game.hud.panels.windows.book
	await _rename(book,starter,"Maple")
	if errors: return
	await _click(book,"Favorite")
	check(p.pet_progress[starter].favorite,"Mark Maple as a favorite")
	await _click(book,"Stats")
	await click_control(book.find_child("Inspect_"+starter,true,false))
	var detail := book.get_node_or_null("PetCloseup")
	if not check(detail != null,"Open close-up from portrait"): return
	var yaw: float = detail.model.preview_yaw
	await _click(detail,"Turn right")
	await _click(detail,"Walk")
	check(_shows(detail,"Maple") and detail.model.walk and detail.model.preview_yaw != yaw,"Turn and walk Maple's model")
	await shot("pet-inspect")
	await _click(detail,"Idle")
	await _click(detail,"Strike")
	await _click(detail,"Back to list")
	await tap(KEY_ESCAPE)
	for i in 6:
		await _win(p,i)
		if errors: return
	var trained := p.pet_stats(starter)
	check(trained.level > 3 and trained.xp < trained.next_xp and trained.attributes != initial.attributes and trained.max_hp > initial.max_hp,"Earn multiple levels and attribute growth in six victories")
	check(trained.bond >= 30 and trained.bond_fraction > 0 and p.pet_role_error(starter,"arms").is_empty(),"Arms available, wins add fractional Bond")
	await tap(KEY_P)
	book = game.hud.panels.windows.book
	await shot("pet-growth")
	await _click(book,"Care")
	await shot("pet-care")
	var meals := p.meals
	await _click(book,"Feed")
	check(p.meals == meals-1 and p.pet_stats(starter).bond == trained.bond+2 and p.pet_role_error(starter,"arms").is_empty(),"Feed one meal with Arms unlocked")
	await shot("pet-fed")
	await _click(book,"Stats")
	await _click(book,"Functions")
	await _click(book,"Arms")
	check(p.pet.is_empty() and p.active_pet("arms") == starter and p.pet_element("arms") == "Wood","Assign Arms to equipped weapon")
	await shot("pet-functions")
	await _click(book,"Rest")
	check(p.pet_role(starter) == "rest" and p.pet_element("arms").is_empty(),"Remove Arms")
	await _click(book,"Call")
	check(p.pet == starter,"Call Maple again")
	await tap(KEY_ESCAPE)

func _win(p: Data, index: int) -> void:
	game.world.relocate(game.world.area.points.earth_slime.landing)
	await game.start_battle("earth_slime")
	var arena = game.arena
	arena.pace = .08
	var fight: Combat = arena.fight
	fight.rng.seed = 13
	for turn in 12:
		await click_control(arena.target_button)
		await click_control(arena.target_button)
		await until_acted()
		if not fight.outcome.is_empty(): break
	_check_win(fight,p)
	if errors: return
	await until_revealed()
	if index == 5:
		check(_shows(game.receipt,"Maple") and _shows(game.receipt,"XP"),"Show Maple’s actual training award")
		await shot("pet-rewards")
	await _click(game.receipt,"Continue")
	if p.hp <= 30 and p.herbs > 0:
		await tap(KEY_F8)
		await click_control(game.hud.panels.item_action)
		await tap(KEY_ESCAPE)

func _check_win(fight: Combat,p: Data) -> void:
	# A single same-level Earth Slime at 7x with one equipped companion.
	var awards := [0,326,464,597,735,874,1006,1145,1277,1416]
	if not check(fight.outcome == "Victory" and p.pet in fight.participants,"Win with Maple"): return
	check(fight.player_xp == awards[fight.start_level],"Traveler XP at level %d, got %d" % [fight.start_level,fight.player_xp])
	check(fight.pet_xp.get(p.pet) == awards[fight.start_level],"Maple earns the adjusted pet XP share")

func _promote(p: Data) -> void:
	# Continue training without replaying every animation. After 24 wins,
	# the errands (1,300 XP) can finish the 25,680 XP journey to level 10.
	for i in 18:
		p.rest()
		var fight := Combat.new(p,"earth_slime")
		fight.rng.seed = 13
		for turn in 12:
			if not fight.outcome.is_empty(): break
			fight.resolve("attack","attack")
		_check_win(fight,p)
		if errors: return
	check(p.level == 9 and p.xp_needed()-p.xp == 964,"Leave the last traveler level to the errands")
	var bond: float = p.pet_stats(p.pet).bond + p.pet_stats(p.pet).bond_fraction
	for source in Data.Errands.JOBS:
		var job: Dictionary = Data.Errands.JOBS[source]
		for step in 3:
			await _visit(job.to if step == 1 else source)
			if not check(game.modal != null,"Open the errand for " + source): return
			press(game.modal,["Accept quest","Deliver","Collect reward"][step])
	check(p.level == 10 and p.xp == 336 and p.pet_stats(p.pet).bond + p.pet_stats(p.pet).bond_fraction > bond,"Travel for Bond and earn the promotion through errands")
	check(not p.promote("Beastmaster"),"Apprentices need a city master")
	await _visit("bluebird")
	press(game.modal,"Visit Bluebird")
	await _settle()
	await _visit("guildmaster")
	var skills: Panel = game.hud.panels.windows.work
	for button in ["Beastmaster","Choose this class","Confirm"]: await _click(skills,button)
	check(p.can_capture() and p.knows("ensnare"),"Advance to Beastmaster")
	await tap(KEY_ESCAPE)
	await _visit("hall")
	await _visit("street")

func _seal(p: Data) -> void:
	if p.hp < p.max_hp():
		await _visit("gion_12")
		await _visit("gion_12")
		press(game.modal,"Thanks")
		await _visit("courtyard")
	var stock := p.stones
	var count := p.roster.size()
	await _visit("wood_rat")
	if not check(game.arena != null,"Challenge a Wood Rat in Gion"): return
	var arena = game.arena
	arena.pace = .08
	var fight: Combat = arena.fight
	var bond: float = p.pet_stats(p.pet).bond + p.pet_stats(p.pet).bond_fraction
	for turn in 6:
		if fight.allowed("seal") or fight.outcome != "": break
		await tap(KEY_F6)
		await _click(arena.command_menu,"Feint")
		await click_control(arena.target_button)
		fight.rng.seed = 13
		await tap(KEY_F7)
		await until_acted()
	if not check(fight.allowed("seal"),"Eligible when a single rat remains"): return
	await tap(KEY_F9)
	await click_control(arena.target_button)
	fight.rng.seed = 13
	await tap(KEY_F7)
	await until_acted()
	if not check(fight.outcome == "Sealed" and p.stones == stock-1 and p.roster.size() == count+1,"Spend one stone to add a new individual"): return
	check(p.pet_stats(p.pet).bond + p.pet_stats(p.pet).bond_fraction > bond,"Active rat earns the victory Bond")
	await until_revealed()
	if count == 2: await shot("pet-seal")
	await _click(game.receipt,"Continue")

func _family(p: Data) -> void:
	var maple := p.pet
	for nickname in ["Oak","Willow"]:
		await _seal(p)
		if errors: return
		var id: String = p.roster.back()
		check(p.pet_stats(id).level == 10 and p.pet_stats(id).bond == 30,"Capture retains the wild level and starts at 30 Bond")
		await tap(KEY_P)
		var book: Panel = game.hud.panels.windows.book
		var old := p.pet
		await _click(book.find_child("Inspect_"+id,true,false).get_parent(),"Stats")
		await _rename(book,id,nickname)
		check(p.pet == old,"Inspection and naming leave the follower unchanged")
		if errors: return
		if nickname == "Oak":
			await _click(book.find_child("Inspect_"+id,true,false).get_parent(),"Call")
			check(p.pet == id,"Call Oak for the second capture")
		await tap(KEY_ESCAPE)
	var oak := p.roster[1]
	var willow := p.roster[2]
	check(p.owned_species() == ["wood_rat"] and p.roster.size() == 3,"One species and three individuals")
	check(p.pet == oak and p.pet_stats(oak).xp == 5 and p.pet_stats(willow).xp == 0,"Only the called rat earns the second seal")
	await tap(KEY_P)
	var list: Panel = game.hud.panels.windows.book
	await _click(list.find_child("Inspect_"+maple,true,false).get_parent(),"Stats")
	await shot("pet-list")
	await _click(list,"Compare")
	if not check(list.has_node("PetCompare"),"Compare the starter and the first capture"): return
	var comparison := list.get_node("PetCompare")
	check(_shows(comparison,"Maple") and _shows(comparison,"Oak") and p.pet_stats(maple).attributes != p.pet_stats(oak).attributes and _shows(comparison,"Chance per roll"),"Compare independent attributes and species growth")
	await shot("pet-compare")
	await _click(list,"Next companion")
	check(_shows(comparison,"Maple") and _shows(comparison,"Willow"),"Cycle to the second capture")
	await _click(list,"Back to list")
	check(p.pet == oak,"Comparing companions never calls them")
	var saved := _resume()
	check(saved.pet == oak and saved.roster == p.roster
		and saved.pet_name(maple) == "Maple" and saved.pet_name(oak) == "Oak" and saved.pet_name(willow) == "Willow",
		"Reload all three identities and the selected follower")
	for id in p.roster:
		var record: Dictionary = saved.pet_progress[id].duplicate()
		var expected: Dictionary = p.pet_progress[id]
		check(absf(record.travel - expected.travel) < 0.000001,"Restore fractional walking distance")
		record.travel = expected.travel
		check(record == expected,"Restore exact growth, Bond and care for " + p.pet_name(id))
