extends SceneTree
## godot --headless --script res://tests/foe_formulas.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const F = preload("res://scripts/foe_formulas.gd")
const Skills = preload("res://scripts/class_skills.gd")
var checks := 0
var failures := 0

func _check(value: bool, description: String) -> void:
	checks += 1
	if value: return
	failures += 1
	push_error("FAIL: " + description)

func _player(job: String, path: String, level: int) -> Data:
	var p := Data.new()
	p.job = job
	p.specialization = path
	p.level = level
	p.advanced = level >= 60
	p.legacy = true
	p.rest()
	return p

func _ratings() -> void:
	for pair in [["Fire","Metal"],["Metal","Wood"],["Wood","Earth"],["Earth","Water"],["Water","Fire"]]:
		_check(F.element(pair[0],pair[1]) == 1.5,"Primary advantage " + pair[0])
		_check(F.element(pair[1],pair[0]) == 0.5,"Primary resistance " + pair[1])
	_check(F.element("Light","Dark") == 1.5 and F.element("Dark","Light") == 1.5,"Light and Dark")
	_check(F.element("Wood","Water") == 1.2 and F.element("Water","Wood") == 0.8,"Secondary cycle")
	_check(F.element("Earth","Earth") == 1.0 and F.element("","Wood") == 1.0,"Neutral matchups")
	var p := _player("Diviner","Mage",24)
	p.growth[2] += 100 - p.stats()[2]
	var e := {"attributes":[10,8,35,15,40,20],"hp":10}
	_check(F.magic_hit(p,e) == 0.95,"Ordinary spell hit cap")
	_check(is_equal_approx(F.effect_hit(p,e),21.2 / 28.1),"School and INT against target INT and LUK")
	_check(is_equal_approx(F.resistance(100,e),41.0 / 540.0),"Raw resistance before handler cap")
	_check(is_equal_approx(F.physical_hit(50,50),0.69),"Melee accuracy")
	_check(is_equal_approx(F.physical_hit(0.5,2),0.276),"Sub-unit accuracy survives blinding")
	_check(is_equal_approx(F.physical_hit(1,0.5),0.92),"Sub-unit evasion survives exposure")
	_check(F.physical_hit(1,1000) == 0.05 and F.physical_hit(1000,1) == 0.95,"Melee hit limits")
	_check(F.pet_multiplier(100,false) == 1.25 and F.pet_multiplier(100,true) == 1.265625,"Matching magic pet")
	_check(F.wand_bonus(p,200) == 1,"Empty weapon slot")
	p.equipment.weapon = "willow_staff"
	_check(F.wand_bonus(p,200) == 10,"Neutral equip-level weapon")
	_check(F.tunneling(p,[e]) == 0.95,"Tunneling normal cap")
	p.growth[1] += 200 - p.stats()[1]
	_check(F.tunneling(p,[e]) == 1.0,"200 DEX guarantees escape")
	var novice := _player("Diviner","Mage",10)
	novice.race = "Dwarf"
	novice.feminine = false
	novice.random_growth.fill(0)
	novice.mastery_seed = 1
	var bull := {"species":"light_bull","level":1}
	_check(is_equal_approx(F.effect_hit(novice,bull),0.65 / 0.84),"INT 3 and rank 1 against a level-one cow")

func _resources() -> void:
	var p := _player("Diviner","Mage",30)
	for balance in [14,15,29,30,50]:
		p.rest()
		p.mp = balance
		var fight := Combat.new(p,"fox")
		fight.rng.seed = 13
		var cast := fight.resolve("cast:whirlpool")
		var price := 0 if balance < 15 else (15 if balance < 30 else 30)
		_check(cast == (balance >= 15) and p.mp == balance - price,"Mage Whirlpool at %d MP" % balance)
	p.specialization = "Priest"
	p.rest()
	p.mp = 50
	var priest := Combat.new(p,"fox")
	priest.rng.seed = 13
	_check(priest.resolve("cast:priest_whirlpool") and p.mp == 35,"Priest Whirlpool pays once")
	var recovery := Skills.get_skill("recovery")
	_check(Skills.mana(p,recovery) == 10 and Skills.mana(p,recovery,true) == 20,"Field and battle Recovery differ")
	p = _player("Journeyman","Martial Artist",65)
	for pair in [["acceleration",10],["breaking_fist",20],["fist_bust",50]]:
		p.rest()
		var fight := Combat.new(p,"fox")
		fight.rng.seed = 13
		var action: String = "cast:" + pair[0]
		var price: int = pair[1]
		p.mp = price - 1
		_check(not fight.resolve(action) and p.mp == price-1 and fight.events.is_empty(),"No partial charge for " + action)
		p.mp = price
		_check(fight.resolve(action) and p.mp == 0,"Full cost for " + action)
	var impact := Skills.get_skill("god_of_beast_impact")
	for amount in [1,100,250,251,310]:
		p.hp = amount
		_check(Skills.health(p,impact) == mini(250,amount-1),"Impact HP floor at %d HP" % amount)
	_check(F.prayer_tick(90,88) == 26 and F.prayer_tick(90,100) == 30,"Prayer endpoints truncate per tick")
	_check(F.prayer_tick(90,88,2) == 28,"Prayer gear bonus after truncation")
	_check(F.bargain(20,45,true) == 17 and F.bargain(20,45,false) == 13,"Trader rank 45")
	_check(F.picking_rate(50,10) == 85 and F.picking_rate(200,10) == 35,"Picking step count and cap")
	_check(F.looting_chance(0.5,20,50) == 0.5 and F.looting_chance(0.5,500,200) == 1.0,"Looting floor and cap")

func _effects() -> void:
	var p := _player("Journeyman","Beastmaster",30)
	p.growth[3] += 20 - p.stats()[3]
	var c := Combat.new(p,"fox")
	var e := c.enemies[0]
	e.attributes = [8,10,10,20,6,5]
	e.maximum = 100
	e.hp = 25
	_check(is_equal_approx(c.capture_chance(0),0.45),"Beast Lore and minimum CHA contribution")
	c.grant("foe0","snared",3,90)
	_check(is_equal_approx(c.capture_chance(0),0.7125),"Entrap uses one tenth target CHA")
	c.grant("foe0","tamed",3)
	_check(is_equal_approx(c.capture_chance(0),0.95),"Tame adds a quarter before multiplication")
	p = _player("Soldier","Bladesman",70)
	# Compare matching rolls against a resistant foe. Stay above the
	# minimum hit and allow time for three status ticks under retaliation.
	p.growth[0] += 100
	p.growth[5] += 500
	p.rest()
	c = Combat.new(p,"fox")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	_check(c.resolve("attack") and c.enemy_hp < 99_999,"Ordinary hit above the damage floor")
	var ordinary := 100_000 - c.enemy_hp
	p.rest()
	c = Combat.new(p,"fox")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	var mana := p.mp
	_check(c.resolve("cast:crit_hit") and p.mp == mana-50 and c.status("hero","crit_hit") == 5000,"Critical Hit grants flat damage")
	var before := c.enemy_hp
	c.rng.seed = 13
	_check(c.resolve("attack") and before - c.enemy_hp == ordinary + 5000,"Critical bonus follows level resistance")
	_check(c.resolve("guard") and c.round_no == 4 and not c.status("hero","crit_hit"),"Critical Hit expires on tick three")
	p = _player("Diviner","Priest",65)
	c = Combat.new(p,"fox")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	var health := p.hp
	c.grant("hero","thorns",4,1234)
	c.resolve("guard")
	_check(c.enemy_hp == 98_766 and p.hp == health,"Flame Shield replaces incoming melee damage")
	c.resolve("guard")
	_check(c.enemy_hp == 98_766 and p.hp < health,"Flame Shield leaves spells alone")

func _initialize() -> void:
	_ratings()
	_resources()
	_effects()
	print("Shared FOE formulas · %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
