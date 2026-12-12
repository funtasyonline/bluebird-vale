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
	for i in range(3):
		_starter(t, i, ["slime","fox","hare"][i])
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
	t.check(not a.recruit("fox") and not a.choose_pet("fox"), "No early recruitment")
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
	p.claim("armory")
	var layout := p.bag_slots.duplicate()
	for i in range(layout.size(), Data.BAG_SIZE - 1):
		p.bag_slots["occupied%d" % i] = i
	t.check(not p.claim("storeroom"), "One free slot is too few for the Storeroom")
	t.check(p.quantity("armour") == 0 and p.quantity("ring") == 0 and p.claimed == ["armory"], "No partial reward")
	p.bag_slots = layout
	Data.save_root = unwritable
	t.check(not p.equip("weapon") and p.equipment.is_empty() and p.bag_slots.has("weapon"), "Equipment rollback")
	t.check(not p.claim("storeroom") and p.claimed == ["armory"] and p.bag_slots.size() == 3, "Failed chest write rolls back")
	Data.save_root = root
	t.check(p.claim("storeroom"), "Retry two-item chest")
	Data.save_root = unwritable
	t.check(not p.claim("hatchery") and not p.egg and p.egg_roll == "", "Uncommitted egg stays in chest")
	Data.save_root = root
	t.check(p.claim("hatchery"), "Retry hatchery")
	var roll := p.egg_roll
	Data.save_root = unwritable
	t.check(not p.hatch() and p.egg and p.quest == "active" and p.roster.is_empty() and p.egg_roll == roll, "Failed hatch keeps the same egg")
	Data.save_root = root
	t.check(p.hatch() and p.pet == roll, "Hatch retry grants exactly one pet")
	p.area = "town"
	Data.save_root = unwritable
	t.check(not p.report() and p.quest == "ready", "Failed turn-in keeps the door locked")
	Data.save_root = root
	t.check(p.report() and p.quest == "complete", "Retry turn-in")

func _starter(t, i: int, species: String) -> void:
	var p := _fresh("Starter pool", i)
	p.job = Data.JOBS[i]
	p.starter_pool = [species]
	p.rest()
	p.accept_quest()
	p.area = "dungeon"
	for chest in Data.CHESTS:
		t.check(p.claim(chest) and not p.claim(chest), "%s claimed only once" % chest)
	t.check(p.bag_slots.has_all(["weapon","armour","ring","egg"]), "All four rewards have slots")
	t.check(p.egg_roll == species and p.pet == "" and p.roster.is_empty(), "Rolled species hidden until hatch")
	t.check(p.move_item("egg",59) and p.move_item("herb",59), "Swap egg across pages")
	t.check(p.bag_slots.herb == 59 and p.bag_slots.egg != 59, "Swap preserves both items")
	var base := p.stats()
	for id in Data.GEAR:
		t.check(p.equip(id) and not p.equip(id) and not p.bag_slots.has(id), "Equip %s once" % id)
	p = _resume(t,p)
	t.check(p.bag_slots.herb == 59 and p.equipment.has_all(Data.GEAR), "Layout and equipped gear persist")
	t.check(p.stats() != base and not p.claim("armory"), "Equipped gear counts without reopening chests")
	t.check(p.egg and p.egg_roll == species and not p.report(), "Save keeps outcome and closed gate")
	for id in Data.GEAR:
		t.check(p.unequip(id) and p.bag_slots.has(id), "Return %s to bag" % id)
	t.check(p.stats() == base, "Unequip restores stats")
	if i == 1:
		p.area = "town"
	t.check(p.hatch() and not p.hatch(), "Consume one egg")
	p = _resume(t,p)
	t.check(p.quest == "ready" and p.hatched_species == species and p.pet == species, "Resume with correct follower")
	t.check(not p.egg and not p.bag_slots.has("egg") and p.roster == [species], "Discovery stored once")
	if p.area == "dungeon":
		t.check(not p.report(), "Must return to the hall")
	p.area = "town"
	t.check(p.report() and not p.report(), "Report once")
	p = _resume(t,p)
	t.check(p.quest == "complete" and p.hatched_species == species and p.pet == species, "Turn-in persists")

func _legacy(t, i: int) -> void:
	var p := _fresh("Prototype", i)
	var cfg := ConfigFile.new()
	var old := {"hero_name":"Aster", "race":"Elf", "job":"Diviner", "dye":1, "bonus":[1,0,0,2,0,0],
		"level":4, "xp":12, "hp":26, "mp":13, "herbs":8, "stones":2, "egg":i == 1,
		"roster":["hare"], "pet":"hare", "spot":Vector2(-800,400)}
	if i != 2:
		old.merge({"area":"basement" if i == 0 else "village", "bag_slots":{"egg":38, "stone":12, "herb":49},
			"nickname":"Sparrow", "hair_color":Color("#cbaa69"), "look":1, "feminine":true})
	for field in old:
		cfg.set_value("traveler", field, old[field])
	t.check(cfg.save(p.file_path()) == OK, "Write prototype fixture")
	p = _resume(t,p)
	t.check(p.legacy and p.quest == "complete" and p.claimed.size() == 3 and p.quantity("weapon") == 0, "Old access without a second starter set")
	t.check((p.area == "town" and p.spot == Data.START) if i == 0 else (p.area == "village" and p.spot == Vector2(680,864)), "Legacy safe landing")
	t.check(p.level == 4 and p.xp == 12 and p.herbs == 8 and p.stones == 2 and p.pet == "hare", "Preserve progress and roster")
	if i != 2:
		t.check(p.bag_slots.herb == 49 and p.bag_slots.stone == 12 and p.feminine and p.hair_color == old.hair_color, "Preserve layout and appearance")
	var q := _resume(t,p)
	t.check(q.egg_roll == p.egg_roll and q.egg == (i == 1) and q.legacy, "Only migrate a prototype once")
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
