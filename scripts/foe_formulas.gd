extends RefCounted
## Shared arithmetic for ordinary battles. See docs/foe-formulas/combat.md.
## Use int() at the original cast boundaries. Godot and C# both truncate to zero.
const EnemyStats = preload("res://scripts/enemy_stats.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Gear = preload("res://scripts/foe_equipment.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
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

# SkillUtils.cs:1609–1641 reads a weapon and shield together. Other
# equipment effects may span all slots or a narrower list of slots.
static func extra(p, key: String, slots: Array = []) -> int:
	var total := 0
	for slot in p.equipment if slots.is_empty() else slots:
		if not p.equipment.has(slot): continue
		var id: String = p.equipment[slot]
		total += int(p.affixes.get("@"+id,{}).get(key,0))
	return total

static func school_bonus(p, key: String) -> int:
	return extra(p,key,[weapon_slot(p),"offhand"])

# Vale's fighting gloves occupy the hands slot. FOE treats them as a
# weapon (subtype 0), so only use their weapon bonuses while unarmed.
static func weapon_slot(p) -> String:
	if not p.equipment.has("weapon") and rating(p,"hands","damage") > 0: return "hands"
	return "weapon"

static func faith(p, element_name: String) -> int:
	return p.faith.get(element_name,0)

# UserInfo.cs:4393–4504. On ties, retain the first positive faith.
static func _affinity(p, role: String, slot: String, field: String) -> String:
	if support(p,role) != "": return p.pet_element(role)
	var index := extra(p,field,[slot])
	if index > 0 and index < Gear.ELEMENTS.size(): return Gear.ELEMENTS[index]
	return faith_element(p)

static func faith_element(p) -> String:
	var best := ""
	# CharacterFaith.ClearFaith inserts Metal through Dark in enum order.
	for key in Gear.ELEMENTS:
		if faith(p,key) > faith(p,best): best = key
	return best

static func attack_element(p) -> String:
	return _affinity(p,"arms",weapon_slot(p),"damage_type")

static func defense_element(p) -> String:
	return _affinity(p,"armor","chest","defense_attribute")

static func rating(p, slot: String, field: String, fallback := 0) -> int:
	if not p.equipment.has(slot): return fallback
	var id: String = p.equipment[slot]
	var rolls: Dictionary = p.affixes.get("@"+id,{})
	if rolls.has(field): return rolls[field]
	return Gear.combat_item(id).get(field,fallback)

static func armor_rating(p, field: String) -> int:
	var total := 0
	for slot in p.equipment:
		if slot != "weapon": total += rating(p,slot,field)
	return total + extra(p,"increase_ac" if field=="armor_class" else "increase_defense")

static func soul_resistance(p, element_name: String) -> float:
	var id := support(p,"soul")
	if id == "": return 0.0
	return p.pet_stats(id).attributes[2] * (0.0005 if p.pet_element("soul") == element_name else 0.0002)

# SkillUtils.cs:1268–1423. The seventh slot really reads feet again.
# Despite the local name 'percent', Fireball.cs:156–165 deducts a flat
# amount. The final random denominator also follows the original / +.
static func armor_resistance(p, element_name: String, rng: RandomNumberGenerator) -> float:
	if element_name.is_empty(): return 0.0
	var value := float(extra(p,element_name.to_lower()+"_resistance",
		["necklace","ring","head","chest","hands","feet","feet"]))
	var resisted := value * 0.4
	if value <= 50: return resisted
	var stats: Array = p.stats()
	var excess := value - 50
	resisted += excess / 5 * 0.4 + minf(20,excess / 2 * (p.level / 2.0 + stats[2] / 25.0 + stats[4] / 25.0) / 45)
	if value <= 90: return resisted
	excess = value - 90
	var denominator := rng.randi_range(int(excess * 50),int(excess / 2) * 1000)
	return resisted + (minf(15,excess / denominator / 1000) if denominator > 0 else 15.0)

static func pet_multiplier(intel: int, matching: bool, coefficient := 0.0025) -> float:
	return 1.0 + coefficient * intel * (1.0 + (0.000625 * intel if matching else 0.0))

static func school(p, row: Dictionary) -> Dictionary:
	var id := support(p,"magic")
	var pet: int = p.pet_stats(id).attributes[2] if id != "" else 0
	var matching: bool = id != "" and p.pet_element("magic") == row.element
	var key := Mastery.school(row.id)
	# Nightmare.cs and RainOfGrace.cs explicitly use Element Control gear
	# with a Dark or Light base rank.
	if row.id in ["nightmare","rain_of_grace"]: key = "element_control"
	return {"intel":p.stats()[2],"level":rank(p,row.id),"gear":school_bonus(p,key),"pet":pet,"matching":matching,
		"b":pet_multiplier(pet,matching),"q":pet_multiplier(pet,matching,0.0023),"faith":faith(p,row.element)}

static func wand_bonus(p, damage: int) -> int:
	var id: String = p.equipment.get("weapon","")
	if id.is_empty(): return 1
	var item: Dictionary = p.gear_item(id,p.job)
	return int(damage * (0.05 + int(item.get("combat_level",item.get("equip_level",0))) / 200.0 * 0.15))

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

# Vale limits non-specialists even against low-CHA or Entrapped targets.
# The health adjustment still halves this ceiling at or above half HP.
const ORDINARY_CAPTURE_CAP := 0.01

static func capture(p, e: Dictionary, snared: bool, tamed: bool) -> float:
	# Battle.cs:8451–8499. An ordinary seal and a specialist seal use
	# different charisma factors. Entrap's integer reduction can reach zero.
	var charisma: int = target_stats(e)[3]
	if snared: charisma = int(charisma / 10.0)
	var ratio: float = p.stats()[3] / float(charisma) if charisma > 0 else INF
	var health := minf(0.5,e.hp / maxf(1.0,e.maximum))
	# Beastlords keep their Beastmaster specialization. The class check
	# prevents a different class previewing Ensnare from gaining its bonus.
	if p.specialization != "Beastmaster" or not p.knows("ensnare"):
		return minf(ORDINARY_CAPTURE_CAP,ratio * 0.005) * (1.0 - health)
	var lore := maxf(0.45,rank(p,"beast_lore") / 400.0)
	var charm := clampf(ratio * 0.1,0.15,0.5)
	return minf(1.0,(charm + lore) * (1.0 - health + (0.25 if tamed else 0.0)))

static func bargain(retail: int, level: int, buying: bool) -> int:
	if buying:
		return int(retail - minf(retail * 0.3,retail * 0.0025 * level))
	var offer := int(retail * 0.25)
	return offer + int(minf(offer * 2.75,offer + offer * minf(2.75,level * 0.015)))

static func picking_rate(level: int, steps: int) -> int:
	var collecting := mini(90,10 + int(level * 0.6))
	return maxi(1,absi(130 - collecting - int(steps / 2.0)))

static func collecting_rank(p, id: String) -> int:
	return rank(p,id) + school_bonus(p,"collecting")

static func looting_chance(base: float, luck: int, level: int) -> float:
	return clampf(base * minf(4.5,luck * 0.004) * minf(2.0,level * 0.01),base,1.0)
