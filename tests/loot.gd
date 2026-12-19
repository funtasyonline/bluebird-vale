extends "res://tests/playtest.gd"
## godot --headless --script res://tests/loot.gd
const Vendor = preload("res://scripts/vendor.gd")
## Omit --headless and add -- --shots=path to inspect inventory and material rows.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("loot-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK or (shots != "" and DirAccess.make_dir_recursive_absolute(shots) != OK):
		quit(1)
		return
	Data.save_root = test_dir
	_tables()
	_prices()
	_supply_sales()
	_result()
	_storage()
	await _inventory()
	finish()

func _traveler(name_of_test: String, job := "Diviner") -> Data:
	var p := Data.new()
	p.local_profile = name_of_test
	p.job = job
	p.look = 2
	check(p.accept_quest(),"Start the companion quest")
	p.area = "dungeon"
	for id in Data.CHESTS: check(p.claim(id),"Open " + id)
	p.area = "town"
	check(p.hatch() and p.report(),"Finish the tutorial")
	p.area = "gion"
	p.spot = Areas.Gion.HOME
	p.rest()
	return p

func _reload(p: Data) -> Data:
	var saved := Data.new()
	saved.local_profile = p.local_profile
	check(saved.load_profile(p.slot),"Reload " + p.local_profile)
	return saved

func _tables() -> void:
	# Force both optional categories while checking the complete inventory
	# catalog. The rate tests exercise default and disabled settings.
	var material_rate = ProjectSettings.get_setting("loot/material_chance")
	var equipment_rate = ProjectSettings.get_setting("loot/equipment_multiplier")
	ProjectSettings.set_setting("loot/material_chance",1.0)
	ProjectSettings.set_setting("loot/equipment_multiplier",100.0)
	var rarities := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 35
	var catalog := Data.Loot.TABLE
	var p := Data.new()
	p.herbs=0
	for id in Data.PETS:
		if id not in Data.PetStats.GION:
			# Grasslands use the shared map pool, exercised in grassland_encounters.gd.
			var regions := Areas.Grasslands.PACKS
			check(regions.keys().any(func(region): return Data.Loot.GRASSLANDS.has(region) and regions[region].any(func(band): return id in band)),"Map drops for "+id)
			continue
		if not check(id in catalog,"Drop table for " + id): continue
		var row: Dictionary = catalog[id]
		check(not Data.Work.find_item(row.material).is_empty() and Data.Work.price(row.material) > 0,"Usable ingredient for " + id)
		check(row.gear in Data.Loot.GEAR and row.chance > 0 and row.chance <= 100,"Wearable chance for " + id)
		var foe := {"species":id,"hp":0,"sealed":false,"fled":false}
		var drops := Data.Loot.award(p,[foe],rng)
		if not check(drops.size()==2 and drops[1].id==row.gear,"Force both drop categories for " + id): continue
		check(drops[0].id == row.material and p.stack_count(row.material) == 1 and drops[0].note=="Inventory","Store material for " + id)
		rarities[drops[0].rarity] = true
		rarities[Data.Loot.GEAR[row.gear].rarity] = true
	p.area="village"
	for id in Data.PetStats.VALE:
		var drops := Data.Loot.award(p,[{"species":id,"hp":0,"sealed":false,"fled":false}],rng)
		var row: Dictionary=Data.Loot.VILLAGE[id]
		check(drops.size()==2 and drops[0].id==row.material and drops[1].id==row.gear,"Bluebird local drops for "+id)
		rarities[Data.Loot.GEAR[row.gear].rarity] = true
	check(rarities.size()==5 and rarities.has_all(Data.Loot.COLORS.keys()),"All five rarities reachable")
	for job in Data.JOBS:
		for id: String in Data.Loot.GEAR:
			var item := Data.gear_item(id,job)
			check(item.slot in ["ring","necklace"] and Data.gear_visual(id,job) == item.slot,"A usable accessory for " + job)
	var pack := []
	for i in 8: pack.append({"species":"wood_rat","hp":0,"sealed":false,"fled":false})
	p = Data.new()
	p.herbs=0
	for copies in [1,2]:
		var rewards := Data.Loot.award(p,pack,rng)
		check(rewards.size()==2 and rewards[0].count==1 and rewards[1].count==1,"One material and accessory from the full pack")
		check(p.quantity("Apple")==copies and p.quantity("orchard_ring")==copies and p.gion_coins==0,"Keep both packs' drops without automatic sale")
	check(p.stack_count("orchard_ring")==1 and p.stack_count("orchard_ring#1")==1,"Duplicate accessories occupy individual slots")
	ProjectSettings.set_setting("loot/material_chance",material_rate)
	ProjectSettings.set_setting("loot/equipment_multiplier",equipment_rate)

func _prices() -> void:
	var goods := ["herb","egg"] + Data.CAPSULES.keys() + Data.CLASS_OUTFITS.keys() + Data.GEAR_ITEMS.keys()
	goods.append_array(Data.Quiz.ITEMS.keys())
	goods.append_array(Data.Loot.GEAR.keys())
	goods.append_array(Data.ShopGear.ITEMS.keys())
	for recipes in Data.Work.RECIPES.values():
		for row in recipes: goods.append(row[0])
	for id in goods:
		var coins := Vendor.price(id)
		check(coins >= 1 and coins <= 1000,"Base price in range for " + id)
	check(Vendor.price("Apple#2")==Vendor.price("herb") and Vendor.price("Holed Dragon Robe")==1000,"Price a single unit of common and high-end goods")
	check(Vendor.price("not_a_drop")==0,"Unrecognized items have no offer")

func _supply_sales() -> void:
	var p := _traveler("Supply sales","Journeyman")
	var area := Areas.new("gion")
	p.spot = area.points.gion_09.landing
	p.add_stack("herb",39)
	check(not Vendor.sell(p,area,"gion_09","herb",1),"Cannot sell at the outdoor store entrance")
	area = Areas.new("gion_09")
	p.area = area.id
	p.spot = Areas.Rooms.SPAWN
	check(not Vendor.sell(p,area,"gion_09","herb",1),"Walk up to the shopkeeper first")
	p.spot = area.points.gion_09.landing
	check(not Vendor.sell(p,area,"gion_09","herb",40),"Protect the healer's herbs across stacks")
	check(Vendor.sell(p,area,"gion_09","herb",39),"Sell surplus herbs at the shop counter")
	p = _reload(p)
	check(p.gion_coins==390 and p.stack_count("herb")==1 and p.stack_count("herb#1")==2,"Pay per herb and preserve the other stack")
	check(not Vendor.sell(p,area,"gion_09","herb#1",1) and not Vendor.sell(p,area,"gion_09","stone",1),"Cannot sell free supplies from any slot")
	p.add_stack("stone",2)
	p.add_stack("capsule_2")
	p.add_stack("capsule_3")
	for key in ["stone","capsule_2","capsule_3"]:
		check(Vendor.sell(p,area,"gion_09",key,2 if key=="stone" else 1),"Sell extra " + key)
	p = _reload(p)
	check(p.stones==5 and p.bag_count("capsule_2")==0 and p.bag_count("capsule_3")==0 and p.gion_coins==940,"Keep basic capsules and pay half the retail price")
	p.level = 45
	p.specialization = "Trader"
	area = Areas.new("village")
	p.area = area.id
	p.spot = area.points.market.landing
	p.add_stack("herb")
	check(Vendor.sell(p,area,"market","herb",1) and _reload(p).gion_coins==953,"Sora honors Bargaining in Sell items")

func _result() -> void:
	var p := _traveler("Defeated monsters","Journeyman")
	var rolls := RandomNumberGenerator.new()
	rolls.seed = 17
	p.reward(25_680,rolls) # char_tnl levels 1 through 9.
	check(p.level == 10 and p.promote("Beastmaster"),"Advance before attempting a seal")
	check(Data.Quests.accept(p,"nets"),"Accept the Silk Cocoon delivery before hunting")
	var fight := Combat.new(p,"water_spider")
	fight.rng.seed = 17
	fight.enemy_hp = 1
	check(fight.resolve("attack","guard") and fight.outcome=="Victory","Regular battle resolves")
	check(fight.player_xp == 1112 and p.xp == 1112 and fight.coins_awarded in range(50,101),"Level 10 spider pays XP with one pet and a 5x coin roll")
	check(p.quantity("Silk Cocoon")==1 and fight.drops[0].name=="Silk Cocoon","Water Spider yields the delivery item")
	check(not fight.resolve("attack","guard") and p.quantity("Silk Cocoon")==1,"A second action cannot repeat drops")
	fight = Combat.new(p,"water_spider")
	fight.enemy_hp = 1
	fight.rng.seed = 13
	check(fight.resolve("seal","guard") and fight.outcome=="Sealed","Seal a second spider")
	check(fight.player_xp == 5 and p.xp == 1117 and fight.coins_awarded == 0,"Sealing pays the one-time XP bonus alone")
	check(p.quantity("Silk Cocoon")==1,"No ingredient for a seal")
	var pack := [
		{"species":"fire_beetle","hp":0,"sealed":false,"fled":true},
		{"species":"fire_beetle","hp":1,"sealed":false,"fled":false},
		{"species":"fire_beetle","hp":0,"sealed":true,"fled":false},
	]
	check(Data.Loot.award(p,pack,fight.rng).is_empty(),"No drops from fleeing, surviving or captured enemies")
	check(p.save_profile()==OK and _reload(p).stacks==p.stacks,"Save battle materials")

func _storage() -> void:
	var p := _traveler("Full bag")
	for i in range(Data.BAG_SIZE):
		if i not in p.bag_slots.values(): p.bag_slots["filler_%d"%i] = i
	var before := p.bag_slots.duplicate()
	var first := Data.Loot.grant(p,"sun_pendant")
	check(first.kept==1 and p.bag_capacity()==75 and p.bag_slots.sun_pendant==60,"New loot opens an extra main inventory page")
	var second := Data.Loot.grant(p,"sun_pendant")
	check(second.kept==1 and p.gion_coins==0 and p.bag_slots["sun_pendant#1"]==61,"Keep both wearable copies")
	check(p.save_profile()==OK,"Save an expanded bag")
	p = _reload(p)
	check(p.bag_slots.sun_pendant==60 and p.bag_slots["sun_pendant#1"]==61,"Keep physical slots across reload")
	check(p.equip("necklace") and p.bag_slots.size()==before.size()+1,"Free a slot by equipping the original necklace")
	var hp := p.max_hp()
	var con: int = p.stats()[5]
	check(p.equip("sun_pendant") and p.stats()[5]==con+5 and p.max_hp()==hp and p.bag_slots.necklace==60,"Swap for +5 CON without changing earned HP")
	check(_reload(p).is_equipped("sun_pendant") and p.stack_count("sun_pendant")==1,"Persist a worn copy and spare")
	check(Data.Loot.grant(p,"sun_pendant").kept==1 and p.quantity("sun_pendant")==3,"Keep an additional equipped duplicate")
	Data.Loot.grant(p,"Apple",39-p.herbs)
	var old := p.gion_coins
	var surplus := Data.Loot.grant(p,"Apple",46)
	check(surplus.kept==46 and p.gion_coins==old and p.stack_count("Apple")==40 and p.stack_count("Apple#1")==40 and p.stack_count("Apple#2")==5,"Fill and split material stacks without selling")
	check(Data.Loot.grant(p,"not_a_drop").is_empty() and Data.Loot.grant(p,"Apple",-1).is_empty(),"Reject invalid grants")
	var state := p._snapshot()
	Data.Loot.grant(p,"tide_charm")
	Data.Loot.grant(p,"Coal")
	Data.Loot.grant(p,"sun_pendant")
	Data.save_root = test_dir.path_join("unavailable")
	check(not p._commit(state) and p._snapshot()==state,"Failed saves roll back bag slots, stacks and coins")
	Data.save_root = test_dir

func _inventory() -> void:
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := _traveler("Inventory")
	for id in p.starter_equipment().values(): check(p.equip(id),"Equip starter " + id)
	for id in Data.Loot.GEAR: Data.Loot.grant(p,id)
	Data.Loot.grant(p,"Apple",84-p.herbs)
	Data.Loot.grant(p,"orchard_ring")
	for row in Data.Loot.TABLE.values(): Data.Loot.grant(p,row.material)
	game.enter_world(p)
	await _settle()
	var panels = game.hud.panels
	for row in Data.Loot.TABLE.values():
		for id in [row.material,row.gear]:
			check(panels.item_icon(id) is Texture2D and panels.item_icon(id).get_width()>=64 and panels.item_icon(id).get_height()==panels.item_icon(id).get_width(),"Icon for " + id)
	panels.show_item("ember_ring")
	check(panels.item_action.text=="Swap" and panels._item_note.text.contains("Epic"),"Display drop rarity and offer to swap")
	var attack: int = p.stats()[0]
	panels.item_action.pressed.emit()
	check(p.is_equipped("ember_ring") and p.stats()[0]==attack+4 and p.bag_slots.has("ring"),"Wear loot and preserve the first ring")
	check(panels._gear_buttons.ember_ring.tooltip_text.contains("Fire Beetle"),"Tooltip indicates its source")
	await shot("loot-inventory")
	panels.show_item("Apple")
	check(panels._item_name.text=="Apple" and panels.item_action.text=="Eat","Fruit can be eaten from the inventory")
	await shot("loot-materials")
	panels.close_all()
	await _vendors(p)

func _click_sale(caption: String) -> void:
	for node in game.modal.find_children("*","Button",true,false):
		if (node.text==caption or node.accessibility_name==caption) and node.is_visible_in_tree() and not node.disabled:
			await click_control(node)
			return
	check(false,"Missing trade control " + caption)

func _vendors(p: Data) -> void:
	var area: Areas = game.world.area
	check(not Vendor.sell(p,area,"mark","Apple",1) and not p.trade_herb(false,area),"No remote sales")
	game.world.relocate(area.points.mark.landing)
	check(not Vendor.sell(p,area,"kirk","Apple",1) and not Vendor.sell(p,area,"mark","Apple",41),"Check vendor and per-slot quantity")
	check(not Vendor.sell(p,area,"mark","ember_ring",1) and not Vendor.sell(p,area,"mark","ring",1),"Cannot sell worn or starter gear")
	var backup := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not Vendor.sell(p,area,"mark","Apple",40) and p._snapshot()==backup,"Rollback currency and physical stacks together")
	Data.save_root = test_dir
	p.errands["angie"] = 1
	game.interact("mark")
	await _click_sale("Sell items")
	if not check(game.modal.get_child(0) is Vendor,"Mark still trades during the orchard errand"): return
	var shop: Vendor = game.modal.get_child(0)
	await _click_sale("Next vendor page")
	await _click_sale("Apple × 40")
	await shot("vendor")
	await _click_sale("Sell stack  ·  40")
	await _click_sale("Cancel")
	check(p.bag_count("Apple")==85 and p.gion_coins==0,"Cancel before selling a stack")
	await _click_sale("Sell stack  ·  40")
	await shot("vendor-confirm")
	await _click_sale("Confirm sale")
	check(p.gion_coins==40*Vendor.price("Apple") and _reload(p).bag_count("Apple")==45,"Sell just one stack at Mark")
	shop._search.text = "orchard"
	shop._search.text_changed.emit("orchard")
	await process_frame
	await _click_sale("Sell one")
	await _click_sale("Confirm sale")
	check(p.gion_coins==40*Vendor.price("Apple")+12 and _reload(p).bag_count("orchard_ring")==1,"One accessory at a time, with the listed price")
	await tap(KEY_ESCAPE)
	game.interact("mark")
	await _click_sale("Deliver")
	check(p.errands.angie==2 and not game.world.blocked,"Mark also accepts the errand handoff")
	p.area = "village"
	p.spot = Areas.new("village").points.market.landing
	p.add_stack("stone",2)
	game.enter_world(p)
	await _settle()
	game.interact("market")
	await _click_sale("Sell items")
	if not check(game.modal.get_child(0) is Vendor,"Sora also accepts inventory goods"): return
	shop = game.modal.get_child(0)
	shop._search.text = "apple"
	shop._search.text_changed.emit("apple")
	await process_frame
	await _click_sale("Apple × 5")
	await _click_sale("Sell one")
	await _click_sale("Confirm sale")
	check(_reload(p).bag_count("Apple")==44 and 4 in [p.stack_count("Apple"),p.stack_count("Apple#1")],"Sell a single item from the selected stack at Sora %d %s" % [p.bag_count("Apple"),p.split_counts])
	shop._search.text = "capsule"
	shop._search.text_changed.emit("capsule")
	await process_frame
	await _click_sale("Capsule 1 × 2")
	await shot("vendor-surplus")
	await _click_sale("Sell surplus  ·  2")
	var balance := p.gion_coins
	await _click_sale("Confirm sale")
	check(_reload(p).stones==5 and p.gion_coins==balance+50,"Offer only surplus basic capsules and pay per capsule")
