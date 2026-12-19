extends RefCounted
## Run with a temporary save root. Every fixture has its own local profile.
const Data = preload("res://scripts/profile.gd")

func _fresh(account: String, index := 0) -> Data:
	var p := Data.new()
	p.local_profile = account
	p.slot = index
	p.rest()
	return p

func _resume(t, original: Data) -> Data:
	var p := _fresh(original.local_profile)
	t.check(p.load_profile(original.slot), "Load %s slot %d" % [original.local_profile, original.slot])
	return p

func _renamed_project(t) -> void:
	var root := Data.save_root
	var old_dir := root.path_join("Bluebird Vale")
	var new_dir := root.path_join("FUNTASY ONLINE")
	var old := _fresh("First traveler")
	for folder in [old_dir,new_dir]:
		DirAccess.make_dir_recursive_absolute(folder)
	Data.save_root = old_dir
	t.check(old.save_profile() == OK, "Create a pre-rename traveler")
	var slot := old.file_path().get_file()
	t.check(Data._slot_path(new_dir,slot) == old.file_path(), "Existing slot stays in its original folder")
	t.check(Data._slot_path(new_dir,"empty.cfg") == new_dir.path_join("empty.cfg"), "A free slot uses the new name")
	Data.save_root = new_dir
	t.check(old.save_profile() == OK and Data._slot_path(new_dir,slot) == old.file_path(), "Current slot takes precedence if both exist")
	Data.save_root = root
	for folder in [old_dir,new_dir]:
		DirAccess.remove_absolute(folder.path_join(slot))
		DirAccess.remove_absolute(folder)

func run(t) -> void:
	_renamed_project(t)
	_gate_and_isolation(t)
	_failures(t)
	_gear_migration(t)
	_inventory_migration(t)
	_wardrobe(t)
	_class_restrictions(t)
	_legacy_weapon(t)
	_version_eight_companions(t)
	for i in range(3):
		_starter(t, i, ["water_spider","fire_beetle","wood_rat"][i])
		_legacy(t, i)
	_damaged(t)

func _gate_and_isolation(t) -> void:
	var a := _fresh("Separate travelers")
	var b := _fresh(a.local_profile, 1)
	t.check(a.save_profile() == OK and b.save_profile() == OK, "Create two slots")
	a = _resume(t, a)
	t.check(a.quest == "new" and a.area == "town" and a.spot == Data.START, "Resume before acceptance")
	t.check(a.claimed.is_empty() and a.equipment.is_empty() and not a.egg and a.pet.is_empty(), "Start without rewards")
	t.check(not a.hatch() and not a.claim("armory") and not a.report(), "No quest shortcuts")
	t.check(not a.recruit("fire_beetle") and not a.choose_pet("fire_beetle"), "No early recruitment")
	t.check(a.accept_quest() and not a.accept_quest(), "Accept exactly once")
	t.check(not a.claim("armory"), "No chest from the hall")
	a.area = "dungeon"
	t.check(a.claim("armory") and not a.claim("hatchery"), "Hatchery requires both gear chests")
	a = _resume(t, a)
	t.check(a.area == "dungeon" and a.quest == "active" and a.claimed == ["armory"], "Partial progress resumes")
	b = _resume(t, b)
	t.check(b.quest == "new" and b.claimed.is_empty() and b.quantity("weapon") == 0, "Slots isolate quest and items")
	var other := _fresh("Another named traveler")
	t.check(not other.load_profile(0) and other.error_message.is_empty(), "Another account sees an empty slot")
	b.area = "village"
	b.save_profile()
	t.check(_resume(t,b).area == "town", "Resume cannot open a locked street")

func _failures(t) -> void:
	var p := _fresh("Rollback")
	var root := Data.save_root
	var unwritable := root.path_join("missing-folder")
	Data.save_root = unwritable
	t.check(not p.accept_quest() and p.quest == "new", "Failed acceptance rolls back")
	Data.save_root = root
	t.check(p.accept_quest(), "Retry acceptance")
	p.area = "dungeon"
	for i in range(2,Data.BAG_SIZE-1):
		p.bag_slots["occupied%d" % i] = i
	t.check(not p.claim("armory") and not p.quantity("weapon") and not p.quantity("shield"), "Two-item Armory reward is atomic")
	p.bag_slots = {"herb":0,"stone":1}
	p.claim("armory")
	var layout := p.bag_slots.duplicate()
	for i in range(layout.size(), Data.BAG_SIZE - 1):
		p.bag_slots["occupied%d" % i] = i
	t.check(not p.claim("storeroom"), "One free slot is too few for the Storeroom")
	t.check(p.quantity("armour") == 0 and p.quantity("ring") == 0 and p.claimed == ["armory"], "No partial reward")
	p.bag_slots = layout.duplicate()
	Data.save_root = unwritable
	t.check(not p.equip("weapon") and p.equipment.is_empty() and p.bag_slots.has("weapon"), "Equipment rollback")
	t.check(not p.claim("storeroom") and p.claimed == ["armory"] and p.bag_slots == layout, "Failed chest write rolls back")
	Data.save_root = root
	t.check(p.claim("storeroom"), "Retry Storeroom bundle")
	Data.save_root = unwritable
	t.check(not p.claim("hatchery") and not p.egg and p.egg_roll == "", "Uncommitted egg stays in chest")
	Data.save_root = root
	t.check(p.claim("hatchery"), "Retry hatchery")
	var roll := p.egg_roll
	Data.save_root = unwritable
	t.check(not p.hatch() and p.egg and p.quest == "active" and p.roster.is_empty() and p.egg_roll == roll, "Failed hatch keeps the same egg")
	t.check(p.pet_progress.is_empty() and p.pet_stats(roll).is_empty(), "Failed hatch grants no pet stats")
	Data.save_root = root
	t.check(p.hatch() and p.pet_species(p.pet) == roll and p.roster == [p.pet], "Hatch retry grants exactly one pet")
	p.area = "town"
	Data.save_root = unwritable
	t.check(not p.report() and p.quest == "ready", "Failed turn-in keeps the door locked")
	Data.save_root = root
	t.check(p.report() and p.quest == "complete", "Retry turn-in")

func _legacy_inventory(cfg: ConfigFile, version: int) -> void:
	# Old saves kept only supplies and individual gear in numbered slots.
	var layout: Dictionary = cfg.get_value("traveler","bag_slots")
	var stock: Dictionary = cfg.get_value("traveler","stacks")
	for key in layout.keys():
		if Data.base_id(key) in stock: layout.erase(key)
	cfg.set_value("traveler","bag_slots",layout)
	cfg.set_value("traveler","version",version)
	cfg.erase_section_key("traveler","pet_key")
	cfg.erase_section_key("traveler","stacks")
	cfg.erase_section_key("traveler","bag_size")
	# These slots predate saved growth rolls, permanent maxima and mastery.
	for key in ["random_growth","base_hp","base_mp","old_origin","mastery","mastery_seed","buffs"]:
		cfg.erase_section_key("traveler",key)
	if not stock.is_empty() or cfg.has_section("work"):
		cfg.set_value("work","items",stock)
		cfg.set_value("work","xp",cfg.get_value("work","xp",{}))

func _inventory_migration(t) -> void:
	var p := _fresh("Old inventory")
	var cfg := ConfigFile.new()
	t.check(p.save_profile()==OK and cfg.load(p.file_path())==OK,"Prepare older inventory")
	_legacy_inventory(cfg,7)
	if cfg.has_section("work"): cfg.erase_section("work")
	t.check(cfg.save(p.file_path())==OK,"Write traveler from before Work Skills")
	p = _resume(t,p)
	t.check(p.stacks.is_empty() and p.work_xp.is_empty() and p.bag_capacity()==Data.BAG_SIZE,"No extra items or pages for an empty legacy inventory")

	# Fill every old slot and migrate enough goods to require several pages.
	# Moved supplies retain their original positions when splitting.
	var layout := {"herb":59,"stone":17,"orchard_ring":8}
	for index in Data.BAG_SIZE:
		if index not in layout.values(): layout["occupied%d" % index] = index
	cfg.set_value("traveler","bag_slots",layout)
	cfg.set_value("traveler","equipment",{"necklace":"tide_charm"})
	cfg.set_value("work","xp",{"fishing":80})
	cfg.set_value("work","items",{"Fish":-1})
	t.check(cfg.save(p.file_path())==OK and not p.load_profile(0) and p.stacks.is_empty(),"Reject damaged legacy quantities")
	var stock := {"Fish":97,"Rice":1200,"Newbie Sword":3}
	cfg.set_value("traveler","herbs",96)
	cfg.set_value("traveler","stones",73)
	cfg.set_value("work","items",stock)
	t.check(cfg.save(p.file_path())==OK,"Write full legacy inventory")
	p = _resume(t,p)
	var expected := stock.duplicate()
	expected.orchard_ring = 1
	var preserved := p.stacks==expected and p.work_xp=={"fishing":80}
	for item in layout:
		if p.bag_slots.get(item)!=layout[item]: preserved = false
	var sizes := {}
	for key in p.bag_slots:
		var id := Data.base_id(key)
		if id not in stock and id not in ["herb","stone"]: continue
		if id not in sizes: sizes[id] = []
		sizes[id].append(p.stack_count(key))
		var index: int = p.bag_slots[key]
		if index<0 or index>=p.bag_capacity() or p.bag_slots.find_key(index)!=key: preserved = false
	for id in sizes: sizes[id].sort()
	# 3 fish stacks, 30 rice stacks, 3 weapons, 2 extra herb stacks and 1 extra stone stack.
	t.check(preserved and p.bag_slots.size()==layout.size()+39,"Migrate every legacy stack once without moving other items")
	t.check(sizes.get("Fish",[])==[17,40,40] and sizes.get("herb",[])==[16,40,40] and sizes.get("stone",[])==[33,40],"Split old goods and travel supplies at forty")
	t.check(sizes.get("Newbie Sword",[])==[1,1,1] and p.quantity("Newbie Sword")==3,"Each legacy piece of crafted gear gets a slot")
	t.check(p.quantity("orchard_ring")==1 and p.bag_count("tide_charm")==0 and p.is_equipped("tide_charm"),
		"Legacy loot stays in its original slot or on the traveler")
	t.check(p.bag_capacity()>=p.bag_slots.size() and p.bag_capacity()%Data.BAG_PAGE_SIZE==0,"Enough inventory pages for all migrated stacks")
	if not t.check(p.bag_slots.has("Fish#1"),"Second fish stack exists"): return
	var old_fish: int = p.bag_slots["Fish#1"]
	t.check(p.move_item("Fish#1",17) and p.bag_slots.stone==old_fish,"Move a numbered stack across pages and swap it with a supply")
	var moved := p.bag_slots.duplicate()
	p = _resume(t,p)
	t.check(p.bag_slots==moved and p.stacks==expected and p.quantity("Fish")==97 and p.bag_count("herb")==96
		and p.bag_count("stone")==73,"Reload moved stacks without duplicate copies")
	cfg.clear()
	t.check(cfg.load(p.file_path())==OK and cfg.get_value("traveler","version")==Data.SAVE_VERSION
		and cfg.get_value("traveler","stacks")==expected and not cfg.has_section_key("work","items"),"Save only one set of item counts")
	var missing := moved.duplicate()
	missing.erase("Fish#1")
	var collision := moved.duplicate()
	collision.Fish = collision.herb
	var orphan := expected.duplicate()
	orphan.erase("Fish")
	for invalid in [{"bag_slots":missing},{"bag_slots":collision},{"stacks":orphan},{"bag_size":Data.BAG_SIZE}]:
		var key: String = invalid.keys()[0]
		var before = cfg.get_value("traveler",key)
		cfg.set_value("traveler",key,invalid[key])
		t.check(cfg.save(p.file_path())==OK and not p.load_profile(0) and p.bag_slots==moved and p.stacks==expected,
			"Reject invalid inventory without damaging the current traveler: "+key)
		cfg.set_value("traveler",key,before)
	t.check(p.save_profile()==OK,"Restore a valid inventory")
	p._take_stack("Fish",81,false)
	t.check(p.bag_count("Fish")==16 and p.bag_slots.size()==moved.size()-2,"Consuming across stacks returns two slots")
	t.check(p.add_stack("Fish",24)==24 and p.bag_slots.size()==moved.size()-2,"Adding to an existing stack fills it to forty")
	t.check(p.add_stack("Fish",1)==1 and p.bag_slots.size()==moved.size()-1 and p.quantity("Fish")==41,"The forty-first item opens a new stack")
	var split := p.bag_slots.duplicate()
	p._take_stack("Fish",1)
	t.check(p.quantity("Fish")==40 and p.stack_count("Fish")==39 and p.stack_count("Fish#1")==1,
		"Taking from the selected stack leaves the other slot untouched")
	t.check(p.save_profile()==OK,"Save two partial stacks")
	p = _resume(t,p)
	t.check(p.bag_slots==split and p.quantity("Fish")==40 and p.stack_count("Fish")==39 and p.stack_count("Fish#1")==1,
		"Remember the quantity and position of each partial stack")
	t.check(p.add_stack("Fish",1)==1 and p.stack_count("Fish")==40 and p.stack_count("Fish#1")==1,
		"Top up partial stacks in order")
	t.check(p.save_profile()==OK and _resume(t,p).bag_slots==split,"Persist split and refilled stacks")

func _write_v4(t, p: Data, old_equipment: Dictionary) -> void:
	var cfg := ConfigFile.new()
	t.check(p.save_profile() == OK and cfg.load(p.file_path()) == OK, "Prepare v4 traveler")
	_legacy_inventory(cfg,4)
	cfg.erase_section_key("traveler","pending_gear")
	cfg.set_value("traveler","equipment",old_equipment)
	t.check(cfg.save(p.file_path()) == OK, "Write v4 equipment layout")

func _gear_migration(t) -> void:
	var p := _fresh("Saved outfit")
	p.job = "Diviner"
	p.accept_quest()
	p.area = "dungeon"
	_write_v4(t,p,{})
	p = _resume(t,p)
	t.check(p.equipment.is_empty() and p.bag_slots == {"herb":0,"stone":1}, "No retroactive rewards before opening a chest")
	p.claim("armory")
	p.bag_slots.erase("book")
	_write_v4(t,p,{})
	p = _resume(t,p)
	t.check(p.bag_slots.has_all(["book","weapon"]) and p.quantity("hat")==0, "Only the opened Armory gives new gear")
	p.claim("storeroom")
	p.bag_slots = {"herb":17,"stone":1,"ring":5}
	_write_v4(t,p,{"weapon":"weapon","armour":"armour"})
	p = _resume(t,p)
	t.check(p.equipment == {"weapon":"weapon","chest":"armour"} and p.bag_slots.herb == 17, "Keep equipped armour and moved supplies")
	t.check(Data.gear_visual(p.equipment.chest,p.job)=="robe" and p.item_name("hat")=="Starlight Hat", "Legacy Diviner sees robes and a matching hat without moving gear")
	t.check(p.bag_slots.has_all(["boots","gloves","hat","necklace","book"]), "Catch up on older two-item Storeroom rewards")
	p.bag_slots = {"herb":17,"stone":1,"ring":5,"armour":12}
	_write_v4(t,p,{"weapon":"weapon","cape":"cape","gloves":"gloves","boots":"boots"})
	p = _resume(t,p)
	t.check(p.equipment == {"weapon":"weapon","hands":"gloves","feet":"boots"} and p.bag_slots.armour==12, "Retire a worn cloak without automatically equipping armour")
	t.check(Data.gear_visual(p.equipment.hands,p.job)=="diviner_gloves" and Data.gear_visual(p.equipment.feet,p.job)=="diviner_boots",
		"A saved Diviner keeps the old glove and boot slots and wears the Starlight set")
	_write_v4(t,p,{"weapon":"weapon","chest":"cloak","gloves":"gloves","boots":"boots"})
	p = _resume(t,p)
	t.check(not p.equipment.has("chest") and p.bag_slots.armour==12, "Clear a retired chest cosmetic and keep the bag layout")
	var both := {"cape":"cape","armour":"armour","weapon":"weapon","gloves":"gloves","boots":"boots"}
	p.bag_slots = {"herb":17,"stone":1,"ring":5}
	_write_v4(t,p,both)
	p = _resume(t,p)
	t.check(p.equipment.chest=="armour" and p.quantity("cape")==0 and p.bag_slots.ring==5, "Keep the original worn armour when both were equipped")
	p.bag_slots.cape = 57
	p.bag_slots.cloak = 58
	_write_v4(t,p,{"armour":"armour","weapon":"weapon","gloves":"gloves","boots":"boots"})
	p = _resume(t,p)
	t.check(p.quantity("cape")==0 and p.quantity("cloak")==0 and p.bag_slots.ring==5 and 57 not in p.bag_slots.values(), "Retire stored back garments without shifting other items")
	p.bag_slots = {"herb":17,"stone":1,"ring":5}
	for i in Data.BAG_SIZE:
		if i not in p.bag_slots.values(): p.bag_slots["occupied%d" % i] = i
	var original := p.bag_slots.duplicate()
	_write_v4(t,p,both)
	p = _resume(t,p)
	t.check(p.bag_slots == original and p.pending_gear == ["book","hat","necklace"], "Hold overflow without moving existing items")
	p.pending_gear.push_front("cape")
	p.pending_gear.push_front("cloak")
	t.check(p.save_profile() == OK, "Save overflow")
	p = _resume(t,p)
	t.check(p.pending_gear == ["book","hat","necklace"] and p.quantity("cape")==0, "Retire a pending cloak too")
	var root := Data.save_root
	Data.save_root = root.path_join("missing-folder")
	t.check(not p.equip("ring") and p.bag_slots == original and p.pending_gear.front()=="book", "Failed delivery rolls back with equip")
	Data.save_root = root
	t.check(p.equip("ring") and p.bag_slots.book==5 and p.pending_gear.size()==2, "Deliver an extra reward into the newly freed cell")
	for i in [0,2]: p.bag_slots.erase("occupied%d" % i)
	t.check(p.save_profile() == OK, "Make room for remaining rewards")
	p = _resume(t,p)
	t.check(p.pending_gear.is_empty() and p.bag_slots.has_all(["book","hat","necklace"]), "Finish delivery once space is available")
	t.check(p.equip("hat") and _resume(t,p).quantity("hat")==1 and not p.bag_slots.has("hat"), "Migrated rewards do not duplicate")

func _wardrobe(t) -> void:
	var p := _fresh("Travel outfit")
	p.job = "Diviner"
	p.accept_quest()
	p.area = "dungeon"
	p.claim("armory")
	p.claim("storeroom")
	t.check(p.equipment.is_empty() and p.bag_slots.has_all(p.starter_equipment().values()), "New clothes start in the bag")
	t.check(p.equip("weapon") and p.equip("armour") and p.equip("ring"), "Wear original rewards")
	p.rest()
	var stats := p.stats()
	var maximum := p.max_hp()
	t.check(p.unequip("armour") and p.stats()[5]==stats[5]-2 and p.hp==maximum and p.max_hp()==maximum,
		"Removing armour takes away 2 CON and keeps the existing HP pool")
	p = _resume(t,p)
	t.check(not p.equipment.has("chest") and p.equip("armour") and p.equipment.chest=="armour", "Chest removal survives reload and armour can be restored")
	for id in ["gloves","boots","hat","necklace","book"]:
		t.check(p.equip(id), "Wear " + id)
	p = _resume(t,p)
	t.check(p.stats() == stats and p.equipment == p.starter_equipment(), "Clothing and offhand keep the original combat balance")
	# Simulate another item drop and swap it in a completely full bag.
	p.bag_slots.willow_staff = 59
	for i in Data.BAG_SIZE:
		if i not in p.bag_slots.values(): p.bag_slots["occupied%d" % i] = i
	p.mp = p.max_mp()
	var root := Data.save_root
	Data.save_root = root.path_join("missing-folder")
	t.check(not p.equip("willow_staff") and p.is_equipped("weapon") and p.bag_slots.willow_staff == 59 and p.mp == p.max_mp(), "Failed swap restores both items and MP")
	Data.save_root = root
	t.check(p.equip("willow_staff") and p.bag_slots.weapon == 59 and p.is_equipped("willow_staff"), "Swap into the released bag cell")
	p = _resume(t,p)
	t.check(Data.gear_visual(p.equipment.weapon,p.job) == "staff" and p.mp == p.max_mp() and p.stats() == stats, "Named weapon retains the same Diviner stats on reload")
	t.check(not p.unequip("willow_staff") and p.equip("weapon") and p.bag_slots.willow_staff == 59, "Full bag blocks removal but allows swapping back")
	t.check(Data.gear_visual(p.equipment.weapon,p.job) == "staff" and p.stats() == stats, "Class weapon and stats return")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	for pair in [["weapon","boots"],["weapon","missing"],["weapon",123],["weapon","oak_sword"],["offhand","shield"],["armour","armour"]]:
		var invalid := p.equipment.duplicate()
		invalid[pair[0]] = pair[1]
		cfg.set_value("traveler","equipment",invalid)
		cfg.save(p.file_path())
		t.check(not p.load_profile(0) and p.is_equipped("weapon"), "Reject mismatched, unknown, restricted or duplicate gear")

func _class_restrictions(t) -> void:
	for job in Data.JOBS:
		var p := _fresh("Class equipment " + job)
		p.job = job
		p.accept_quest()
		p.area = "dungeon"
		p.claim("armory")
		p.claim("storeroom")
		var starting_stats := p.stats()
		for id in Data.GEAR_ITEMS:
			var item: Dictionary = Data.GEAR_ITEMS[id]
			var permitted: bool = item.get("job",job) == job
			t.check(p.can_equip(id) == permitted and Data.gear_visual(id,job) == (item.visual if permitted else ""), job + " eligibility for " + id)
			var extra := not p.bag_slots.has(id)
			if extra: p.bag_slots[id] = 59
			if permitted:
				t.check(p.equip(id) and p.equipment[item.slot]==id, job + " wears " + id)
				p = _resume(t,p)
				t.check(p.is_equipped(id) and p.unequip(id), job + " can reload and remove " + id)
			else:
				t.check(not p.equip(id) and p.bag_slots[id]==59 and p.equipment.is_empty() and p.stats()==starting_stats, job + " cannot use " + id)
				t.check(p.item_note(id) == "Requires " + item.job, "Show class required for " + id)
				p.equipment[item.slot] = id
				t.check(p.stats()==starting_stats and p.save_profile()==ERR_INVALID_DATA, "Do not grant stats or save a forced " + id)
				p.equipment.clear()
			if extra: p.bag_slots.erase(id)
		for item in ["Woolen Gloves","Cloth Shoes"]:
			var slot := "gloves" if item == "Woolen Gloves" else "boots"
			t.check(p.add_stack(item)==1 and p.bag_slots.has(item),"Store " + item + " in Inventory")
			t.check(p.equip(item) and Data.gear_visual(item,job)==Data.gear_visual(slot,job),
				job + " wears " + item + " in the matching style")
			p = _resume(t,p)
			t.check(p.stats()[1]==starting_stats[1]+1 and p.unequip(item) and p.bag_count(item)==1 and p.bag_slots.has(item),
				"Ordinary crafted gloves and shoes retain their bonus and return to Inventory")
		# Class requirements belong to the crafted product, not its viewer.
		var samples := {"Mage Cap":"Diviner","Wool Cap":"Journeyman","Newbie Fighting Gloves":"Journeyman"}
		for id in samples:
			t.check(p.add_stack(id)==1,"Store " + id)
			var allowed: bool = samples[id] == job
			t.check(Data.gear_item(id,job).job == samples[id] and p.equip(id) == allowed,
				job + " respects the fixed class for " + id)
			if allowed: t.check(p.unequip(id),"Return " + id + " to Inventory")
			t.check(p.bag_count(id)==1 and p.bag_slots.has(id) and p.equipment.is_empty(),"Keep one copy of " + id)
		for skill in Data.Work.GROUPS["Weapons"]:
			var first: String = Data.Work.RECIPES[skill][0][0]
			var owner: String = Data.gear_item(first,job).job
			t.check(owner in Data.JOBS and p.can_equip(first)==(owner==job),skill + " requires its class")
		if job == "Diviner":
			var cfg := ConfigFile.new()
			t.check(p.save_profile()==OK and cfg.load(p.file_path())==OK,"Prepare a crafted outfit")
			_legacy_inventory(cfg,7)
			cfg.set_value("traveler","equipment",{"head":"Wool Cap","hands":"Newbie Fighting Gloves"})
			t.check(cfg.save(p.file_path())==OK,"Write old crafted equipment")
			p = _resume(t,p)
			t.check(p.equipment.is_empty() and p.bag_count("Wool Cap")==2 and p.bag_count("Newbie Fighting Gloves")==2
				and p.bag_slots.has_all(p.stacks.keys()),"Return previously shared crafted items to the correct inventory stacks")

func _legacy_weapon(t) -> void:
	# Before job restrictions a traveler could swap their starter for any weapon.
	for full in [false,true]:
		var p := _fresh("Recovered weapon")
		p.job = "Diviner"
		p.accept_quest()
		p.area = "dungeon"
		p.claim("armory")
		if full:
			p.bag_slots.erase("book")
			p.pending_gear = ["book"]
			for i in Data.BAG_SIZE:
				if i not in p.bag_slots.values(): p.bag_slots["occupied%d" % i] = i
		var layout := p.bag_slots.duplicate()
		var cfg := ConfigFile.new()
		t.check(p.save_profile()==OK and cfg.load(p.file_path())==OK, "Prepare pre-restriction save")
		_legacy_inventory(cfg,6)
		cfg.set_value("traveler","equipment",{"weapon":"oak_sword"})
		t.check(cfg.save(p.file_path())==OK, "Write v6 weapon swap")
		p = _resume(t,p)
		t.check(p.equipment.is_empty() and p.bag_slots.weapon==layout.weapon, "Return wrong-class gear without auto-equipping anything")
		if full:
			t.check(p.pending_gear==["oak_sword","book"] and p.bag_slots==layout and p.save_profile()==OK, "Full bag preserves the recovered weapon alongside pending rewards")
			p = _resume(t,p)
			t.check(p.equip("weapon") and p.bag_slots.oak_sword==layout.weapon and p.pending_gear==["book"], "Use the first newly freed slot for recovered gear")
			t.check(cfg.load(p.file_path())==OK, "Read overflow after weapon recovery")
			for invalid in [["oak_sword","book"],["trail_dagger","trail_dagger","book"],["willow_staff","book"]]:
				cfg.set_value("traveler","pending_gear",invalid)
				t.check(cfg.save(p.file_path())==OK and not p.load_profile(0) and p.pending_gear==["book"], "Reject duplicate and ineligible pending items")
			p.bag_slots.erase("occupied6")
			t.check(p.save_profile()==OK, "Make room for a delayed chest item")
			p = _resume(t,p)
			t.check(p.bag_slots.book==6, "Restore the pending off-hand only once")
		t.check(p.pending_gear.is_empty() and p.quantity("oak_sword")==1 and not p.equip("oak_sword"), "Keep the recovered item once with its class restriction")

func _starter(t, i: int, species: String) -> void:
	var p := _fresh("Starter pool", i)
	p.job = Data.JOBS[i]
	p.starter_pool = [species]
	p.rest()
	p.accept_quest()
	p.area = "dungeon"
	for chest in Data.CHESTS:
		t.check(p.claim(chest) and not p.claim(chest), "%s claimed only once" % chest)
	var outfit := p.starter_equipment()
	var offhand: String = ["shield","book",""][i]
	t.check(outfit.get("offhand","")==offhand and outfit.chest=="armour", "Class-appropriate starting outfit")
	t.check(p.item_name(outfit.chest)==["Scout Armour","Starlight Robes","Trail Jerkin"][i], "Class chest reward name for "+p.job)
	t.check(p.item_name(outfit.head)==["Scout Helm","Starlight Hat","Scout Hat"][i], "Class head reward name for "+p.job)
	t.check(p.item_name(outfit.hands)==["Scout Gauntlets","Starlight Gloves","Trail Gloves"][i], "Class hand reward name for "+p.job)
	t.check(p.item_name(outfit.feet)==["Scout Sabatons","Starlight Boots","Trail Boots"][i], "Class feet reward name for "+p.job)
	t.check(p.bag_slots.has_all(outfit.values() + ["egg"]), "All starter rewards have slots")
	t.check(p.quantity("book")==int(i==1) and p.quantity("shield")==int(i==0), "Only eligible classes receive an offhand")
	var wrong := "book" if i==0 else "shield"
	p.bag_slots[wrong] = 55
	t.check(not p.can_equip(wrong) and not p.equip(wrong) and p.bag_slots[wrong]==55, "Reject wrong-class offhand")
	p.bag_slots.erase(wrong)
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	cfg.set_value("traveler","equipment",{"offhand":wrong})
	cfg.save(p.file_path())
	t.check(not p.load_profile(i) and p.equipment.is_empty() and p.bag_slots.has_all(outfit.values()), "Reject a wrong-class offhand on load without changing the traveler")
	t.check(p.egg_roll == species and p.pet == "" and p.roster.is_empty(), "Rolled species hidden until hatch")
	t.check(p.move_item("egg",59) and p.move_item("herb",59), "Swap egg across pages")
	t.check(p.bag_slots.herb == 59 and p.bag_slots.egg != 59, "Swap preserves both items")
	var base := p.stats()
	for id in outfit.values():
		t.check(p.equip(id) and not p.equip(id) and not p.bag_slots.has(id), "Equip %s once" % id)
	p = _resume(t,p)
	t.check(p.bag_slots.herb == 59 and p.equipment == outfit, "Layout and equipped gear persist")
	t.check(Data.gear_visual(p.equipment.chest,p.job)==["armour","robe","jerkin"][i] and p.stats()[5]==base[5]+2, "Class chest appearance and CON survive reload for "+p.job)
	t.check(Data.gear_visual(p.equipment.head,p.job)==["helm","diadem","hat"][i], "Class headgear survives reload for "+p.job)
	t.check(Data.gear_visual(p.equipment.hands,p.job)==["soldier_gloves","diviner_gloves","trail_gloves"][i], "Class gloves survive reload for "+p.job)
	t.check(Data.gear_visual(p.equipment.feet,p.job)==["soldier_boots","diviner_boots","trail_boots"][i], "Class boots survive reload for "+p.job)
	t.check(p.stats() != base and not p.claim("armory"), "Equipped gear counts without reopening chests")
	t.check(p.egg and p.egg_roll == species and not p.report(), "Save keeps outcome and closed gate")
	for id in outfit.values():
		t.check(p.unequip(id) and p.bag_slots.has(id), "Return %s to bag" % id)
	t.check(p.stats() == base, "Unequip restores stats")
	if i == 1:
		p.area = "town"
	t.check(p.hatch() and not p.hatch(), "Consume one egg")
	p = _resume(t,p)
	var starter := p.pet
	t.check(p.quest == "ready" and p.hatched_species == species and p.pet_species(starter) == species, "Resume with correct follower")
	t.check(not p.egg and not p.bag_slots.has("egg") and p.roster == [starter], "Discovery stored once")
	if p.area == "dungeon":
		t.check(not p.report(), "Must return to the hall")
	p.area = "town"
	t.check(p.report() and not p.report(), "Report once")
	p = _resume(t,p)
	t.check(p.quest == "complete" and p.hatched_species == species and p.pet == starter, "Turn-in persists")
	var stats := p.pet_stats(starter)
	t.check(p.pet_progress.size() == 1 and stats.level == 1 and stats.xp == 0 and stats.bond == 30 and stats.hp == 55, "Hatched pet starts with 30 Bond and 55 HP")
	if species == "water_spider":
		_pet_progress(t,p)

func _pet_progress(t, p: Data) -> void:
	p.level = 3
	p.growth[1] = 2
	p.preferences.pet_bar = true
	p.bindings[1][0] = "Guard"
	p.dolls.assign(["water_spider","wood_rat"])
	t.check(p.recruit("fire_beetle") and p.choose_pet(p.first_pet("fire_beetle")), "Save a second companion")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	_legacy_inventory(cfg,3)
	cfg.set_value("traveler","roster",["water_spider","fire_beetle"])
	cfg.set_value("traveler","pet","fire_beetle")
	cfg.erase_section_key("traveler","pet_progress")
	cfg.erase_section_key("traveler","pet_roles")
	t.check(cfg.save(p.file_path()) == OK, "Write version 3 fixture")
	p = _resume(t,p)
	t.check(p.growth[1] == 2 and p.preferences.pet_bar and p.bindings[1][0] == "Guard" and p.dolls == ["water_spider","wood_rat"], "Version 3 retains growth, HUD and dolls")
	var water_spider := p.first_pet("water_spider")
	var fire_beetle := p.first_pet("fire_beetle")
	t.check(p.pet == fire_beetle and p.roster == [water_spider,fire_beetle] and p.first_pet("wood_rat").is_empty() and p.pet_progress.size() == 2, "Only roster members gain stats")
	var starter := p.pet_stats(water_spider)
	var captured := p.pet_stats(fire_beetle)
	t.check(starter.level == 1 and starter.xp == 0 and starter.bond == 30 and starter.attributes == [2,2,2,2,2,2]
		and captured.level == 1 and captured.xp == 0 and captured.bond == 30 and captured.attributes == [3,3,3,3,3,3], "Migration distinguishes starter and captured pets")
	t.check(p.reward_pet(fire_beetle,92) and p.recruit("fire_beetle"), "Train and recapture the fire_beetle")
	var second: String = p.roster.back()
	t.check(p.choose_pet(water_spider), "Switch away from trained pet")
	p = _resume(t,p)
	var trained := p.pet_stats(fire_beetle)
	t.check(p.pet == water_spider and p.pet_stats(water_spider) == starter and p.roster == [water_spider,fire_beetle,second]
		and trained.level == 2 and trained.xp == 12 and trained.bond == 30, "Individual level, XP and bond survive recapture and switching")
	t.check(second != fire_beetle and p.pet_species(second) == "fire_beetle" and p.pet_stats(second).level == 1
		and p.pet_stats(second).xp == 0 and p.pet_stats(second).bond == 30, "Second capture gets an independent record")
	cfg.load(p.file_path())
	t.check(cfg.get_value("traveler","version") == Data.SAVE_VERSION, "Save migrated progress in the current version")
	var before := p.pet_progress.duplicate(true)
	for invalid in ["missing","extra",{"level":201},{"xp":80},{"bond":101},{"level":"1"},{"species":"unknown"},{"attributes":[1,2]},
		{"bond_fraction":1.1},{"hp":0},{"max_hp":1},{"skills":[1111]},{"growth":"CHA"},{"accessory":"Earth A"}]:
		var bad := before.duplicate(true)
		match invalid:
			"missing": bad.erase(second)
			"extra": bad["absent"] = bad[second]
			_: bad[second].merge(invalid,true)
		cfg.set_value("traveler","pet_progress",bad)
		cfg.save(p.file_path())
		var original := FileAccess.get_file_as_string(p.file_path())
		t.check(not p.load_profile(p.slot) and p.pet_progress == before
			and FileAccess.get_file_as_string(p.file_path()) == original, "Reject malformed pet progress %s" % [invalid])

func _version_eight_companions(t) -> void:
	var p := _fresh("Version eight pets")
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.hatched_species = "water_spider"
	p.egg_roll = "water_spider"
	p.dolls = ["water_spider","wood_rat"]
	var cfg := ConfigFile.new()
	t.check(p.save_profile() == OK and cfg.load(p.file_path()) == OK, "Prepare old traveler")
	cfg.set_value("traveler","version",8)
	cfg.erase_section_key("traveler","pet_key")
	cfg.set_value("traveler","roster",["water_spider","fire_beetle"])
	cfg.set_value("traveler","pet","fire_beetle")
	cfg.set_value("traveler","pet_roles",{"magic":"water_spider"})
	cfg.set_value("traveler","pet_progress",{"water_spider":{"level":6,"xp":77,"bond":80},"fire_beetle":{"level":4,"xp":3,"bond":25}})
	cfg.set_value("traveler","bindings",[p.bindings[0],["water_spider","fire_beetle","Guard","","","","",""]])
	var records: Dictionary = cfg.get_value("traveler","pet_progress")
	for invalid in [{"species":"unknown"},{"attributes":[]},{"nickname":12}]:
		var broken := records.duplicate(true)
		broken.fire_beetle.merge(invalid)
		cfg.set_value("traveler","pet_progress",broken)
		t.check(cfg.save(p.file_path()) == OK and not p.load_profile(p.slot),"Block malformed historical record " + str(invalid))
	records.fire_beetle.nickname = "Pip"
	cfg.set_value("traveler","pet_progress",records)
	t.check(cfg.save(p.file_path()) == OK, "Write version 8 species assignments")
	p = _resume(t,p)
	var water_spider := p.first_pet("water_spider")
	var fire_beetle := p.first_pet("fire_beetle")
	t.check(p.roster == [water_spider,fire_beetle] and p.pet == fire_beetle and p.active_pet("magic") == water_spider
		and p.bindings[1].slice(0,3) == [water_spider,fire_beetle,"Guard"] and p.dolls == ["water_spider","wood_rat"], "Migrate follower, support, calls and collection")
	var sheet := p.pet_stats(water_spider)
	t.check(sheet.level == 6 and sheet.xp == 77 and sheet.bond == 80 and sheet.attributes.reduce(func(a,b): return a+b) == 12 + 7*5
		and sheet.max_hp > 55 and sheet.hp == sheet.max_hp, "Retain progress and rebuild five levels of hatchling growth")
	sheet = p.pet_stats(fire_beetle)
	t.check(p.pet_name(fire_beetle) == "Pip" and sheet.level == 4 and sheet.xp == 3 and sheet.bond == 25 and sheet.attributes.reduce(func(a,b): return a+b) == 18 + 7*3, "Rebuild three levels from the captured fire_beetle base")
	var before := p.pet_progress.duplicate(true)
	t.check(_resume(t,p).pet_progress == before, "Reading the historical slot twice gives identical IDs and growth")
	var test_copy := Data.new(true)
	test_copy.local_profile = p.local_profile
	cfg.set_value("traveler","pet","")
	t.check(cfg.save(test_copy.file_path()) == OK and test_copy.load_profile(p.slot)
		and test_copy.pet.is_empty() and test_copy.pet_species(test_copy.active_pet("magic")) == "water_spider",
		"Version 8 test mode keeps an intentionally empty Combat slot and active support")
	var test_fox := test_copy.first_pet("fire_beetle")
	t.check(test_copy.reward_pet(test_fox,1517) and test_copy.save_profile() == OK and test_copy.load_profile(p.slot)
		and test_copy.pet_stats(test_fox).level == 5 and _resume(t,p).pet_progress == before,
		"Training a migrated test companion leaves the regular slot untouched")
	t.check(p.save_profile() == OK and p.load_profile(p.slot) and p.pet_progress == before and p.pet == fire_beetle
		and p.pet_for_role("magic") == water_spider and p.bindings[1][0] == water_spider, "Current save preserves migrated assignments")
	cfg.load(p.file_path())
	var missing_call := p.bindings.duplicate(true)
	missing_call[1][0] = "missing"
	for invalid in [{"pet":"missing"},{"pet_roles":{"magic":"missing"}},{"roster":[water_spider,water_spider]},{"bindings":missing_call}]:
		var key: String = invalid.keys()[0]
		var saved = cfg.get_value("traveler",key)
		cfg.set_value("traveler",key,invalid[key])
		t.check(cfg.save(p.file_path()) == OK and not p.load_profile(p.slot) and p.pet_progress == before
			and p.pet == fire_beetle and p.pet_for_role("magic") == water_spider, "Reject invalid reference without replacing roster " + key)
		cfg.set_value("traveler",key,saved)

func _legacy(t, i: int) -> void:
	var p := _fresh("Prototype", i)
	var cfg := ConfigFile.new()
	var old := {"hero_name":"Aster", "race":"Elf", "job":"Diviner", "dye":1, "bonus":[1,0,0,2,0,0],
		"level":4, "xp":12, "hp":26, "mp":13, "herbs":8, "stones":2, "egg":i == 1,
		"roster":["wood_rat"], "pet":"wood_rat", "spot":Vector2(-800,400)}
	if i != 2:
		old.merge({"area":"basement" if i == 0 else "village", "bag_slots":{"egg":38, "stone":12, "herb":49},
			"nickname":"Sparrow", "hair_color":Color("#cbaa69"), "look":1, "feminine":true})
	for field in old:
		cfg.set_value("traveler", field, old[field])
	t.check(cfg.save(p.file_path()) == OK, "Write prototype fixture")
	p = _resume(t,p)
	t.check(p.legacy and p.quest == "complete" and p.claimed.size() == 3 and p.quantity("weapon") == 0, "Old access without a second starter set")
	t.check((p.area == "town" and p.spot == Data.START) if i == 0 else (p.area == "village" and p.spot == Vector2(680,864)), "Legacy safe landing")
	t.check(p.level == 4 and p.xp == 190 and p.xp_needed() == 1520 and p.herbs == 8 and p.stones == 2
		and p.pet_species(p.pet) == "wood_rat", "Preserve the prototype's 12/96 XP fraction and roster")
	var stats := p.pet_stats(p.pet)
	t.check(p.pet_progress.size() == 1 and stats.level == 1 and stats.xp == 0 and stats.bond == 30, "Prototype companion receives starting stats")
	if i != 2:
		t.check(p.bag_slots.herb == 49 and p.bag_slots.stone == 12 and p.feminine and p.hair_color == old.hair_color, "Preserve layout and appearance")
	var q := _resume(t,p)
	t.check(q.egg_roll == p.egg_roll and q.egg == (i == 1) and q.legacy and q.pet == p.pet and q.pet_progress == p.pet_progress, "Only migrate a prototype once")
	if q.egg:
		t.check(q.bag_slots.egg == 38 and q.hatch() and q.quest == "complete", "Existing egg works without repeating quest")

func _damaged(t) -> void:
	var p := _fresh("Incomplete")
	p.save_profile()
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	cfg.erase_section_key("traveler","quest")
	cfg.set_value("traveler","area","village")
	cfg.save(p.file_path())
	var original := FileAccess.get_file_as_string(p.file_path())
	t.check(not p.load_profile(0) and not p.error_message.is_empty() and not p.legacy, "A missing quest flag never grants access")
	t.check(FileAccess.get_file_as_string(p.file_path()) == original, "Damaged file remains intact")
