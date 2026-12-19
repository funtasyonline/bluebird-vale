extends SceneTree
## godot --headless --script res://tests/foe_spells.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Spells = preload("res://scripts/foe_spells.gd")
const F = preload("res://scripts/foe_formulas.gd")

# Spell handlers at INT 120 and school level 75, before wand, with no
# matching gear, faith or magic pet. The two HP spells bypass this step.
const BASES = {
	"holy_word":1170, "holy_blast":1800, "rain_of_grace":11295,
	"dimension_distortion":1170, "vampirism":835, "life_draw":9900,
	"super_burst":12795, "life_altar":0,
	"spiritual_blade":690, "spiritual_lance":870, "metal_crush":9665, "ares":0,
	"timber_strike":690, "priest_timber_strike":690, "forest_strike":1150,
	"giant_mallet":10420, "pontifex_giant_mallet":10815,
	"blizzard":526, "ice_spike":7220, "pontifex_ice_spike":10220, "ice_worm":11935,
	"fireball":267, "flame_hail":427, "inferno":1050, "blood_boil":7100,
	"hephaestus":10935, "meteor_blast":13285, "flame_blast":14660,
	"avalanche":254, "wrath_of_the_land":693, "rock_spike":9680, "atlas":12400
}
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_catalog()
	_damage()
	_modifiers()
	_row_cast()
	_special()
	_healing()
	print("FOE spells: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _player() -> Data:
	var p := Data.new(true)
	p.job = "Diviner"
	p.specialization = "Mage"
	p.level = 75
	p.growth[2] += 120 - p.stats()[2]
	p.rest()
	return p

func _fight(count := 1) -> Combat:
	var c := Combat.new(_player(),"metal_slug",count)
	for foe in c.enemies:
		foe.species = "metal_slug"
		foe.hp = 100000
		foe.maximum = foe.hp
		foe.level = 51
		foe.attributes = [8,8,100,8,40,8]
	return c

func _cast(c: Combat, id: String, hit := true) -> void:
	# Select a first roll on the requested side of the 95% hit cap.
	for n in 256:
		c.rng.seed = n
		if (c.rng.randf() < 0.95) == hit:
			c.rng.seed = n
			break
	var row := Data.Skills.get_skill(id)
	Spells.cast(c,row,0,[0])

func _catalog() -> void:
	var count := 0
	for row in Data.Skills.all().values():
		if row.effect not in Spells.EFFECTS: continue
		count += 1
		var c := _fight(6)
		c.rng.seed = 42
		var base := Spells.base_damage(row,F.school(c.profile,row),row.job)
		check(base == BASES.get(row.id,-1),"Base for %s was %d" % [row.id,base])
		var target := -1 if row.target == "all" else 1
		var hits := Combat.Techniques.enemy_targets(c,row,target)
		Combat.Techniques.cast(c,row,target)
		check(c.events.size() >= hits.size(),row.id + " must log every target")
		for i in mini(hits.size(),c.events.size()):
			check(c.events[i].target == c.enemies[hits[i]].key,row.id + " impact order")
		if row.id in ["rain_of_grace","pontifex_giant_mallet","meteor_blast","super_burst"]:
			check(hits.size() == 6,row.id + " must target both ranks")
	check(count == BASES.size(),"Missing damage spell or class variant")
	check(Data.Skills.get_skill("pontifex_giant_mallet").mp == 60,"Pontifex Giant Mallet cost")
	check(Data.Skills.get_skill("giant_mallet").mp == 70,"Archmage Giant Mallet cost")
	var timber := Data.Skills.get_skill("priest_timber_strike")
	var school := F.school(_player(),timber)
	check(Spells.base_damage(timber,school,"Pontifex") == 426,"Pontifex Timber Strike bypasses rank")
	school.b = F.pet_multiplier(200,true)
	school.q = F.pet_multiplier(200,true,0.0023)
	school.faith = 100000
	school.gear = 5
	check(Spells.base_damage(Data.Skills.get_skill("fireball"),school,"Mage") == 474,"Matching pet, gear and faith")
	check(Spells.base_damage(Data.Skills.get_skill("meteor_blast"),school,"Archmage") == 22185,"Advanced coefficient and faith")

func _damage() -> void:
	var c := _fight()
	check(Data.Skills.get_skill("fireball").mp == 15,"Fireball MP")
	check(Data.Skills.get_skill("blizzard").mp == 35,"Blizzard MP")
	# Worked example in docs/foe-formulas/skills.md, with zero resistance.
	c.profile.level = 24
	c.profile.growth[2] += 100 - c.profile.stats()[2]
	c.enemies[0].species = "light_bull"
	c.enemies[0].attributes = [8,8,0,8,0,8]
	c.enemies[0].level = 24
	_cast(c,"fireball")
	check(c.enemy_hp == 99819,"Neutral Fireball at INT 100 and rank 24 deals 181")
	_cast(c,"blizzard")
	check(c.enemy_hp == 99406,"Neutral Blizzard at INT 100 and rank 24 deals 413")
	c = _fight(2)
	# 267 + 1 wand, ×1.5, +40, −12%, −205 = 183.
	_cast(c,"fireball")
	check(c.enemy_hp == 99817 and c.events[0].effect == "fire","Fireball resistance before level penalty")
	c.enemies[0].species = "fire_beetle"
	# 526 + 1 wand, ×1.5, +79, −205, −12% = 584.
	_cast(c,"blizzard")
	check(c.enemy_hp == 99233 and c.events[1].effect == "magic","Blizzard level penalty before resistance")
	check(c.events[0].vitals.foe0 == 99817 and c.events[0].vitals.foe1 == 100000,"Earlier impact HP snapshot")
	_cast(c,"blizzard",false)
	check(c.enemy_hp == 99233 and c.events.back().effect == "miss","Miss has no damage")
	c = _fight()
	F.grant_factor(c,"hero","spell_power",4,1.25)
	F.grant_factor(c,"foe0","magic_defense",4,1.2)
	_cast(c,"fireball")
	check(100000 - c.enemy_hp == 233,"Spell attack then resistance, penalty and spell defense")
	c = _fight()
	c.enemies[0].level = 150
	_cast(c,"fireball")
	check(c.enemy_hp == 99999,"Successful spell has minimum damage 1")

func _modifiers() -> void:
	# SkillUtils.cs:275–317 applies Critical Hit to physical damage.
	# ScaledBattleUtils.cs:234–307 only rolls LUK for scaled battles.
	var c := _fight()
	c.grant("hero","crit_hit",3,5000)
	c.profile.growth[4] += 1000
	_cast(c,"fireball")
	check(100000 - c.enemy_hp == 183,"Ordinary magic ignores physical Critical Hit and caster LUK")
	F.grant_factor(c,"hero","spell_weakened",3,1.5)
	F.grant_factor(c,"foe0","spell_exposed",3,1.75)
	_cast(c,"fireball")
	# 442 / 1.5 -> 294, minus 12% -> 258, minus 205 -> 53, x 1.75 -> 92.
	check(99817 - c.enemy_hp == 92,"Spell attack penalty before resistance and exposure after")
	F.grant_factor(c,"hero","spell_power",3,1.25)
	F.grant_factor(c,"foe0","magic_defense",3,1.2)
	_cast(c,"fireball")
	check(99725 - c.enemy_hp == 233,"Positive spell effects take priority over simultaneous penalties")
	# HolyBlast.cs:165–173 first checks the primary target's defense
	# status, then uses each affected neighbor's own multiplier.
	var row := Data.Skills.get_skill("holy_blast")
	for stat in ["magic_defense","spell_exposed"]:
		c = _fight(2)
		F.grant_factor(c,"foe1",stat,4,2.0)
		c.rng.seed = 42
		Combat.Techniques.cast(c,row,0)
		check(c.enemies[1].hp == 98438,"A neutral primary ignores its neighbor's " + stat)
		F.grant_factor(c,"foe0",stat,4,1.25)
		c.rng.seed = 42
		Combat.Techniques.cast(c,row,0)
		check(98438 - c.enemies[1].hp == (781 if stat == "magic_defense" else 3124),"Holy Blast uses neighbor's multiplier for " + stat)

func _row_cast() -> void:
	for id in ["fireball","blizzard"]:
		var p := Data.new()
		p.job = "Diviner"
		p.specialization = "Mage"
		p.level = 24
		p.growth[2] += 100 - p.stats()[2]
		p.rest()
		var c := Combat.new(p,"light_bull",6)
		for e in c.enemies:
			e.species = "light_bull"
			e.hp = 1000
			e.maximum = 1000
			e.attributes = [1,1,0,1,0,1]
			c.grant(e.key,"stun",2)
		# The selected enemy resists and the other two in the rank take hits.
		c.enemies[1].attributes = [1,1,100000,1,0,1]
		c.rng.seed = 42
		var action: String = "cast:" + id
		var cost := 15 if id == "fireball" else 35
		p.mp = cost - 1
		check(not c.resolve(action,"",1) and p.mp == cost - 1,"Reject underfunded " + id)
		p.mp = cost
		check(c.resolve(action,"",1) and p.mp == 0,"One MP charge for the entire row of " + id)
		var amount := 181 if id == "fireball" else 413
		check(c.events[0].target == "foe1" and c.events[0].effect == "miss","Primary miss for " + id)
		check(c.events[1].vitals.foe0 == 1000 - amount and c.events[1].vitals.foe2 == 1000,"Second impact of " + id)
		check(c.events[2].vitals.foe2 == 1000 - amount and c.events[2].vitals.foe3 == 1000,"Final impact of " + id)
		for i in 3:
			check(c.events[i].get("skill_id") == id and c.events[i].mp == 0,"Animation metadata for " + id)

func _special() -> void:
	var c := _fight()
	c.enemy_hp = 11
	c.enemies[0].boss = true
	_cast(c,"ares")
	check(c.enemy_hp == 11,"Ares cannot knock out a boss")
	_cast(c,"life_altar")
	check(c.enemy_hp == 6,"Normal boss loses half remaining HP rounded down")
	c.enemies[0].scaled = true
	_cast(c,"life_altar")
	check(c.enemy_hp == 5,"Scaled target takes one damage from Life Altar")
	c = _fight()
	_cast(c,"ares",false)
	check(c.enemy_hp == 100000,"Ares can miss")
	_cast(c,"ares")
	check(c.enemy_hp == 0,"Ares knocks out a normal enemy on hit")
	c = _fight()
	_cast(c,"flame_blast",false)
	check(c.status("foe0","sundered") == 0,"Missed Flame Blast leaves no effect")
	_cast(c,"flame_blast")
	check(is_equal_approx(F.factor(c,"foe0","sundered"),2.94),"Flame Blast physical vulnerability")
	check(c.statuses.foe0.sundered.turns in [5,6,7],"Flame Blast duration")
	c.statuses.foe0.sundered.turns = 2
	_cast(c,"flame_blast")
	check(c.statuses.foe0.sundered.turns == 2,"Flame Blast does not refresh vulnerability")

func _healing() -> void:
	var c := _fight()
	c.profile.hp = 1
	c.enemy_hp = 2
	_cast(c,"vampirism")
	check(c.profile.hp > 2,"Vampirism uses rolled damage before overkill is capped")
	c = _fight()
	c.profile.hp = 1
	_cast(c,"vampirism",false)
	check(c.profile.hp == 1,"Vampirism grants no healing on miss")
	_cast(c,"life_draw",false)
	check(c.profile.hp == 2,"Life Draw has a one-point floor even on a miss")
	var p := _player()
	p.legacy = true
	p.recruit("water_spider")
	c = Combat.new(p,"fire_beetle",1,[_player(),_player()])
	c.enemies[0].attributes = [8,8,100,8,40,8]
	# Each living member can recover up to the cap even on the lowest roll.
	p.base_hp = 2400
	c.party[0].base_hp = 2400
	p.hp = 1
	c.party[0].hp = 1
	c.party[1].hp = 0
	c.set_pet_hp(p,p.pet,1)
	var ally := c.party[0]
	ally.legacy = true
	check(ally.recruit("wood_rat"),"Give the ally a combat pet")
	c.set_pet_hp(ally,ally.pet,1)
	_cast(c,"rain_of_grace",false)
	check(p.hp == p.max_hp() and c.party[0].hp == c.party[0].max_hp(),"Rain of Grace heals even on misses")
	check(c.party[1].hp == 0 and c.pet_health[p.pet] == c.pet_sheets[p.pet].max_hp,"Rain heals living combat pets without reviving")
	check(p.pet_stats(p.pet).hp == c.pet_health[p.pet] and ally.pet_stats(ally.pet).hp == ally.pet_stats(ally.pet).max_hp,
		"Rain persists both the hero's and companion's combat pet healing")
