extends "res://tests/pet_functions.gd"

const SIZES := [Vector2i(800,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("pet-display-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	var p := Data.new(true)
	p.pet_key = "1234567890ab1234567890ab12345678"
	p.hero_name = "Rowan"
	p.starter_pool = ["wood_rat"]
	p.prepare_skill_test()
	p.area = "gion"
	p.spot = Areas.HOME.gion
	p.rest()
	var first := p.pet
	p.recruit("wood_rat")
	p.recruit("wood_rat")
	var second := p.roster[1]
	check(p.rename_pet(first,"Maple") and p.rename_pet(second,"Oak") and p.rename_pet(p.roster[2],"Willow"),"Three named companions")
	check(not p.rename_pet(second,"Maple") and not p.rename_pet(second,"Too long a nickname"),"Reject a duplicate and an oversized name")
	for i in 8: p.reward_pet(first,120)
	p.reward_pet(second,600)
	p.add_stack("Fish Fillet",3)
	check(p.save_profile() == OK,"Save test traveler")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	root.borderless = true
	await tap(KEY_P)
	var panels = game.hud.panels
	var book: Panel = panels.windows.book
	await click_control(_button(book,"Skills"))
	await process_frame
	var guide := book.get_node_or_null("PetLessons")
	if not check(guide != null,"Open the field guide for the selected pet"):
		finish()
		return
	var play_dead := guide.find_child("Lesson1061",true,false) as Panel
	var combo := guide.find_child("Lesson1041",true,false) as Panel
	var hide_skill := guide.find_child("Lesson1062",true,false) as Panel
	check(combo and "Modrey" in combo.tooltip_text and "Bluebird" in combo.tooltip_text,"Combo has a teacher in Bluebird")
	check(hide_skill and "Pet Lv. 25" in hide_skill.tooltip_text and "Learn Play Dead first." in hide_skill.tooltip_text,"Future ranks show both level and prerequisite")
	check(guide.find_child("Lesson1031",true,false)==null,"Wood Rats cannot study Heal")
	check(guide.find_child("Action1061",true,false)==null,"No field button can teach a new move")
	if check(play_dead and "Audrey" in play_dead.tooltip_text and "Gion #13" in play_dead.tooltip_text,"Show the visiting teacher and playable location"):
		await click_control(play_dead)
		check(p.pet_progress[first].skills.is_empty(),"Clicking an eligible lesson cannot teach it")
	await tap(KEY_ESCAPE)
	check(not book.has_node("PetLessons") and panels.inspected_pet==first,"Return from the guide to the same pet")
	p.reward_pet(first,2000000)
	# Simulate a returning pet with one known field skill and no free slots.
	p.pet_progress[first].skills.assign([1061,1091,1041])
	p.gion_coins = 1210
	p.set_pet_hp(first,p.pet_stats(first).max_hp-10)
	panels.refresh()
	var mana := p.mp
	await click_control(_button(book,"Heal · 2 MP"))
	check(p.mp == mana-2 and p.pet_stats(first).hp==p.pet_stats(first).max_hp,"Owner pays for pet recovery")
	await click_control(_button(book,"Accessories"))
	await process_frame
	await click_control(_button(book,"Buy · 1200"))
	check(p.pet_stats(first).accessory == "Volks Carpet" and p.gion_coins == 10,"Buy a pet accessory in the field")
	await click_control(_button(book,"Remove"))
	check(p.bag_count("Volks Carpet")==1 and p.pet_stats(first).accessory=="","Store the previous accessory")
	await click_control(_button(book,"Equip"))
	check(p.pet_stats(first).accessory=="Volks Carpet" and p.bag_count("Volks Carpet")==0 and p.gion_coins==10,"Equip stored gear without paying twice")
	p.hp = p.max_hp() - 1
	await click_control(_button(book,"Skills"))
	await process_frame
	var upgrade := book.find_child("Lesson1062",true,false) as Panel
	var timber := book.find_child("Lesson1161",true,false) as Panel
	var known := book.find_child("Known1041",true,false) as Panel
	check(known and "Modrey's House" in known.tooltip_text,"Known single ranks retain their teacher location")
	check(upgrade and "Replaces Play Dead" in upgrade.tooltip_text and not book.find_child("Action1062",true,false),"An eligible upgrade stays read-only in the field")
	check(timber and "No free learning slots." in timber.tooltip_text,"Full slots prevent a new chain")
	await click_control(_button(book,"Use"))
	check(p.hp == p.max_hp() and p.pet_stats(first).hp == 1,"Use a previously learned Transfer HP in the field")
	check(p.pet_progress[first].skills == [1061,1091,1041],"Using a field ability leaves all ranks intact")
	await click_control(_button(book,"Back"))
	await click_control(_button(book,"Care"))
	await click_control(_button(book,"Favorite"))
	check(p.pet_progress[first].favorite and p.pet == first,"Favorite through the panel")
	panels._inspect_pet(first,"book")
	for pixels in SIZES:
		root.size = pixels
		for i in 5: await process_frame
		for density in ["Compact","Large","Balanced"]:
			game.display._select(density)
			for i in 3: await process_frame
			var area := root.get_visible_rect()
			check(area.encloses(book.get_global_rect()),"Window fits %s at %s" % [pixels,density])
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().get_size() == pixels,"Rendered size %s %s" % [pixels,density])
			await click_control(_button(book,"Care"))
			check(book.find_child("PetNickname",true,false) != null,"Open care by mouse")
			if density == "Balanced" and pixels.x == 800: await shot("care-800")
			panels._inspect_pet(first,"book")
			await click_control(_button(book,"Compare"))
			var compare := book.get_node("PetCompare")
			var next := _button(compare,"Next")
			next.grab_focus()
			await tap(KEY_ENTER)
			check(_named_label(compare,"Willow") and not _named_label(compare,"Oak"),"Keyboard cycles the comparison")
			if density == "Balanced" and pixels.x == 1280: await shot("compare-1280")
			await tap(KEY_ESCAPE)
			check(not book.has_node("PetCompare") and panels.inspected_pet == first,"Escape preserves selection")
			await click_control(_button(book,"Functions"))
			check(panels.showing_functions,"Functions open at %s %s" % [pixels,density])
			if density == "Balanced" and pixels.x == 1600: await shot("functions-1600")
			panels._inspect_pet(first,"book")
			if density == "Balanced" and pixels.x == 1920: await shot("stats-1920")
	check(p.assign_slot(1,0,second),"Bind Oak")
	game.hud.bar.switch(1)
	await click_control(_button(book,"Stats"))
	await click_control(_button(book,"Care"))
	var name_edit: LineEdit = book.find_child("PetNickname",true,false)
	name_edit.text = "Acorn"
	await click_control(_button(book,"Rename"))
	check("Acorn" in game.hud.bar.slots[0].tooltip_text,"Active pet shortcut reflects a rename")
	await tap(KEY_I)
	panels.select_item("Fish Fillet")
	await click_control(_button(panels.windows.bag,"Feed pet"))
	check(_named_label(book,"Fish Fillet  × 3"),"Offer selected cooked food")
	await click_control(_button(book,"Select"))
	check(panels.inspected_pet == first and _named_label(book,"Fish Fillet  × 3"),"Choose a different recipient without changing food")
	await click_control(_button(book,"Feed"))
	check(p.quantity("Fish Fillet") == 2 and p.pet_stats(first).bond == 33 and p.pet_stats(second).bond == 30,"Use one cooked serving")
	var after := Data.new(true)
	check(after.load_profile(0) and after.pet == first and after.pet_progress == p.pet_progress and after.quantity("Fish Fillet") == 2,"Independent test copy persists")
	check(not Data.new().load_profile(0),"No ordinary save created")
	finish()

func _named_label(parent: Node, value: String) -> bool:
	for label in parent.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and label.text == value: return true
	return false
