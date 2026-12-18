extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/custom_items.gd
const Items = preload("res://scripts/custom_items.gd")
const Store = preload("res://scripts/gion_store.gd")
const Vendor = preload("res://scripts/vendor.gd")

func _catalog() -> void:
	var rows := {
		"item_tea":Items.defaults("consumable"),
		"item_opal":Items.defaults("material"),
		"item_band":Items.defaults("gear"),
		"item_book":Items.defaults("gear")
	}
	rows.item_tea.merge({"name":"Garden Tea","hp":7,"mp":4,"food":8,"price":11},true)
	rows.item_opal.merge({"name":"Opal","description":"Collected in the river","price":31},true)
	rows.item_band.merge({"name":"Opal Band","attribute":5,"bonus":3,"price":45},true)
	rows.item_book.merge({"template":"book","icon":"book","archived":true},true)
	# More than one page of new items. Use the editor's actual write path
	# in the isolated test directory, leaving project content untouched.
	for i in 10: rows["item_%d" % i] = Items.defaults("material")
	rows.item_0.price = 1
	rows.item_1.price = 9999
	var path := test_dir.path_join("items.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	check(Items.ContentFile.save(path,rows,"{}".sha256_text()).error == "","Save item definitions")
	Items.items = Items.load_items(path)
	check(Items.validate(Items.items) == "","Round-trip each item type")
	check(Vendor.price("item_0")==1 and Vendor.price("item_1#1")==1000,"Keep custom resale prices between 1 and 1,000 coins")
	check(Vendor.price("item_book")==5 and Vendor.price("item_tea")==5,"Value archived gear and consumables")
	for id in ["ring","item_","item_a#1","item_Upper","item_1-2"]:
		check(Items.validate({id:rows.item_opal}) != "","Reject invalid ID " + id)
	for change in [{"name":"   "},{"icon":"unknown"},{"price":1.5},{"price":0},{"archived":1},
			{"attribute":6},{"bonus":0},{"template":"missing"},{"kind":"unknown"},{"description":42}]:
		var invalid: Dictionary = rows.item_band.merged(change,true)
		check(Items.validate({"item_invalid":invalid}) != "","Reject " + str(change))
	for change in [{"hp":0,"mp":0,"food":0},{"mp":null},{"hp":-1},{"food":101}]:
		check(Items.validate({"item_invalid":rows.item_tea.merged(change,true)}) != "","Reject " + str(change))
	for key in Items.ICONS:
		check(Items.icon(key) is Texture2D,"Shared item icon " + key)
	for id in Data.GEAR_ITEMS:
		check(Data.GEAR_ITEMS[id].visual in Items.ICONS,"Editor supports template " + id)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("fo-items-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK or (shots != "" and DirAccess.make_dir_recursive_absolute(shots) != OK):
		quit(1)
		return
	Data.save_root = test_dir
	_catalog()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion"
	p.spot = Areas.Gion.HOME
	p.gion_coins = 150
	p.rest()
	game.enter_world(p)
	await _settle()
	var area: Areas = game.world.area
	check(Store.price(p,"item_1")==9999,"Keep the merchant's original asking price")
	check(not Store.purchase(p,area,"item_tea"),"Store requires proximity")
	game.world.relocate(area.points.gion_09.landing)
	check(not Store.purchase(p,area,"item_tea"),"Cannot buy outside the store")
	await _visit("gion_09")
	area=game.world.area
	game.world.relocate(area.points.gion_09.landing)
	check(not Store.purchase(p,area,"item_book") and not Store.purchase(p,area,"item_missing"),"No archived or invalid purchases")
	check(not p.can_equip("item_book") and Data.gear_visual("item_book","Diviner") == "book","Template class restriction")
	check(not Store.purchase(p,area,"item_tea"),"Editor items require an assigned merchant")
	var custom := "npc_teashop"
	Store.CustomNPCs.npcs[custom]={"name":"Tea Shop","shop":Items.items.keys()}
	area.points[custom]=area.points.gion_09.duplicate()
	area.points[custom].title="Tea Shop"
	game.world.signs[custom]=game.world.signs.gion_09
	var before := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not Store.purchase(p,area,"item_tea",custom) and before == p._snapshot(),"Failed save rolls back purchase")
	Data.save_root = test_dir
	Store.open(game,"",0,custom)
	press(game.modal,"Next")
	press(game.modal,"Previous")
	press(game.modal,"11 coins")
	press(game.modal,"45 coins")
	await shot("custom-store")
	Store.CustomNPCs.npcs.erase(custom)
	area.points.erase(custom)
	game.world.signs.erase(custom)
	game.close_modal()
	check(_resume().gion_coins == 94 and p.bag_count("item_band") == 1,"Buy new items without leaving their page")
	var panels = game.hud.panels
	panels.show_item("item_tea")
	await shot("custom-inventory")
	check(panels._item_name.text == "Garden Tea" and panels.item_action.text == "Eat","Inventory knows custom consumables")
	check(not p.consume_work_item("item_tea") and p.bag_count("item_tea") == 1,"Keep consumable when full")
	p.hp -= 12
	p.mp -= 5
	p.satiety -= 10
	panels.item_action.pressed.emit()
	check(p.hp == p.max_hp()-12 and p.food_healing == 7 and p.mp == p.max_mp()-1 and p.satiety == 98 and p.bag_count("item_tea") == 0,"Consume all effects once")
	check(Data.Loot.grant(p,"item_band").kept == 1 and p.stack_count("item_band#1") == 1,"Separate wearable copies")
	var base_hp := p.max_hp()
	var con: int = p.stats()[5]
	panels.show_item("item_band")
	panels.item_action.pressed.emit()
	check(p.max_hp() == base_hp and p.stats()[5] == con+3 and _resume().is_equipped("item_band"),"Wear and save custom gear")
	check(p.unequip("item_band") and p.equip("item_band#1"),"Return custom gear to correct stack")
	p.add_stack("item_opal",45)
	panels.show_item("item_opal#1")
	check(panels._item_note.text == "Collected in the river" and not panels.item_action.visible,"Show custom material in inventory")
	panels.close_all()
	await _visit("courtyard")
	area=game.world.area
	game.world.relocate(area.points.mark.landing)
	check(Vendor.sell(p,area,"mark","item_opal",2) and p.gion_coins == 124,"Vendor pays half price rounded down")
	check(_resume().stack_count("item_opal") == 38 and p.stack_count("item_opal#1") == 5,"Keep split stacks")
	Items.items.item_band.name = "Updated Band"
	check(_resume().item_name("item_band") == "Updated Band","Project changes take precedence over backups")
	Items.items.clear()
	var recovered := _resume()
	check(recovered.max_hp() == base_hp and recovered.stats()[5] == con+3 and recovered.stack_count("item_opal") == 38,"Missing definitions preserve equipment and goods")
	check(Items.items.item_band.archived and Store.price(recovered,"item_opal") == 0,"Recovered items stay off store shelves")
	finish()
