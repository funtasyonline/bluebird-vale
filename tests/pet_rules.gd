extends SceneTree
## godot --headless --script res://tests/pet_rules.gd
## Temporary saves for class promotions only. No live slots are used.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("vale-pet-rules-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	_growth()
	_strikes()
	_defense()
	_capture_classes()
	_capsules()
	_pack()
	_no_rewards()
	_guests()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Pet rules: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func _owner(id := "") -> Data:
	var p := Data.new()
	p.legacy = true
	if id != "": p.recruit(id)
	p.rest()
	return p

func _beastmaster(id := "") -> Data:
	var p := _owner(id)
	p.job = "Journeyman"
	p.level = 10
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	_check(p.promote("Beastmaster") and p.knows("ensnare"),"Promote a Journeyman with Beastlore")
	p.rest()
	return p

func _roll(c: Combat, threshold: int, succeeds: bool) -> void:
	# Seed the real combat RNG, then rewind to the desired roll.
	for value in 1000:
		c.rng.seed = value
		if (c.rng.randi_range(1,100) <= threshold) == succeeds:
			c.rng.seed = value
			return
	_check(false, "Find a deterministic combat roll")

func _set_species(foe: Dictionary, id: String) -> void:
	# Replace the random pack member's stats and element with its species.
	foe.species = id
	foe.merge(Combat.EnemyStats.sheet(id,foe.level),true)
	foe.hp = foe.maximum

func _growth() -> void:
	_check(Data.ATTRIBUTES == ["STR","DEX","INT","CHA","LUK","CON"], "Traveler and pet stat order")
	for id in Data.PETS:
		var p := _owner(id)
		var base := p.pet_stats(p.pet)
		_check(base.level == 1 and base.max_mp == 9 and base.bond == 0, id + " capture defaults")
		_check(p.reward_pet(p.pet, 145), id + " levels up")
		var trained := p.pet_stats(p.pet)
		_check(trained.level == 4 and trained.xp == 1 and trained.bond == 3, id + " carries XP and raises Bond once")
		var primary := Data.ATTRIBUTES.find(trained.growth)
		var total := 0
		for i in 6: total += trained.attributes[i] - base.attributes[i]
		_check(total == 15 and trained.attributes[primary] >= base.attributes[primary]+3, id + " growth budget and minimum")
		_check(trained.max_hp == 18 + 2*trained.attributes[5] and trained.max_mp == 9 + 3*floori((3+trained.attributes[2]-base.attributes[2])/3.0), id + " pools follow actual gains")
		p.reward_pet(p.pet,360)
		var block := p.pet_stats(p.pet)
		_check(block.level == 7 and block.attributes[primary] - base.attributes[primary] == base.potential[primary], id + " reaches its potential over six levels")
		match id:
			"fox": _check(block.attack > base.attack, "STR increases attack")
			"slime": _check(block.magic > base.magic and block.max_mp >= 24, "INT improves spell and mana")
			"hare": _check(block.skill > base.skill and block.guard > base.guard and block.crit > base.crit, "DEX and LUK improve skill, guard and criticals")
	var fox := _owner("fox")
	var attack: int = fox.pet_stats(fox.pet).attack
	fox.pet_progress[fox.pet].bond = 14
	_check(fox.pet_stats(fox.pet).attack == attack + 1, "Bond and pet CHA add damage")
	fox.bonus[3] = 1
	_check(fox.pet_stats(fox.pet).attack == attack + 2, "Traveler CHA stacks with Bond")
	fox.pet_progress[fox.pet].bond = 99
	fox.reward_pet(fox.pet, 200000)
	fox.reward_pet(fox.pet, 12)
	var cap := fox.pet_stats(fox.pet)
	_check(cap.level == 99 and cap.next_xp == 0 and cap.xp == 0 and cap.bond == 100, "Level, XP and Bond caps")

func _strikes() -> void:
	var strong := {"slime":"fox", "fox":"hare", "hare":"slime"}
	for id in strong:
		var p := _owner(id)
		var stats := p.pet_stats(p.pet)
		for target in [id, strong[id]]:
			var fight := Combat.new(p, target)
			_roll(fight, stats.crit, false)
			var expected: int = stats.magic if id == target else roundi(stats.magic * 1.25)
			_check(fight.resolve("guard","magic") and fight.enemy_max - fight.enemy_hp == expected, "%s spell vs %s" % [id, target])
			_check(fight.events[0].pet_mp == 9 and fight.events[1].pet_mp == 6, "Mana updates at spell impact")
	var owner := _owner("slime")
	for action in ["attack","skill","magic"]:
		for critical in [false,true]:
			var c := Combat.new(owner,"hare")
			var sheet := owner.pet_stats(owner.pet)
			_roll(c, sheet.crit, critical)
			var power: int = sheet[action]
			if critical: power = roundi(power * 1.5)
			_check(c.resolve("guard",action) and c.enemy_max - c.enemy_hp == power, "%s critical %s" % [action, critical])
	var pack := Combat.new(owner,"hare",2)
	pack.enemy_hp = 1
	_set_species(pack.enemies[1],"fox")
	_roll(pack, owner.pet_stats(owner.pet).crit, false)
	_check(pack.resolve("attack","magic") and not pack.living(0) and pack.enemies[1].maximum - pack.enemies[1].hp == 14,
		"Retargeted spell uses the surviving foe’s element")

func _defense() -> void:
	var p := _owner("hare")
	var c := Combat.new(p,"fox")
	var hp := p.hp
	var pet_hp: int = c.pet_health[p.pet]
	# The fox connects for int(12 - 19 * 0.1308) = 9, split 6 and 3.
	c.rng.seed = 13
	_check(c.resolve("attack","guard") and hp - p.hp == 6 and c.pet_health[p.pet] == pet_hp - 3, "Guard splits the incoming hit")
	_check(c.events[1].pet_hp == pet_hp and c.events[2].pet_hp == pet_hp - 3, "Guard updates HP at enemy impact")
	c.pet_health[p.pet] = 2
	hp = p.hp
	_check(c.resolve("attack","guard") and c.pet_health[p.pet] == 1 and hp - p.hp == 7, "Guard protects the last HP")
	hp = p.hp
	c.rng.seed = 13
	_check(c.resolve("attack","guard") and c.pet_health[p.pet] == 1 and hp - p.hp == 9, "A tired pet can hold its attack")

func _capture_classes() -> void:
	var trader := _owner()
	trader.job = "Journeyman"
	trader.level = 10
	_check(trader.promote("Trader"),"Choose a different Journeyman path")
	var preview := Data.new(true)
	preview.legacy = true
	_check(preview.knows("ensnare"),"Skill preview can inspect Ensnare")
	for owner in [trader,preview]:
		var wild := Combat.new(owner,"fox")
		wild.enemy_hp = 1
		wild.rng.seed = 13
		_check(wild.resolve("seal") and owner.stones==4 and owner.roster.size()==1,"Capsules are items for every class")
	var beastlord := _beastmaster()
	beastlord.level = 60
	_check(beastlord.promote("Beastlord") and beastlord.knows("ensnare"),"Advanced class retains Ensnare")
	beastlord.add_stack("capsule_3")
	var allowed := Combat.new(beastlord,"fox")
	allowed.enemy_hp = allowed.seal_limit()
	allowed.rng.seed = 13 # First capture roll is below 0.07.
	_check(allowed.resolve("capsule_3") and beastlord.pet_species(beastlord.pet)=="fox" and beastlord.stones==5 and beastlord.bag_count("capsule_3")==0,"Advanced class can seal at the threshold")

func _capsules() -> void:
	var p := _owner()
	p.local_profile = "Capsule limits"
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion_09"
	p.gion_coins = 5000
	var area := preload("res://scripts/areas.gd").new(p.area)
	p.spot = area.points.gion_09.landing
	var shop := preload("res://scripts/gion_store.gd")
	for order in Combat.CAPSULE_ORDERS:
		var item: String = Combat.CAPSULE_ORDERS[order]
		var before := p.bag_count(item)
		var coins := p.gion_coins
		_check(shop.purchase(p,area,item) and p.bag_count(item) == before+1 and coins-p.gion_coins == shop.price(p,item),"Buy "+item)
		p.add_stack(item,Data.STACK_SIZE)
		_check(p.stack_count(item) == Data.STACK_SIZE and p.stack_count(item+"#1") == before+1,"Split "+item)
		var fight := Combat.new(p,"wood_rat")
		var target := fight.enemies[0]
		target.hp = 1
		var cap: int = {"seal":20,"capsule_2":40,"capsule_3":60}[order]
		target.level = cap+1
		_check(not fight.resolve(order,"guard") and fight.round_no == 1,"Over limit "+item)
		target.level = cap
		target.boss = true
		_check(not fight.resolve(order,"guard"),"Reject boss "+item)
		target.boss = false
		_check(fight.unavailable(order,0) == "","Inclusive cap "+item)
		var owned := p.bag_count(item)
		fight.rng.seed = 13
		_check(fight.resolve(order,"guard") and target.sealed and p.bag_count(item)==owned-1,"Catch spends exactly one "+item)
		_check(p.stack_count(item) == Data.STACK_SIZE-1 and p.save_profile()==OK and p.load_profile(0) and p.bag_count(item)==owned-1,"Persist two stacks of "+item)
		var miss := Combat.new(p,"wood_rat")
		miss.enemy_hp = 1
		for seed_value in 100:
			miss.rng.seed = seed_value
			if miss.rng.randf() > .95:
				miss.rng.seed = seed_value
				break
		_check(miss.resolve(order,"guard") and not miss.enemies[0].sealed and p.bag_count(item)==owned-1,"Resisted catch keeps "+item)

func _pack() -> void:
	var p := _beastmaster("slime")
	p.recruit("hare")
	var slime := p.pet
	var hare := p.first_pet("hare")
	var c := Combat.new(p,"fox",3)
	c.rng.seed = 13
	_set_species(c.enemies[1],"slime")
	c.enemy_hp = 1
	c.enemies[1].hp = 1
	c.enemies[2].hp = 30
	_check(c.resolve("seal","skill",0,2), "Capture a fox")
	var fox := p.first_pet("fox")
	_check(c.pet_mana[slime] == 6 and c.pet_mana[fox] == 9, "Newly caught pet gets an independent pool")
	c.pet_health[slime] = 4
	_check(c.resolve("call:"+fox,"guard"),"Call new pet")
	c.rng.seed = 13
	_check(c.resolve("seal","attack",1,2), "Capture a second slime")
	var second: String = p.roster.back()
	_check(second != slime and p.pet_species(second) == "slime" and c.pet_mana[second] == 9
		and c.pet_health[second] == p.pet_stats(second).max_hp, "New slime has its own full pools")
	_check(c.pet_mana[slime] == 6 and c.pet_health[slime] == 4, "Duplicate seal preserves both resources")
	_check(p.pet_progress[slime].xp == 0 and p.pet_progress[fox].bond == 0, "No credit until pack clears")
	c.enemies[2].hp = 1
	c.rng.seed = 17
	_check(c.resolve("call:"+slime,"attack",0,2) and c.outcome == "Sealed", "Return to first pet to clear pack")
	for id in [slime,fox]:
		var trained := p.pet_stats(id)
		_check(trained.level == 4 and trained.xp == 36 and trained.bond == 3, p.pet_name(id) + " earns one share for participating")
	for id in [hare,second]:
		_check(p.pet_progress[id].xp == 0 and p.pet_progress[id].bond == 0, p.pet_name(id) + " earns nothing on the bench")
	_check(not c.resolve("attack","attack") and p.pet_progress[slime].xp == 36, "Finished combat cannot pay again")
	var fresh := Combat.new(p,"fox")
	fresh.rng.seed = 17
	var mana: int = p.pet_stats(slime).max_mp
	_check(fresh.pet_mana[slime] == mana and fresh.pet_health[slime] == p.pet_stats(slime).max_hp, "New fight refills upgraded pools")
	fresh.enemy_hp = 1
	_check(fresh.resolve("attack","magic") and p.pet_progress[slime].level == 5 and p.pet_progress[slime].xp == 0 and fresh.pet_mana[slime] == mana, "Traveler finishing blow credits pet without charging unused spell")

func _no_rewards() -> void:
	var p := _owner("fox")
	var before := p.pet_progress.duplicate(true)
	var c := Combat.new(p,"hare")
	c.pet_mana[p.pet] = 0
	_check(not c.resolve("guard","skill") and c.participants.is_empty(), "Invalid command gives no credit")
	_check(c.resolve("timeout") and c.participants.is_empty(), "Timeout skips both orders")
	_roll(c, c.escape_chance(), true)
	_check(c.resolve("flee","guard") and c.outcome == "Escaped" and c.pet_rewards.is_empty(), "Escape gives no pet rewards")
	p.hp = 1
	c = Combat.new(p,"hare")
	c.rng.seed = 13 # A landed melee attack after both guards.
	_check(c.resolve("guard","guard") and c.outcome == "Defeated" and p.pet_progress == before, "Defeat leaves progress unchanged")
	c = Combat.new(_beastmaster(),"fox")
	c.rng.seed = 13
	c.enemy_hp = 1
	_check(c.resolve("seal") and c.pet_rewards.is_empty() and c.profile.pet_progress[c.profile.pet].xp == 0, "Solo capture gives no unearned XP")

func _guests() -> void:
	var guest := _owner("fox")
	guest.reward_pet(guest.pet, 144)
	var before := guest.pet_progress.duplicate(true)
	var c := Combat.new(_owner(),"hare",1,[guest])
	var sheet := guest.pet_stats(guest.pet)
	_roll(c, sheet.crit, false)
	_check(c.resolve("guard") and c.events[2].actor == "buddy0" and c.events[1].vitals.foe0 - c.events[2].vitals.foe0 == sheet.attack, "Guest uses its trained pet’s power")
	c.enemy_hp = 1
	_check(c.resolve("attack") and c.outcome == "Victory" and guest.pet_progress == before, "Guest progress stays untouched")
