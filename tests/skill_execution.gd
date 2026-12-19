extends SceneTree
## godot --headless --script res://tests/skill_execution.gd
## Exercise the public commands for every row, including each shared variant.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Areas = preload("res://scripts/areas.gd")
var failures := 0
var battle_count := 0
var field_count := 0
var passive_count := 0

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error("FAIL: " + message)

func _initialize() -> void:
	var original := Data.save_root
	var folder := OS.get_temp_dir().path_join("funtasy-skills-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		push_error("Could not create a temporary save folder.")
		quit(1)
		return
	Data.save_root = folder
	var paths := {}
	for job in Skills.PATHS:
		paths[job] = [job,"",false]
		for path in Skills.PATHS[job]:
			paths[path] = [job,path,false]
			paths[Skills.PATHS[job][path]] = [job,path,true]
	for path in paths.values():
		_check_access(_traveler(path))
	var dual_use := 0
	for row in Skills.all().values():
		var path: Array = paths[row.job]
		_check(row.target in Skills.TARGETS, "Known targeting label for " + row.id)
		_battle(_traveler(path),row)
		_field(_traveler(path),row)
		if row.use == "both": dual_use += 1
		if row.kind == "passive": passive_count += 1
	_check(battle_count + field_count + passive_count == Skills.all().size() + dual_use, "Every technique exercised")
	Data.save_root = original
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Skill execution: %d battle, %d field (%d shared), %d passive, %d failures" % [
		battle_count,field_count,dual_use,passive_count,failures])
	quit(1 if failures else 0)

func _traveler(path: Array) -> Data:
	var p := Data.new()
	p.job = path[0]
	p.specialization = path[1]
	p.advanced = path[2]
	p.level = 100
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.hatched_species = "water_spider"
	p.egg_roll = "water_spider"
	p.recruit("water_spider")
	p.sealed_count = 10
	p.gion_coins = 10000
	p.area = "gion"
	p.spot = Areas.HOME.gion
	p.equipment = p.starter_equipment()
	for id in Data.Profession.TRIALS:
		if Skills.get_skill(id).job == p.current_class(): p.trials.append(id)
	p.rest()
	p.hp -= 100
	p.mp -= 10
	return p

func _check_access(p: Data) -> void:
	var fight := Combat.new(p,"fire_beetle",2)
	var commands := fight.available_skills("spell") + fight.available_skills("skill")
	var before := [p.hp,p.mp,p.gion_coins]
	for row in Skills.all().values():
		var label: String = p.current_class() + " / " + row.id
		var owns: bool = row.job in [p.job,p.specialization,p.current_class()]
		_check(p.knows(row.id) == owns, "Inheritance for " + label)
		_check((row in commands) == (owns and row.use in ["battle","both"]), "Menu access for " + label)
		if not owns:
			_check(not fight.resolve("cast:" + row.id,"guard",_target(row)), "Wrong class cannot cast " + label)
			_check(not p.cast_field(row.id,"town"), "Wrong class cannot use in field " + label)
	_check([p.hp,p.mp,p.gion_coins] == before and fight.round_no == 1, "Rejected commands are free for " + p.current_class())

func _target(row: Dictionary) -> int:
	match row.target:
		"enemy","row","near","three","any": return 1
		"ally","any_pet": return -3
		"fallen": return -4
	return -1

func _battle(p: Data, row: Dictionary) -> void:
	var action: String = "cast:" + row.id
	var target := _target(row)
	if row.group in ["Fist","Advanced Fist"]:
		p.equipment.erase("weapon")
		p.bag_slots.weapon = 2
	var ally := _traveler(["Soldier","",false])
	var fallen := _traveler(["Soldier","",false])
	fallen.hp = 0
	var fight := Combat.new(p,"fire_beetle",6,[ally,fallen])
	fight.rng.seed = 12
	for foe in fight.enemies:
		foe.hp = 1_000_000
		foe.maximum = foe.hp
		foe.species = "fire_beetle"
	var before := [p.hp,p.mp,p.gion_coins]
	_check(p.equipment_error(row.id).is_empty(), "Valid gear for " + row.id)
	if row.use not in ["both","battle"]:
		_check(not fight.resolve(action,"guard",target), "No battle command for " + row.id)
		_check([p.hp,p.mp,p.gion_coins] == before and fight.round_no == 1, "No charge for " + row.id)
		return
	var coins: int = row.coins if row.coins >= 0 else -row.coins * fight.enemies[target].level
	_check(fight.allowed(action), "Selectable " + row.id + " " + fight.unavailable(action))
	_check(not fight.resolve(action,"invalid",target), "Reject bad companion order for " + row.id)
	if target != -1:
		_check(not fight.resolve(action,"guard",-1), "Require selection for " + row.id)
		_check(not fight.resolve(action,"guard",8), "Reject invalid target for " + row.id)
	_check([p.hp,p.mp,p.gion_coins] == before, "Rejected targets and companion orders are free for " + row.id)
	if coins > 0:
		p.gion_coins = coins - 1
		_check(not fight.resolve(action,"guard",target) and p.gion_coins == coins - 1, "Coin limit for " + row.id)
		p.gion_coins = before[2]
	if row.hp > 0:
		p.hp = row.hp
		_check(Skills.health(p,row) == row.hp-1, "Retain the last HP on " + row.id)
		p.hp = before[0]
	_check(p.mp == before[1], "Insufficient funds or HP preserve mana for " + row.id)
	var mana: int = 30 if row.id == "whirlpool" else row.mp
	p.mp = row.mp - 1
	_check(not fight.resolve(action,"guard",target) and p.mp == row.mp - 1, "Mana limit for " + row.id)
	_check(fight.round_no == 1 and fight.events.is_empty() and fight.moves_used.is_empty()
		and p.gion_coins == before[2] and p.hp == before[0], "Invalid orders have no side effects for " + row.id)
	p.mp = before[1]
	if not fight.resolve(action,"guard",target):
		_check(false, "Cast " + row.id + " " + fight.unavailable(action,target))
		return
	_check(fight.moves_used == [row.id], "One cast for " + row.id)
	if row.id == "cash" and fight.events[0].effect == "miss": coins = 0
	_check(p.mp == before[1] - mana and p.gion_coins == before[2] - coins, "Battle costs for " + row.id)
	# A later pet or ally action can produce events even when a cast was dropped.
	if fight.events.is_empty() or fight.events[0].actor != "hero":
		_check(false, "Missing traveler action for " + row.id)
		return
	var impact := fight.events[0]
	_check(impact.mp == p.mp, "MP at impact for " + row.id)
	if row.hp > 0: _check(impact.hp == before[0] - row.hp, "HP at impact for " + row.id)
	match row.target:
		"enemy","row","near","three","any": _check(impact.target == "foe1", "Selected enemy for " + row.id)
		"ally": _check(impact.target == "ally0", "Selected ally for " + row.id)
		"fallen","fallen_party": _check(impact.target == "ally1", "Fallen ally for " + row.id)
		"any_pet": _check(impact.target == "buddy0", "Selected pet for " + row.id)
		"pet": _check(impact.target == "pet", "Own pet for " + row.id)
	battle_count += 1

func _field(p: Data, row: Dictionary) -> void:
	if row.id == "dark_ritual":
		_check(not p.cast_field(row.id),"Dark Ritual respects the village fence")
		p.spot = Areas.new("gion").points.wood_rat.landing
	var destination := "town"
	if row.effect == "rainbow_bridge":
		destination = "0"
		p.waypoints[destination] = {"area":"town","spot":Areas.HOME.town}
	var before := [p.hp,p.mp,p.gion_coins]
	if row.use not in ["both","field"]:
		_check(not p.cast_field(row.id,destination), "No field command for " + row.id)
		_check([p.hp,p.mp,p.gion_coins] == before, "Rejected field command is free for " + row.id)
		return
	if row.id == "prayer":
		p.hp = p.prayer_cost()
		_check(not p.cast_field(row.id) and p.hp == p.prayer_cost(), "Prayer cannot spend the last HP")
		p.hp = before[0]
	else:
		p.mp = 19 if row.id == "recovery" else row.mp - 1
		var insufficient := p.mp
		_check(not p.cast_field(row.id,destination) and p.mp == insufficient, "Field mana limit for " + row.id)
		p.mp = before[1]
	_check(p.cast_field(row.id,destination), "Field use of " + row.id + " " + p.error_message)
	_check(p.mp == before[1] - (20 if row.id == "recovery" else row.mp) and p.gion_coins == before[2], "Field costs for " + row.id)
	if row.id == "prayer": _check(p.hp == before[0] - p.prayer_cost(), "Prayer HP cost")
	var resumed := Data.new()
	_check(resumed.load_profile(p.slot) and resumed.hp == p.hp and resumed.mp == p.mp and resumed.area == p.area
		and resumed.current_class() == p.current_class(), "Saved field cast of " + row.id)
	field_count += 1
