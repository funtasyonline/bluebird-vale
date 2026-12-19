extends SceneTree
## godot --headless --script res://tests/foe_physical.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Skills = preload("res://scripts/class_skills.gd")
const F = preload("res://scripts/foe_formulas.gd")
const Physical = preload("res://scripts/foe_physical.gd")
var failures := 0
var casts := 0

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error("FAIL: " + message)

func _initialize() -> void:
	_ratings()
	_basic_attack()
	_power()
	_targets()
	_effects()
	_costs()
	_catalog()
	print("FOE physical: %d public casts, %d failures" % [casts,failures])
	quit(1 if failures else 0)

func _traveler(testing := false) -> Data:
	var p := Data.new(testing)
	p.life.front=true
	p.level = 80
	p.hatched_species = "water_spider"
	p.recruit("water_spider")
	p.rest()
	return p

func _arena(p: Data, party := []) -> Combat:
	var c := Combat.new(p,"fire_beetle",8,party)
	c.rng.seed = 12
	for e in c.enemies:
		# A level 10 Fire Beetle has 10 CON. Keep offense and defense in sync.
		e.species = "fire_beetle"
		e.merge(Combat.EnemyStats.sheet("fire_beetle",10),true)
		e.hp = 100000000
		e.maximum = e.hp
	return c

func _ratings() -> void:
	var p := Data.new()
	p.life.front=true
	_check(Physical.rating(p) == 17 and Physical.hit_rating(p) == 42,"Untrained human soldier with 7 STR and 7 DEX")
	p.level = 60
	p.equipment.weapon = "weapon"
	var strength: int = p.stats()[0]
	var base := 15 + int(strength * (0.1 + strength / 25.0))
	p.specialization = "Axeman"
	_check(Physical.rating(p) == base + 49,"Axe damage bonus at rank 60")
	p.equipment.erase("weapon")
	p.specialization = ""
	p.job = "Journeyman"
	var untrained := Physical.rating(p)
	p.specialization = "Martial Artist"
	_check(Physical.rating(p) == untrained + 30,"Fist bonus when unarmed")
	p = _traveler(true)
	_check(Physical.rating(p,"Advanced Blade") - Physical.rating(p,"Fist") == 32,"Preview uses the correct weapon school")
	p.equipment.weapon = "weapon"
	p.pet_progress[p.pet].bond = 30
	p.pet_progress[p.pet].level = 81
	p.pet_progress[p.pet].attributes = [45,45,170,47,46,89]
	var hit := Physical.hit_rating(p,"Axe")
	base = Physical.rating(p,"Axe") - 66
	_check(p.set_pet_role(p.pet,"arms",false),"Assign bonded arms pet")
	_check(Physical.rating(p,"Axe") == base + int(base * 45 * 0.0028) + 94,"Pet STR scales base damage and INT scales training")
	_check(Physical.hit_rating(p,"Axe") == hit + int(hit * 45 * 0.002) + 1,"Pet DEX augments base and weapon hit")
	var c := _arena(p)
	c.grant("hero","counter",3)
	_check(Physical.damage(c,p,0,100) == 180,"Water arms pet against Fire, then front rank")

func _basic_attack() -> void:
	var p := Data.new()
	p.life.front=true
	p.level = 80
	p.growth[0] = 50 - p.stats()[0]
	p.rest()
	var c := _arena(p)
	var e := c.enemies[0]
	e.level = 101
	for foe in c.enemies: c.grant(foe.key,"stun",4)
	c.grant(e.key,"mirage",4)
	_check(c.resolve("attack") and e.hp == e.maximum and c.events[0].effect == "miss","Stun does not cancel Mirage")
	c.grant("hero","sure_hit",3)
	c.grant("hero","counter",3,2000)
	# STR 50 -> rating 120 -> normal attack 125 -> front 150 -> level 101 resistance 90.
	_check(c.resolve("attack") and e.maximum - e.hp == 90,"Sure Hit overrides Mirage with ordinary damage")
	c.grant("hero","crit_hit",3,5000)
	var before: int = e.hp
	_check(c.resolve("attack") and before - e.hp == 5090,"Crit Hit adds 5000 after level resistance")

func _power() -> void:
	var p := _traveler()
	var c := _arena(p)
	c.grant("hero","counter",3)
	# D = 99, rank 80, neutral element, first rank, Counter skips defense.
	var powers := {
		"impact":312,"rush":403,"charge":570,
		"windy_axe":187,"thunder_axe":312,"axe_rain":360,"axe_flash":624,"haymaker":748,
		"lightning_blade":204,"slashing_blade":300,"blade_wave":992,"air_blade":480,"phoenix":720,
		"flying_sword":249,"windy_sword":374,"quaker":600,"air_sword":816,"draco":960,
		"breaking_fist":240,"smashing_fist":240,"fist_bust":960,"fist_wave":720,"qi_fist":720,
		"cash":15282,"cash_flow":12342,"cash_rain":12342
	}
	for id in powers:
		_check(Physical._power(c,id,99,0,0) == powers[id],"Primary damage for " + id)
	_check(Physical._power(c,"draco",99,1,0) == 720 and Physical._power(c,"fist_wave",99,1,0) == 600,"Reduced secondary strikes")
	c.enemies[0].level = 101
	c.enemies[4].level = 101
	_check(Physical.damage(c,p,0,100) == 72 and Physical.damage(c,p,4,100) == 60,"Front row and level resistance")
	p.life.front=false
	_check(Physical.damage(c,p,0,100)==60 and Physical.damage(c,p,4,100)==48,"Back row takes the mixed and reduced multipliers")
	p.life.front=true
	_check(Physical.damage(c,p,4,100,"hero","haymaker") == 120,"Non-element damage uses the broader row test")
	_check(Physical.damage(c,p,0,100,"hero","qi_fist") == 120,"Qi Fist ignores level resistance")
	_check(Physical._power(c,"lightning_blade",99,0,0) == 122,"Lightning Blade multiplier follows resistance")
	c.grant("hero","crit_hit",3,5000)
	F.grant_factor(c,"hero","attack",3,2.0)
	F.grant_factor(c,"foe0","sundered",3,1.5)
	_check(Physical.damage(c,p,0,100) == 15216,"Flat critical damage precedes attack and sunder")
	F.grant_factor(c,"hero","weakened",3,2.0)
	_check(Physical.damage(c,p,0,100) == 3804,"Weakness overrides outgoing boost")
	c.statuses.clear()
	var roll := c.rng.randi_range(1000,2000)
	c.rng.seed = 12
	_check(Physical.damage(c,p,0,100) == int(72 - 106 * roll * 0.0001),"Defense subtraction with random roll")
	c.grant("hero","crit_hit",3,5000)
	_check(Physical.damage(c,p,0,1,"hero","qi_fist") == 1,"Qi Fist applies armor first and cannot crit on nonpositive damage")
	_check(Physical.damage(c,p,0,1,"hero","haymaker") == 5001,"Haymaker ignores armor and level resistance")
	F.grant_factor(c,"hero","blinded",2,1.25)
	_check(Physical.accuracy(c,"hero",17) == 21.25,"HitDecrease multiplies and preserves fractional hit")
	F.grant_factor(c,"hero","accuracy",2,1.6)
	_check(Physical.accuracy(c,"hero",17) == 34,"HitIncrease truncates only after multiplication")

func _targets() -> void:
	var c := _arena(_traveler())
	var state := c.rng.state
	var expected := {"quaker":[1,0,2,4,5,6],"air_sword":[1,0,2],"axe_rain":[1,0,2,3,5],"draco":[1,0,2,5]}
	for id in expected:
		_check(Combat.Techniques.enemy_targets(c,Skills.get_skill(id),1) == expected[id],"Selected target and footprint of " + id)
	_check(state == c.rng.state,"Formation previews do not change the next roll")
	for id in ["qi_fist","fist_wave","smashing_fist"]:
		var hits := Combat.Techniques.enemy_targets(c,Skills.get_skill(id),1)
		var count: int = {"qi_fist":6,"fist_wave":7,"smashing_fist":2}[id]
		_check(hits.size() == count and hits.front() == 1,"Target count and primary for " + id)
		for hit in hits: _check(hits.count(hit) == 1,"Distinct follow-ups for " + id)
	c.enemies[5].hp = 0
	_check(Physical.targets(c,Skills.get_skill("axe_rain"),1) == [1,0,2,3],"Skip empty seats in a formation")

func _effects() -> void:
	var c := _arena(_traveler())
	c.grant("foe0","mirage",3)
	Physical.strike(c,Skills.get_skill("axe_flash"),0,[0])
	_check(c.events[0].effect == "miss" and c.statuses.foe0.stun.turns in [2,3],"Axe Flash stuns even on a miss")
	Physical.strike(c,Skills.get_skill("impact"),0,[0])
	_check(F.factor(c,"foe0","exposed") == 1.2 and c.enemy_hp == c.enemy_max,"Impact exposes even on a miss")
	Physical.strike(c,Skills.get_skill("draco"),0,[0,1])
	_check(c.enemy_hp < c.enemy_max and c.events[-1].effect == "miss","Draco guarantees the first hit and checks its target's Mirage on follow-ups")
	c.grant("hero","sure_hit",3)
	Physical.strike(c,Skills.get_skill("charge"),1,[1])
	_check(c.status("foe1","off_balance") == 1 and F.factor(c,"foe1","exposed") == 0.8,"Charge applies its unusual evasion divisor")
	c.events.clear()
	Physical.strike(c,Skills.get_skill("quadruple_combo"),0,[0])
	_check(c.events.size() == 4 and c.events.all(func(e): return e.effect != "miss"),"Sure Hit overrides Mirage for all four strikes")
	c = _arena(_traveler(),[_traveler()])
	Physical.strike(c,Skills.get_skill("unleash"),-1,[1,2,3])
	_check(c.events.map(func(e): return e.actor) == ["hero","pet","buddy0"],"Each active pet takes an Unleash action")

func _costs() -> void:
	var p := _traveler()
	var c := _arena(p)
	p.gion_coins = 500
	c.grant("foe0","mirage",3)
	Physical.strike(c,Skills.get_skill("cash"),0,[0])
	_check(p.gion_coins == 500 and c.enemy_hp == c.enemy_max,"Cash misses are free")
	c.statuses.clear()
	Physical.strike(c,Skills.get_skill("cash"),0,[0])
	_check(p.gion_coins == 400 and c.enemy_hp < c.enemy_max,"Cash charges 100 coins once on a hit")
	p.pet_progress[p.pet].max_hp = 600
	c.set_pet_hp(p,p.pet,600)
	Physical.strike(c,Skills.get_skill("merge"),-1,[0,1,2])
	_check(c.pet_health[p.pet] == 100 and c.events[-1].pet_hp == 100 and p.pet_stats(p.pet).hp == 100,"Merge costs 500 pet HP once per cast")
	Physical.strike(c,Skills.get_skill("merge"),-1,[0])
	_check(c.pet_health[p.pet] == 1,"Merge keeps the pet alive")

func _catalog() -> void:
	for id in Physical.EFFECTS:
		var p := _traveler(true)
		p.mp = 0
		p.gion_coins = 0
		var c := _arena(p)
		var hp: int = c.pet_health[p.pet]
		var row := Skills.get_skill(id)
		var target := -1 if row.target == "all" else 1
		if not c.resolve("cast:" + id,"guard",target):
			_check(false,"Free preview for " + id)
			continue
		casts += 1
		_check(not c.events.is_empty() and c.events[0].get("skill_id","") == id and c.events[0].actor == "hero","A traveler event for " + id)
		if target != -1: _check(c.events[0].target == "foe1","Selected enemy receives first impact for " + id)
		# The pet can absorb damage on the enemy turn. Inspect the guard
		# snapshot after every skill impact and before the first attack.
		var guard := c.events.filter(func(e): return e.actor == "pet" and e.effect == "guard")
		_check(guard.size() == 1 and guard[0].hp == p.max_hp() and guard[0].pet_hp == hp
			and guard[0].mp == 0 and p.mp == 0 and p.gion_coins == 0,"No preview costs for " + id)
	_check(casts == 33,"All physical skills exercised")
