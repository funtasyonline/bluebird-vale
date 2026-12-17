extends RefCounted
## Winning traveler's XP and coins for ordinary and boss encounters.
## Combat applies the result once. Pet training has a separate award.
const Enemies = preload("res://scripts/enemy_stats.gd")
const F = preload("res://scripts/foe_formulas.gd")

# Core/Settings.cs:78,114–115,136 and Battles/Battle.cs:2143,2441.
const BATTLE_BONUS := 5
const LEVEL_ALLOWANCE := 5
const PENALTY_STEPS := 20 # 1 / 0.05
const MOB_XP_CAP := 15_000_000
const BATTLE_XP_CAP := 1_500_000
const CASH_LIMIT := 2_000_000_000
const FORTUNA_BASE_PERCENT := 5
const FORTUNA_MAX_PERCENT := 50

static func hero_xp_share(pet_count: int) -> float:
	return 1.0 - pet_count * 0.1

# Battles/Battle.cs:95–142,2062–2093,2143–2151. The level penalty is
# decimal in the server. Use the exact fraction to avoid a rounding loss.
static func mob_xp(player_level: int, mob_level: int, con_ratio: float, char_rate: float,
		pet_count := 0, fled := false, gear_percent := 0) -> int:
	if char_rate <= 0: return 0
	var base := int(30 + 18 * mob_level * con_ratio * (1.25 if mob_level > 90 else 1.0))
	var gap := player_level - mob_level - LEVEL_ALLOWANCE
	if gap > PENALTY_STEPS:
		base = int(base * PENALTY_STEPS / float(gap))
	var xp := int(base * char_rate)
	xp = int(xp * hero_xp_share(pet_count))
	xp = int(xp * (0.5 if fled else 1.0) * (1.0 + 0.01 * maxi(0,gear_percent)))
	return mini(MOB_XP_CAP,xp)

# Only final equipment slots count, including active Soul pets.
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
		if best == null or F.collecting_rank(member,"fortuna") > F.collecting_rank(best,"fortuna"):
			best = member
	return best

# Stats.cs:147–159 checks the balance before each deposit and rejects a
# signed 32-bit overflow, so an accepted deposit can cross CASH_LIMIT.
static func _deposit(balance: int, amount: int) -> int:
	if balance >= CASH_LIMIT or balance + amount > 2_147_483_647: return 0
	return amount

# Vale awards Fortuna once on the recipient's final party share. Each
# effective Collecting rank adds a percentage point. Allies receive a
# third of the collector's bonus, rounded down only at the end.
static func _fortuna(cash: int, trader, recipient) -> int:
	if trader == null: return 0
	var rank := F.collecting_rank(trader,"fortuna")
	var percent := clampi(FORTUNA_BASE_PERCENT + rank,0,FORTUNA_MAX_PERCENT)
	return floori(cash * percent / (100.0 if trader == recipient else 300.0))

static func calculate(c, char_rate: float, cash_rate: float) -> Dictionary:
	if c.outcome in ["Escaped","Defeated"]: return {"xp":0,"coins":0}
	var p = c.profile
	var pets := equipped_count(p)
	# No PartyExp by default (Core.cs:1274–1365 is commented). BossExp is
	# read but unused. The gear bonus applies after the fled multiplier.
	var bonus := F.extra(p,"combat_xp")
	var gear_factor := 1.0 + F.extra(p,"better_loot") * 0.01
	var xp := BATTLE_BONUS if char_rate > 0 else 0
	# Social/Party.cs:72–81 counts same-IP characters. Local party members
	# share the same client, including members who fell during the fight.
	var fraction: float = 1.0 / (1 + c.party.size())
	var cash := 0
	for e in c.enemies:
		if e.sealed: continue
		var ratios: Array = Enemies.TEMPLATES.get(e.species,{}).get("ratios",Enemies.DEFAULT_RATIOS)
		xp += mob_xp(p.level,e.level,ratios[5],char_rate,pets,e.fled,bonus)
		if cash_rate <= 0: continue
		# Battles/Battle.cs:1990–2060. Fleeing mobs still award full cash.
		var roll: int = c.rng.randi_range(1000,2000)
		cash += floori(e.level * roll * 0.001 * gear_factor * fraction * cash_rate)
	var coins := _deposit(p.gion_coins,cash)
	if coins > 0:
		coins += _deposit(p.gion_coins + coins,_fortuna(coins,collector(c),p))
	return {"xp":mini(BATTLE_XP_CAP,xp),"coins":coins}
