extends RefCounted
## FOE's player support and hindering actions, using Vale's party seats.
## See docs/foe-formulas/skills.csv for the original handlers and constants.
const F = preload("res://scripts/foe_formulas.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const Skills = preload("res://scripts/class_skills.gd")

const REVIVES = ["revive","angels_call","holy_star"]
# Guardianship.cs:56–68,92–110 also clears both spell penalties.
const CURES = ["silenced","stun","sundered","weakened","exposed","blinded","poison","doom",
	"spell_weakened","spell_exposed"]
const OPPOSITES = {
	"accuracy":"blinded","blinded":"accuracy","evasion":"exposed","exposed":"evasion",
	"attack":"weakened","weakened":"attack","defense":"sundered","sundered":"defense",
	# ForceOfNature.cs:106–114, WaveArmor.cs:96–104, Spellsbane.cs:128–136.
	"spell_power":"spell_weakened","magic_defense":"spell_exposed"
}
# These handlers roll CalculateEffectSpellSuccessChances on a friendly target.
const FRIENDLY_ROLL = ["holy_light","enchant_blade","wooden_skin","wave_armor",
	"deadly_glimmer","metallic_flash","spellsbane"]

# FAITH_POINT_BONUS_DIVIDER constants in Scripts/Skills/Spells/*.cs.
const FAITH_DIVISORS := {
	"holy_glow":1500000,"miracle":1500000,"cherubic_chorus":1500000,
	"recovery":1400000,"healing_spring":1400000,"revive":1400000,"holy_star":1400000,
	"bless":1600000,"holy_ghost":9000000,"holy_light":1050000,"blade_in_faith":1280000,
	"deadly_glimmer":1780000,"metallic_flash":1750000,"enchant_blade":1500000,
	"spiritual_shield":3150000,"wooden_skin":1650000,"wave_armor":4000000,
	"spellsbane":3400000,"burning_blade":8000000,"pontifex_burning_blade":7000000,
	"force_of_nature":8000000,"flame_shield":2000000,"priest_regeneration":1100000,
	"regeneratex":3000000,"regen_party":3000000,"fear":4100000,"curse":7500000,
	"nightmare":2000000,"golden_flash":4000000,"poison":1000000,"poison_cloud":2040000,
	"weakness":9000000,"dancing_ripple":5000000,"combustion":4000000
}

static func _faith(school: Dictionary, effect: String) -> float:
	return 1.0 + school.faith / float(FAITH_DIVISORS[effect]) if effect in FAITH_DIVISORS else 1.0

# Map use is deterministic. Battle callers roll separately with the fight's RNG.
static func healing(p, effect: String, field := false) -> int:
	var rank := F.rank(p,effect) + F.school_bonus(p,"force")
	match effect:
		"lesser_healing_force": return 22 + 4 * rank
		"healing_force": return int(45 + (6.0 if field else 3.6) * rank)
		"greater_healing_force": return 90 + 12 * rank
		"qi_heal","qi_flow": return 1400 + 60 * rank
	var school := F.school(p,Skills.get_skill(effect))
	var intel: int = school.intel
	var skill: int = school.level + school.gear
	var pet: float = school.b
	var faith := _faith(school,effect)
	# HealingSpring.cs:106–133 and HolyGlow.cs:98–125 multiply only the
	# skill term. The map versions put parentheses around the entire heal.
	var total_factor := faith if field else 1.0
	var skill_factor := pet * (1.0 if field else faith)
	var amount := 0
	match effect:
		"recovery":
			# Recovery.cs:97–119 places faith inside the magic pet term.
			amount = int((45 + 2.6 * intel + 0.4 * skill * pet) * faith) if field else int((45 + 2.6 * intel + 0.4 * skill) * (1.0 + (pet - 1.0) * faith))
		"healing_spring":
			amount = int(((30 + 1.2 * intel if field else 32 + 1.4 * intel) + 0.6 * skill * skill_factor) * total_factor)
		"holy_glow": return mini(14_000_000,int((70 + 3.2 * intel + 3.2 * skill * skill_factor) * total_factor))
		"miracle": return mini(30_000_000,int((700 + 20 * intel + 40 * skill * skill_factor) * total_factor))
		"cherubic_chorus": return mini(30_000_000,int((500 + 16 * intel + 40 * skill * skill_factor) * total_factor))
		"revive": amount = int(45 + 3 * intel + 0.4 * skill * skill_factor)
		"holy_star": amount = int(1000 + 10 * intel + 40 * skill * skill_factor)
		_: push_error("Missing healing formula for " + effect)
	return mini(12_000_000,amount) if field else amount

static func _battle_heal(c, effect: String, member) -> int:
	if effect == "angels_call": return member.max_hp() - member.hp
	var base := healing(c.profile,effect)
	# Holy Glow, Miracle and Chorus use the same negative limit at both ends.
	if effect in ["holy_glow","miracle","cherubic_chorus"]: return base + int(-0.1 * base)
	var low := int((-0.22 if effect == "holy_star" else -0.1) * base)
	var high := int(0.1 * base) if effect == "healing_spring" else base
	var value: int = base + c.rng.randi_range(low,high)
	if effect in ["healing_spring","recovery","revive","holy_star"]: return mini(value,12_000_000)
	return value

static func cast(c, row: Dictionary, target: int, hits: Array[int]) -> void:
	Mastery.cast(c,row)
	if row.effect in ["hide","invisibility"] and c.solo_dodge():
		c.outcome = "Escaped"
		c.note("hero","hero",row.name + " · Escaped","Escaped")
		return
	if row.effect == "dryads_blessing":
		# DryadsBlessing.cs:75–90 clears every participant, including the caster.
		var key: String = c.enemies[target].key if target >= 0 else c.Techniques.friend_key(-2-target)
		c.statuses.clear()
		c.note("hero",key,row.name + " cleared all effects on both sides.","Cleansed","heal")
		return
	if row.target in ["enemy","all","row","near","three"]:
		if hits.is_empty(): return
		# PineForest.cs:86 uses the selected target's INT across the pack.
		# Auto-targeted party spells take the first living target in Vale.
		var focus: int = target if c.living(target) else hits[0]
		for id in hits:
			if not c.living(id): continue
			var e: Dictionary = c.enemies[id]
			if not _hinder(c,row,e,focus):
				_missed(c,row,e.key,c.name_of(id))
			elif e.fled:
				c.note("hero",e.key,"%s sent %s away." % [row.name,c.name_of(id)],"Fled","magic")
			else:
				Mastery.applied(c,row.id,e.level)
				c.note("hero",e.key,"%s · %s" % [row.name,c.name_of(id)],row.name,"magic" if row.kind == "spell" else "")
		return
	var team: Array = [c.profile] + c.party
	var pet: bool = row.target in ["pet","any_pet","pets"]
	var ghost_roll: float = c.rng.randi_range(90,110) * 0.01 if row.effect == "holy_ghost" else 1.0
	for i in team.size():
		var member = team[i]
		if row.target in ["ally","fallen","any_pet"] and i != -2-target: continue
		if row.target in ["self","pet"] and i != 0: continue
		if (member.hp <= 0) != (row.target in ["fallen","fallen_party"]): continue
		if pet and member.pet.is_empty(): continue
		if row.effect in c.Data.Profession.HEALS or row.effect in REVIVES:
			c.Techniques.heal(c,i,_battle_heal(c,row.effect,member),row.name)
			continue
		var key: String = c.Techniques.friend_key(i,pet)
		var subject: String = member.pet_name(member.pet) if pet else member.hero_name
		if _support(c,row,key,ghost_roll):
			Mastery.applied(c,row.id)
			c.note("hero",key,"%s · %s" % [row.name,subject],row.name,"guard")
		else:
			_missed(c,row,key,subject)

static func _missed(c, row: Dictionary, key: String, subject: String) -> void:
	c.note("hero",key,"%s had no effect on %s." % [row.name,subject],"Miss","miss")

# The same effect can't stack. Most opposing pairs cancel on the first cast.
static func _factor(c, key: String, stat: String, turns: int, amount: float, replace := false) -> bool:
	if c.status(key,stat): return false
	# Morale shares FOE's DealtDamageIncrease slot with the other attack buffs.
	if stat == "attack" and c.status(key,"morale"): return false
	if stat == "morale" and c.status(key,"attack"): return false
	var opposite: String = OPPOSITES.get(stat,"")
	if stat == "morale": opposite = "weakened"
	if stat == "weakened" and c.status(key,"morale"): opposite = "morale"
	if opposite != "" and c.status(key,opposite):
		c.statuses[key].erase(opposite)
		if not replace: return true
	F.grant_factor(c,key,stat,turns,amount)
	return true

static func _pair(c, key: String, first: String, second: String, turns: int, amount: float) -> bool:
	var applied := _factor(c,key,first,turns,amount)
	return _factor(c,key,second,turns,amount) or applied

static func _flag(c, key: String, stat: String, turns: int, value := 1) -> bool:
	if c.status(key,stat): return false
	c.grant(key,stat,turns,value)
	return true

static func _support(c, row: Dictionary, key: String, ghost_roll: float) -> bool:
	var effect: String = row.effect
	var rank := F.rank(c.profile,row.id)
	var gear := 0
	match effect:
		"hide","invisibility": rank += F.school_bonus(c.profile,"dodge")
		"acceleration","illusion": gear = F.school_bonus(c.profile,"speed")
		"concentration","rage","fury","morale": gear = F.school_bonus(c.profile,"fighting_will")
		"strengthen","spur","companion","primal": gear = F.school_bonus(c.profile,"animal_training")
	var stats: Array = c.profile.stats()
	var rng: RandomNumberGenerator = c.rng
	match effect:
		"protection": return key != "hero" and _flag(c,key,"protected",rng.randi_range(6,9))
		"counter": return _flag(c,key,"counter",3,2000)
		"sure_hit": return _flag(c,key,"sure_hit",3)
		"crit_hit": return _flag(c,key,"crit_hit",3,5000)
		"mirage": return _flag(c,key,"mirage",1)
		"hide","invisibility":
			if c.status(key,"hidden") or not F.chance(rng,minf(1.0,0.5 + rank * 0.0025)): return false
			c.grant(key,"hidden",-1 if effect == "hide" else rng.randi_range(6,7))
			c.statuses[key].hidden.break_on_action = effect == "hide"
			return true
		"acceleration","illusion":
			var stat := "accuracy" if effect == "acceleration" else "evasion"
			return _factor(c,key,stat,rng.randi_range(3,6),minf(25,1.5 + 0.02 * rank + gear))
		"concentration": return _pair(c,key,"accuracy","evasion",rng.randi_range(3,6),minf(26,1.5 + 0.02 * rank + gear))
		"rage": return _pair(c,key,"accuracy","attack",rng.randi_range(4,6),minf(29,1.6 + 0.021 * rank + gear))
		"fury": return _pair(c,key,"defense","attack",rng.randi_range(4,6),minf(34,1.7 + 0.02 * rank + gear))
		"morale": return _factor(c,key,"morale",4,minf(10,1.7 + 0.008 * stats[0] + 0.0075 * (rank + gear)))
		"strengthen":
			# Strengthen.cs:129 really caps the multiplier at one.
			return _factor(c,key,"attack",rng.randi_range(4,7),minf(1,1.5 + 0.0015 * stats[3] + 0.06 * (rank + gear)))
		"spur": return _factor(c,key,"attack",rng.randi_range(4,7),minf(50,1.5 + 0.002 * stats[3] + 0.06 * (rank + gear)))
		"companion": return _pair(c,key,"accuracy","evasion",rng.randi_range(3,6),minf(36,1.7 + rank + 0.025 * gear))
		"primal":
			# Primal.cs:83–87 reads Expert Animal Training, unlike Companion.
			var trained := Skills.trainer_rank(c.profile,row.group)
			return _pair(c,key,"accuracy","evasion",rng.randi_range(4,6),minf(10,2.5 + 0.035 * trained + gear))
		"guardianship":
			var active: Dictionary = c.statuses.get(key,{})
			for stat in CURES: active.erase(stat)
			return true
		# No matching FOE player handlers. Keep Vale's existing effects.
		"whip": return _pair(c,key,"accuracy","evasion",4,1.2)
		"praying_shield": return _factor(c,key,"magic_defense",4,2.0)
		"regeneration","party_regeneration":
			return _flag(c,key,"regen_percent",4,10 if effect == "regeneration" else 12)
	return _spell_buff(c,row,key,ghost_roll)

static func _spell_buff(c, row: Dictionary, key: String, ghost_roll: float) -> bool:
	var effect: String = row.effect
	var rng: RandomNumberGenerator = c.rng
	if effect in FRIENDLY_ROLL and not F.chance(rng,0.98): return false
	var school := F.school(c.profile,row)
	var intel: int = school.intel
	var rank: int = school.level
	var gear: int = school.gear
	var skill := rank + gear
	var pet: float = school.b
	var faith := _faith(school,effect)
	match effect:
		"bless":
			var stat: String = ["accuracy","attack","evasion"][rng.randi_range(0,2)]
			if not F.chance(rng,0.98): return false
			var base := 1.3 + intel * 0.0009 if stat == "attack" else 1.5 + intel / 900.0
			return _factor(c,key,stat,rng.randi_range(4,7),minf(25,(base + skill * 0.009 * pet) * faith),true)
		"holy_ghost":
			return _factor(c,key,"attack",rng.randi_range(5,7),minf(10,(1.8 + intel * 0.00045 + skill * 0.016) * faith * ghost_roll))
		"holy_light":
			return _factor(c,key,"evasion",rng.randi_range(4,7),minf(34,(1.5 + intel * 0.0012 + skill * 0.014 * pet) * faith))
		"blade_in_faith","deadly_glimmer":
			var amount := (1.5 + intel * 0.0028 + skill * 0.016) * faith
			if effect == "deadly_glimmer": amount = minf(50,(1.8 + intel * 0.0035 + skill * 0.02 * pet) * faith)
			# Both scripts ADD the integer roll, and cap at different stages.
			amount += rng.randi_range(int(0.97 * amount),int(1.03 * amount))
			if effect == "blade_in_faith": amount = minf(15,amount)
			return _factor(c,key,"accuracy",rng.randi_range(3,6),amount)
		"metallic_flash":
			return _factor(c,key,"evasion",rng.randi_range(5,7),minf(50,(1.8 + intel * 0.0019 + skill * 0.014 * pet) * faith))
		"enchant_blade":
			return _factor(c,key,"accuracy",rng.randi_range(3,7),minf(15,(1.4 + intel * 0.0012 + rank + gear * 0.009) * faith))
		"spiritual_shield":
			return _factor(c,key,"defense",rng.randi_range(3,7),minf(10,(1.4 + intel * 0.0012 + rank + gear * 0.01) * faith))
		"wooden_skin":
			var cap := 30 if row.job == "Pontifex" else 50
			return _factor(c,key,"defense",rng.randi_range(5,7),minf(cap,(1.8 + intel * 0.0019 + (rank + gear * 0.015) * pet) * faith))
		"wave_armor":
			return _factor(c,key,"magic_defense",rng.randi_range(4,7),minf(30,(1.1 + intel * 0.001 + skill * 0.01) * faith))
		"spellsbane":
			return _factor(c,key,"magic_defense",rng.randi_range(7,8),minf(8,(1.5 + intel * 0.00085 + skill * 0.0195) * faith))
		"burning_blade":
			return _factor(c,key,"attack",rng.randi_range(3,7),minf(11,(1.15 + intel * 0.00055 + skill * 0.009) * faith))
		"pontifex_burning_blade":
			return _factor(c,key,"attack",rng.randi_range(3,7),minf(15,(1.3 + intel * 0.00075 + skill * 0.0134) * faith))
		"force_of_nature":
			return _factor(c,key,"spell_power",rng.randi_range(6,7),minf(5,(1.1 + intel * 0.0006 + skill * 0.012) * faith))
		"flame_shield":
			var damage := (500 + 5 * intel + 50 * skill) * pet * faith
			var value := int(damage + rng.randi_range(1,100)) if damage <= 5_000_000 else 5_000_000
			return _flag(c,key,"thorns",rng.randi_range(6,7),value)
		"priest_regeneration","regeneratex","regen_party":
			var amount := minf(700_000,(70 + 1.2 * intel + 2.2 * skill * pet) * faith)
			if effect == "regeneratex": amount = (1800 + 2 * intel + (rank + 17 * gear) * pet) * faith
			if effect == "regen_party": amount = (1800 + 2 * intel + rank + 17 * gear) * pet * faith
			return _flag(c,key,"regen",rng.randi_range(6,7),mini(20_000_000,int(amount)))
	push_error("Missing support effect for " + effect)
	return false

static func _hinder(c, row: Dictionary, e: Dictionary, focus: int) -> bool:
	var effect: String = row.effect
	var key: String = e.key
	var rng: RandomNumberGenerator = c.rng
	var rank := F.rank(c.profile,row.id)
	if e.boss and effect in ["tame","pine_forest","paralyzing","fear","death_toll","whirlpool"]: return false
	match effect:
		"entrap": return _flag(c,key,"snared",-1,90)
		# Tame.cs:19,75 adds ParalyzedSure3Turns, not the separate
		# "Tamed" flag tested by Battle.cs:8474.
		"tame": return _flag(c,key,"stun",3)
		"fool":
			var chance := maxf(0.35,minf(0.77,rank * 0.0077) + maxi(0,rank - 100) * 0.0023)
			return F.chance(rng,chance) and _flag(c,key,"fooled",1)
		"bribe": return _flag(c,key,"bribed",rng.randi_range(6,8))
		"treachery": return _flag(c,key,"treachery",rng.randi_range(10,12))
	var school := F.school(c.profile,row)
	var intel: int = school.intel
	var gear: int = school.gear
	var skill := rank + gear
	var pet: float = school.b
	var faith := _faith(school,effect)
	var enemy_int := maxi(1,F.target_stats(c.enemies[focus] if effect == "pine_forest" else e)[2])
	if effect == "whirlpool":
		if not F.chance(rng,clampf(intel / (float(enemy_int) / maxi(1,intel)),0.05,90) / 100.0): return false
		e.fled = true
		e.hp = 0
		return true
	if not F.chance(rng,F.effect_hit(c.profile,e)): return false
	match effect:
		"fear":
			if not _flag(c,key,"scared",rng.randi_range(4,7)): return false
			var base := (0.45 + 0.00044 * intel + rank + 0.0017 * gear * pet) * faith
			c.statuses[key].scared.chance = clampf(base * intel / enemy_int,0.15,0.9)
			return true
		"curse":
			var turns := rng.randi_range(3,7)
			var amount := (1.5 + 0.001 * intel + 0.009 * skill) * faith
			var applied := _factor(c,key,"weakened",turns,minf(15,amount))
			var hit := minf(12,amount) * (0.75 if applied else 1.0)
			return _factor(c,key,"blinded",turns,hit,applied) or applied
		"nightmare":
			return _factor(c,key,"exposed",rng.randi_range(3,7),minf(96,(1.5 + intel / 900.0 + skill / 120.0) * pet * faith))
		"golden_flash":
			return _factor(c,key,"exposed",rng.randi_range(4,6),minf(3.8,1.5 + intel / 805.0 + (rank + 0.009 * gear) * faith))
		"silence": return _flag(c,key,"silenced",rng.randi_range(3,7))
		"death_toll": return _flag(c,key,"doom",3)
		"poison","poison_cloud":
			var amount := mini(5_000_000,int(((5 + intel) * 1.2 + 2.8 * skill) * pet * faith))
			if effect == "poison_cloud":
				# Use the calculated damage (PoisonCloud.cs:133–173). Vale has no
				# numeric server character ID to put in the tick as line 176 does.
				amount = mini(500_000_000,int(((2000 + intel) * 22 + 120 * skill) * pet * faith))
			return _flag(c,key,"poison",rng.randi_range(4,6),amount)
		"weakness":
			return _factor(c,key,"weakened",rng.randi_range(6,7),minf(15,(1.8 + intel * 0.0004 + skill * 0.014) * faith))
		"dancing_ripple":
			var bonus := skill * 0.014 if c.profile.current_class() in ["Mage","Priest"] else 0.0
			return _factor(c,key,"weakened",rng.randi_range(4,6),minf(10,(1.4 + intel / 780.0 + bonus) * faith))
		"combustion":
			return _factor(c,key,"sundered",rng.randi_range(3,7),minf(36,(1.5 + intel / 1000.0 + skill * 0.009) * faith))
		"pine_grove","pine_forest","paralyzing":
			var grove := effect == "pine_grove"
			var turns := rng.randi_range(3,5) if grove else rng.randi_range(4,7)
			if not _flag(c,key,"stun",turns): return false
			var chance := 25.0 # PineGroove.cs clamps 10 + INT ratio to a minimum of 25.
			if effect == "pine_forest": chance = 10.0 + enemy_int / (enemy_int + 1.4 * intel)
			if effect == "paralyzing": chance = 10.0 + 10.0 * enemy_int / (enemy_int + 1.8 * intel)
			var stun: Dictionary = c.statuses[key].stun
			stun.break_chance = chance / 100.0
			stun.original_turns = turns
			stun.break_after = 0 if grove else 4
			return true
	push_error("Missing hindering effect for " + effect)
	return false

# Battle.cs:3615–3678. A frightened mob can lose its action even if it fails
# the separate escape roll. True means this turn has been consumed.
static func fear_turn(c, e: Dictionary) -> bool:
	if not c.status(e.key,"scared"): return false
	var chance: float = c.statuses[e.key].scared.chance
	if not F.chance(c.rng,chance):
		if not F.chance(c.rng,chance / 200.0):
			c.statuses[e.key].erase("scared")
			c.note(e.key,e.key,c.name_of(e.id) + " overcame fear.","Recovered","guard")
			return false
	else:
		var dex := 0
		var count := 0
		for member in [c.profile] + c.party:
			if member.hp <= 0: continue
			dex += member.stats()[1]
			count += 1
		var average := maxi(1,int(float(dex) / maxi(1,count)))
		var ratio := float(F.target_stats(e)[1]) / average
		var flee := 0.05 + ratio / 2.0
		if flee > 0.75: flee = minf(0.98,0.75 + ratio / 10.0)
		if F.chance(c.rng,flee):
			e.fled = true
			e.hp = 0
			c.note(e.key,e.key,c.name_of(e.id) + " fled in fear.","Fled","magic")
			return true
	c.note(e.key,e.key,c.name_of(e.id) + " was too scared to attack.","Scared","miss")
	return true
