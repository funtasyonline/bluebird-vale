extends RefCounted
## FOE uses char_tnl and skill_tnl. These recurrences reproduce both tables
## for all 200 levels without loading development CSVs in an exported game.
const MAX_LEVEL := 200
static var _character := PackedInt64Array([0])
static var _skill := PackedInt64Array([0])

static func _static_init() -> void:
	for level in range(1,MAX_LEVEL+1):
		var cube := level * level * level
		var cost: int
		if level <= 40:
			cost = 80 * (level * (level+1) - 1)
		elif level <= 59:
			cost = _character[level-1] + floori(cube / 2.0)
		elif level <= 100:
			cost = floori(115 * _character[level-1] / 100.0) + cube
		else:
			cost = 30000 * level * level
		_character.append(cost)
		var previous := _skill[level-1]
		if level == 1: _skill.append(5)
		elif level <= 100: _skill.append(floori(previous * (35.0 - sqrt(level)) / 25.0))
		else: _skill.append(floori(411 * previous / 400.0))

static func character_cost(level: int) -> int:
	return _character[clampi(level,1,MAX_LEVEL)]

static func skill_cost(level: int) -> int:
	return _skill[clampi(level,1,MAX_LEVEL)]

# SkillUtils.cs:21–103,152–164. The first strictly higher threshold wins.
const LIMITS := [
	46, 105, 172, 258, 360, 461, 564, 669, 776, 882,
	990, 1098, 1210, 1335, 1480, 1620, 1785, 1955, 2120, 2275,
	2442, 2630, 2821, 3060, 3310, 3595, 3900, 4400, 5000, 5700,
	6550, 7500, 8500, 9600, 10800, 12100, 13500, 15200, 18100, 20500,
	23300, 26400, 30000, 40000, 50000, 60000, 70000, 80000, 100000, 120000,
	140000, 170000, 200000, 235000, 270000, 300000, 350000, 400000, 500000, 600000,
	700000, 800000, 900000, 1000000, 1250000, 1500000, 1750000, 2000000, 2500000, 3000000,
	3500000, 4000000, 5000000, 6000000, 7000000, 8000000, 9000000, 10000000,
]
const GAINS := [
	2, 3, 4, 5, 6, 7, 8, 9, 10, 11,
	12, 13, 14, 15, 16, 17, 18, 19, 20, 21,
	22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
	32, 33, 34, 35, 36, 37, 38, 39, 40, 41,
	42, 43, 44, 46, 48, 50, 52, 54, 57, 60,
	63, 66, 69, 72, 75, 78, 81, 84, 89, 94,
	99, 104, 109, 114, 119, 124, 129, 134, 143, 152,
	162, 171, 188, 204, 219, 233, 246, 258,
]

static func damage_xp(damage: int) -> int:
	var index := LIMITS.bsearch(damage,false)
	return GAINS[index] if index < GAINS.size() else 258

# Full SQL snapshot server_settings. Pet and quest progression retain
# their own rates. Bad config should never destroy a player's progress.
static func _rate(key: String, fallback: float) -> float:
	var value = ProjectSettings.get_setting("progression/"+key,fallback)
	if not (value is float or value is int) or not is_finite(value) or value < 0 or value > 1000000:
		return fallback
	return float(value)

static func character_rate() -> float:
	return _rate("character_xp_multiplier",7.0)

static func skill_rate() -> float:
	return _rate("skill_xp_multiplier",7.0)

static func coin_rate() -> float:
	return _rate("battle_coin_multiplier",7.0)

static func quest_xp(amount: int) -> int:
	return int(amount * _rate("quest_xp_multiplier",1.0))

static func pet_rate() -> float:
	# server_settings.PetExp in foe_ruben-WIPES-DATA.sql:94584.
	return _rate("pet_xp_multiplier",7.0)
