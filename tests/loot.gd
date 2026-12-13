extends "res://tests/playtest.gd"
## godot --headless --script res://tests/loot.gd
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
	var rarities := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 35
	var catalog := Data.Loot.TABLE
	var p := Data.new()
	for id in Data.PETS:
		if not check(id in catalog,"Drop table for " + id): continue
		var row: Dictionary = catalog[id]
		check(not Data.Work.find_item(row.material).is_empty() and Data.Work.price(row.material) > 0,"Usable ingredient for " + id)
		check(row.gear in Data.Loot.GEAR and row.chance > 0 and row.chance <= 100,"Wearable chance for " + id)
		var foe := {"species":id,"hp":0,"sealed":false,"fled":false}
		var drops := Data.Loot.award(p,[foe],rng)
		check(drops[0].id == row.material and p.work_items[row.material] == 1,"Store material for " + id)
		rarities[drops[0].rarity] = true
		rarities[Data.Loot.GEAR[row.gear].rarity] = true
	check(rarities.size()==5 and rarities.has_all(Data.Loot.COLORS.keys()),"All five rarities reachable")
	for job in Data.JOBS:
		for id: String in Data.Loot.GEAR:
			var item := Data.gear_item(id,job)
			check(item.slot in ["ring","necklace"] and Data.gear_visual(id,job) == item.slot,"A usable accessory for " + job)
	var pack := []
	for i in 8: pack.append({"species":"wood_rat","hp":0,"sealed":false,"fled":false})
	p = Data.new()
	# Target a deterministic duplicate roll in the same pack.
	for seed_value in 256:
		rng.seed = seed_value
		var copies := 0
		for enemy in pack:
			if rng.randi_range(1,100) <= catalog.wood_rat.chance: copies += 1
		if copies < 2: continue
		rng.seed = seed_value
		var rewards := Data.Loot.award(p,pack,rng)
		check(rewards.size()==2 and rewards[0].count==8 and rewards[1].count==copies,"Aggregate repeated loot by ID")
		check(p.quantity("orchard_ring")==1 and p.gion_coins==(copies-1)*12,"Sell only extra copies")
		break
	check(p.gion_coins > 0,"Exercise duplicate accessory drops")

func _result() -> void:
	var p := _traveler("Defeated monsters","Journeyman")
	p.reward(1080)
	check(p.promote("Beastmaster"),"Advance before attempting a seal")
	var fight := Combat.new(p,"water_spider")
	fight.rng.seed = 17
	fight.enemy_hp = 1
	check(fight.resolve("attack","guard") and fight.outcome=="Victory","Regular battle resolves")
	check(p.quantity("Silk Cocoon")==1 and fight.drops[0].name=="Silk Cocoon","Water Spider yields the delivery item")
	check(not fight.resolve("attack","guard") and p.quantity("Silk Cocoon")==1,"A second action cannot repeat drops")
	fight = Combat.new(p,"water_spider")
	fight.enemy_hp = 1
	check(fight.resolve("seal","guard") and fight.outcome=="Sealed","Seal a second spider")
	check(p.quantity("Silk Cocoon")==1,"No ingredient for a seal")
	var pack := [
		{"species":"fire_beetle","hp":0,"sealed":false,"fled":true},
		{"species":"fire_beetle","hp":1,"sealed":false,"fled":false},
		{"species":"fire_beetle","hp":0,"sealed":true,"fled":false},
	]
	check(Data.Loot.award(p,pack,fight.rng).is_empty(),"No drops from fleeing, surviving or captured enemies")
	check(p.save_profile()==OK and _reload(p).work_items==p.work_items,"Save battle materials")

func _storage() -> void:
	var p := _traveler("Full bag")
	for i in range(Data.BAG_SIZE):
		if i not in p.bag_slots.values(): p.bag_slots["filler_%d"%i] = i
	var before := p.bag_slots.duplicate()
	var first := Data.Loot.grant(p,"sun_pendant")
	check(first.kept==1 and p.pending_gear==["sun_pendant"] and p.bag_slots==before,"Queue full-bag loot")
	var second := Data.Loot.grant(p,"sun_pendant")
	check(second.kept==0 and second.coins==180 and p.pending_gear.size()==1,"Recognize a queued duplicate")
	check(p.save_profile()==OK,"Save a full bag")
	p = _reload(p)
	check(p.pending_gear==["sun_pendant"] and p.bag_slots==before,"Keep pending loot across reload")
	check(p.equip("necklace") and p.pending_gear.is_empty() and p.bag_slots.sun_pendant==before.necklace,"Deliver to first freed position")
	var hp := p.max_hp()
	check(p.equip("sun_pendant") and p.max_hp()==hp+10 and p.bag_slots.necklace==before.necklace,"Swap and apply the actual bonus")
	check(_reload(p).is_equipped("sun_pendant"),"Persist the new equipment")
	check(Data.Loot.grant(p,"sun_pendant").kept==0 and p.quantity("sun_pendant")==1,"Recognize an equipped duplicate")
	p.work_items.Apple = Data.Work.STACK_LIMIT-1
	var old := p.gion_coins
	var surplus := Data.Loot.grant(p,"Apple",3)
	check(surplus.kept==1 and p.gion_coins==old+2*Data.Work.price("Apple") and p.quantity("Apple")==Data.Work.STACK_LIMIT,"Store what fits and sell overflow at pouch price")
	check(Data.Loot.grant(p,"not_a_drop").is_empty() and Data.Loot.grant(p,"Apple",-1).is_empty(),"Reject invalid grants")
	var state := p._snapshot()
	Data.Loot.grant(p,"tide_charm")
	Data.Loot.grant(p,"Coal")
	Data.Loot.grant(p,"sun_pendant")
	Data.save_root = test_dir.path_join("unavailable")
	check(not p._commit(state) and p._snapshot()==state,"Failed saves roll back pending items, pouch stock and coins")
	Data.save_root = test_dir

func _inventory() -> void:
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := _traveler("Inventory")
	for id in p.starter_equipment().values(): check(p.equip(id),"Equip starter " + id)
	for id in Data.Loot.GEAR: Data.Loot.grant(p,id)
	for row in Data.Loot.TABLE.values(): Data.Loot.grant(p,row.material)
	game.enter_world(p)
	await _settle()
	var panels = game.hud.panels
	for row in Data.Loot.TABLE.values():
		for id in [row.material,row.gear]:
			check(panels.item_icon(id) is AtlasTexture and panels.item_icon(id).get_size()==Vector2(64,64),"Icon for " + id)
	panels.show_item("ember_ring")
	check(panels.item_action.text=="Swap" and panels._item_note.text.contains("Epic"),"Display drop rarity and offer to swap")
	var attack: int = p.stats()[0]
	panels.item_action.pressed.emit()
	check(p.is_equipped("ember_ring") and p.stats()[0]==attack+4 and p.bag_slots.has("ring"),"Wear loot and preserve the first ring")
	check(panels._gear_buttons.ember_ring.tooltip_text.contains("Fire Beetle"),"Tooltip indicates its source")
	await shot("loot-inventory")
	panels.show_pouch()
	panels.pouch._select("Copper Ore")
	await shot("loot-work-pouch")
	check(p.sell_work_item("Apple",1) and _reload(p).quantity("Apple")==0,"Dropped materials can be sold normally")
