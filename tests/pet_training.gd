extends SceneTree

const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Journal = Data.Quests
var failures := 0

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("pet-training-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	_training()
	_contracts()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Pet training: %d failures" % failures)
	quit(int(failures > 0))

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _owner() -> Data:
	var p := Data.new()
	p.legacy = true
	p.area = "gion"
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.job = "Journeyman"
	p.level = 65
	p.recruit("wood_rat","Captured",65)
	check(p.promote("Beastmaster") and p.promote("Beastlord"),"Advance through both classes")
	p.rest()
	return p

func _training() -> void:
	for skill in ["whip","strengthen","companion","spur","primal"]:
		var p := _owner()
		var c := Combat.new(p,"fire_beetle")
		c.enemy_hp = 1
		c.rng.seed = 13
		check(c.resolve("cast:"+skill,"attack",-2) and c.outcome == "Victory","Win using "+skill)
		var stat := "attack" if skill in ["strengthen","spur"] else "accuracy"
		check(c.status("pet",stat) > 0 and p.pet_stats(p.pet).bond == 30
			and p.pet_stats(p.pet).bond_fraction > 0.0 and "Training" not in c.pet_rewards[0],
			"Apply training, then credit only the normal fractional victory gain for "+skill)
	var owner := _owner()
	var blocked := Combat.new(owner,"fire_beetle")
	blocked.grant("pet","accuracy",4)
	blocked.grant("pet","evasion",4)
	blocked.enemy_hp = 1
	blocked.rng.seed = 13
	check(blocked.resolve("cast:whip","attack") and blocked.events[0].effect == "miss"
		and owner.pet_stats(owner.pet).bond == 30 and owner.pet_stats(owner.pet).bond_fraction > 0.0,"A failed training effect gives only the victory gain")
	var guest := _owner()
	var party := Combat.new(owner,"fire_beetle",1,[guest])
	party.enemy_hp = 1
	party.rng.seed = 13
	check(party.resolve("cast:companion","attack",-3) and owner.pet_stats(owner.pet).bond == 30
		and guest.pet_stats(guest.pet).bond == 30 and guest.pet_stats(guest.pet).bond_fraction == 0.0,"Training a guest gives neither owner bonus Bond")
	var fraction: float = owner.pet_progress[owner.pet].bond_fraction
	var escape := Combat.new(owner,"fire_beetle")
	escape.grant("foe0","stun",3)
	check(escape.resolve("cast:whip","guard"),"Train before leaving")
	for value in 1000:
		escape.rng.seed = value
		if escape.rng.randi_range(1,100) <= escape.escape_chance():
			escape.rng.seed = value
			break
	check(escape.resolve("flee","guard") and escape.outcome == "Escaped"
		and owner.pet_stats(owner.pet).bond == 30 and owner.pet_progress[owner.pet].bond_fraction == fraction,"Escaped training grants no Bond")

func _contracts() -> void:
	var p := _owner()
	var first := p.pet
	p.pet_progress[first].bond = 28
	p.recruit("wood_rat","Captured",65)
	var second: String = p.roster.back()
	check(Journal.accept(p,"companion"),"Accept Better Together")
	var fight := Combat.new(p,"wood_rat")
	fight.grant("foe0","stun",6)
	check(fight.resolve("cast:whip","guard") and fight.resolve("cast:strengthen","guard")
		and p.pet_stats(first).bond == 28,"No progress before victory")
	fight.enemy_hp = 1
	fight.rng.seed = 13
	check(fight.resolve("call:"+second,"attack") and Journal.ready(p,"companion"),"Switch before completing the objective")
	var lines := "\n".join(fight.pet_rewards)
	check(p.pet_stats(first).bond == 30 and p.pet_stats(second).bond == 32
		and fight.pet_rewards.size() == 2 and lines.count("+2 Bond") == 2 and "Arms" in lines
		and lines.count("Better Together") == 2 and p.pet_progress[first].bond_fraction == 0.0
		and p.pet_progress[second].bond_fraction > 0 and not fight.pet_xp.has(first) and fight.pet_xp.has(second),
		"Both earn quest Bond, the first unlocks Arms and only the active rat earns victory credit")
	check(not fight.resolve("attack","attack") and p.save_profile() == OK and p.load_profile(0),"Reload completed objective")
	var again := Combat.new(p,"wood_rat")
	again.enemy_hp = 1
	again.rng.seed = 13
	check(again.resolve("guard","attack") and p.pet_stats(second).bond == 32,"Ready objective cannot pay again")
	check(not Journal.turn_in(p,"companion").is_empty() and Journal.accept(p,"beastlore")
		and p.pet_stats(second).bond == 32,"Hand-in cannot pay the Bond twice")
	p.add_stack("capsule_3",2)
	var seal := Combat.new(p,"wood_rat")
	seal.enemies[0].level = 60
	seal.enemy_hp = 1
	seal.rng.seed = 13
	check(seal.resolve("capsule_3","guard") and Journal.ready(p,"beastlore"),"Complete A Second Companion")
	var third: String = p.roster.back()
	check(p.pet_stats(third).bond == 32 and p.pet_stats(third).level == 60 and p.pet_stats(third).xp == 0 and p.pet_stats(second).bond == 32
		and "A Second Companion" in seal.pet_rewards.back(),"Quest credits the captured individual without sharing XP")
	check(p.save_profile() == OK and p.load_profile(0),"Reload after sealing")
	var extra := Combat.new(p,"wood_rat")
	extra.enemies[0].level = 60
	extra.enemy_hp = 1
	extra.rng.seed = 13
	check(extra.resolve("capsule_3","guard") and p.pet_stats(p.roster.back()).bond == 30
		and p.pet_stats(third).bond == 32 and p.pet_stats(third).level == 60,"Later seals cannot replay the quest reward")
