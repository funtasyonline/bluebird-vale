extends SceneTree
## godot --headless --script res://tests/enemy_combat.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Stats = preload("res://scripts/enemy_stats.gd")
const Monster = preload("res://scripts/enemy_combat.gd")
const F = preload("res://scripts/foe_formulas.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func rolls(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

func _initialize() -> void:
	_encounters()
	_attacks()
	_modifiers()
	_defend()
	_armor()
	_actions()
	_targeting()
	print("Enemy combat: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _encounters() -> void:
	var p := Data.new()
	p.area = "gion"
	var allies := [Data.new(),Data.new()]
	for level in [1,3,24,81,195,999]:
		p.level = level
		var first := clampi(level - 2,1,193)
		var sizes := {}
		var levels := {}
		var species := {}
		for i in 64:
			var c := Combat.new(p,"wood_rat",0,allies,0,rolls(i))
			var ritual := Combat.new(p,"wood_rat",0,[],5,rolls(i))
			sizes[c.enemies.size()] = true
			check(c.species == "wood_rat" and c.enemies.size() == ritual.enemies.size(),"Gion pack ignores party size")
			for e in c.enemies:
				var raised := ritual.enemies[e.id]
				check(raised.level == e.level + 5 and raised.species == e.species,"Ritual raises the rolled template")
				check(raised.maximum == Stats.max_hp(raised.level,raised.attributes[5]),"Ritual recalculates HP")
				check(e.maximum == Stats.sheet(e.species,e.level).maximum and e.hp == e.maximum,"Sprite scale cannot affect HP")
				levels[e.level] = true
				species[e.species] = true
		check(sizes.size() == 2 and sizes.has(1) and sizes.has(2),"One or two Gion opponents")
		check(levels.size() == 3 and levels.has(first) and levels.has(first+1) and levels.has(first+2),"Gion band for level %d" % level)
		check(species.size() == 7 and species.has_all(Data.PetStats.GION),"All seven species can appear")
	p.area = "village"
	var village := Combat.new(p,"fire_beetle",0,allies,0,rolls(0))
	check(village.enemies.size() in range(3,9) and village.enemies[0].level == 195,"Village pack bounds")
	for foe in village.enemies:
		check(foe.species in Data.PetStats.VALE,"Village encounters draw from the local pool")
	var fixed := Combat.new(p,"wood_rat",8,[],5,rolls(13))
	check(fixed.enemies.size() == 8 and fixed.enemies[0].level == 200,"Authored group and cap")
	fixed.round_no = 2
	var caster := Combat.new(p,"metal_rat")
	caster.round_no = 2
	check(not fixed.wild_casts(0) and caster.wild_casts(0),"Only magic-enabled templates can cast")
	caster.grant("foe0","silenced",2)
	check(not caster.wild_casts(0),"Silence cancels a wild spell")

func _attacks() -> void:
	# Raw damage before front row, status and defense.
	for entry in [[50,96],[51,101],[100,241],[101,234],[200,1139]]:
		var e := Stats.sheet("wood_rat",entry[0])
		check(Monster.melee_power(e) == entry[1],"Wood Rat melee at %d" % entry[0])
	var p := Data.new()
	p.life.front=true
	p.level = 200
	p.rest()
	var c := Combat.new(p,"light_bull",1,[],0,rolls(13))
	var bull := c.enemies[0]
	check(Monster.melee_power(bull) == 3770,"Light Bull raw damage")
	var defense: int = 5 + 2 * p.stats()[5]
	var roll := rolls(13).randi_range(1000,2000)
	var after_defense := int(4524 - defense * (roll * 0.0001))
	var hit := Monster.incoming(c,bull,p,"hero",false)
	check(hit == after_defense and hit < p.hp,"Level 200 HP supports full damage after defense")
	c.rng.seed = 14
	check(c.resolve("timeout") and p.hp == p.max_hp() and c.events.back().effect == "miss","Enemy misses use actual hit rolls")

func _defend() -> void:
	var p := Data.new()
	p.life.front=true
	p.level = 30
	p.rest()
	var c := Combat.new(p,"wood_rat")
	var e := c.enemies[0]
	e.damage = 95
	c.grant(e.key,"sure_hit",3)
	c.grant(e.key,"counter",3)
	var hp := p.hp
	check(c.resolve("guard") and hp-p.hp == 60,"Defend halves the front-row hit of 120")
	check(not c.status("hero","defend"),"Defend expires after one round")
	hp = p.hp
	check(c.resolve("timeout") and hp-p.hp == 120,"The next round takes the full hit")

func _modifiers() -> void:
	var p := Data.new()
	p.life.front=true
	p.growth[1] = 7 - p.stats()[1]
	p.growth[4] = 5 - p.stats()[4]
	var c := Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var e := c.enemies[0]
	F.grant_factor(c,"hero","exposed",2,1.2)
	check(is_equal_approx(Monster.evasion(c,p,"hero"),17.0 / 1.2),"Evasion decrease preserves fractions")
	c.grant("hero","counter",2,2000)
	F.grant_factor(c,"hero","evasion",2,1.5)
	check(Monster.evasion(c,p,"hero") == 2521,"Counter precedes both evasion effects and truncation")
	c.statuses.clear()
	e.damage = 95
	c.grant(e.key,"crit_hit",2,5000)
	F.grant_factor(c,e.key,"attack",2,1.6)
	F.grant_factor(c,"hero","defense",2,1.3)
	c.grant("hero","defend",1)
	F.grant_factor(c,"hero","sundered",2,1.6)
	# 100 -> front 120 -> crit 5120 -> 8192 -> 6301 -> 3150 -> 5040.
	var roll := rolls(13).randi_range(1000,2000)
	var expected := int(5040 - (5 + 2 * p.stats()[5]) * (roll * 0.0001))
	check(Monster.incoming(c,e,p,"hero",false) == expected,"Enemy melee applies physical effects before defense")
	F.grant_factor(c,e.key,"weakened",2,1.7)
	c.grant(e.key,"counter",2,2000)
	var state := c.rng.state
	check(Monster.incoming(c,e,p,"hero",false) == 1852,"Weakness overrides attack and Counter skips armor")
	check(c.rng.state == state,"Bypassing defense consumes no roll")
	c.statuses.clear()
	p.growth[2] = 20 - p.stats()[2]
	e.attributes[2] = 20
	F.grant_factor(c,e.key,"spell_power",2,1.5)
	F.grant_factor(c,"hero","spell_exposed",2,1.5)
	# 46 -> 69 -> resistance capped at 12% -> 60 -> 90.
	check(Monster.incoming(c,e,p,"hero",true) == 90,"Wild spell modifiers surround resistance")

func _armor() -> void:
	var p := Data.new()
	p.hatched_species = "water_spider"
	p.recruit("water_spider")
	p.pet_progress[p.pet].bond = 50
	p.pet_progress[p.pet].attributes = [40,40,40,40,40,116]
	p.equipment.chest = "chest"
	p.growth[5] = 25 - p.stats()[5]
	check(p.set_pet_role(p.pet,"armor",false),"Equip the armor pet without saving")
	# UserInfo.cs:3628 evaluates 50 * (116 * 0.5 / 100) just below 29.
	check(Monster.defense_rating(p) == 78,"Armor pet bonus preserves source multiplication order")

func _actions() -> void:
	var p := Data.new()
	p.life.front=true
	p.level = 17
	# Preserve the reference attacker's STR and DEX across growth rolls.
	p.growth[0] = 49 - p.stats()[0]
	p.growth[1] = 13 - p.stats()[1]
	p.rest()
	var c := Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var e := c.enemies[0]
	check(Combat.F.target_stats(e) == [16,26,24,19,19,21],"Wild stats reach the skill handlers")
	check(Combat.Physical.evasion(c,0) == 45 and e.dodge == 45,"Shared dodge rating")
	check(e.defense == 211 and e.hit == 137 and e.damage == 33,"Shared defense, hit and damage")
	check(c.resolve("attack") and c.enemy_hp == 371 - 115,"A normal attack uses the rat's defense")
	p = Data.new()
	p.job = "Diviner"
	p.level = 24
	p.specialization = "Mage"
	p.quest = "complete"
	p.growth[2] = 64 - p.stats()[2] # INT before equipping the staff.
	p.equipment = p.starter_equipment()
	p.rest()
	c = Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var mana := p.mp
	check(c.enemy_hp == 622 and c.resolve("cast:fireball"),"Fireball against a natural spawn")
	check(c.enemy_hp == 622 - 167 and p.mp == mana - 15,"Fireball applies Wood affinity and real spell resistance")
	var healthy := c.capture_chance(0)
	c.enemy_hp = 1
	check(c.capture_chance(0) > 1.99 * healthy,"Capture uses the new maximum in the health fraction")

func _targeting() -> void:
	var p := Data.new()
	p.legacy = true
	p.recruit("wood_rat")
	p.rest()
	var c := Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var e := c.enemies[0]
	var before: int = e.hp
	c.grant(e.key,"fooled",1)
	c.grant(e.key,"poison",2,3)
	c.grant(e.key,"bribed",4)
	check(c.resolve("guard","guard") and e.hp == before and c.status(e.key,"fooled")==0,"Only Fool expires on a fooled turn")
	check(c.statuses[e.key].bribed.turns==4 and c.statuses[e.key].poison.turns==2,"Fool suspends other effect timers")
	check(c.resolve("guard","guard") and e.hp==before-3 and c.events.any(func(event): return event.actor=="foe0" and event.target=="pet"),"Bribe leaves pet targetable")
	c.grant("pet","hidden",-1)
	check(c.resolve("guard","guard") and c.events.any(func(event): return event.actor=="foe0" and event.target=="hero"),"Bribe cannot prevent an attack when the briber is the only visible target")
	var spell := Combat.new(p,"fire_beetle")
	var fire_beetle := spell.enemies[0]
	var sheet := p.pet_stats(p.pet)
	var base := int((6 + 2 * fire_beetle.attributes[2]) * F.element("Fire","Wood"))
	var loss := int(base - base * minf(0.12,F.resistance(fire_beetle.attributes[2],sheet)))
	spell._hit_pet(fire_beetle,p,"pet",true)
	check(spell.pet_hp(p) == sheet.hp - loss,"Fire damage against a Wood pet uses its own element and resistance")
	for seed_value in [13,14]:
		c = Combat.new(p,"fire_beetle",2,[],0,rolls(1))
		c.rng.seed = seed_value
		c.grant("foe0","treachery",10)
		c.grant("foe1","stun",1)
		c.resolve("guard","guard")
		check((c.events[2].target=="foe1") == (seed_value==13),"Treachery tests both sides of the 65% roll")
	c = Combat.new(p,"wood_rat",2)
	var dex: int = p.stats()[1]
	for foe in c.enemies: foe.attributes[1] = dex
	check(c.escape_chance()==55,"Even DEX gives 55% escape")
	for foe in c.enemies: foe.attributes[1] = 1
	check(c.escape_chance()==98,"Escape is capped at 98%")
