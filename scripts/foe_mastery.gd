extends RefCounted
## Battle skill experience. Pending amounts use the original unboosted
## units. Apply the server rate once per school when the fight is won.
const Skills = preload("res://scripts/class_skills.gd")
const Progression = preload("res://scripts/foe_progression.gd")

# Skills/SkillContainer.cs:10–48. Advanced handlers grant experience to
# their base schools. The seven trainer-raised levels do not consume XP.
const SCHOOLS := [
	"fist","sword","blade","axe","magic_wand","dodge","shield","speed",
	"force","trading","collecting","traveler_fist","animal_training","beast_lore",
	"coin_strike","disguise","light_magic","dark_magic","combo","impact",
	"fighting_will","divine_guardianship","element_control","accounting","whip_skill"
]
const WEAPONS := {
	"Axeman":"axe_skill","Bladesman":"blade_skill","Swordsman":"sword_skill",
	"Beastmaster":"whip_skill","Trader":"abacus","Diviner":"magic_wand"
}
const FISTS := {"Martial Artist":"fist","Trader":"trader_fist","Beastmaster":"beastmaster_fist"}
const CAST_XP := {
	"acceleration":2,"illusion":4,"mirage":6,"observe":2,
	"strengthen":3,"companion":6,"primal":6,
	"lesser_healing_force":2,"healing_force":6,"greater_healing_force":6,"qi_flow":9,
	"concentration":2,"rage":4,"fury":6,"morale":12,
	"cash":4,"cash_flow":3,"cash_rain":4
}
# Bonus training rolls must never change hit, defense or loot rolls.
static var training_rng := RandomNumberGenerator.new()

static func school(id: String) -> String:
	if id in SCHOOLS: return id
	var row := Skills.get_skill(id)
	if row.is_empty(): return ""
	# Use the actual class variant for shared effects. FOE restricts
	# Tunneling and Combustion to Divine Guardianship. Vale's additional
	# Mage variants belong to Element Control like its other Mage spells.
	match row.group:
		"Special","Diviner": return ""
		"Fist": return "fist" if row.job == "Martial Artist" else "traveler_fist"
		"Whip","Expert Whip": return "whip_skill"
		"Beastlore": return "beast_lore"
		"Expert Animal Training","Expert Beast Lore":
			return "beast_lore" if id in ["tame","spur"] else "animal_training"
		"Advanced Accounting": return "accounting"
		"Advanced Qi": return "fighting_will" if id == "morale" else "force"
	return row.group.trim_prefix("Advanced ").to_snake_case()

static func rank(p, id: String) -> int:
	if p.testing_skills(): return p.level
	var key := school(id)
	if key.is_empty(): return p.level
	return p.mastery.get(key,{}).get("rank",p.mastery_seed)

# Save only schools that have earned XP. The seed preserves the starting
# rank of unmigrated schools independently of subsequent traveler levels.
static func valid(records: Variant, seed_rank: int) -> bool:
	if seed_rank < 1 or seed_rank > Progression.MAX_LEVEL or not records is Dictionary: return false
	for key in records:
		# Dot assignment writes StringName keys. ConfigFile preserves both forms.
		if not (key is String or key is StringName) or key not in SCHOOLS: return false
		var entry = records[key]
		if not entry is Dictionary or entry.size() != 2: return false
		if not entry.get("rank") is int or not entry.get("xp") is int: return false
		if entry.rank < seed_rank or entry.rank > Progression.MAX_LEVEL or entry.xp < 0: return false
		var cost := Progression.skill_cost(entry.rank)
		if entry.xp > cost or (entry.xp == cost and entry.rank != Progression.MAX_LEVEL): return false
	return true

# Skills/SkillContainer.cs:109–176. FOE_RolloverSkillExp is enabled.
# Rank 200 can fill its last threshold, but cannot advance to 201.
static func award(p, pending: Dictionary, rate: float) -> Dictionary:
	var grants := {}
	if p.testing_skills() or not is_finite(rate) or rate <= 0: return grants
	for key in pending:
		if key not in SCHOOLS or pending[key] <= 0: continue
		var gain := int(pending[key] * rate)
		if gain <= 0: continue
		var level := rank(p,key)
		var xp: int = p.mastery.get(key,{}).get("xp",0) + gain
		while level < Progression.MAX_LEVEL and xp >= Progression.skill_cost(level):
			xp -= Progression.skill_cost(level)
			level += 1
		var overflow := maxi(0,xp - Progression.skill_cost(level))
		if overflow == gain: continue
		p.mastery[key] = {"rank":level,"xp":xp - overflow}
		grants[key] = gain - overflow
	return grants

static func _record(c, id: String, amount: int) -> void:
	if amount <= 0 or c.profile.testing_skills(): return
	var key := school(id)
	if key.is_empty() or (key=="element_control" and c.profile.apprentice): return
	c.pending_mastery[key] = c.pending_mastery.get(key,0) + amount

# SkillUtils.cs:167–249. Weapon eligibility is shared with the damage
# rating, so an incompatible weapon cannot train another class's school.
static func weapon_skill(p) -> String:
	var path: String = "Diviner" if p.job == "Diviner" else p.specialization
	var skills := WEAPONS if p.equipment.has("weapon") else FISTS
	var id: String = skills.get(path,"")
	return id if id != "" and p.knows(id) and p.equipment_error(id) == "" else ""

static func attack(c, power: int) -> void:
	_record(c,weapon_skill(c.profile),Progression.damage_xp(power))

static func pet_hit(c, power: int) -> void:
	if c.profile.knows("whip"):
		_record(c,"animal_training",Progression.damage_xp(power))

# Battles/Battle.cs:1067–1091,3874–3875,3996–4045,4164–4174,4997–5005,8606–8625.
static func collect(c) -> void:
	if not c.profile.knows("fortuna"): return
	var halves := 0
	for e in c.enemies: halves += 1 + int(e.level / 10.0)
	_record(c,"collecting",int(halves / 2.0))

static func capture(c, level: int, success: bool) -> void:
	if c.profile.knows("ensnare"):
		_record(c,"beast_lore",2 * level if success else 1)

static func dodge(c, level: int) -> void:
	if c.profile.testing_skills(): return
	if c.profile.knows("play_dead") and rank(c.profile,"dodge") <= level:
		_record(c,"dodge",int(level / 10.0) + training_rng.randi_range(0,2))

static func block(c, level: int, protecting: bool, countered: bool) -> void:
	if c.profile.testing_skills() or not c.profile.knows("block"): return
	var amount := 1 + int(level / 10.0)
	if protecting:
		amount = training_rng.randi_range(3,6)
	elif countered:
		if rank(c.profile,"shield") - 20 > level: return
		amount += training_rng.randi_range(0,1)
	_record(c,"shield",amount)

static func casting_xp(mana: int) -> int:
	return int(2 + mana / 8.0) if mana > 0 else 0

# One grant per accepted battle cast, before the hit rolls. The four local
# fallback effects have no registered leveling handler. Cash.cs:37–55
# credits Coin Strike twice, even when the later attack misses. Spur.cs:72
# writes to Expert Beast Lore, a static school ignored by Battle.cs:6723–26.
static func cast(c, row: Dictionary) -> void:
	if row.kind == "spell":
		if row.id in ["regeneration","party_regeneration","praying_shield"]: return
		# Whirlpool.cs:65–82 only tests the two unpromoted caster classes.
		if row.effect == "whirlpool" and c.profile.current_class() not in ["Mage","Priest"]: return
		_record(c,row.id,casting_xp(row.mp))
	elif row.id in CAST_XP:
		_record(c,row.id,CAST_XP[row.id])

# Unlike per-cast XP, these actions only grant XP on a successful effect.
static func applied(c, id: String, level := 0) -> void:
	match id:
		"play_dead": _record(c,id,5)
		"hide": _record(c,id,6)
		"invisibility": _record(c,id,7)
		"bribe": _record(c,id,1 + int(level / 4.0))
		"treachery": _record(c,id,1 + int(level / 2.0))
		"fool": _record(c,id,2 + int(rank(c.profile,id) / 11.0))
		"tame": _record(c,id,Progression.damage_xp(5))

# Use the handler's rolled damage before the HP clamp. The array contains
# landed strikes only, preserving the first successful combo or primary hit.
static func physical(c, id: String, powers: Array[int], attempts: int) -> void:
	var key := school(id)
	if powers.is_empty():
		# Merge.cs:190 and GodOfBeastImpact.cs:227 grant even for maxDmg=0.
		if id in ["merge","god_of_beast_impact"]: _record(c,key,Progression.damage_xp(0))
		return
	var amount: int = powers[0]
	match id:
		"axe_rain","quaker","phoenix","smashing_fist":
			var total := 0
			for power in powers: total += power
			# SmashingFist.cs:234–250 includes the missed second slot.
			amount = int(total / float(attempts if id == "smashing_fist" else powers.size()))
			if id == "smashing_fist" and amount <= 1: return
		"lightning_blade","slashing_blade","air_blade","air_sword","merge","god_of_beast_impact","cash_flow","cash_rain":
			amount = powers.max()
	var xp := Progression.damage_xp(amount)
	if key != "coin_strike": _record(c,key,xp)
	if key in ["combo","impact","coin_strike"]: attack(c,amount)
