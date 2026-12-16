extends RefCounted
## PetLevelUp.cs:15–114. The thresholds use FOE order, while the exported
## probabilities and all pet records use Vale order (STR DEX INT CHA LUK CON).
const Enemies = preload("res://scripts/enemy_stats.gd")
const Progression = preload("res://scripts/foe_progression.gd")
const TYPES := ["STR","INT","DEX","CON","LUK"]
const VALE_INDEX := [0,2,1,5,3,4]
const PROFILES := {
	"Metal":[[36,46,56,81,91],[21,46,56,81,91],[21,31,56,81,91],[21,31,41,81,91],[21,31,41,66,76]],
	"Wood":[[26,41,51,81,91],[11,41,51,81,91],[11,26,51,81,91],[11,26,36,81,91],[11,26,36,66,76]],
	"Water":[[26,36,71,81,91],[11,36,71,81,91],[11,21,71,81,91],[11,21,56,81,91],[11,21,56,66,76]],
	"Fire":[[46,56,66,76,86],[31,56,66,76,86],[31,41,66,76,86],[31,41,51,76,86],[31,41,51,61,71]],
	"Earth":[[26,36,46,66,76],[11,36,46,66,76],[11,21,46,66,76],[11,21,31,66,76],[11,21,31,51,61]],
	"Light":[[31,46,61,76,86],[16,46,61,76,86],[16,31,61,76,86],[16,31,46,76,86],[16,31,46,61,71]],
	"Dark":[[26,61,71,81,91],[11,61,71,81,91],[11,46,71,81,91],[11,46,56,81,91],[11,46,56,66,76]]
}

static func chances(element: String, growth: String) -> Array:
	var thresholds: Array = PROFILES[element][TYPES.find(growth)]
	var result := [0,0,0,0,0,0]
	var low := 1
	for i in VALE_INDEX.size():
		var high: int = thresholds[i] if i < 5 else 101
		result[VALE_INDEX[i]] = high - low
		low = high
	return result

# Battles/Battle.cs:8516–8584. Vale sells the first three capsule tiers.
# A normal capture keeps the enemy level but uses new truncated attributes.
static func starting_stats(species: String, level: int, hatched: bool) -> Array:
	if hatched: return [2,2,2,2,2,2]
	var stats := []
	for ratio in Enemies.TEMPLATES[species].ratios:
		stats.append(int(2 + ratio * level))
	return stats

static func starting_hp(level: int, con: int, hatched: bool) -> int:
	if hatched: return 55
	return int((con * 1.25) * (level / 2.75) + con / 1.5 + 2 * level + 46)

static func _grow(record: Dictionary, con_bonus: int) -> void:
	var thresholds: Array = PROFILES[record.element_growth][TYPES.find(record.growth)]
	# An individual seed keeps retries and split XP awards from rerolling gains.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([record.seed,record.level])
	for roll in 7:
		var index := thresholds.bsearch(rng.randi_range(1,100),false)
		record.attributes[VALE_INDEX[index]] += 1
	var x: float = record.attributes[5] + con_bonus + 1.5 * record.level
	record.max_hp += rng.randi_range(int(0.5 * x),int(x))
	record.hp = record.max_hp
	record.level += 1

# Pet.cs:630–655 stores remaining XP. Vale stores earned XP, including the
# level-200 counter. Resolve complete levels first, then apply the spill rule.
static func award(record: Dictionary, amount: int, con_bonus: int) -> bool:
	if amount <= 0: return false
	var before: int = record.level
	var cost := Progression.character_cost(before)
	while record.level < Progression.MAX_LEVEL and amount >= cost - record.xp:
		amount -= cost - record.xp
		record.xp = 0
		_grow(record,con_bonus)
		cost = Progression.character_cost(record.level)
	if record.level < 50 or before == record.level:
		record.xp = mini(cost,record.xp + amount)
	return before != record.level

# Battles/Battle.cs:95–142,1994,2062–2128,2333–2339. The party and boss
# bonuses are traveler-only. Each pet has its own level penalty and mob cap.
static func battle_xp(level: int, owner_level: int, enemies: Array, equipped: int,
		rate: float, gear := 0, personal := 1.0, patter := false, staff := false) -> int:
	if rate <= 0.0 or staff: return 0
	var total := 5
	if level > owner_level + 3: return total
	var share := 1.1 if patter else 1.0 - 0.1 * equipped
	var factor := 1.0 + maxi(0,gear) * 0.01
	for e in enemies:
		if e.sealed: continue
		var ratios: Array = Enemies.TEMPLATES.get(e.species,{}).get("ratios",Enemies.DEFAULT_RATIOS)
		var base := int(30 + 18 * e.level * ratios[5] * (1.25 if e.level > 90 else 1.0))
		var gap: int = level - e.level - 5
		if gap > 20: base = int(base * 20 / float(gap))
		var adjusted := int(base * personal)
		total += mini(1500000,int(adjusted * share * factor * (rate * 0.5 if e.fled else rate)))
	return total
