extends SceneTree
## godot --headless --script res://tests/enemy_combat.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Stats = preload("res://scripts/enemy_stats.gd")
const Monster = preload("res://scripts/enemy_combat.gd")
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
	_actions()
	print("Enemy combat: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _encounters() -> void:
	var p := Data.new()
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
	var legacy := Combat.new(p,"fox",0,allies,0,rolls(0))
	check(legacy.enemies.size() in range(3,9) and legacy.enemies[0].level == 195,"Legacy pack bounds")
	var fixed := Combat.new(p,"wood_rat",8,[],5,rolls(13))
	check(fixed.enemies.size() == 8 and fixed.enemies[0].level == 200,"Authored group and cap")
	fixed.round_no = 2
	legacy.round_no = 2
	check(not fixed.wild_casts(0) and legacy.wild_casts(0),"Only magic-enabled templates can cast")
	legacy.grant("foe0","silenced",2)
	check(not legacy.wild_casts(0),"Silence cancels a wild spell")

func _attacks() -> void:
	# Raw damage before front row, status, defense and Vale HP conversion.
	for entry in [[50,96],[51,101],[100,241],[101,234],[200,1139]]:
		var e := Stats.sheet("wood_rat",entry[0])
		check(Monster.melee_power(e) == entry[1],"Wood Rat melee at %d" % entry[0])
	var p := Data.new()
	p.level = 200
	p.rest()
	var c := Combat.new(p,"light_bull",1,[],0,rolls(13))
	var bull := c.enemies[0]
	check(Monster.melee_power(bull) == 3770,"Light Bull raw damage")
	var defense: int = 5 + 2 * p.stats()[5]
	var roll := rolls(13).randi_range(1000,2000)
	var after_defense := int(4524 - defense * (roll * 0.0001))
	var hit := Monster.incoming(c,bull,p,"hero",false)
	check(hit == ceili(after_defense / 4.0) and hit < p.hp,"High-level conversion follows defense")
	c.rng.seed = 14
	check(c.resolve("timeout") and p.hp == p.max_hp() and c.events.back().effect == "miss","Enemy misses use actual hit rolls")

func _actions() -> void:
	var p := Data.new()
	p.level = 17
	p.growth[0] = 32
	p.rest()
	var c := Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var e := c.enemies[0]
	check(Combat.F.target_stats(e) == [16,26,24,19,19,21],"Wild stats reach the skill handlers")
	check(Combat.Physical.evasion(c,0) == 45 and e.dodge == 45,"Shared dodge rating")
	check(e.defense == 211 and e.hit == 137 and e.damage == 33,"Shared defense, hit and damage")
	check(c.resolve("attack") and c.enemy_hp == 141,"A normal attack uses the rat's defense")
	p = Data.new()
	p.job = "Diviner"
	p.level = 24
	p.specialization = "Mage"
	p.quest = "complete"
	p.growth[2] = 46
	p.equipment = p.starter_equipment()
	p.rest()
	c = Combat.new(p,"wood_rat",1,[],0,rolls(13))
	var mana := p.mp
	check(c.enemy_hp == 429 and c.resolve("cast:fireball"),"Fireball against a natural spawn")
	check(c.enemy_hp == 262 and p.mp == mana - 15,"Fireball applies Wood affinity and real spell resistance")
	check(c.seal_limit() == 214,"Seal threshold uses the new maximum")
