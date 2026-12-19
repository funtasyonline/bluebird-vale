extends SceneTree
## godot --headless --script res://tests/foe_effects.gd
const Combat = preload("res://scripts/combat.gd")
const Data = preload("res://scripts/profile.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Effects = preload("res://scripts/foe_effects.gd")
const F = preload("res://scripts/foe_formulas.gd")
var failures := 0

func _initialize() -> void:
	_healing()
	_support()
	_spell_penalties()
	_hindrances()
	print("FOE healing and status effects, %d failures" % failures)
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func _member() -> Data:
	var p := Data.new()
	p.job = "Diviner"
	p.specialization = "Priest"
	p.level = 75
	p.random_growth.fill(0)
	p.bonus[2] = 100 - p.stats()[2]
	p.base_hp = 20000 # Enough HP to measure uncapped heals.
	p.hatched_species = "water_spider"
	p.recruit("water_spider")
	p.rest()
	p.hp = 1
	return p

func _fight() -> Combat:
	var c := Combat.new(_member(),"fire_beetle",2,[_member(),_member()])
	c.party[1].hp = 0
	for e in c.enemies:
		e.attributes = [2,3,4,5,6,7]
		e.hp = 100000
		e.maximum = e.hp
	return c

func _cast(c: Combat, id: String, target := -1) -> void:
	c.rng.seed = 24
	c.events.clear()
	c.Techniques.cast(c,Skills.get_skill(id),target)
	_check(not c.events.is_empty() and c.events[0].actor == "hero",id + " produced an event")

func _healing() -> void:
	var c := _fight()
	var p := c.profile
	# Before combat variance, then deterministic field use.
	var expected := {
		"lesser_healing_force":[322,322],"healing_force":[315,495],
		"greater_healing_force":[990,990],"qi_heal":[5900,5900],"qi_flow":[5900,5900],
		"recovery":[335,335],"healing_spring":[217,195],"holy_glow":[630,630],
		"miracle":[5700,5700],"cherubic_chorus":[5100,5100]
	}
	for id in Data.Profession.HEALS:
		_check(Effects.healing(p,id) == expected[id][0],id + " battle base")
		_check(Effects.healing(p,id,true) == expected[id][1],id + " field base")
	_cast(c,"holy_glow",-3)
	_check(c.party[0].hp == 568 and p.hp == 1,"Holy Glow adds a fixed negative ten percent")
	_cast(c,"cherubic_chorus")
	_check(p.hp == 4591 and c.party[0].hp == 5158 and c.party[1].hp == 0,"Chorus heals only living travelers")
	_cast(c,"revive",-4)
	_check(c.party[1].hp in range(338,751),"Revive rolls from -10% to +100%")
	c.party[1].hp = 0
	_cast(c,"angels_call",-4)
	_check(c.party[1].hp == c.party[1].max_hp(),"Angel's Call restores all HP")
	c.party[0].hp = 0
	c.party[1].hp = 0
	_cast(c,"holy_star")
	_check(c.events.size() == 2 and c.party[0].hp >= 3900 and c.party[1].hp >= 3900 and p.hp == 4591,"Holy Star revives only fallen allies")
	var water_spider := p.pet
	p.pet_progress[water_spider].bond = 100
	_check(p.set_pet_role(water_spider,"magic",false),"Assign magic pet")
	var pet_int: int = p.pet_stats(water_spider).attributes[2]
	var b := F.pet_multiplier(pet_int,F.Pets.SPECIES.water_spider.element == "Light")
	_check(Effects.healing(p,"recovery") == int(335 * b),"Recovery boosts the full combat base")
	_check(Effects.healing(p,"recovery",true) == int(305 + 30 * b),"Recovery boosts just the field skill term")

func _support() -> void:
	for id in ["hide","invisibility"]:
		var solo := Combat.new(_member(),"fire_beetle")
		solo.profile.pet = ""
		_cast(solo,id)
		_check(solo.outcome == "Escaped" and solo.battle_mana(Skills.get_skill(id)) == 0,id + " escapes without spending MP when alone")
	var c := _fight()
	_cast(c,"protection",-2)
	_check(c.events[0].effect == "miss" and c.events[0].target == "hero" and not c.status("hero","protected"),"Self-protection fails visibly")
	_cast(c,"protection",-3)
	_check(c.statuses.ally0.protected.turns in range(6,10),"Protection duration")
	_cast(c,"fury")
	_check(is_equal_approx(F.factor(c,"hero","defense"),3.2) and is_equal_approx(F.factor(c,"hero","attack"),3.2),"Fury grants two multipliers")
	_cast(c,"fury")
	_check(c.events[0].effect == "miss","Duplicate effects do not stack")
	_cast(c,"morale")
	_check(not c.status("hero","morale") and c.status("ally0","morale") and not c.status("pet","morale"),"Morale cannot stack with Fury or affect pets")
	_cast(c,"counter")
	_cast(c,"crit_hit")
	_check(c.status("hero","crit_hit") == 5000 and c.status("hero","counter") == 2000,"Flat bonuses")
	_cast(c,"primal")
	_check(is_equal_approx(F.factor(c,"pet","evasion"),2.57) and is_equal_approx(F.factor(c,"buddy0","accuracy"),2.57) and not c.status("buddy1","accuracy"),"Primal targets active pets using trainer grade 2")
	_cast(c,"strengthen")
	_check(c.status("pet","attack") and F.factor(c,"pet","attack") == 1.0,"Strengthen retains FOE's cap")
	_cast(c,"companion",-3)
	_check(c.events[0].target == "buddy0" and c.events[0].effect == "miss","Single-pet targeting respects existing buffs")
	_cast(c,"regen_party")
	_check(c.status("hero","regen") == 2075 and c.status("ally0","regen") == 2075,"Regeneration is flat HP")
	c._tick_effects()
	_check(c.profile.hp == 2076 and c.party[0].hp == 2076 and c.party[1].hp == 0,"Regeneration tick")
	c.grant("hero","poison",2,123)
	c.grant("foe1","poison",2,123)
	_cast(c,"guardianship",-2)
	_check(not c.status("hero","poison") and c.status("hero","regen") and c.status("foe1","poison"),"Guardianship only cures the target")
	_cast(c,"dryads_blessing",1)
	_check(c.statuses.is_empty(),"Dryad's Blessing clears both sides")
	c.grant("ally0","weakened",3)
	_cast(c,"burning_blade",-3)
	_check(not c.status("ally0","weakened") and not c.status("ally0","attack"),"First opposite buff cancels")
	_cast(c,"burning_blade",-3)
	_check(is_equal_approx(F.factor(c,"ally0","attack"),1.88),"Second buff applies")
	_cast(c,"wooden_skin",-2)
	_cast(c,"pontifex_wooden_skin",-3)
	_check(F.factor(c,"hero","defense") == 50 and F.factor(c,"ally0","defense") == 30,"Class-specific Wooden Skin caps")

func _spell_penalties() -> void:
	var c := _fight()
	for key in ["hero","ally0"]:
		F.grant_factor(c,key,"spell_weakened",4,1.5)
		F.grant_factor(c,key,"spell_exposed",4,1.75)
	_cast(c,"guardianship",-2)
	_check(not c.status("hero","spell_weakened") and not c.status("hero","spell_exposed"),"Guardianship removes spell penalties")
	_check(c.status("ally0","spell_weakened") and c.status("ally0","spell_exposed"),"Guardianship leaves other travelers alone")
	_cast(c,"force_of_nature",-3)
	_check(not c.status("ally0","spell_weakened") and not c.status("ally0","spell_power"),"Force of Nature first restores neutral spell power")
	_cast(c,"force_of_nature",-3)
	_check(is_equal_approx(F.factor(c,"ally0","spell_power"),2.06),"Force of Nature applies on a second cast")
	_cast(c,"wave_armor",-3)
	_check(not c.status("ally0","spell_exposed") and not c.status("ally0","magic_defense"),"Wave Armor clears exposure before adding defense")
	F.grant_factor(c,"hero","spell_exposed",4,1.75)
	_cast(c,"spellsbane")
	_check(not c.status("hero","spell_exposed") and not c.status("hero","magic_defense"),"Spellsbane cancels exposure")
	_check(is_equal_approx(F.factor(c,"ally0","magic_defense"),3.0475),"Spellsbane protects the unaffected ally")

func _hindrances() -> void:
	var c := _fight()
	_cast(c,"tame",0)
	_cast(c,"entrap",0)
	_check(c.status("foe0","snared") == 90 and c.statuses.foe0.stun.turns == 3 and not c.status("foe0","tamed"),"Entrap affects capture, Tame applies a three-turn stun")
	_cast(c,"curse",1)
	_check(is_equal_approx(F.factor(c,"foe1","weakened"),2.275) and is_equal_approx(F.factor(c,"foe1","blinded"),1.70625),"Curse applies two distinct penalties")
	_cast(c,"poison",1)
	_check(c.status("foe1","poison") == 336,"Flat Poison tick")
	c._tick_effects()
	_check(c.enemies[1].hp == 99664,"Poison subtracts the exact tick")
	c.statuses.clear()
	_cast(c,"poison_cloud")
	_check(c.status("foe0","poison") == 55200 and c.status("foe1","poison") == 55200,"Poison Cloud uses calculated damage on the pack")
	c.enemies[1].attributes[2] = 20
	_cast(c,"pine_forest")
	var chance := (10.0 + 4.0 / 144.0) / 100.0
	for key in ["foe0","foe1"]:
		var stun: Dictionary = c.statuses[key].stun
		_check(is_equal_approx(stun.break_chance,chance) and stun.break_after == 4,"Pine Forest shares target INT and guarantees four turns")
	c.statuses.clear()
	_cast(c,"pine_grove")
	_check(c.statuses.foe0.stun.break_chance == 0.25 and c.statuses.foe0.stun.break_after == 0,"Pine Grove can break immediately")
	c.statuses.clear()
	c.enemies[0].boss = true
	for id in ["whirlpool","paralyzing","death_toll","fear","tame"]:
		_cast(c,id,0)
		_check(c.events[0].effect == "miss" and c.statuses.is_empty() and c.living(0),"Boss resists " + id)
	_cast(c,"fear",1)
	_check(c.status("foe1","scared") and c.statuses.foe1.scared.chance == 0.9,"Fear probability cap")
	if not c.status("foe1","scared"): return
	c.statuses.foe1.scared.chance = 0.0
	_check(not Effects.fear_turn(c,c.enemies[1]) and not c.status("foe1","scared"),"Recovered enemy may act")
	_cast(c,"whirlpool",1)
	_check(c.enemies[1].fled and not c.living(1),"Whirlpool marks the foe as fled")
