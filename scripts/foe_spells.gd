extends RefCounted
## Player spells against ordinary mobs. Sources and MP costs are indexed in
## docs/foe-formulas/spell-formulas.csv. The caller supplies ordered targets.
const F = preload("res://scripts/foe_formulas.gd")

# Faith divisor by effect. Zero identifies spells based on the target's HP.
const EFFECTS = {
	"holy_word":1000000, "holy_blast":1000000, "rain_of_grace":2500000,
	"dimension_distortion":1000000, "vampirism":1000000, "life_draw":1000000,
	"super_burst":2000000, "life_altar":0,
	"spiritual_blade":1000000, "spiritual_lance":1200000, "metal_crush":1200000, "ares":0,
	"timber_strike":1000000, "forest_strike":1000000, "giant_mallet":1200000,
	"blizzard":1000000, "ice_spike":1200000, "ice_worm":1200000,
	"fireball":1000000, "flame_hail":1000000, "inferno":1400000, "blood_boil":1200000,
	"hephaestus":1200000, "meteor_blast":1600000, "flame_blast":3000000,
	"avalanche":1000000, "wrath_of_the_land":1000000, "rock_spike":1000000, "atlas":1200000
}
const LIMITS = {
	"fireball":10000000, "inferno":10000000, "avalanche":22000000,
	"metal_crush":500000000, "giant_mallet":500000000, "ice_spike":500000000,
	"ice_worm":500000000, "hephaestus":500000000, "rock_spike":500000000,
	"atlas":500000000, "rain_of_grace":500000000, "super_burst":500000000,
	"flame_blast":900000000, "meteor_blast":1000000000
}

# This first truncation is before the wand bonus. Some spells multiply the
# constant by the INT coefficient as well, so keep the source parentheses.
static func base_damage(row: Dictionary, school: Dictionary, caster_class: String) -> int:
	var intel: int = school.intel
	var rank: int = school.level + school.gear
	var pet: float = school.b
	var divisor: float = EFFECTS[row.effect]
	var damage: float
	match row.effect:
		"ares","life_altar": return 0
		"holy_word","dimension_distortion": damage = (40 + intel) * 4.5 + 6 * rank
		"holy_blast": damage = (80 + intel) * 6 + 8 * rank
		"rain_of_grace": damage = 3000 + 16 * intel + 85 * rank
		"vampirism": damage = 40 + 3.5 * intel + 5 * rank
		"life_draw": damage = (40 + intel) * 15 + 100 * rank
		"super_burst":
			damage = 3000 + 16 * intel + 105 * rank
			pet = school.q
		"spiritual_blade": damage = 30 + 3 * intel + 4 * rank
		"spiritual_lance": damage = 120 + 2.5 * intel + 6 * rank
		"metal_crush": damage = 800 + 14.5 * intel + 95 * rank
		"timber_strike":
			# TimberStrike.cs:100-186 uses the current class, including for
			# the Priest spell inherited after promotion to Pontifex.
			if caster_class in ["Mage","Archmage","Priest"]:
				damage = 30 + 3 * intel + 4 * rank
			else:
				damage = 30 + 3 * intel * 1.1 + school.pet * 0.0025
				if school.matching: damage += school.pet * 0.000625
				pet = 1.0
		"forest_strike": damage = (130 + intel) * 2.8 + 6 * rank
		"giant_mallet":
			if row.job == "Pontifex":
				damage = 3000 + 12 * intel + 85 * rank
				pet = school.q
				divisor = 2000000.0
			else:
				damage = 1000 + 16 * intel + 100 * rank
		"blizzard": damage = (70 + intel) * 1.9 + 2.2 * rank
		"ice_spike": damage = 800 + 16 * intel + 100 * (rank if row.job == "Pontifex" else rank - 30)
		"ice_worm":
			damage = 4000 + 13 * intel + 85 * rank
			pet = school.q
		"fireball": damage = (45 + intel) * 0.85 + 1.7 * rank
		"flame_hail": damage = (65 + intel) * 1.5 + 2 * rank
		"inferno": damage = (120 + intel) * 2.5 + 6 * rank
		"blood_boil": damage = 800 + 15 * intel + 100 * (rank - 30)
		"hephaestus":
			damage = 3000 + 13 * intel + 85 * rank
			pet = school.q
		"meteor_blast":
			damage = 4000 + 18 * intel + 95 * rank
			pet = school.q
		"flame_blast":
			damage = 5000 + 18 * intel + 100 * rank
			pet = school.q
		"avalanche": damage = (40 + intel) * 0.7 + 1.9 * rank
		"wrath_of_the_land": damage = 80 + 2.3 * intel + 4.5 * rank
		"rock_spike": damage = 2000 + 19 * intel + 120 * (rank - 30)
		"atlas":
			damage = 4000 + 15 * intel + 88 * rank
			pet = school.q
	return int(damage * pet * (1.0 + school.faith / divisor))

static func _flame_blast(c, school: Dictionary, key: String, target: int) -> void:
	# FlameBlast.cs:160-172 tests the selected foe's protection for each
	# hit. This changes received physical damage and does not stack.
	if c.status(key,"sundered"): return
	if c.status(c.enemies[target].key,"defense"):
		if key in c.statuses: c.statuses[key].erase("defense")
		return
	var multiplier: float = 1.8 + school.intel / 500.0 + (school.level + school.gear) * 0.012 * school.q
	multiplier *= 1.0 + school.faith / 3000000.0
	F.grant_factor(c,key,"sundered",c.rng.randi_range(5,7),multiplier)

static func _damage(c, row: Dictionary, school: Dictionary, target: int, e: Dictionary, base: int) -> int:
	var effect: String = row.effect
	if effect == "ares": return e.hp
	if effect == "life_altar": return 1 if e.get("scaled",false) else maxi(1,int(e.hp / 2.0))
	var damage := int(base * F.element(row.element,F.enemy_element(e)))
	# In 25 source handlers the first random bound negates a negative
	# minimum. Both bounds are +10%, so these consume no RNG draw.
	match effect:
		"forest_strike","wrath_of_the_land": pass
		"inferno": damage += c.rng.randi_range(int(-0.12 * damage),int(0.12 * damage))
		"life_draw": damage += c.rng.randi_range(0,int(0.15 * damage))
		_: damage += int(damage * 0.1)
	if effect == "flame_blast": _flame_blast(c,school,e.key,target)
	if c.status("hero","spell_power"):
		damage = int(damage * F.factor(c,"hero","spell_power"))
	elif c.status("hero","spell_weakened"):
		damage = int(damage / F.factor(c,"hero","spell_weakened"))
	# Only Fireball subtracts the mob penalty after percentage resistance.
	var penalty: int = 200 + (e.level - 50) * 5 if e.level > 50 else 0
	if effect != "fireball": damage -= penalty
	var resisted := minf(0.12,F.resistance(school.intel,e))
	damage = int(damage - damage * resisted)
	if effect == "fireball": damage -= penalty
	if c.status(e.key,"magic_defense"):
		damage = int(damage / F.factor(c,e.key,"magic_defense"))
	elif c.status(e.key,"spell_exposed"):
		damage = int(damage * F.factor(c,e.key,"spell_exposed"))
	if effect in LIMITS: damage = mini(damage,LIMITS[effect])
	return maxi(1,damage)

static func _rain_heal(c, base: int) -> int:
	return int(base * (c.rng.randi_range(900,1100) / 1000.0 / 4.0))

static func _rain_of_grace(c, base: int, title: String) -> void:
	# RainOfGrace.cs:263-279 rolls separately for each living participant,
	# including the combat pet. Vale tracks HP only for the hero's pet.
	var party: Array = [c.profile] + c.party
	for seat in party.size():
		if party[seat].hp > 0:
			c.Techniques.heal(c,seat,_rain_heal(c,base),title)
	var id: String = c.profile.pet
	if c.pet_health.get(id,0) > 0:
		var amount := mini(_rain_heal(c,base),c.pet_sheets[id].max_hp - c.pet_health[id])
		c.pet_health[id] += amount
		c.note("hero","pet","%s restored %d HP to your pet." % [title,amount],"+%d"%amount,"heal")

static func cast(c, row: Dictionary, target: int, hits: Array[int]) -> void:
	var p = c.profile
	var school := F.school(p,row)
	var base := base_damage(row,school,p.current_class())
	if EFFECTS[row.effect] != 0: base += F.wand_bonus(p,base)
	var projectile := "fire" if row.element == "Fire" else "magic"
	for id in hits:
		if not c.living(id): continue
		var e: Dictionary = c.enemies[id]
		var damage := 0
		var immune: bool = row.effect == "ares" and (e.boss or e.get("scaled",false))
		if not immune and F.chance(c.rng,F.magic_hit(p,e)):
			damage = _damage(c,row,school,target,e,base)
			c.hurt("hero",id,damage,row.name,false,projectile)
		else:
			c.note("hero",e.key,"%s missed %s." % [row.name,c.name_of(id)],"Miss","miss")
		# The source uses the rolled damage even if it exceeds remaining HP.
		if row.effect in ["vampirism","life_draw"]:
			var amount := maxi(1 if row.effect == "life_draw" else 0,int(damage * 0.7))
			c.Techniques.heal(c,0,amount,row.name)
	if row.effect == "rain_of_grace": _rain_of_grace(c,base,row.name)
