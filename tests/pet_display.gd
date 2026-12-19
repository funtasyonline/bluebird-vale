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
	p.area = "village"
	p.spot = Areas.new("village").points.trainer.landing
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
	p.gion_coins = 21210
	check(p.save_profile() == OK,"Save test traveler")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	root.borderless = true
	game.interact("trainer")
	await click_control(_button(game.modal,"Pet accessories"))
	await shot("pet-accessory-shop")
	await click_control(game.modal.find_child("Buy_Volks Carpet",true,false))
	await click_control(game.modal.find_child("Buy_Earth A",true,false))
	check(p.gion_coins==10 and p.bag_count("Volks Carpet")==1 and p.bag_count("Earth A")==1 and p.pet_stats(first).accessory=="","Kai sells accessories into Inventory without equipping")
	await click_control(_button(game.modal,"Back"))
	await click_control(_button(game.modal,"Continue"))
	await tap(KEY_P)
	var panels = game.hud.panels
	var book: Panel = panels.windows.book
	await click_control(book.find_child("Inspect_"+first,true,false))
	await click_control(_button(book,"Skills"))
	await process_frame
	var guide := book.get_node_or_null("PetLessons")
	if not check(guide != null,"Open the field guide for the selected pet"):
		finish()
		return
	for i in 3:
		var empty := guide.find_child("PetSkill%d"%i,true,false) as Panel
		check(empty and empty.tooltip_text=="Empty skill slot","Empty skill well %d"%i)
	check(guide.find_children("*","Button",true,false).size()==1,"Only Back on skills")
	await shot("empty-slots")
	await tap(KEY_ESCAPE)
	check(not book.has_node("PetLessons") and panels.inspected_pet==first,"Return from the guide to the same pet")
	p.reward_pet(first,2000000)
	# Simulate a returning pet with one known field skill and no free slots.
	p.pet_progress[first].skills.assign([1061,1091,1041])
	p.set_pet_hp(first,p.pet_stats(first).max_hp-10)
	panels.refresh()
	var mana := p.mp
	await click_control(_button(book,"Heal · 2 MP"))
	check(p.mp == mana-2 and p.pet_stats(first).hp==p.pet_stats(first).max_hp,"Owner pays for pet recovery")
	await click_control(_button(book,"Accessories"))
	await process_frame
	await shot("accessory")
	var slot := book.find_child("AccessorySlot",true,false) as Panel
	await click_control(slot)
	check(slot.is_inside_tree() and not book.find_child("Choose*",true,false) and p.pet_stats(first).accessory=="","Clicking an empty well opens no picker")
	await tap(KEY_I)
	check(not book.get_global_rect().intersects(panels.windows.bag.get_global_rect()),"Default pet accessory and inventory windows fit side by side")
	var carpet: int = p.bag_slots["Volks Carpet"]
	var cart: int = p.bag_slots["Earth A"]
	await drag_item(panels.bag_grid.get_child(p.bag_slots["Fish Fillet"]),slot)
	check(p.bag_count("Fish Fillet")==3 and p.pet_stats(first).accessory=="","Reject a non-accessory drag")
	await drag_item(panels.bag_grid.get_child(carpet),slot)
	check(p.pet_stats(first).accessory=="Volks Carpet" and p.bag_count("Volks Carpet")==0,"Drag owned gear onto an empty well")
	await click_control(book.find_child("AccessorySlot",true,false),MOUSE_BUTTON_RIGHT)
	check(p.pet_stats(first).accessory=="Volks Carpet","Right-click does not remove an accessory")
	await drag_item(panels.bag_grid.get_child(cart),book.find_child("AccessorySlot",true,false))
	check(p.pet_stats(first).accessory=="Earth A" and p.bag_slots.get("Volks Carpet")==cart,"Swap into the exact vacated slot")
	await shot("pet-accessory-equipped")
	await drag_item(book.find_child("AccessorySlot",true,false),panels.bag_grid.get_child(p.bag_slots["Fish Fillet"]))
	check(p.pet_stats(first).accessory=="Earth A" and p.bag_count("Fish Fillet")==3,"A return drag cannot overwrite unrelated items")
	await drag_item(book.find_child("AccessorySlot",true,false),panels.bag_grid.get_child(cart))
	check(p.pet_stats(first).accessory=="Volks Carpet" and p.bag_slots.get("Earth A")==cart,"Reverse drag swaps accessories")
	await drag_item(book.find_child("AccessorySlot",true,false),panels.bag_grid.get_child(carpet))
	check(p.pet_stats(first).accessory=="" and p.bag_slots.get("Volks Carpet")==carpet,"Drag gear back to a chosen empty slot")
	await drag_item(panels.bag_grid.get_child(carpet),book.find_child("AccessorySlot",true,false))
	check(p.pet_stats(first).accessory=="Volks Carpet" and p.bag_count("Volks Carpet")==0 and p.gion_coins==10,"Equip stored gear without paying twice")
	await tap(KEY_I)
	await click_control(_button(book,"Back"))
	p.hp = p.max_hp() - 1
	await click_control(_button(book,"Skills"))
	await process_frame
	check(not book.find_child("Lesson*",true,false),"No teacher list on the skills page")
	await shot("pet-slot-skills")
	await click_control(book.find_child("PetSkill1",true,false),MOUSE_BUTTON_RIGHT)
	check(p.hp == p.max_hp() and p.pet_stats(first).hp == 1,"Use a previously learned Transfer HP in the field")
	check(p.pet_progress[first].skills == [1061,1091,1041],"Using a field ability leaves all ranks intact")
	await click_control(_button(book,"Back"))
	await click_control(book.find_child("Inspect_"+first,true,false))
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
			await click_control(book.find_child("Inspect_"+first,true,false))
			check(book.find_child("PetNickname",true,false) != null,"Edit name on stats sheet")
			check(not book.has_node("PetFunctions") and book.get_node("PetXP").text.begins_with("Hero XP"),"Stats keep the editable name and XP footer")
			if density == "Balanced" and pixels.x == 800: await shot("care-800")
			panels._inspect_pet(first,"book")
			check(not book.find_children("*","Button",true,false).any(func(b):return b.text=="Compare"),"Pet details use a single selection")
			await click_control(book.find_child("Closeup_"+first,true,false))
			for i in 3: check(book.has_node("PetCloseup/PetSkill%d"%i),"Close-up skill well %d"%i)
			await tap(KEY_ESCAPE)
			check(not book.has_node("PetCloseup") and panels.inspected_pet==first,"Escape preserves selection")
			await click_control(book.find_child("Inspect_"+first,true,false).get_parent().get_node("Functions_"+first))
			check(panels.showing_functions,"Functions open at %s %s" % [pixels,density])
			var sheet := book.get_node("PetFunctions") as Panel
			var recovery := sheet.get_node("Recovery") as Label
			var upkeep := sheet.get_node("Upkeep") as Label
			var footer := book.get_node("PetXP") as Label
			check(not _named_label(sheet,p.pet_name(first)) and not recovery.get_rect().intersects(upkeep.get_rect()),
				"Hourly rates replace the duplicate name and fit side by side")
			for rate in [recovery,upkeep]:
				check(rate.get_rect().end.y<=30 and rate.get_rect().end.x<=sheet.size.x and rate.get_minimum_size().x<=rate.size.x,
					"Rate fits above all six functions at %s %s" % [pixels,density])
			check(footer.text.begins_with("Hero XP") and not "MP" in footer.text and footer.position.y>=book.size.y-32,"XP stays in the bottom strip")
			check(footer.get_theme_color("font_color").get_luminance()>.5,"Bright XP text on the dark footer")
			if density == "Balanced" and pixels.x == 800: await shot("recovery-800")
			if density == "Balanced" and pixels.x == 1600: await shot("functions-1600")
			panels._inspect_pet(first,"book")
			if density == "Balanced" and pixels.x == 1920: await shot("stats-1920")
	check(p.assign_slot(1,0,second),"Bind Oak")
	game.hud.bar.switch(1)
	await click_control(book.find_child("Inspect_"+second,true,false))
	var name_edit: LineEdit = book.find_child("PetNickname",true,false)
	name_edit.text = "Acorn"
	await click_control(name_edit)
	await tap(KEY_ENTER)
	await process_frame
	check("Acorn" in game.hud.bar.slots[0].tooltip_text,"Active pet shortcut reflects a rename")
	await tap(KEY_I)
	panels.select_item("Fish Fillet")
	p.satiety = 50
	var cell: Button = panels.bag_grid.get_child(p.bag_slots["Fish Fillet"])
	await click_control(cell,MOUSE_BUTTON_RIGHT)
	check(p.quantity("Fish Fillet") == 2 and p.satiety == 80,"Right-click food to eat one serving")
	var after := Data.new(true)
	check(after.load_profile(0) and after.pet == first and after.pet_progress == p.pet_progress and after.quantity("Fish Fillet") == 2,"Independent test copy persists")
	check(not Data.new().load_profile(0),"No ordinary save created")
	finish()

func _named_label(parent: Node, value: String) -> bool:
	for label in parent.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and label.text == value: return true
	return false
