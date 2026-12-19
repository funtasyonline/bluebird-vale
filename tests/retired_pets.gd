extends SceneTree
## godot --headless --script res://tests/retired_pets.gd
const Data = preload("res://scripts/profile.gd")
const Actions = Data.PetActions
var checks := 0
var failures := 0

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("vale-retired-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	_individuals()
	_before_capture_levels()
	_species_keys()
	_egg()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Retired pets: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	return ok

func _owner() -> Data:
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	return p

func _individuals() -> void:
	var p := _owner()
	p.recruit("fire_beetle","Captured",50)
	p.recruit("fire_beetle","Captured",50)
	p.recruit("water_spider","Captured",10)
	p.recruit("wood_rat","Hatched")
	p.recruit("fire_beetle","Captured",50)
	var fox := p.roster[1]
	var slime := p.roster[2]
	var hare := p.roster[3]
	var other := p.roster[4]
	p.egg_roll = "hare"
	p.hatched_species = "hare"
	p.pet = fox
	p.pet_roles = {"arms":other,"walk":slime}
	p.bindings[1] = [other,fox,"pet:1191","pet:1022","","","",""]
	p.cart_pet = fox
	# Bagged and filed copies of both the old and replacement species.
	p.life = {"sale":{"tag":"reserved","buyer":1,"until":100,"id":"card:slime"},
		"cards":["fox","fire_beetle","hare"]}
	p.dolls = ["water_spider","slime","fox"]
	p.stacks = {"card:fox":2,"card:fire_beetle":1,"doll:slime":1,"doll:water_spider":1}
	p.bag_slots.merge({"card:fox":14,"card:fox#1":19,"card:fire_beetle":28,"doll:slime":32,"doll:water_spider":5})
	var cfg := ConfigFile.new()
	if not check(p.save_profile() == OK and cfg.load(p.file_path()) == OK,"Prepare individual save"): return
	var records: Dictionary = cfg.get_value("traveler","pet_progress")
	for id in [fox,other]:
		records[id].merge({"species":"fox","attributes":[92,87,87,67,77,62],"growth":"INT"},true)
	# Seven earned points beyond the original level-50 capture template.
	records[fox].merge({"level":51,"attributes":[99,87,87,67,77,62],"skills":[1111,1022,1212,1041],
		"accessory":"Wind Warrior","nickname":"Pip","favorite":true,"bond":85,"xp":120,"hp":47},true)
	records[slime].merge({"species":"slime","attributes":[13,12,16,15,14,15],"growth":"LUK","skills":[1191]},true)
	records[hare].species = "hare"
	cfg.set_value("traveler","pet_progress",records)
	if not check(cfg.save(p.file_path()) == OK,"Write individual save"): return
	var original := FileAccess.get_file_as_string(p.file_path())
	var q := Data.new()
	if not check(q.load_profile(0),"Load converted party"): return
	check(FileAccess.get_file_as_string(p.file_path()) == original,"Do not overwrite a slot while previewing")
	check(p.roster == q.roster and p.pet == q.pet and p.pet_roles == q.pet_roles and q.bindings == p.bindings,"Keep individual IDs and references")
	check(q.pet_species(fox) == "fire_beetle" and q.pet_species(other) == "fire_beetle" and q.pet_progress[p.roster[0]] == p.pet_progress[p.roster[0]],"Keep both named captures and the existing beetle independent")
	check(q.pet_species(slime) == "water_spider" and q.pet_species(hare) == "wood_rat" and q.egg_roll == "wood_rat" and q.hatched_species == "wood_rat","Convert all three elements, including hatch history")
	var current: Dictionary = q.pet_progress[fox]
	check(current.attributes == [69,77,57,62,62,52] and current.growth == "INT" and current.hp == 47 and current.max_hp == records[fox].max_hp,"Rebase capture stats while retaining earned gains, HP and growth")
	check(current.nickname == "Pip" and current.favorite and current.bond == 85 and current.level == 51 and current.xp == 120,"Keep individual progress")
	check(q.cart_pet == fox and current.accessory == "Wind Warrior" and current.skills == records[fox].skills and Actions.valid(current),"Keep equipped cart and all four skills")
	check(1111 not in Actions.offered(q,fox) and not Actions.valid({"species":"fire_beetle","skills":[1111],"level":50}),"Do not unlock inherited lessons for ordinary beetles")
	check(q.life.cards == ["fire_beetle","wood_rat"] and q.dolls == ["water_spider","fire_beetle"] and q.life.sale.id == "card:water_spider","Convert both books and the reserved trade")
	check(q.stacks == {"card:fire_beetle":4,"doll:water_spider":3},"Return duplicate unlocks to the bag once")
	check(q.bag_slots["card:fire_beetle"] == 28 and q.bag_slots["card:fire_beetle#1"] == 14 and q.bag_slots["card:fire_beetle#2"] == 19 and q.bag_slots["doll:water_spider#1"] == 32,"Preserve physical positions of every bag copy")
	var resumed := Data.new()
	check(q.save_profile() == OK and resumed.load_profile(0) and resumed.pet_progress == q.pet_progress and resumed.bag_slots == q.bag_slots and resumed.stacks == q.stacks,"Second load neither converts twice nor duplicates rewards")
	check(Actions.erase(resumed,fox,1022,Actions.Trainers.teacher(1022)) == "","Can forget a legacy lesson")
	check(not Actions.learn_error(resumed,fox,1121).is_empty() and Actions.valid(resumed.pet_progress[fox]),"Three remaining lessons fill the current slot limit")
	check(Actions.erase(resumed,fox,1041,Actions.Trainers.teacher(1041)) == "" and Actions.teach(resumed,fox,1121,Actions.Trainers.teacher(1121)) == "" and Actions.valid(resumed.pet_progress[fox]),"Mix a new skill with remaining inherited lessons")
	records[fox].skills = [1111,1111]
	cfg.set_value("traveler","pet_progress",records)
	var before := q.pet_progress.duplicate(true)
	check(cfg.save(p.file_path()) == OK and not q.load_profile(0) and q.pet_progress == before,"Reject duplicate chains without replacing the loaded party")

func _before_capture_levels() -> void:
	var p := _owner()
	p.recruit("wood_rat","Hatched")
	p.hatched_species = "hare"
	p.egg_roll = "hare"
	var id := p.pet
	var cfg := ConfigFile.new()
	if not check(p.save_profile() == OK and cfg.load(p.file_path()) == OK,"Prepare pre-capture-level fixture"): return
	cfg.set_value("traveler","version",13)
	cfg.set_value("traveler","pet_progress",{id:{"species":"hare","level":5,"xp":61,"nickname":"Sprig","bond":65,
		"origin":"Hatched","location":"Gion","owner":p.hero_name}})
	if not check(cfg.save(p.file_path()) == OK and p.load_profile(0),"Load a version 13 companion with no capture level"): return
	check(p.pet == id and p.pet_species(id) == "wood_rat" and p.pet_name(id) == "Sprig" and p.pet_progress[id].xp == 61 and p.pet_progress[id].level == 5,"Carry the existing ID and progress through both migrations")

func _species_keys() -> void:
	var p := _owner()
	p.hatched_species = "slime"
	p.egg_roll = "slime"
	var cfg := ConfigFile.new()
	if not check(p.save_profile() == OK and cfg.load(p.file_path()) == OK,"Prepare old species-keyed save"): return
	cfg.set_value("traveler","version",8)
	cfg.erase_section_key("traveler","pet_key")
	cfg.set_value("traveler","roster",["water_spider","slime"])
	cfg.set_value("traveler","pet","slime")
	cfg.set_value("traveler","pet_roles",{"arms":"water_spider"})
	cfg.set_value("traveler","pet_progress",{"water_spider":{"level":6,"xp":77,"bond":80},"slime":{"level":4,"xp":3,"bond":25,"nickname":"Dot"}})
	cfg.set_value("traveler","bindings",[p.bindings[0],["slime","water_spider","Guard","","","","",""]])
	if not check(cfg.save(p.file_path()) == OK and p.load_profile(0),"Load version 8 with colliding species"): return
	check(p.roster.size() == 2 and p.pet == p.roster[1] and p.pet_roles.arms == p.roster[0] and p.pet_name(p.pet) == "Dot","Preserve both original keys as distinct individuals")
	check(p.bindings[1][0] == p.pet and p.bindings[1][1] == p.roster[0] and p.pet_progress[p.pet].origin == "Hatched","Preserve old bindings and identify the actual hatchling")

func _egg() -> void:
	var p := _owner()
	p.egg = true
	p.egg_roll = "fox"
	p.bag_slots["egg"] = 2
	if not check(p.save_profile() == OK and p.load_profile(0),"Read a retired egg roll"): return
	check(p.egg_roll == "fire_beetle" and p.hatch() and p.pet_species(p.pet) == "fire_beetle","Hatch the corresponding replacement without rerolling")
