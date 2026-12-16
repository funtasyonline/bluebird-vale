extends RefCounted
## Shared arithmetic for ordinary battles. See docs/foe-formulas/combat.md.
## Use int() at the original cast boundaries. Godot and C# both truncate to zero.
const EnemyStats = preload("res://scripts/enemy_stats.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const STRONG = Pets.ADVANTAGE
const SECONDARY = {"Fire":"Wood","Wood":"Water","Water":"Metal","Metal":"Earth","Earth":"Fire"}
const CHARM_DURATION := 1200 # One field clock unit per real second.

static func rank(p, id: String = "") -> int:
	return p.level if id.is_empty() else p.skill_rank(id)

static func target_stats(e: Dictionary) -> Array:
	# Combat rolls the wild sheet once. Formula previews can supply lightweight targets.
	if e.has("attributes"): return e.attributes
	return EnemyStats.attributes_at(e.species,e.level)

static func enemy_element(e: Dictionary) -> String:
	return EnemyStats.TEMPLATES.get(e.species,{}).get("element","")

static func element(attack: String, defense: String) -> float:
	if attack.is_empty() or defense.is_empty(): return 1.0
	if STRONG.get(attack,"") == defense: return 1.5
	if STRONG.get(defense,"") == attack: return 0.5
	if SECONDARY.get(attack,"") == defense: return 1.2
	if SECONDARY.get(defense,"") == attack: return 0.8
	return 1.0

static func support(p, role: String) -> String:
	return p.active_pet(role)

static func pet_multiplier(intel: int, matching: bool, coefficient := 0.0025) -> float:
	return 1.0 + coefficient * intel * (1.0 + (0.000625 * intel if matching else 0.0))

static func school(p, row: Dictionary) -> Dictionary:
	var id := support(p,"magic")
	var pet: int = p.pet_stats(id).attributes[2] if id != "" else 0
	var matching: bool = id != "" and p.pet_element("magic") == row.element
	# Current gear grants flat stats already included in stats(). Vale has
	# no separate school affixes or faith points. Their neutral values apply.
	return {"intel":p.stats()[2],"level":rank(p,row.id),"gear":0,"pet":pet,"matching":matching,
		"b":pet_multiplier(pet,matching),"q":pet_multiplier(pet,matching,0.0023),"faith":0}

static func wand_bonus(p, damage: int) -> int:
	var id: String = p.equipment.get("weapon","")
	if id.is_empty(): return 1
	var item: Dictionary = p.gear_item(id,p.job)
	return int(damage * (0.05 + int(item.get("equip_level",0)) / 200.0 * 0.15))

static func chance(rng: RandomNumberGenerator, probability: float) -> bool:
	return probability >= 1.0 or (probability > 0.0 and rng.randf() < probability)

static func physical_hit(hit: float, evasion: float, coefficient := 1.38) -> float:
	# SkillUtils floors the input ratings before effects. Blinding and
	# reduced evasion can leave a fractional rating after that step.
	if hit + evasion <= 0: return 0.05
	return clampf(coefficient * hit / (hit + evasion),0.05,0.95)

static func magic_hit(p, e: Dictionary) -> float:
	var target := target_stats(e)
	var miss: float = 0.25 * target[2] + 0.5 * target[4]
	if miss <= 0: return 0.95
	return clampf(0.7 * (p.stats()[2] / miss) * (1.0 + 0.0011 * p.satiety),0.05,0.95)

static func effect_hit(p, e: Dictionary) -> float:
	var target := target_stats(e)
	var hit: float = 0.2 * p.stats()[2]
	for id in ["element_control","dark_magic","light_magic","divine_guardianship"]:
		if p.knows(id):
			hit += 0.05 * rank(p,id)
			break
	var miss: float = 0.14 * target[2] + 0.05 * target[4]
	# SkillUtils.cs:841–895 clamps the probability. A low-INT caster and
	# a level-one target can have a positive denominator below one.
	if hit + miss <= 0: return 0.25
	return clampf(hit / (hit + miss),0.25,0.98)

static func resistance(intel: int, e: Dictionary) -> float:
	var target := target_stats(e)
	return (target[2] + 0.15 * target[4]) / maxf(1.0,target[2] + intel) / 4.0

# Retain full multipliers even when the UI or a classic Vale effect uses
# whole percentage points. Flat effects (regeneration, poison, crit) use grant.
static func grant_factor(c, key: String, effect: String, turns: int, value: float) -> void:
	c.grant(key,effect,turns,maxi(1,roundi(absf(value - 1.0) * 100)))
	c.statuses[key][effect].factor = value

static func factor(c, key: String, effect: String) -> float:
	var entry: Dictionary = c.statuses.get(key,{}).get(effect,{})
	return entry.get("factor",1.0 + 0.01 * entry.get("power",0))

# Fireball.cs:143–152,174–183. Apply the caster's modifier before
# resistance and the defender's afterwards. Each step truncates separately.
static func spell_attack(c, key: String, power: int) -> int:
	if c.status(key,"spell_power"): return int(power * factor(c,key,"spell_power"))
	if c.status(key,"spell_weakened"): return int(power / factor(c,key,"spell_weakened"))
	return power

static func spell_defense(c, key: String, power: int, focus := "") -> int:
	# HolyBlast.cs:165–173 checks the primary target's status and reads
	# the multiplier from each recipient. Missing multipliers stay neutral.
	if focus.is_empty(): focus = key
	if c.status(focus,"magic_defense"): return int(power / factor(c,key,"magic_defense"))
	if c.status(focus,"spell_exposed"): return int(power * factor(c,key,"spell_exposed"))
	return power

static func tunneling(p, enemies: Array) -> float:
	var stats: Array = p.stats()
	if stats[1] >= 200: return 1.0
	var total := 0
	var count := 0
	for e in enemies:
		if e.hp <= 0: continue
		total += target_stats(e)[2]
		count += 1
	if count == 0: return 1.0
	var average := int(total / float(count))
	return clampf(stats[2] * stats[2] / maxf(1.0,average),0.05,0.95)

static func prayer_tick(intel: int, roll: int, bonus := 0) -> int:
	var amount := int(intel * 2 / 15.0 * (roll * 0.01) * 2.5)
	return int(amount + amount * 0.04 * maxi(0,bonus))

static func capture(p, e: Dictionary, snared: bool, tamed: bool) -> float:
	var charisma: int = target_stats(e)[3]
	if snared: charisma = maxi(1,int(charisma / 10.0))
	var lore := maxf(0.45,rank(p,"beast_lore") / 400.0)
	var charm := clampf(p.stats()[3] / maxf(1.0,charisma) * 0.1,0.15,0.5)
	var health := minf(0.5,e.hp / maxf(1.0,e.maximum))
	return minf(1.0,(charm + lore) * (1.0 - health + (0.25 if tamed else 0.0)))

static func bargain(retail: int, level: int, buying: bool) -> int:
	if buying:
		return int(retail - minf(retail * 0.3,retail * 0.0025 * level))
	var offer := int(retail * 0.25)
	return offer + int(minf(offer * 2.75,offer + offer * minf(2.75,level * 0.015)))

static func picking_rate(level: int, steps: int) -> int:
	var collecting := mini(90,10 + int(level * 0.6))
	return maxi(1,absi(130 - collecting - int(steps / 2.0)))

static func looting_chance(base: float, luck: int, level: int) -> float:
	return clampf(base * minf(4.5,luck * 0.004) * minf(2.0,level * 0.01),base,1.0)
