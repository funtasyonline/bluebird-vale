extends SceneTree
## godot --headless --script res://tests/pet_rules.gd
## Temporary saves for class promotions only. No live slots are used.
const Data = preload("res://scripts/profile.gd")
const Pets = Data.PetStats
const Growth = Pets.Growth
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
	_experience()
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
	_check(Data.ATTRIBUTES == ["STR","DEX","INT","CHA","LUK","CON"],"Traveler and pet stat order")
	for id in Data.PETS:
		var p := _owner(id)
		var base := p.pet_stats(p.pet)
		_check(base.level == 1 and base.bond == 30 and base.hp == base.max_hp and base.next_xp == 80,id + " capture defaults")
		var egg := Pets.individual(id,"Hatched","gion","Jo","1",Pets.starter(true))
		_check(egg.attributes == [2,2,2,2,2,2] and egg.hp == 55 and egg.bond == 30,id + " hatchling defaults")
		_check(p.reward_pet(p.pet,80+400+880+1),id + " multi-level reward")
		var trained := p.pet_stats(p.pet)
		_check(trained.level == 4 and trained.xp == 1 and trained.bond == 30,id + " preserves low-level remainder")
		var gains := 0
		for i in 6: gains += trained.attributes[i] - base.attributes[i]
		_check(gains == 21 and trained.hp == trained.max_hp and trained.hp > base.hp,id + " three seven-roll advances and full HP")
		_check(trained.damage == trained.attributes[0]*4 and trained.hit == 4*(trained.attributes[1]+trained.attributes[4])
			and trained.dodge * 4 == trained.hit and trained.defense == trained.attributes[5]*10,id + " combat ratings")
	var p := _owner()
	p.recruit("fire_beetle","Captured",50)
	var fire_beetle := p.pet_stats(p.pet)
	_check(fire_beetle.attributes == [62,77,57,62,62,52] and fire_beetle.damage == 298 and fire_beetle.hit == 556 and fire_beetle.dodge == 239
		and fire_beetle.defense == 520,"Large stats add a level per full fifty to damage and dodge")
	p.pet_progress[p.pet].bond = 99
	p.bonus[3] = 5
	_check(p.pet_stats(p.pet).damage == fire_beetle.damage,"Owner charisma and intimacy affect care independently of attack")
	var trained := Pets.sheet("fire_beetle",p.pet_progress[p.pet],63)
	_check(trained.hit == 1113 and trained.dodge == 540,"Animal Training doubles hit before the truncated bonus")
	var record := Pets.individual("fire_beetle","Captured","gion","Jo","1",Pets.starter(false,49))
	_check(Pets.reward(record,545230 + 90) and record.level == 50 and record.xp == 0,"Drop leftover XP on gaining level 50")
	_check(not Pets.reward(record,73) and record.xp == 73,"Still count progress between upper levels")
	_check(Pets.reward(record,607730 - 73 + 1) and record.level == 51 and record.xp == 0,"Deduct previously earned XP")
	_check(Pets.reward(record,1000000000000) and record.level == 200 and record.xp == 0,"Level cap and spill")
	_check(not Pets.reward(record,1200000010) and record.xp == 1200000000 and Pets.valid(record),"Final progress bar stops at full")

func _experience() -> void:
	var mob := {"level":1,"species":"wood_rat","sealed":false,"fled":false}
	_check(Growth.battle_xp(1,1,[mob],1,7) == 326,"51 XP times 0.9 times 7 plus five")
	_check(Growth.battle_xp(1,1,[mob,mob],1,7) == 647,"Truncate per foe and add the minimum once")
	_check(Growth.battle_xp(1,1,[mob],2,1) == 45,"Discount each equipped pet")
	_check(Growth.battle_xp(1,1,[mob],1,7,25) == 406,"Gear applies after the pet share")
	_check(Growth.battle_xp(1,1,[mob],1,7,0,1.5) == 483,"Truncate personal multiplier before sharing")
	_check(Growth.battle_xp(1,1,[mob],1,7,0,1.0,true) == 397 and Growth.battle_xp(1,1,[mob],1,7,0,1.0,false,true) == 0,
		"Pet Patter and Pet Staff multipliers")
	_check(Growth.battle_xp(26,26,[mob],1,1) == 50 and Growth.battle_xp(27,27,[mob],1,1) == 48,"Level-gap penalty crosses one")
	_check(Growth.battle_xp(4,1,[mob],1,1) == 50 and Growth.battle_xp(5,1,[mob],1,1) == 5,"Stop mob credit above owner plus three")
	_check(Growth.battle_xp(1,1,[mob],1,0) == 0 and Growth.battle_xp(1,1,[mob,mob],1,1000000) == 3000005,"Explicit off and per-foe ceiling")
	var p := _owner("wood_rat")
	p.equipment.weapon = "weapon"
	p.affixes["@weapon"] = {"combat_xp":25}
	_check(p.pet_battle_xp(p.pet,[mob],1) == 291,"Read combat XP from worn gear")
	p.recruit("fire_beetle")
	var helper := p.roster[1]
	_check(p.pet_battle_xp(helper,[mob],1) == 0,"No XP on the bench")
	p.pet_progress[helper].bond = 60
	_check(p.set_pet_role(helper,"magic",false) and p.pet_battle_xp(helper,[mob],1) == 260
		and p.pet_battle_xp(p.pet,[mob],1) == 260,"Active support and combat pets use the same reduced share")
	mob.fled = true
	_check(Growth.battle_xp(1,1,[mob],1,7) == 165,"Half rate on flee")
	mob.sealed = true
	_check(Growth.battle_xp(1,1,[mob],1,7) == 5,"Skip sealed monsters")
	mob.fled = false
	mob.sealed = false
	mob.level = 90
	_check(Growth.battle_xp(1,1,[mob],1,1) == 1781,"High-level bonus absent at 90")
	mob.level = 91
	_check(Growth.battle_xp(1,1,[mob],1,1) == 2243,"Apply 1.25 to the variable term above 90")

func _pet_damage(power: int, element: float, rng: RandomNumberGenerator, con := 2) -> int:
	# Level-one Fire Beetles have 1 CON. Other targets here have 2 CON.
	return int(int(int(power * element) * 1.2) - (6 + 10 * con) * (rng.randi_range(1000,2000) * 0.0001))

func _strikes() -> void:
	var matchups := {"water_spider":["fire_beetle",1.5],"fire_beetle":["wood_rat",1.2],"wood_rat":["water_spider",1.2]}
	for id in matchups:
		var p := _owner(id)
		var stats := p.pet_stats(p.pet)
		for target in [id,matchups[id][0]]:
			var fight := Combat.new(p,target)
			fight.rng.seed = 13
			var rng := RandomNumberGenerator.new()
			rng.seed = 13
			_check(rng.randf() < .95,"Seed rolls a hit")
			var expected := _pet_damage(5 + stats.damage,1.0 if id == target else matchups[id][1],rng,1 if target=="fire_beetle" else 2)
			_check(fight.resolve("guard","attack") and fight.enemy_max - fight.enemy_hp == expected,"%s basic vs %s" % [id,target])
	var owner := _owner("wood_rat")
	var c := Combat.new(owner,"wood_rat")
	_check(not c.resolve("guard","pet:1041") and Data.PetActions.teach(owner,owner.pet,1041,"Modrey")=="","A trained move replaces generic pet actions")
	owner.mp = 14
	_check(not c.resolve("guard","pet:1041") and owner.mp == 14 and c.round_no == 1,"Reject unaffordable owner MP cost")
	owner.mp = 15
	c.rng.seed = 13
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	rng.randf()
	var expected := int(_pet_damage(13,1.0,rng) * 0.85) + int(_pet_damage(13,1.0,rng) * 0.85)
	_check(c.resolve("guard","pet:1041") and c.enemy_max - c.enemy_hp == expected and owner.mp == 0,"Two Combo hits cost 15 owner MP")
	_check(c.events[0].mp == 15 and c.events[1].mp == 0,"Mana updates at first impact")
	var pack := Combat.new(owner,"wood_rat",2)
	pack.enemy_hp = 1
	_set_species(pack.enemies[1],"earth_slime")
	pack.rng.seed = 13
	rng.seed = 13
	rng.randf()
	_check(pack.resolve("attack","attack") and not pack.living(0) and pack.enemies[1].maximum - pack.enemies[1].hp == _pet_damage(13,1.5,rng),
		"Retargeted strike uses the surviving foe's element")

func _defense() -> void:
	var p := _owner("wood_rat")
	var id := p.pet
	var c := Combat.new(p,"wood_rat")
	var hp := p.hp
	var health: int = c.pet_health[id]
	c.grant("hero","hidden",6)
	c.grant("foe0","sure_hit",6)
	c.rng.seed = 13
	_check(c.resolve("guard","guard") and p.hp == hp and c.pet_health[id] == health - 1,"Pet guard reduces direct damage before its own defense")
	_check(c.events[1].pet_hp == health and c.events[2].pet_hp == health-1,"Guard updates HP at enemy impact")
	_check(Combat.new(p,"fire_beetle").pet_health[id] == health-1,"Missing health persists between encounters")
	c.set_pet_hp(p,id,1)
	_check(c.resolve("guard","guard") and c.pet_health[id] == 1 and p.pet == "" and id in c.withdrawn,"Lethal damage withdraws the pet at one HP")
	_check(not c.resolve("call:"+id,"attack") and p.pet_stats(id).hp == 1,"Cannot call a withdrawn pet back into the same fight")

func _capture_roll(c: Combat, success: bool) -> void:
	var chance := c.capture_chance(0)
	for value in 100000:
		c.rng.seed = value
		if (c.rng.randf() < chance) == success:
			c.rng.seed = value
			return
	_check(false,"Find a deterministic capture roll")

func _capture_classes() -> void:
	var trader := _owner()
	trader.job = "Journeyman"
	trader.level = 10
	_check(trader.promote("Trader"),"Choose a different Journeyman path")
	var preview := Data.new(true)
	preview.legacy = true
	_check(preview.knows("ensnare"),"Skill preview can inspect Ensnare")
	for owner in [trader,preview]:
		var wild := Combat.new(owner,"fire_beetle")
		wild.enemy_hp = 1
		_check(wild.capture_chance(0) > 0 and wild.capture_chance(0) < 0.01,
			"Trader and preview can attempt a rare catch without the specialist bonus")
		_capture_roll(wild,true)
		_check(wild.resolve("seal") and owner.stones==4 and owner.roster.size()==1,"Capsules are items for every class")
	var beastlord := _beastmaster()
	beastlord.level = 60
	_check(beastlord.promote("Beastlord") and beastlord.knows("ensnare"),"Advanced class retains Ensnare")
	beastlord.add_stack("capsule_3")
	var allowed := Combat.new(beastlord,"fire_beetle")
	_check(allowed.capture_chance(0) >= 0.3,"A specialist can capture at full health")
	_capture_roll(allowed,true)
	_check(allowed.resolve("capsule_3") and beastlord.pet_species(beastlord.pet)=="fire_beetle" and beastlord.stones==5 and beastlord.bag_count("capsule_3")==0,"Advanced class can seal a full-health level 60 pet")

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
		_capture_roll(fight,true)
		_check(fight.resolve(order,"guard") and target.sealed and p.bag_count(item)==owned-1 and p.pet_stats(p.roster.back()).level==cap,"Catch spends exactly one "+item)
		_check(fight.events.any(func(event): return event.get("capsule")==item and event.effect=="seal"),"Match the successful capture effect to "+item)
		_check(p.stack_count(item) == Data.STACK_SIZE-1 and p.save_profile()==OK and p.load_profile(0) and p.bag_count(item)==owned-1,"Persist two stacks of "+item)
		var miss := Combat.new(p,"wood_rat")
		miss.enemy_hp = 1
		_capture_roll(miss,false)
		_check(miss.resolve(order,"guard") and not miss.enemies[0].sealed and p.bag_count(item)==owned-1,"Resisted catch keeps "+item)
		_check(miss.events.any(func(event): return event.get("capsule")==item and event.effect=="miss"),"Match the resisted effect to "+item)

func _pack() -> void:
	var p := _beastmaster("water_spider")
	p.recruit("wood_rat")
	var water_spider := p.pet
	var wood_rat := p.first_pet("wood_rat")
	var c := Combat.new(p,"fire_beetle",2)
	_set_species(c.enemies[1],"water_spider")
	c.enemy_hp = 1
	c.enemies[1].hp = 1
	c.grant("hero","sure_hit",3)
	c.grant("foe1","stun",3)
	_check(not c.resolve("seal","guard",0) and p.stones == 5,"Capture requires a single remaining enemy")
	_check(c.resolve("attack","guard") and not c.living(0) and p.pet_progress[water_spider].xp == 0,"No reward before pack clears")
	c.set_pet_hp(p,water_spider,4)
	var before := p.mp
	_check(c.resolve("call:"+wood_rat,"guard") and p.mp == before - 1,"Switch costs the new pet's level")
	c.rng.seed = 13
	_check(c.resolve("seal","guard",1) and c.outcome == "Sealed","Seal a duplicate to complete the encounter")
	var second: String = p.roster.back()
	_check(second != water_spider and p.pet_species(second) == "water_spider" and c.pet_health[second] == p.pet_stats(second).max_hp
		and p.pet_stats(second).level == 10,"New individual has a full health pool at capture level")
	_check(c.pet_health[water_spider] == 4 and p.pet_stats(water_spider).hp == 4,"Duplicate seal preserves prior HP")
	# Lv10 Fire Beetle gives floor(210 * .9 * 5) + 5 = 950. The sealed Water Spider has no share.
	_check(c.pet_xp == {wood_rat:950} and p.pet_stats(wood_rat).level == 3 and p.pet_stats(wood_rat).xp == 470,
		"Only the pet active at victory earns the defeated enemy's XP")
	for id in [water_spider,second]:
		_check(p.pet_progress[id].xp == 0 and p.pet_progress[id].bond_fraction == 0.0,p.pet_name(id) + " earns nothing on the bench")
	_check(not c.resolve("attack","attack") and p.pet_progress[wood_rat].xp == 470,"Finished combat cannot pay again")
	_check(Data.PetActions.teach(p,wood_rat,1041,"Modrey")=="","Prepare an unused move")
	var fresh := Combat.new(p,"fire_beetle")
	fresh.grant("hero","sure_hit",2)
	fresh.enemy_hp = 1
	before = p.mp
	_check(fresh.resolve("attack","pet:1041") and fresh.pet_xp.has(wood_rat) and p.mp == before,"Traveler finishing blow credits pet without charging unused move")

func _no_rewards() -> void:
	var p := _owner("fire_beetle")
	var before := p.pet_progress.duplicate(true)
	var c := Combat.new(p,"wood_rat")
	_check(not c.resolve("guard","pet:1041") and c.participants.is_empty(),"Invalid command gives no credit")
	c.grant("foe0","stun",3)
	_check(c.resolve("timeout") and c.participants.is_empty(),"Timeout skips both orders")
	_roll(c,c.escape_chance(),true)
	_check(c.resolve("flee","guard") and c.outcome == "Escaped" and c.pet_rewards.is_empty() and p.pet_progress == before,"Escape gives no pet rewards")
	p.hp = 1
	c = Combat.new(p,"wood_rat")
	c.grant("pet","hidden",2)
	c.grant("foe0","sure_hit",2)
	_check(c.resolve("guard","guard") and c.outcome == "Defeated" and p.pet_progress[p.pet].xp == 0
		and p.pet_progress[p.pet].bond == 29,"Defeat costs intimacy and grants no XP")
	c = Combat.new(_beastmaster(),"fire_beetle")
	c.enemy_hp = 1
	_capture_roll(c,true)
	_check(c.resolve("seal") and c.profile.pet_progress[c.profile.pet].xp == 5,"First combat pet gets only the end-of-battle minimum for a seal")

func _guests() -> void:
	var guest := _owner("fire_beetle")
	guest.pet_progress[guest.pet].seed = 219
	guest.reward_pet(guest.pet,144)
	var before := guest.pet_progress.duplicate(true)
	var c := Combat.new(_owner(),"wood_rat",1,[guest])
	c.enemy_hp = 100
	c.grant("foe0","stun",3)
	c.rng.seed = 13
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	rng.randf()
	var expected := _pet_damage(5 + guest.pet_stats(guest.pet).damage,1.2,rng)
	_check(c.resolve("guard") and c.events[2].actor == "buddy0" and c.events[1].vitals.foe0 - c.events[2].vitals.foe0 == expected,"Guest uses trained pet power")
	c.enemy_hp = 1
	_check(c.resolve("attack") and c.outcome == "Victory" and guest.pet_progress == before,"Guest progress stays untouched")
