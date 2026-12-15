extends RefCounted
## Ordinary mob attacks. See Battles/Battle.cs:3753–3810,7490–7638.
const F = preload("res://scripts/foe_formulas.gd")

static func melee_power(enemy: Dictionary) -> int:
	var power: int = 5 + enemy.damage
	var level: int = enemy.level
	if level > 50:
		if level > 100: level -= 10
		var extra := power * (level * 0.0004)
		power += int(extra * extra)
	return power

static func evasion(c, p, key: String) -> int:
	var stats: Array = p.stats()
	var dodge_rank := F.rank(p) if p.knows("play_dead") else 0
	var evade := maxi(2,int((2 * stats[1] + stats[4] - 2) * (1.0 + 0.02 * dodge_rank)))
	var armor := F.support(p,"armor")
	if not armor.is_empty(): evade += int(evade * p.pet_stats(armor).attributes[4] * 0.002)
	evade += c.status(key,"counter")
	return int(evade * F.factor(c,key,"evasion") / F.factor(c,key,"exposed"))

static func defense_rating(owner) -> int:
	var defense: int = 2 * owner.stats()[5]
	var armor := F.support(owner,"armor")
	if not armor.is_empty():
		defense += int(defense * owner.pet_stats(armor).attributes[5] * 0.005)
	return defense

static func incoming(c, enemy: Dictionary, owner, key: String, spell: bool) -> int:
	var stats: Array = owner.stats()
	var power: int
	if spell:
		# Vale's legacy creatures alternate their own elemental move with
		# normal attacks. Use INT for this move and the FOE resistance cap.
		var intel: int = enemy.attributes[2]
		var resist: float = (stats[2] + 0.15 * stats[4]) / maxf(1.0,stats[2] + intel) / 4.0
		power = int((6 + 2 * intel) / F.factor(c,enemy.key,"spell_weakened"))
		power = int(power - power * minf(0.12,resist))
		power = int(power / F.factor(c,key,"magic_defense"))
	else:
		power = melee_power(enemy)
		var defense := defense_rating(owner)
		if not F.support(owner,"armor").is_empty():
			power = int(power * F.element(enemy.element,owner.pet_element("armor")))
		if enemy.id < c.Techniques.front_size(c.enemies.size()): power = int(power * 1.2)
		power = int(power / F.factor(c,enemy.key,"weakened"))
		power = int(power / F.factor(c,key,"defense"))
		power = int(power - (5 + defense) * (c.rng.randi_range(1000,2000) * 0.0001))
		# FOE travelers accumulate roughly quadratic HP through level-up
		# rolls. Vale gains HP linearly. Convert only the final melee hit
		# from the point where the high-level damage bonus begins.
		if enemy.level > 50: power = ceili(power * 50.0 / enemy.level)
	# Preserve Vale's shared damage budget for packs outnumbering the party.
	var pressure := maxf(1.0,c.enemies.size() / float(1 + c.party.size()))
	return maxi(1,ceili(power / pressure))
