extends RefCounted
## One FOE level-up. The profile stores the permanent gains and awards AP.
## All arrays follow Vale's STR, DEX, INT, CHA, LUK, CON order.

# Network/LoginCharHandler.cs:858–909 and Network/CharHandler.cs:429–480.
# Each race has the male row first and the female row second.
const STARTING = {
	"Human": [[7,7,7,7,5,7], [7,8,7,8,4,6]],
	"Elf":   [[5,7,9,8,5,6], [4,6,10,9,6,5]],
	"Dwarf": [[10,4,3,4,10,9], [9,5,4,5,9,8]]
}
const ROLL_ORDER = [0,5,1,2,3,4] # STR, CON, DEX, INT, CHA, LUK
const RANDOM_POINTS := 3 # Core/Settings.cs:142

static func starting(race: String, feminine: bool) -> Array:
	return STARTING[race][int(feminine)].duplicate()

static func initial_hp(con: int) -> int:
	return 50 + 5 * con

static func initial_mp(intel: int) -> int:
	return 25 + 5 * intel

# UserInfo.cs:5914–5924, Utils.cs:426–439. Use current post-roll stats,
# including gear. Both ends are inclusive. Truncate each bound separately.
static func roll_pools(old_level: int, con: int, intel: int, rng: RandomNumberGenerator) -> Dictionary:
	var health := con + 1.5 * old_level
	var mana := intel + 1.5 * old_level
	var hp := rng.randi_range(int(health * 0.5),int(health))
	var mp := rng.randi_range(int(mana * 0.4),int(mana))
	return {"hp":hp, "mp":mp}

static func advance(race: String, feminine: bool, old_level: int, stats: Array, rng: RandomNumberGenerator) -> Dictionary:
	# UserInfo.cs:5818–5910. Each point of the original 40 covers 25 rolls
	# out of 1,000. The same stat can win all three independent rolls.
	var weights: Array = STARTING[race][int(feminine)]
	var gains := [0,0,0,0,0,0]
	for point in RANDOM_POINTS:
		var roll := rng.randi_range(1,1000)
		for index in ROLL_ORDER:
			roll -= 25 * weights[index]
			if roll <= 0:
				gains[index] += 1
				break
	var result := roll_pools(old_level,stats[5] + gains[5],stats[2] + gains[2],rng)
	result.gains = gains
	return result
