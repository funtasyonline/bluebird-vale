extends "res://tests/playtest.gd"
## godot --headless --script res://tests/wayfarer.gd
## To capture the Tailor and inventory, omit --headless and add -- --shots=path
## Exercise the Tailor and normal inventory with disposable regular and test saves.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create a screenshot directory")
		quit(1)
		return
	test_dir = OS.get_temp_dir().path_join("vale-wayfarer-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create an isolated Wayfarer save")
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_restrictions()
	for trial in [false,true]:
		await _tailor_visit(trial)
	await _soldier_visit()
	finish()

func _restrictions() -> void:
	var p := Data.new(true)
	p.prepare_skill_test()
	p.area = "gion"
	for job in ["Soldier","Journeyman"]:
		p.job = job
		check(not p.claim_wayfarer(),job + " cannot claim Diviner gear")
		for id in Data.WAYFARER:
			check(not p.can_equip(id) and Data.gear_visual(id,job).is_empty(),job + " cannot wear " + id)
	p.feminine = true
	check(not p.change_look(2),"Other human looks keep their original numbering")
	p.feminine = false
	p.race = "Elf"
	check(not p.change_look(2),"Rowan does not replace an elf look")

func _reload(p: Data) -> Data:
	var saved := Data.new(p.testing_skills())
	saved.local_profile = p.local_profile
	check(saved.load_profile(p.slot),"Reload the same traveler and mode")
	return saved

func _soldier_visit() -> void:
	var p := Data.new(true)
	p.prepare_skill_test()
	p.area = "gion"
	p.look = 1
	game.enter_world(p)
	await _settle()
	game.world.relocate(game.world.area.points.gion_05.landing)
	await _visit("gion_05")
	await _visit("gion_05")
	if not check(game.modal != null,"A Soldier can visit the Tailor"): return
	for button in game.modal.find_children("*","Button",true,false):
		check(not button.text.contains("Wayfarer"),"Soldiers have no Diviner rewards")
	press(game.modal,game.Actor.Figure.Models.variant("human",false,2)[0])
	check(p.look == 2 and _reload(p).look == 2,"A Soldier can use Rowan separately from the kit")
	press(game.modal,"Tobi")
	check(p.look == 0 and _reload(p).look == 0,"Return to the original look")
	press(game.modal,"Work Skills")
	check(game.modal == null and game.hud.panels.has_node("WorkSkills") and game.hud.panels.get_node("WorkSkills").get_script() == game.WorkBook,"The Tailor still teaches work skills")

func _tailor_visit(trial: bool) -> void:
	var p := Data.new(trial)
	p.local_profile = "Wayfarer"
	p.job = "Diviner"
	p.look = 1
	check(not p.claim_wayfarer(),"No kit before Gion")
	if trial:
		p.prepare_skill_test()
	else:
		check(p.accept_quest(),"Accept the tutorial")
		p.area = "dungeon"
		for chest in Data.CHESTS: check(p.claim(chest),"Open " + chest)
		p.area = "town"
		check(p.hatch() and p.report(),"Finish the tutorial normally")
	p.area = "gion"
	p.spot = Areas.HOME.gion
	var starter := p.starter_equipment()
	for id in starter.values(): check(p.equip(id),"Wear " + id)
	p = _reload(p)
	check(p.look == 1 and p.equipment == starter and not p.has_wayfarer_kit(),"Keep the existing look and Starlight gear")
	var stats := p.stats()
	var bag := p.bag_slots.duplicate()
	for i in range(bag.size(),Data.BAG_SIZE-3): p.bag_slots["extra%d" % i] = i
	var full := p.bag_slots.duplicate()
	check(not p.claim_wayfarer() and p.bag_slots == full,"Three spaces cannot grant part of the kit")
	p.bag_slots = bag.duplicate()
	Data.save_root = test_dir.path_join("missing")
	check(not p.claim_wayfarer() and p.bag_slots == bag,"Failed write restores the bag")
	check(not p.change_look(2) and p.look == 1,"Failed write restores the previous look")
	Data.save_root = test_dir
	game.enter_world(p)
	await _settle()
	game.world.relocate(game.world.area.points.gion_05.landing)
	await _visit("gion_05")
	await _visit("gion_05")
	if not check(game.modal != null,"Tailor is accessible"): return
	var third: String = game.Actor.Figure.Models.variant("human",false,2)[0]
	press(game.modal,third)
	check(p.look == 2 and _reload(p).look == 2 and p.equipment == starter,"Switch to Rowan without resetting equipment")
	if not trial: await shot("wayfarer-tailor")
	press(game.modal,"Claim Wayfarer kit")
	var panels = game.hud.panels
	if not check(game.modal == null and panels.item_key == "wayfarer_tunic","Open inventory on the new tunic"): return
	check(p.equipment == starter and p.bag_slots.size() == bag.size()+4,"Claim four items without forcing a swap")
	if not trial: await shot("wayfarer-before")
	check(not p.claim_wayfarer(),"Do not grant a second kit in the bag")
	for id in Data.WAYFARER:
		check(p.quantity(id) == 1 and id in panels.GEAR_ICONS and Data.gear_visual(id,p.job) == id,"Unique wearable " + id)
		panels.show_item(id)
		check(panels.item_action.text == "Swap","Offer a swap for " + id)
		panels.item_action.pressed.emit()
		check(p.is_equipped(id) and p.stats() == stats,"Same bonuses after swapping " + id)
	check(p.equipment_error("magic_wand").is_empty(),"Wayfarer Staff supports Magic Wand")
	if not trial: await shot("wayfarer-after")
	var saved := _reload(p)
	check(saved.equipment == p.equipment and not saved.claim_wayfarer(),"Equipped pieces survive reload and prevent duplicate claims")
	panels.close_all()
	game.interact("gion_05")
	press(game.modal,"View Wayfarer kit")
	check(panels.item_key == "wayfarer_tunic" and panels.item_action.text == "Unequip","Revisit equipped kit without duplicates")
	for id in Data.WAYFARER:
		check(saved.unequip(id) and saved.quantity(id) == 1,"Remove " + id)
	if not trial: check(not saved.equipment_error("magic_wand").is_empty(),"Magic Wand still requires a staff")
	for id in ["armour","gloves","boots","weapon"]: check(saved.equip(id),"Restore " + id)
	check(_reload(saved).equipment == starter,"Original equipment remains usable")
