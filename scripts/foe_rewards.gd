extends RefCounted
## Winning traveler's XP and coins for ordinary and boss encounters.
## Combat applies the result once. Pet training has a separate award.
const Enemies = preload("res://scripts/enemy_stats.gd")

# Core/Settings.cs:78,114–115,136 and Battles/Battle.cs:2143,2441.
const BATTLE_BONUS := 5
const LEVEL_ALLOWANCE := 5
const PENALTY_STEPS := 20 # 1 / 0.05
const MOB_XP_CAP := 15_000_000
const BATTLE_XP_CAP := 1_500_000
const CASH_LIMIT := 2_000_000_000

# Battles/Battle.cs:95–142,2062–2093,2143–2151. The level penalty is
# decimal in the server. Use the exact fraction to avoid a rounding loss.
static func mob_xp(player_level: int, mob_level: int, con_ratio: float, char_rate: float,
		pet_count := 0, fled := false) -> int:
	if char_rate <= 0: return 0
	var base := int(30 + 18 * mob_level * con_ratio * (1.25 if mob_level > 90 else 1.0))
	var gap := player_level - mob_level - LEVEL_ALLOWANCE
	if gap > PENALTY_STEPS:
		base = int(base * PENALTY_STEPS / float(gap))
	var xp := int(base * char_rate)
	xp = int(xp * (1.0 - pet_count * 0.1))
	if fled: xp = int(xp * 0.5)
	return mini(MOB_XP_CAP,xp)

# Count final equipment slots, including a Soul whose combat effect has
# expired. Pets previously called and then benched do not reduce this award.
static func equipped_count(profile) -> int:
	var count := 0
	for role in ["combat","arms","armor","magic","soul"]:
		if profile.active_pet(role) != "": count += 1
	return count

# Social/Party.cs:113–142. Fortuna belongs to the Collecting school.
# Ties keep the first collector in party order.
static func collector(c):
	var best = null
	for member in [c.profile] + c.party:
		if not member.knows("fortuna"): continue
		if best == null or member.skill_rank("fortuna") > best.skill_rank("fortuna"):
			best = member
	return best

# Stats.cs:147–159 checks the balance before each deposit and rejects a
# signed 32-bit overflow, so an accepted deposit can cross CASH_LIMIT.
static func _deposit(balance: int, amount: int) -> int:
	if balance >= CASH_LIMIT or balance + amount > 2_147_483_647: return 0
	return amount

static func calculate(c, char_rate: float, cash_rate: float) -> Dictionary:
	if c.outcome in ["Escaped","Defeated"]: return {"xp":0,"coins":0}
	var p = c.profile
	var pets := equipped_count(p)
	# No PartyExp by default (Core.cs:1274–1365 is commented). BossExp is
	# read but unused. Vale has no reward affixes, timed boosts or blessings.
	var xp := BATTLE_BONUS if char_rate > 0 else 0
	# Social/Party.cs:72–81 counts same-IP characters. Local party members
	# share the same client, including members who fell during the fight.
	var fraction: float = 1.0 / (1 + c.party.size())
	var trader = collector(c)
	var shares := 0
	if trader != null:
		shares = mini(3 if trader == p else 1,trader.skill_rank("fortuna"))
	var cash := 0
	var extra := 0
	for e in c.enemies:
		if e.sealed: continue
		var ratios: Array = Enemies.TEMPLATES.get(e.species,{}).get("ratios",Enemies.DEFAULT_RATIOS)
		xp += mob_xp(p.level,e.level,ratios[5],char_rate,pets,e.fled)
		if cash_rate <= 0: continue
		# Battles/Battle.cs:1990–2060. Fleeing mobs still award full cash.
		# The collector is paid on the cumulative subtotal after EACH roll.
		var roll: int = c.rng.randi_range(1000,2000)
		cash += floori(e.level * roll * 0.001 * fraction * cash_rate)
		extra += _deposit(p.gion_coins + extra,cash * shares)
	var coins := extra + _deposit(p.gion_coins + extra,cash)
	return {"xp":mini(BATTLE_XP_CAP,xp),"coins":coins}
