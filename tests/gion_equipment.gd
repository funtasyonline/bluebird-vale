extends "res://tests/playtest.gd"
const Store = preload("res://scripts/gion_store.gd")
const Vendor = preload("res://scripts/vendor.gd")
const LEVELS := [1,5,10]

func _traveler(job: String, level: int) -> Data:
	var p := Data.new()
	p.job = job
	p.level = level
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.recruit("earth_slime")
	p.gion_coins = 1000
	p.rest()
	return p

func _counter(p: Data, merchant: String) -> Areas:
	var room := Areas.new(merchant)
	p.area = merchant
	p.spot = room.points[merchant].landing
	return room

func _stock(merchant: String, required: Array) -> Dictionary:
	var lines := {}
	for id in Store.stock(merchant):
		if Data.Work.is_work_tool(id): continue
		var item := Data.gear_item(id,"Diviner")
		if not check(item.get("equip_level") in LEVELS,"Equipment level for " + id): continue
		var kind: String = item.name.rsplit(" ",true,1)[-1]
		# The final carpenter row offers three different crafted designs.
		# Every standard line still needs one upgrade in each column.
		if id not in Data.ShopGear.SPECIALTIES:
			if kind not in lines: lines[kind] = {}
			lines[kind][item.equip_level] = id
		var p := _traveler(item.get("job","Diviner"),item.equip_level)
		var room := _counter(p,merchant)
		var price := Store.price(p,id)
		check(Vendor.price(id) * 2 == price and price > 0, "Resell for half price " + id)
		check(Store.purchase(p,room,id,merchant) and p.gion_coins == 1000-price, "Buy at minimum level " + id)
		check(p.item_name(id) == item.name and p.bag_count(id) == 1, "Named copy in inventory " + id)
		var before := p.stats()
		check(p.equip(id) and p.stats()[item.attribute] == before[item.attribute]+item.bonus, "Apply " + id)
		if kind in ["Wand","Staff"]:
			check(p.equipment_error("magic_wand").is_empty(), "Magic Wand works with " + item.name)
		if kind == "Blade" and p.level == 10:
			check(p.promote("Bladesman") and p.equipment_error("blade_skill").is_empty(), "Use the blade after promotion")
	check(lines.has_all(required), "Specialty equipment at " + merchant)
	for kind in lines:
		if not check(lines[kind].has_all(LEVELS), "All tiers of %s at %s" % [kind,merchant]): continue
		var previous := 0
		for level in LEVELS:
			var item := Data.gear_item(lines[kind][level],"Diviner")
			check(item.bonus > 0 and (previous == 0 or item.bonus == previous+1), "One-point upgrade " + item.name)
			previous = item.bonus
	return lines

func _restrictions(axe: String) -> void:
	for p in [_traveler("Soldier",9),_traveler("Diviner",10)]:
		var room := _counter(p,"gion_16")
		check(not Store.purchase(p,room,axe,room.id) and p.gion_coins == 1000 and p.bag_count(axe) == 0, "Reject ineligible buyer")
		check(p.add_stack(axe) == 1 and not p.equip(axe), "Enforce restrictions on a copy already owned")
	var p := _traveler("Soldier",10)
	p.area = "gion"
	var street := Areas.new(p.area)
	p.spot = street.points.gion_16.landing
	check(not Store.purchase(p,street,axe,"gion_16"), "Buy from the smith inside, not from the front steps")
	var room := _counter(p,"gion_05")
	check(not Store.purchase(p,room,axe,room.id), "Tailor cannot sell blacksmith stock")
	room = _counter(p,"gion_09")
	check(not Store.purchase(p,room,axe), "Caravan cannot sell blacksmith stock")
	room = _counter(p,"gion_16")
	p.spot = Areas.Rooms.SPAWN
	check(not Store.purchase(p,room,axe,room.id), "Cannot buy from across the room")
	p.spot = room.points[room.id].landing
	p.gion_coins = Store.price(p,axe)-1
	check(not Store.purchase(p,room,axe,room.id) and p.bag_count(axe) == 0, "Coins must cover the full price")
	p.gion_coins += 1
	var before := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not Store.purchase(p,room,axe,room.id) and p._snapshot() == before, "Failed save restores inventory and coins")
	Data.save_root = test_dir

func _swap_and_sell(axe: String, blade: String) -> void:
	var p := _traveler("Soldier",10)
	p.specialization = "Axeman"
	var room := _counter(p,"gion_16")
	check(Store.purchase(p,room,blade,room.id) and p.equip(blade), "Wear a level 10 blade")
	check(not p.equipment_error("axe_skill").is_empty(), "Blade does not enable axe skills")
	check(Store.purchase(p,room,axe,room.id) and p.equip(axe), "Swap to the matching axe")
	var saved := Data.new()
	if not check(saved.load_profile(0), "Reload level 10 shop gear"): return
	check(saved.is_equipped(axe) and saved.equipment_error("axe_skill").is_empty(), "Keep the axe and its skill")
	check(saved.bag_count(blade) == 1 and saved.gion_coins == p.gion_coins, "Keep displaced gear and wallet")
	room = _counter(saved,"gion_09")
	check(Vendor.sell(saved,room,room.id,blade,1) and saved.bag_count(blade) == 0
		and saved.gion_coins == p.gion_coins + Vendor.price(blade), "Sell old gear at the Gion Store")

func _visit_shop(shop: String, job: String, level: int, item: String) -> void:
	var p := Data.new()
	p.job = job
	p.level = level
	p.gion_coins = 1000
	check(p.accept_quest(2,4) if job == "Soldier" else p.accept_quest(1,1),"Choose village equipment")
	p.area = "dungeon"
	for chest in Data.CHESTS: check(p.claim(chest),"Open " + chest)
	p.area = "town"
	check(p.hatch() and p.report(),"Finish the village head's quest")
	var starter: String = p.starter_equipment()[Data.gear_item(item,job).slot]
	check(p.equip(starter),"Start with the village head's gift")
	p.area = "gion"
	p.spot = Areas.new("gion").points[shop].landing
	game.enter_world(p)
	await _visit(shop)
	await _visit(shop)
	if not check(game.modal != null,"Talk to the attendant at " + shop): return
	await shot(shop + "-counter")
	if not press(game.modal,"Buy"): return
	await process_frame
	await shot(shop + "-gear")
	var target: Button
	var offers := 0
	var available := 0
	for page in ceili(Store.stock(shop).size()/float(Store.PAGE_SIZE)):
		for button in game.modal.find_children("*","Button",true,false):
			if not button.accessibility_name.begins_with("Buy "): continue
			offers += 1
			if not button.disabled: available += 1
		if page+1<ceili(Store.stock(shop).size()/float(Store.PAGE_SIZE)): press(game.modal,"Next")
	check(offers == Data.ShopGear.STOCK[shop].size(),"All levels available at " + shop)
	check(available == Data.ShopGear.STOCK[shop].filter(p.can_equip).size(),"Only eligible gear enabled")
	Store.open(game,"",floori(Store.stock(shop).find(item)/float(Store.PAGE_SIZE)),shop,game._counter.bind(shop))
	target = game.modal.find_child("Buy_"+item,true,false)
	if not check(target != null and not target.disabled,"Available price for " + item): return
	check(target.tooltip_text.contains(p.item_name(starter)),"Compare the offer to equipped gear")
	await click_control(target)
	check(p.bag_count(item) == 1 and _resume().bag_count(item) == 1,"Buy and keep " + item)
	await shot(shop + "-purchase")
	press(game.modal,"Back")
	check(game.modal.get_child(0).has_node("Choices"),"Keep work lessons at " + shop)
	await tap(KEY_ESCAPE)
	game.hud.panels.show_item(item)
	await shot(shop + "-inventory")
	await click_control(game.hud.panels.item_action)
	var saved := _resume()
	check(saved.is_equipped(item) and saved.bag_count(starter) == 1,"Swap and preserve the village head's gift")
	await shot(shop + "-equipped")
	game.hud.panels.close_all()

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("gion-equipment-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var carpenter := _stock("gion_14",["Wand","Staff"])
	var tailor := _stock("gion_05",["Robe","Hat","Shoes"])
	var smith := _stock("gion_16",["Sword","Axe","Blade","Armor","Shield"])
	if smith.get("Axe",{}).has(10) and smith.get("Blade",{}).has(10):
		_restrictions(smith.Axe[10])
		_swap_and_sell(smith.Axe[10],smith.Blade[10])
	if not errors:
		game = preload("res://scenes/Main.tscn").instantiate()
		root.add_child(game)
		await process_frame
		await _visit_shop("gion_14","Diviner",1,carpenter.Wand[1])
		await _visit_shop("gion_05","Diviner",5,tailor.Robe[5])
		await _visit_shop("gion_16","Soldier",10,smith.Sword[10])
	finish()
