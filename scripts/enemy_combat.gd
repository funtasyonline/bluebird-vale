extends RefCounted
## Ordinary mob attacks. See Battles/Battle.cs:3753–3810,7490–7638.
const F = preload("res://scripts/foe_formulas.gd")
const Buffs = preload("res://scripts/foe_buffs.gd")
const Physical = preload("res://scripts/foe_physical.gd")

static func melee_power(enemy: Dictionary) -> int:
	var power: int = 5 + enemy.damage
	var level: int = enemy.level
	if level > 50:
		if level > 100: level -= 10
		var extra := power * (level * 0.0004)
		power += int(extra * extra)
	return power

static func evasion(c, p, key: String) -> float:
	var stats: Array = p.stats()
	var dodge_rank := F.rank(p,"dodge") + F.extra(p,"dodge",["chest"]) if p.knows("play_dead") else 0
	var evade := maxi(2,int((2 * stats[1] + stats[4] - 2) * (1.0 + 0.02 * dodge_rank)))
	var armor := F.support(p,"armor")
	if not armor.is_empty(): evade += int(evade * (p.pet_stats(armor).attributes[4] * 0.2 / 100.0))
	return Physical.modified_evasion(c,key,evade + F.armor_rating(p,"armor_class"))

static func defense_rating(owner) -> int:
	var defense: int = 2 * owner.stats()[5]
	var armor := F.support(owner,"armor")
	if not armor.is_empty():
		defense += int(defense * (owner.pet_stats(armor).attributes[5] * 0.5 / 100.0))
	return defense + F.armor_rating(owner,"defense_bonus")

static func incoming(c, enemy: Dictionary, owner, key: String, spell: bool) -> int:
	var stats: Array = owner.stats()
	var power: int
	if spell:
		# Vale's legacy creatures alternate their own elemental move with
		# normal attacks. Use INT for this move and the FOE resistance cap.
		var intel: int = enemy.attributes[2]
		var resist: float = (stats[2] + 0.15 * stats[4]) / maxf(1.0,stats[2] + intel) / 4.0
		resist += F.soul_resistance(owner,enemy.element)
		# Fireball.cs:129–138 uses Stats.Attribute (highest faith), not
		# the physical defense property supplied by a pet or a chest piece.
		power = int((6 + 2 * intel) * F.element(enemy.element,F.faith_element(owner)))
		power = F.spell_attack(c,enemy.key,power)
		power = int(power - power * minf(0.12,resist))
		power = int(power - F.armor_resistance(owner,enemy.element,c.rng))
		power = F.spell_defense(c,key,power)
	else:
		power = melee_power(enemy)
		power = int(power * F.element(enemy.element,F.defense_element(owner)))
		if enemy.id < c.Techniques.front_size(c.enemies.size()): power = int(power * 1.2)
		power = Physical.received(c,key,Physical.outgoing(c,enemy.key,power))
		power = Buffs.bumper_damage(power,owner.buffs,int(Time.get_unix_time_from_system()))
		if not c.status(enemy.key,"counter"):
			power = Physical.subtract_defense(c,defense_rating(owner),power)
	# Preserve Vale's shared damage budget for packs outnumbering the party.
	var pressure := maxf(1.0,c.enemies.size() / float(1 + c.party.size()))
	return maxi(1,ceili(power / pressure))
