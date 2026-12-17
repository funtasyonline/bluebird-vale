extends SceneTree

const Data = preload("res://scripts/profile.gd")
const Pets = Data.PetStats
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("pet-care-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.recruit("wood_rat")
	p.recruit("wood_rat")
	var a := p.pet
	var b := p.roster[1]
	check(p.add_stack("Fish Fillet",41) == 41 and p.pet_foods().size() == 3,"Offer meals and both food stacks")
	check(not p.feed_pet(a,"herb") and not p.feed_pet(a,"Mutton Steak") and not p.feed_pet("missing","meal"),"Reject medicine, empty stock and absent pets")
	check(p.feed_pet(a,"Fish Fillet") and p.stack_count("Fish Fillet") == 39 and p.stack_count("Fish Fillet#1") == 1,"Use exactly one from selected stack")
	check(p.pet_stats(a).bond == 33 and p.pet_stats(b).bond == 30 and not p.feed_pet(a,"meal"),"Individual gain and meal limit")
	p.advance_time(1440)
	for i in 3:
		p.set_pet_role(a,"rest",false)
		p.walk_pet(6000)
		p.set_pet_role(a,"combat",false)
		p.walk_pet(0)
	check(p.pet_stats(a).bond == 33 and p.pet_progress[a].fed,"Idle time and reassignment give no credit")
	p.pet_progress[a].bond_fraction = 0.99
	p.walk_pet(Pets.WALK_DISTANCE - 1.0)
	check(p.save_profile() == OK and p.load_profile(0) and not p.feed_pet(a,"meal") and p.pet_stats(a).bond == 33,"Save preserves partial travel and fullness")
	check(p.walk_pet(1) != "" and p.pet_stats(a).bond == 34 and not p.pet_progress[a].fed,"Only actual distance earns travel Bond")
	check(p.feed_pet(a,"meal") and p.meals == 2 and p.pet_stats(a).bond == 36,"Packed meal consumes one and awards two")
	p.pet_victory(a,RandomNumberGenerator.new())
	check(not p.pet_progress[a].fed and p.pet_stats(a).bond == 36
		and p.pet_progress[a].bond_fraction > 0.0,"Winning restores appetite and adds fractional intimacy")
	p.pet_progress[a].bond = 29
	var before := p.pet_progress.duplicate(true)
	var bag := p.bag_slots.duplicate()
	var splits := p.split_counts.duplicate(true)
	var disk := FileAccess.get_sha256(p.file_path())
	Data.save_root = folder.path_join("missing")
	check(not p.feed_pet(a,"Fish Fillet#1") and p.pet_progress == before and p.bag_slots == bag
		and p.split_counts == splits and p.quantity("Fish Fillet") == 40,"Failed save restores stacks, positions and pet")
	check(not p.feed_pet(b,"meal") and p.meals == 2 and p.pet_progress == before,"Failed save restores packed meal")
	Data.save_root = folder
	check(FileAccess.get_sha256(p.file_path()) == disk,"Previous file remains intact")
	check(p.feed_pet(a,"Fish Fillet#1") and "Arms" in p.bond_message(a,29) and p.load_profile(0)
		and p.pet_stats(a).bond == 32 and p.quantity("Fish Fillet") == 39,"Cross a role gate and save food and Bond together")
	p.pet_progress[b].bond = 99
	check(p.feeding(b,"meal").gain == 1 and p.feed_pet(b,"meal") and p.pet_stats(b).bond == 100,"Preview and cap the actual gain")
	check(not p.feed_pet(b,"meal") and p.meals == 1 and p.walk_pet(0).is_empty(),"Maximum stays capped without wasted meals")
	p.meals = 0
	check(p.feeding(a,"meal").reason == "No servings left." and not p.feed_pet(a,"meal"),"No negative inventory")
	_recovery()
	_cooldown()
	_field()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Pet care: %d failures" % failures)
	quit(int(failures > 0))

func _owner() -> Data:
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.level = 60
	p.base_hp = 420
	p.base_mp = 245
	p.rest()
	return p

func _recovery() -> void:
	var p := _owner()
	p.recruit("wood_rat","Captured",16)
	p.recruit("hare","Captured",12)
	var a := p.pet
	var b := p.roster[1]
	p.pet_progress[b].bond = 28
	p.pet_progress[b].bond_fraction = 0.99
	p.hp = 1
	p.mp = 15
	p.advance_time(59)
	check(p.hp == 1 and p.mp == 15 and p.satiety == 100,"No early upkeep")
	p.advance_time(1)
	check(p.hp == 1 + int(p.stats()[5] * 1.6) and p.mp == 15 + int(p.stats()[2] * 0.8) - 2
		and p.satiety == 99,"Recovery precedes active level/8 upkeep and 12 resting levels are free")
	check(p.pet_progress[b].bond == 29 and p.pet_progress[b].bond_fraction == 0.0,"Feed a resting pet below 30 Bond")
	var record: Dictionary = p.pet_progress[a]
	check(Pets.intimacy(record,1.0,"Test") == 0 and Pets.intimacy(record,0.01,"Test") == 1
		and record.bond_fraction == 0.0,"Intimacy requires more than one and discards the remainder")
	record.bond = 70
	p.walk_pet(Pets.WALK_DISTANCE * 10)
	check(record.bond == 70 and record.bond_fraction == 0.0,"Travel gains stop at 70")
	p.mp = 15
	record.bond = 60
	check(not p.set_pet_role(a,"magic") and p.pet == a and p.mp == 15,"Insufficient owner MP cancels a switch")
	p.mp = 16
	check(p.set_pet_role(a,"magic") and p.mp == 0 and p.set_pet_role(a,"magic"),"Pay the level once for an active mode")
	p.pet_defeat()
	check(record.bond == 57 and p.pet_role(a) == "rest" and p.pet_progress[b].bond == 28,"Defeat reduces intimacy and suspends ineligible roles")
	p.set_pet_hp(a,record.max_hp - 18)
	p.mp = 2
	check(p.heal_pet(a) and p.pet_stats(a).hp == record.max_hp - 8 and p.mp == 0,"Partial healing spends all available owner MP")
	check(not p.heal_pet(a),"Reject healing that cannot restore any HP")
	p.mp = 1
	check(p.heal_pet(a) and p.pet_stats(a).hp == record.max_hp and p.mp == 0,"Eight missing HP cost one MP")
	p.set_pet_hp(a,record.max_hp - 4)
	check(p.heal_pet(a) and not p.heal_pet(a) and p.mp == 0,"A last four HP cost no MP")
	var hungry := _owner()
	hungry.level = 1
	hungry.recruit("fox","Captured",200)
	hungry.mp = 0
	hungry.advance_time(60)
	check(hungry.pet == "" and hungry.mp == int(hungry.stats()[2] * 0.8),"Insufficient upkeep sends an active pet to rest")
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	hungry.mp = 0
	hungry.advance_time(60,rng)
	check(hungry.pet_stats(hungry.roster[0]).bond == 29,"Unfed resting pet loses a point on the 20 percent roll")
	var party := _owner()
	party.recruit("fox","Captured",30)
	party.recruit("hare","Captured",12)
	party.recruit("hare","Captured",12)
	check(party.pet_upkeep().reserve_mp == 1,"Combine levels before rounding the resting charge")
	for i in 4: party.recruit("hare","Captured",30)
	var plan := party.pet_upkeep()
	check(plan.active_mp == 3 and plan.reserve_mp == 6,"Six resting pets reach the shared cap at 144 levels")
	party.recruit("hare","Captured",200)
	party.mp = 15
	party.advance_time(60)
	check(party.mp == 15 + plan.mp_recovery - 9,"Additional reserves cost nothing above the cap")
	var last: String = party.roster.back()
	party.rest()
	check(party.set_pet_role(last,"combat",false),"Call the newest pet")
	party.mp = 25 - party.pet_upkeep().mp_recovery
	party.advance_time(60,rng)
	check(party.pet == last and party.mp == 0,"Pay active pets before older reserves when MP is scarce")

func _cooldown() -> void:
	var p := _owner()
	p.recruit("earth_slime")
	var id := p.pet
	p.pet_progress[id].bond = 80
	check(p.set_pet_role(id,"soul") and p.soul_seconds_left(id) == 3600,"Soul starts an hour-long field timer")
	p.advance_time(10)
	check(p.save_profile() == OK and p.load_profile(0) and p.soul_seconds_left(id) == 3590,"Reload active Soul time")
	check(p.set_pet_role(id,"rest") and p.soul_cooldown(id) == 6 and not p.set_pet_role(id,"soul"),"Two active pulses add six seconds of cooldown")
	p.advance_time(6)
	check(p.set_pet_role(id,"soul"),"Reassign after cooldown")
	p.mp = 0
	p.advance_time(44)
	check(p.mp == int(p.stats()[2] * 0.8 + 5 + p.pet_stats(id).attributes[2] * 0.2),"Soul adds hourly owner MP")
	p.advance_time(3555)
	check(p.soul_seconds_left(id) == 1 and p.active_pet("soul") == id,"Last Soul second")
	p.advance_time(2)
	check(p.pet_role(id) == "rest" and p.soul_cooldown(id) == 2159 and p.save_profile() == OK
		and p.load_profile(0) and p.soul_cooldown(id) == 2159,"Expiration and elapsed cooldown survive a batched tick and reload")

func _field() -> void:
	var p := _owner()
	p.recruit("light_bull","Captured",10)
	var id := p.pet
	var base := p.pet_stats(id)
	check(Data.PetActions.teach(p,id,1111,"Argen the Strong")=="" and not p.use_pet_skill(id,1111),"A learned cart action needs equipment")
	p.gion_coins = 1199
	check(not p.set_pet_accessory(id,"Volks Carpet") and p.gion_coins == 1199,"Insufficient funds leave the wallet untouched")
	check(Pets.ACCESSORIES["Advanced Carpet"].price == 4000 and Pets.ACCESSORIES["Cool Carpet"].price == 9990,
		"Later carpet upgrades cost more")
	for name in ["Fairy Alpha","Wind Warrior","Fiero I","Earth A"]:
		check(Pets.ACCESSORIES[name].price == 20000,"Starter cart price for " + name)
	p.gion_coins = 21200
	check(not p.set_pet_accessory(id,"Advanced Carpet") and p.set_pet_accessory(id,"Volks Carpet")
		and p.gion_coins == 20000 and p.pet_stats(id).hit == base.hit + 8,"Enforce accessory level and apply +2 DEX")
	check(p.set_pet_accessory(id,"Earth A") and p.gion_coins == 0 and p.bag_count("Volks Carpet") == 1
		and p.pet_stats(id).defense == base.defense + 30 and p.pet_stats(id).hit == base.hit,"Exchange a carpet for +3 CON")
	p.mp = 24
	check(not p.use_pet_skill(id,1111),"Cart requires 25 owner MP")
	p.mp = 25
	check(p.use_pet_skill(id,1111) and p.mp == 25 and p.load_profile(0) and p.cart_pet == id,"Reload a pulling cart with no MP charge")
	p.hp = 1
	p.advance_time(60)
	check(p.hp == 41 + int(p.stats()[5] * 1.6) and p.mp == 44 + int(p.stats()[2] * 0.8),"Cart bonuses precede upkeep")
	check(p.set_pet_accessory(id,"Volks Carpet") and p.cart_pet == "" and p.bag_count("Earth A") == 1
		and p.bag_count("Volks Carpet") == 0 and p.gion_coins == 0,"Use an owned accessory and stop pulling")
	p.recruit("earth_slime","Captured",30)
	var slime := p.roster[1]
	var luck: int = p.stats()[4]
	var mana := p.mp
	check(Data.PetActions.teach(p,slime,1071,"Fordo")=="" and p.use_pet_skill(slime,1071) and p.load_profile(0)
		and p.mp == mana - 10 and p.stats()[4] == luck + 25,"Goodwill spends owner MP and persists +10 plus a third of pet INT")
	check(not p.goodwill.is_empty() and p.expire_buffs(p.goodwill.until) and p.stats()[4] == luck,"Goodwill expires at its recorded end")
