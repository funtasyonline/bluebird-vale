extends "res://tests/pet_functions.gd"
## godot --headless --fixed-fps 60 --script res://tests/pet_role_ui.gd

func _has_label(parent: Node, fragment: String) -> bool:
	for label in parent.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and fragment in label.text: return true
	return false

func _gear(p: Data) -> void:
	var water_spider := p.first_pet("water_spider")
	await tap(KEY_I)
	await tap(KEY_P)
	var panels = game.hud.panels
	var book: Panel = panels.windows.book
	var forecast: Label = book.get_node("PetXP")
	check(forecast.text=="Hero XP   60%" and "enemy XP" in forecast.tooltip_text
		and forecast.get_rect().end.x <= book.size.x and forecast.get_rect().end.y <= book.size.y,
		"Only the hero XP share appears in the compact roster footer")
	await click_control(book.find_child("Inspect_"+water_spider,true,false).get_parent().get_node("Functions_"+water_spider))
	var recovery: Label = book.get_node("PetFunctions/Recovery")
	var upkeep: Label = book.get_node("PetFunctions/Upkeep")
	check("Recovery  +%d MP/h" % p.pet_upkeep().mp_recovery == recovery.text and "60 seconds" in recovery.tooltip_text,
		"Show the hourly MP recovery rate at the top of the functions sheet")
	check("Upkeep" in upkeep.text and "Resting" in upkeep.tooltip_text and "24 combined levels" in upkeep.tooltip_text
		and upkeep.get_rect().end.x <= upkeep.get_parent().size.x,"Show the upkeep breakdown beside recovery")
	var food := p.satiety
	p.satiety = 0
	panels.refresh_pet_upkeep()
	check(recovery.text=="Recovery  +%d MP/h" % p.pet_upkeep().mp_recovery,"Live rate reflects changes to food")
	p.satiety = food
	panels.refresh_pet_upkeep()
	check(_has_label(book,"Water weapon") and _has_label(book,"Water armor") and _has_label(book,"Water orb"),"Preview the selected pet in each role")
	await click_control(_button(book,"Magic"))
	check(p.active_pet("magic")==water_spider and p.pet=="","Assign the follower to Magic")
	var preview = panels._gear_buttons.weapon.get_parent()
	check("Water orb" in preview.tooltip_text and "Water Spider" in preview.tooltip_text,"Explain the orb on the equipment sheet")
	check(preview.get_child(0).magic_orb.species=="water_spider","Rebuild the inventory portrait on assignment")
	check(_has_label(panels._gear_buttons.weapon,"Fire") and _has_label(panels._gear_buttons.armour,"Wood"),"Show both equipped elements")
	# The centered Functions panel covers the weapon slot on narrow screens.
	await click_control(panels.windows.bag.get_child(0))
	await click_control(panels._gear_buttons.weapon)
	check("Fire weapon" in panels._item_note.text and "Fire Beetle" in panels._gear_buttons.weapon.tooltip_text,"Inspect the weapon and its pet")
	await shot("role-gear")
	for item in ["weapon","armour"]:
		var role := "arms" if item=="weapon" else "armor"
		var pet := p.active_pet(role)
		var element := p.pet_element(role)
		panels._inspect_pet(pet,"book",true)
		await click_control(panels._gear_buttons[item],MOUSE_BUTTON_RIGHT)
		check(p.pet_for_role(role)==pet and p.active_pet(role).is_empty(),"Pause "+role+" on unequip")
		check(book.get_node("PetXP").text=="Hero XP   70%","Paused pets no longer reduce the displayed XP share")
		check(_has_label(book,"Paused") and _has_label(panels.windows.bag,"Paused"),"Both windows show the pause")
		check(not element in panels._item_note.text,"No active element on unequipped gear")
		if role=="arms": await shot("role-paused")
		await click_control(panels.item_action)
		check(p.pet_element(role)==element and _has_label(panels._gear_buttons[item],element),"Reequip restores "+element)
		check("Paused" not in panels._gear_buttons[item].tooltip_text and not _has_label(book,"Paused"),"Clear paused indicators")
	var before: Dictionary = p.pet_progress[water_spider].duplicate(true)
	p.reward_pet(water_spider,200000)
	panels._inspect_pet(water_spider,"book",true)
	var plan := p.pet_upkeep()
	check(book.get_node("PetFunctions/Upkeep").text=="Upkeep  −%d MP/h" % (plan.active_mp+plan.reserve_mp),"Upkeep reflects the higher active level")
	for label in book.find_children("*","Label",true,false):
		if label.text.begins_with("Water ") and "·" in label.text and "Lv." not in label.text:
			check(label.get_combined_minimum_size().x <= label.size.x and label.get_rect().end.x <= label.get_parent().size.x,"Fit high-level role caption "+label.text)
	p.pet_progress[water_spider] = before
	var race := p.race
	p.equipment.head = "scout_helm"
	for variant in Data.RACES:
		p.race = variant
		panels.refresh()
		var doll = panels._gear_buttons.weapon.get_parent().get_child(0)
		check(doll.magic_orb != null and doll.position.y > doll.overhead_height(),"Room above the helmet for a "+variant+" orb")
		if variant == "Human": await shot("role-helmet")
	p.equipment.erase("head")
	p.race = race
	panels.close_all()

func _targeting(p: Data) -> void:
	game.encounter_size = 1
	await game.start_battle("wood_rat")
	var a = game.arena
	if not check(a != null,"Enter a battle with all support roles"): return
	a.use_clock(func(): return 0.)
	check("MP per hour" in a.support_panel.tooltip_text,"Soul tooltip includes its recovery rate")
	for label in ["Fire weapon","Wood armor","Water orb","Light Soul"]:
		check(label in a.support_text.text,"Battle shows "+label)
	a._inspect(0)
	check("Fire weapon ×1.2" in a.details.text and "Wood armor ×1.0" in a.details.text,"Show outgoing and incoming multipliers separately")
	await shot("role-battle")
	a.select_action("attack")
	a._inspect(0)
	check("Fire weapon ×1.2" in a.details.text and "+3 damage" not in a.details.text,"Basic hit has no extra flat support bonus")
	a.select_action("cast:impact")
	a._inspect(0)
	check("Fire weapon ×1.2" in a.details.text and "+3 damage" not in a.details.text,"Physical techniques use the matchup without the flat bonus")
	check(a._melee_hint("Wood","haymaker").is_empty(),"Omit weapon matchups for non-elemental skills")
	a.select_action("magic")
	a._inspect(0)
	check("Water orb" in a.details.text and "weapon" not in a.details.text,"Borrowed magic uses orb support")
	var fire_beetle := p.first_pet("fire_beetle")
	a.select_action("call:"+fire_beetle)
	check("Fire weapon" not in a.support_text.text and p.active_pet("arms")==fire_beetle,"Preview a call without changing the binding")
	await tap(KEY_ESCAPE)
	check("Fire weapon" in a.support_text.text,"Cancel restores the support display")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-role-ui-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Could not create a disposable save directory.")
		quit(1)
		return
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := _traveler()
	p.set_pet_role(p.first_pet("fire_beetle"),"arms")
	p.set_pet_role(p.first_pet("wood_rat"),"armor")
	p.set_pet_role(p.first_pet("light_bull"),"soul")
	game.enter_world(p)
	await process_frame
	await _gear(p)
	await _targeting(p)
	finish()
