extends "res://tests/playtest.gd"
## Exercise the controls at the smallest supported viewport using disposable saves.
func run() -> void:
	test_dir = OS.get_temp_dir().path_join("field-windows-%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	var p := Data.new()
	p.hero_name = "Rowan"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "village"
	p.spot = Vector2(3396,924)
	p.job = "Diviner"
	p.equipment = p.starter_equipment()
	p.gion_coins = 1284
	for species in ["wood_rat","fire_beetle","water_spider","metal_slug"]:
		p.recruit(species)
		p.pet_progress[p.roster.back()].bond = 84
	for item in ["capsule_2","capsule_3","Fish","Fish Fillet","Mutton"]:
		p.add_stack(item,3)
	p.rest()
	check(p.save_profile()==OK,"Save traveler")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	await tap(KEY_I)
	await tap(KEY_P)
	var panels = game.hud.panels
	var book: Panel = panels.windows.book
	var bag: Panel = panels.windows.bag
	check(book.get_rect().get_center().distance_to(panels.size*.5)<1,"Roster opens centered")
	check(panels.bag_grid.get_child_count()==p.bag_capacity(),"One scrollable grid for every slot")
	for button in panels.bag_grid.get_children().slice(0,16):
		check(bag.get_global_rect().encloses(button.get_global_rect()),"Bag contains cell")
		for gear in panels._gear_buttons.values():
			check(not gear.get_global_rect().intersects(button.get_global_rect()),"No overlap with equipment")
	var herb: Button = panels.bag_grid.get_child(p.bag_slots.herb)
	check("Base price  10 coins" in herb.tooltip_text and "reserve" in herb.tooltip_text,"Show Wild Apple value and healer reserve")
	var weapon: Button = panels._gear_buttons.weapon
	check("Base price" in weapon.tooltip_text and "Bound" in weapon.tooltip_text,"Price the equipped starter weapon without offering to sell it")
	var second := p.roster[1]
	var first := p.pet
	var portrait: Button = book.find_child("Inspect_"+second,true,false)
	await shot("pet-shortcuts")
	var details: Button=book.find_child("Functions_"+second,true,false)
	var magnifier: Button=book.find_child("Closeup_"+second,true,false)
	check(details.position.x>=magnifier.position.x+magnifier.size.x,"Function details are to the right of closeup")
	var before_mp:=p.mp
	await click_control(details)
	check(panels.showing_functions and p.mp==before_mp and p.pet==first,"Opening details leaves all functions alone")
	await shot("function-details")
	await click_control(book.find_child("Functions_"+second,true,false))
	check(not panels.showing_functions and book.size.x==254,"Fold function details")
	for role in ["arms","armor","magic","walk","soul"]:
		await click_control(book.find_child("Inspect_"+second,true,false).get_parent().get_node("Role_"+role))
		check(p.pet_role(second)==role and book.size.x==254,"Quick activation of "+role)
		await click_control(book.find_child("Inspect_"+second,true,false).get_parent().get_node("Role_"+role))
		check(p.pet_role(second)=="rest" and book.size.x==254,"Quick dismissal of "+role)
	portrait=book.find_child("Inspect_"+second,true,false)
	await click_control(portrait.get_parent().get_node("Role_arms"))
	check(not panels.showing_functions and book.size.x==254 and p.pet==first,"Quick buttons keep the pet roster compact")
	check(p.active_pet("arms")==second and p.pet==first,"Equip from roster with one click")
	panels.select_item("capsule_2")
	var capsule: Button = panels.bag_grid.get_child(p.bag_slots.capsule_2)
	check("Base price  125 coins each" in capsule.tooltip_text and "Gion Store" in capsule.tooltip_text,"Show the price of one capsule in a stack")
	var price: Label
	for label in bag.find_children("*","Label",true,false):
		if label.text == "Base price  125 coins" and label.is_visible_in_tree(): price = label
	check(price != null and not price.get_global_rect().intersects(panels.item_action.get_global_rect()),"Show base price beside the item action at 800 × 600")
	await click_control(book.find_child("Inspect_"+second,true,false))
	await shot("inventory-roster")
	await click_control(book.find_child("Closeup_"+first,true,false))
	check(book.has_node("PetCloseup"),"Open close view")
	await shot("close-view")
	await tap(KEY_ESCAPE)
	await click_control(book.find_child("Inspect_"+second,true,false).get_parent().get_node("Role_magic"))
	check(p.active_pet("magic")==second and p.active_pet("arms")=="","Change roles directly")
	await shot("inventory-orb")
	await tap(KEY_P)
	check(panels.windows.has("bag") and not panels.windows.has("book"),"Independent close")
	game.dispatch("friends")
	var contacts: Panel = game.hud.tools.frame
	game.dispatch("album")
	var album: Panel = game.hud.tools.frame
	game.dispatch("status")
	check(contacts.visible and album.visible and panels.windows.has_all(["bag","status"]),"Social windows remain independent")
	await tap(KEY_ESCAPE)
	check(not panels.windows.has("status") and contacts.visible and album.visible,"Escape closes only the front window")
	game.dispatch("friends")
	check(contacts.get_parent()==null and album.visible,"Close only friends")
	panels.close_all()
	game.encounter_size = 1
	game.start_battle("fire_beetle")
	for i in 7: await process_frame
	await shot("shutters")
	await until_revealed()
	var a = game.arena
	a.use_clock(func(): return 0.)
	if DisplayServer.get_name() != "headless" and not shots.is_empty():
		var hero: Vector2 = a.actors.hero.position
		var target: Vector2 = a.actors.foe0.position
		for id in ["impact","wrath_of_the_land","meteor_blast"]:
			var fx = preload("res://scripts/technique_fx.gd").new()
			a.stage.add_child(fx)
			fx.setup(Data.Skills.get_skill(id),hero+Vector2.UP*38,[target+Vector2.UP*30])
			fx.seek(.48)
			await shot(id)
			fx.free()
	a.fight.enemy_hp = 1
	await click_control(a.commands[4])
	check(a.command_menu.choices.size() > 3 and a.command_menu.choices.any(func(b):return b.text=="Apple"),"Battle inventory shows food alongside the three capsule tiers")
	await shot("items")
	await tap(KEY_ESCAPE)
	a.fight.rng.seed = 13
	a.pace = .1
	await click_control(a.target_button)
	await click_control(a.commands[1])
	await until_acted()
	await until_revealed()
	check(game.receipt != null,"Reward window after fight")
	if game.receipt:
		await shot("fight-result")
		press(game.receipt,"Continue")
	var fade = game.battle_fade
	var seen := [fade.variant]
	var sounds := [fade.sweep.stream.data]
	for i in 2:
		await fade.play(func():
			check(fade.cover.color == Color.BLACK,"Transition covers scene swap")
		)
		check(fade.variant not in seen and fade.sweep.stream.data not in sounds,"Distinct shape and rush")
		seen.append(fade.variant)
		sounds.append(fade.sweep.stream.data)
	finish()
