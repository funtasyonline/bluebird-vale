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
	p.recruit("wood_rat")
	check(p.promote("Beastmaster") and p.promote("Beastlord"),"Advance through both classes")
	p.rest()
	return p

func _training() -> void:
	for skill in ["whip","strengthen","companion","spur","primal"]:
		var p := _owner()
		var c := Combat.new(p,"fox")
		c.enemy_hp = 1
		check(c.resolve("cast:"+skill,"magic",-2) and c.outcome == "Victory","Win using "+skill)
		check(p.pet_stats(p.pet).bond == 4 and "Training" in c.pet_rewards[0],"Credit training for "+skill)
	var owner := _owner()
	var blocked := Combat.new(owner,"fox")
	blocked.grant("pet","accuracy",4)
	blocked.grant("pet","evasion",4)
	blocked.enemy_hp = 1
	check(blocked.resolve("cast:whip","magic") and blocked.events[0].effect == "miss"
		and owner.pet_stats(owner.pet).bond == 3,"A failed training effect gives only the victory gain")
	var guest := _owner()
	var party := Combat.new(owner,"fox",1,[guest])
	party.enemy_hp = 1
	check(party.resolve("cast:companion","magic",-3) and owner.pet_stats(owner.pet).bond == 6
		and guest.pet_stats(guest.pet).bond == 0,"Training a guest gives neither owner bonus Bond")
	var escape := Combat.new(owner,"fox")
	escape.grant("foe0","stun",3)
	check(escape.resolve("cast:whip","guard"),"Train before leaving")
	escape.rng.seed = 13
	check(escape.resolve("flee","guard") and escape.outcome == "Escaped"
		and owner.pet_stats(owner.pet).bond == 6,"Escaped training grants no Bond")

func _contracts() -> void:
	var p := _owner()
	var first := p.pet
	p.pet_progress[first].bond = 24
	p.recruit("wood_rat")
	var second: String = p.roster.back()
	check(Journal.accept(p,"companion"),"Accept Better Together")
	var fight := Combat.new(p,"wood_rat")
	fight.grant("foe0","stun",6)
	check(fight.resolve("cast:whip","guard") and fight.resolve("cast:strengthen","guard")
		and p.pet_stats(first).bond == 24,"No progress before victory")
	fight.enemy_hp = 1
	check(fight.resolve("call:"+second,"magic") and Journal.ready(p,"companion"),"Switch before completing the objective")
	check(p.pet_stats(first).bond == 30 and p.pet_stats(second).bond == 5
		and fight.pet_rewards.size() == 2 and "+6 Bond" in fight.pet_rewards[0]
		and "Arms" in fight.pet_rewards[0] and "Better Together" in fight.pet_rewards[0],
		"Both earn quest Bond, only the trained rat earns the single bonus and reaches Arms")
	check(not fight.resolve("attack","attack") and p.save_profile() == OK and p.load_profile(0),"Reload completed objective")
	var again := Combat.new(p,"wood_rat")
	again.enemy_hp = 1
	check(again.resolve("guard","magic") and p.pet_stats(second).bond == 8,"Ready objective cannot pay again")
	check(not Journal.turn_in(p,"companion").is_empty() and Journal.accept(p,"beastlore")
		and p.pet_stats(second).bond == 8,"Hand-in cannot pay the Bond twice")
	p.add_stack("capsule_3",2)
	var seal := Combat.new(p,"wood_rat")
	seal.enemies[0].level = 60
	seal.enemy_hp = 1
	seal.rng.seed = 13
	check(seal.resolve("capsule_3","guard") and Journal.ready(p,"beastlore"),"Complete A Second Companion")
	var third: String = p.roster.back()
	check(p.pet_stats(third).bond == 2 and p.pet_stats(third).xp == 0 and p.pet_stats(second).bond == 11
		and "A Second Companion" in seal.pet_rewards.back(),"Quest credits the captured individual without sharing XP")
	check(p.save_profile() == OK and p.load_profile(0),"Reload after sealing")
	var extra := Combat.new(p,"wood_rat")
	extra.enemies[0].level = 60
	extra.enemy_hp = 1
	extra.rng.seed = 13
	check(extra.resolve("capsule_3","guard") and p.pet_stats(p.roster.back()).bond == 0
		and p.pet_stats(third).bond == 2,"Later seals cannot replay the quest reward")
