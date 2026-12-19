extends "res://tests/playtest.gd"
## Exercise the actual NPCs, lesson menus, confirmation and saved pet records.

func _pet_button(id: String) -> Button:
	return game.modal.find_child("Pet_"+id,true,false)

func _menu_button(name: String) -> Button:
	for button in game.modal.find_children("*","Button",true,false):
		if button.text == name: return button
	return null

func _select(id: String, erase := false) -> bool:
	if not press(game.modal,"Erase a pet skill" if erase else "Teach pet a skill"): return false
	var button := _pet_button(id)
	if not check(button != null and not button.disabled,"Available pet "+id): return false
	button.pressed.emit()
	return true

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("vale-tutors-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name = "Juniper"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion"
	p.spot = Areas.Gion.HOME
	p.level = 40
	p.recruit("light_bull","Captured",4)
	p.recruit("light_bull","Captured",30)
	p.recruit("wood_rat","Captured",10)
	p.recruit("earth_slime")
	p.recruit("water_spider")
	p.recruit("metal_wolf","Captured",5)
	p.rest()
	var young := p.roster[0]
	var bull := p.roster[1]
	var rat := p.roster[2]
	var metal_wolf := p.roster[5]
	var mana := p.mp
	var coins := p.gion_coins
	game.enter_world(p)
	await _settle()
	game.world.relocate(game.world.area.points.gion_13.landing)
	await _visit("gion_13")
	if not check(p.area=="gion_13","Enter Ravel's House"):
		finish()
		return
	game.interact("gion_13")
	check(not game.modal and not p.begin_pet_lesson("Ravel"),"Speak at the counter, not from the door")
	await _visit("gion_13",true)
	if not check(game.modal != null,"Talk to Ravel") or not press(game.modal,"Teach pet a skill"):
		finish()
		return
	check(_pet_button(young).disabled and "level 5" in _pet_button(young).tooltip_text,"Check pet level independently of trainer level")
	check(_pet_button(rat).disabled and "cannot learn" in _pet_button(rat).tooltip_text,"Reject a different species")
	check(_pet_button(metal_wolf) == null,"Five pets on each page")
	press(game.modal,"Next page")
	check(not _pet_button(metal_wolf).disabled,"A second species can learn Boost at level five")
	press(game.modal,"Previous page")
	await click_control(_pet_button(bull))
	press(game.modal,"Cancel")
	check(p.pet_progress[bull].skills.is_empty(),"Cancel is free")
	_pet_button(bull).pressed.emit()
	var confirm := _menu_button("Confirm")
	if check(confirm != null,"Preview opens a confirmation"):
		confirm.pressed.emit()
		confirm.pressed.emit()
	check(p.pet_progress[bull].skills == [1021] and p.pet_progress[young].skills.is_empty(),"One lesson for just the chosen pet")
	check(p.mp == mana and p.gion_coins == coins,"Teaching itself costs no coins or MP")
	check(not p.learn_pet_skill(rat,1041) and not p.learn_pet_skill(bull,1023),"No wrong trainer or rank skipping")
	if _select(bull):
		Data.save_root = test_dir.path_join("missing")
		press(game.modal,"Confirm")
		Data.save_root = test_dir
		check(p.pet_progress[bull].skills == [1021],"A failed save restores the prior rank")
	for skill in [1022,1023]:
		if _select(bull): press(game.modal,"Confirm")
		check(p.pet_progress[bull].skills == [skill],"Replace prior rank in the same slot")
	press(game.modal,"Teach pet a skill")
	check(_pet_button(bull).disabled and "Highest rank" in _pet_button(bull).tooltip_text,"Max rank disabled")
	press(game.modal,"Back")
	var loaded := _resume()
	check(loaded.pet_progress[bull].skills == [1023] and not loaded.erase_pet_skill(bull,1023),"Persist rank without reopening conversation")
	if _select(bull,true): press(game.modal,"Confirm")
	check(p.pet_progress[bull].skills.is_empty() and _resume().pet_progress[bull].skills.is_empty(),"Forgetting a skill frees the slot on disk")
	press(game.modal,"Visiting teachers")
	check(not p.learn_pet_skill(bull,1021),"Browsing visitors leaves the last conversation")
	check(_menu_button("Encron")==null,"Hide teachers for absent species")
	press(game.modal,"Show all visitors")
	for teacher in Data.PetActions.Trainers.names():
		check((_menu_button(teacher)!=null)==(teacher not in ["Ravel","Modrey"]),"Visitor list for "+teacher)
	press(game.modal,"My pets’ teachers")
	await process_frame
	var wilf := _menu_button("Wilf")
	if check(wilf != null,"Wood Rat's teacher appears in the filtered list"):
		wilf.grab_focus()
		await process_frame
		await click_control(wilf)
	if _select(rat): press(game.modal,"Confirm")
	check(p.pet_progress[rat].skills == [1161],"Wilf teaches Timber Strike")
	await tap(KEY_ESCAPE)
	check(not game.modal and not p.erase_pet_skill(rat,1161),"Escape ends the conversation")
	p.area = "village"
	p.spot = Areas.HOME.village
	game.enter_world(p)
	await _settle()
	await _visit("south_cottage")
	if check(p.area=="south_cottage","Enter Modrey's House"):
		await _visit("modrey",true)
		if check(game.modal != null,"Approach Modrey"):
			check(not p.erase_pet_skill(rat,1161),"Modrey cannot forget Wilf's lesson")
			if _select(rat): press(game.modal,"Confirm")
			press(game.modal,"Close")
			check(_resume().pet_progress[rat].skills == [1161,1041],"A second teacher adds Combo to this rat")
			check(not p.erase_pet_skill(rat,1041),"Closing the dialog ends teaching rights")
	finish()
