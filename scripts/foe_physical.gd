extends RefCounted
## Ordinary player skill handlers. See docs/foe-formulas/skills.md and combat.md.
## The command layer validates the cast and pays up front, except for Cash,
## which takes the coins only after the accuracy roll.
const F = preload("res://scripts/foe_formulas.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const EFFECTS = [
	"double_combo","triple_combo","quadruple_combo","impact","rush","charge",
	"windy_axe","thunder_axe","axe_rain","axe_flash","haymaker",
	"lightning_blade","slashing_blade","blade_wave","air_blade","phoenix",
	"flying_sword","windy_sword","quaker","air_sword","draco",
	"breaking_fist","smashing_fist","fist_bust","fist_wave","qi_fist",
	"cash","cash_flow","cash_rain","merge","synchron","unleash","god_of_beast_impact"
]
const COMBOS = {"double_combo":2,"triple_combo":3,"quadruple_combo":4}
const NON_ELEMENT = ["air_sword","draco","haymaker"]
const FACTORS = {
	"axe_skill":0.165,"blade_skill":0.18,"sword_skill":0.108,"magic_wand":0.02,
	"whip_skill":0.04,"abacus":0.085,"fist":0.1,"trader_fist":0.1,"beastmaster_fist":0.1
}

static func _passive(p, group: String) -> String:
	if p.testing_skills():
		match group:
			"Axe","Advanced Axe": return "axe_skill"
			"Blade","Advanced Blade": return "blade_skill"
			"Sword","Advanced Sword": return "sword_skill"
			"Fist","Advanced Fist": return "fist"
			"Coin Strike": return "abacus"
			"Expert Beast Lore","Expert Animal Training","Expert Whip": return "whip_skill"
	return Mastery.weapon_skill(p)

static func _arms(p) -> Array:
	var id := F.support(p,"arms")
	if id.is_empty(): return []
	return p.pet_stats(id).attributes

# SkillUtils.cs:961–1221. Weapon affixes count before the 255 cap.
static func _weapon_rank(p, skill: String, slot: String, hit := false) -> int:
	var school := F.Gear.weapon_school(p.equipment.get(slot,""))
	# Extra weapon attributes are read even if a matching container was
	# absent. The hit handler tests Whip (2131), while Noravia.cs:214
	# grants WhipSkill (34), the skill the damage handler actually reads.
	var trained := F.rank(p,skill) if not skill.is_empty() else 0
	if hit and skill == "whip_skill" and not p.testing_skills(): trained = 0
	if school.is_empty(): return trained
	if school == "fist" and skill in ["beastmaster_fist","trader_fist"]: trained = 0
	return mini(255,trained + F.extra(p,school,[slot]))

# UserInfo.CalcDamage and SkillUtils.CalculateSCWeaponDamageBonus. Existing Vale
# items add attributes via stats(). Five is neutral after FOE's weapon −5,
# and also represents the fighting gloves for Vale's unarmed passives.
static func weapon_bonus(p, group := "") -> int:
	var slot := F.weapon_slot(p)
	var weapon := F.rating(p,slot,"damage",5)
	var skill := _passive(p,group)
	var factor: float = FACTORS.get(skill,0.02)
	if slot=="hands" and skill!="fist": factor = 0.02
	var bonus := int(weapon * (_weapon_rank(p,skill,slot) * factor))
	var arms := _arms(p)
	if not arms.is_empty():
		bonus = int(bonus + bonus * minf(3.0,arms[2] / 400.0))
	return weapon - 5 + bonus

static func rating(p, group := "") -> int:
	var strength: int = p.stats()[0]
	var base := 15 + int(strength * minf(9.0,0.1 + strength / 25.0))
	var arms := _arms(p)
	if not arms.is_empty(): base += int(base * (arms[0] * 0.0028))
	return base + weapon_bonus(p,group) + F.extra(p,"increase_damage")

static func hit_rating(p, group := "") -> int:
	var base: int = 5 * p.stats()[1] + 7
	var slot := F.weapon_slot(p)
	var hit := F.rating(p,slot,"hit_rate")
	var skill := _passive(p,group)
	var trained := _weapon_rank(p,skill,slot,true)
	var bonus := int(hit * (trained * 0.02))
	var arms := _arms(p)
	if not arms.is_empty():
		if trained > 0: bonus = int(bonus + minf(2.0,1.0 + arms[1] * 0.001))
		base += int(base * (arms[1] * 0.2 / 100.0))
	return base + hit + bonus + F.extra(p,"increase_hit")

# The stage uses two dynamic ranks instead of the server's two fixed five-seat
# ranks. Only random follow-ups use RNG, never a row or cross preview.
static func targets(c, row: Dictionary, target: int) -> Array[int]:
	var ids: Array[int] = []
	var effect: String = row.effect
	if effect not in ["quaker","air_sword","axe_rain","fist_wave","qi_fist"]: return ids
	if not c.living(target): return ids
	ids.append(target)
	var front: int = c.Techniques.front_size(c.enemies.size())
	var pool: Array[int] = []
	for e in c.enemies:
		var id: int = e.id
		if id == target or e.hp <= 0: continue
		var gap := absi(id % front - target % front)
		var same := (id < front) == (target < front)
		match effect:
			"quaker":
				if gap <= 1: ids.append(id)
			"air_sword":
				if same and gap == 1: ids.append(id)
			"axe_rain":
				if same or gap == 0: ids.append(id)
			_: pool.append(id)
	var limit := 6 if effect == "fist_wave" else 5
	if pool.size() <= limit:
		ids.append_array(pool)
	else:
		for i in limit: ids.append(pool.pop_at(c.rng.randi_range(0,pool.size()-1)))
	return ids

static func evasion(c, id: int) -> float:
	var e: Dictionary = c.enemies[id]
	return modified_evasion(c,e.key,F.EnemyStats.dodge(e.level,F.target_stats(e)))

# SkillUtils.GetEvasionOnEffects preserves fractions until EvasionIncrease.
static func modified_evasion(c, key: String, dodge: float) -> float:
	if dodge < 1.0: return 1.0
	dodge += c.status(key,"counter")
	dodge /= F.factor(c,key,"exposed")
	if c.status(key,"evasion"): dodge = int(dodge * F.factor(c,key,"evasion"))
	return dodge

static func accuracy(c, actor: String, hit: float) -> float:
	if hit < 1.0: return 1.0
	# SkillUtils applies HitDecrease by multiplication. Older Vale grants only
	# have a percentage penalty, represented here as a divisor.
	var blind: Dictionary = c.statuses.get(actor,{}).get("blinded",{})
	if blind.has("factor"): hit *= blind.factor
	elif not blind.is_empty(): hit /= F.factor(c,actor,"blinded")
	if c.status(actor,"accuracy"): hit = int(hit * F.factor(c,actor,"accuracy"))
	return hit

static func _lands(c, effect: String, primary: int, id: int, hit: int) -> bool:
	var key: String = c.enemies[id].key
	if id == primary and effect in ["draco","qi_fist","fist_wave"]: return true
	if effect in COMBOS or effect in ["impact","rush","charge","windy_axe","thunder_axe","axe_flash","haymaker"]:
		if c.status("hero","sure_hit"): return true
	# Axe Rain checks the recipient's SureHit flag.
	if effect == "axe_rain" and c.status(key,"sure_hit"): return true
	var against := id
	if effect in ["quaker","air_sword","draco","fist_wave","qi_fist","cash_flow","merge","god_of_beast_impact"]:
		against = primary
	# Smashing Fist uses the second foe's dodge with the first foe's FullEvade.
	var evade := primary if effect == "smashing_fist" else against
	if c.status(c.enemies[evade].key,"mirage"): return false
	if effect == "fist_bust": return true
	var h: float = hit
	if effect not in ["axe_flash","haymaker","blade_wave","windy_sword","cash","synchron"]:
		h = accuracy(c,"hero",hit)
	var dodge := evasion(c,against)
	var coefficient := 1.6
	match effect:
		"thunder_axe": coefficient = 1.0
		"cash_rain": coefficient = 1.5
		"smashing_fist":
			if id != primary: coefficient = 1.2
		"phoenix": return F.chance(c.rng,clampf(h * 1.7 / (h + dodge) + 0.3,0.05,1.0))
	return F.chance(c.rng,F.physical_hit(h,dodge,coefficient))

static func subtract_defense(c, defense: int, amount: int) -> int:
	return int(amount - (defense + 5) * (c.rng.randi_range(1000,2000) * 0.0001))

static func outgoing(c, actor: String, amount: int) -> int:
	if amount < 1: return 0
	amount += c.status(actor,"crit_hit")
	if c.status(actor,"weakened"): return int(amount / F.factor(c,actor,"weakened"))
	return int(amount * F.factor(c,actor,"attack") * F.factor(c,actor,"morale"))

# SkillUtils.GetReceivedDamageOnEffects applies each modifier to the
# previously truncated value. Defend is 0.5 in Battle.cs:5082,8353.
static func received(c, key: String, amount: int) -> int:
	if amount < 1: return 1
	amount = int(amount / F.factor(c,key,"defense"))
	if c.status(key,"defend"): amount = int(amount * 0.5)
	return int(amount * F.factor(c,key,"sundered"))

# Unleash is a separate attack by each combat pet. The other ordinary
# techniques use the traveler's equipped Arms pet, including at level one.
static func element(p, effect := "") -> String:
	if effect in NON_ELEMENT or (effect not in ["","attack","feint"] and effect not in EFFECTS): return ""
	return p.pet_element("combat") if effect == "unleash" else F.attack_element(p)

# Standard FOE physical ranks. Mixed ranks are neutral. The broader
# non-element and pet attack helpers always apply 1.2 on opposing sides.
static func row_factor(c, p, id: int, pet := false) -> float:
	var front: bool = p.front_row() != pet
	var other: bool = id < c.Techniques.front_size(c.enemies.size())
	if front != other: return 1.
	return 1.2 if front else .8
static func damage(c, p, id: int, amount: int, actor := "hero", effect := "") -> int:
	var e: Dictionary = c.enemies[id]
	var bypass := effect in NON_ELEMENT
	var qi := effect == "qi_fist"
	if not bypass:
		amount = int(amount * F.element(element(p,effect),F.enemy_element(e)))
	amount = int(amount * (1.2 if bypass else row_factor(c,p,id,effect=="unleash")))
	if not bypass and not qi and e.level > 50:
		amount = int(amount * (0.6 if e.level > 100 else 0.8))
	var subtract: bool = not bypass and not c.status(actor,"counter")
	var defense := F.EnemyStats.defense(F.target_stats(e)) if subtract else 0
	if qi and subtract: amount = subtract_defense(c,defense,amount)
	amount = received(c,e.key,outgoing(c,actor,amount))
	# Battle.cs:7604,7831,7900,8028. Even the non-elemental attacks
	# consult the traveler's attack attribute here. Unleash uses the pet.
	if effect != "unleash":
		amount = int(amount + amount * (F.faith(p,F.attack_element(p)) / 6500000.0))
	if not qi and subtract: amount = subtract_defense(c,defense,amount)
	return maxi(1,amount)

static func _pet_damage(p) -> int:
	if p.pet == "": return 0
	var sheet: Dictionary = p.pet_stats(p.pet)
	if sheet.is_empty(): return 0
	var strength: int = sheet.attributes[0]
	return 4 * strength + int(strength / 50.0) * sheet.level

# Keep post-defense multipliers outside damage(), especially for Blade.
static func _power(c, effect: String, d: int, id: int, primary: int) -> int:
	var p = c.profile
	var base := d + 1
	var post := 1.0
	match effect:
		"impact": base = int(2.5 * (d + 5))
		"rush": base = int(3.4 * d)
		"charge": base = int(4.8 * d)
		"windy_axe": base = int(1.5 * (d + 5))
		"thunder_axe": base = int(2.5 * (d + 5))
		"axe_rain": base *= 3
		"axe_flash": base = 5 * (d + 5)
		"haymaker": base = 6 * (d + 5)
		"lightning_blade": post = 1.7
		"slashing_blade": post = 2.5
		"blade_wave":
			base = d + 5
			post = 8
		"air_blade": post = 4
		"phoenix": post = 6
		"flying_sword": base = 2 * (d + 5)
		"windy_sword": base = 3 * (d + 5)
		"quaker": base *= 5
		"air_sword": base = int(6.8 * base)
		"draco": base *= 8 if id == primary else 6
		"breaking_fist","smashing_fist": base *= 2
		"fist_bust": base *= 8
		"fist_wave": base *= 6 if id == primary else 5
		"qi_fist": base *= 6
		"cash","cash_flow","cash_rain":
			var minimum: float = {"cash":3.5,"cash_flow":3.0,"cash_rain":2.5}[effect]
			var k := minf(6.0,0.9 + 0.04 * F.rank(p,"coin_strike")) + 0.01 * F.rank(p,"accounting")
			base = int((d + (2500 if effect == "cash" else 2000)) * maxf(minimum,k))
		"merge","synchron":
			base = int(4000 + (3.5 if effect == "merge" else 2.75) * d + 4 * _pet_damage(p) + 1.5 * p.stats()[3])
			if effect == "merge": base += c.rng.randi_range(-400,400)
		"god_of_beast_impact":
			base = 6 * (d + 2000) + 4 * mini(8000,_pet_damage(p)) + c.rng.randi_range(-200,200)
	var against := _defender(effect,id,primary)
	var result := int(post * damage(c,p,against,base,"hero",effect))
	if effect == "synchron": result += c.rng.randi_range(int(-0.1 * result),int(0.1 * result))
	return result

static func _defender(effect: String, id: int, primary: int) -> int:
	# Smashing Fist uses the primary target's defenses for both hits.
	return primary if effect == "smashing_fist" else id

static func _after(c, effect: String, key: String, landed: bool) -> void:
	var level := F.rank(c.profile,effect)
	if effect == "axe_flash" and not c.status(key,"stun"):
		c.grant(key,"stun",c.rng.randi_range(2,3))
	if effect == "impact" and not c.status(key,"exposed"):
		F.grant_factor(c,key,"exposed",1,1.2)
	if not landed: return
	if effect in ["rush","charge"]:
		var rush := effect == "rush"
		var chance := minf(0.7 if rush else 0.8,((25 if rush else 30) + int(level / 4.0)) * 0.01)
		if not c.status(key,"exposed"): F.grant_factor(c,key,"exposed",1,1.2 if rush else 0.8)
		c.grant(key,"off_balance",1)
		if F.chance(c.rng,chance) and not c.status(key,"stun"): c.grant(key,"stun",1)
	if effect in ["windy_axe","thunder_axe"] and F.chance(c.rng,minf(0.75,0.3 + level * 0.16)):
		if c.status(key,"evasion"):
			c.statuses[key].erase("evasion")
		elif not c.status(key,"exposed"):
			var value := minf(2.4,1.5 + level * 0.015) if effect == "windy_axe" else minf(3.5,2.0 + level * 0.016)
			F.grant_factor(c,key,"exposed",4,value)

static func _miss(c, row: Dictionary, id: int, actor := "hero") -> void:
	c.note(actor,c.enemies[id].key,"%s missed %s." % [row.name,c.name_of(id)],"Miss","miss")

static func _combo(c, row: Dictionary, id: int, d: int, hit: int) -> void:
	var count: int = COMBOS[row.effect]
	var amount := damage(c,c.profile,id,d + 5)
	var landed := _lands(c,row.effect,id,id,hit)
	var trained := false
	for i in count:
		if not c.living(id): break
		# A successful roll carries forward. Only misses reroll for the next hit.
		if not landed:
			_miss(c,row,id)
			if i + 1 < count:
				landed = F.chance(c.rng,F.physical_hit(accuracy(c,"hero",hit),evasion(c,id),1.6))
		else:
			var power := amount
			if count == 2 or i > 0: power = int(amount * (c.rng.randi_range(97,103) / 100.0))
			# DoubleCombo.cs:82–111,128–155 grants once on the first hit.
			if not trained:
				Mastery.physical(c,row.id,[power],1)
				trained = true
			c.hurt("hero",id,power,row.name)
		c.mark_melee(element(c.profile,row.effect),F.enemy_element(c.enemies[id]))

static func _unleash(c, row: Dictionary, hits: Array[int]) -> void:
	c.note("hero","hero",row.name + " · Party pets attack.",row.name)
	var team: Array = [c.profile] + c.party
	for seat in team.size():
		var member = team[seat]
		if member.hp <= 0 or member.pet == "": continue
		var sheet: Dictionary = member.pet_stats(member.pet)
		if sheet.is_empty() or (seat == 0 and c.pet_health.get(member.pet,0) <= 0): continue
		var actor := "pet" if seat == 0 else "buddy%d" % (seat-1)
		var id: int = hits[c.rng.randi_range(0,hits.size()-1)]
		# Pet.cs:483–492. The equipped school bonus is included in the sheet.
		var hit: int = sheet.hit
		var chance := F.physical_hit(accuracy(c,actor,hit),evasion(c,id),1.0)
		if c.status(c.enemies[id].key,"mirage") or not F.chance(c.rng,chance):
			_miss(c,row,id,actor)
		else:
			var base := int(1000 + 6 * _pet_damage(member) + 1.5 * c.profile.stats()[3])
			var amount := damage(c,member,id,base,actor,"unleash")
			c.hurt(actor,id,amount + int(amount * 0.1),row.name)
		c.mark_melee(element(member,row.effect),F.enemy_element(c.enemies[id]))

static func strike(c, row: Dictionary, target: int, hits: Array[int]) -> void:
	var p = c.profile
	var effect: String = row.effect
	if hits.is_empty():
		c.note("hero","hero",row.name + " found no target.","Miss","miss")
		return
	Mastery.cast(c,row)
	if effect == "unleash":
		_unleash(c,row,hits)
		return
	var primary := target if c.living(target) else hits[0]
	var d := rating(p,row.get("group",""))
	var hit := hit_rating(p,row.get("group",""))
	if effect in COMBOS:
		_combo(c,row,primary,d,hit)
		return
	var powers: Array[int] = []
	for id in hits:
		var landed := _lands(c,effect,primary,id,hit)
		if landed and effect == "cash" and not p.testing_skills():
			var coins: int = c.coin_cost(row,id)
			landed = p.gion_coins >= coins
			if landed: p.gion_coins -= coins
		if landed:
			var power := _power(c,effect,d,id,primary)
			powers.append(power)
			c.hurt("hero",id,power,row.name)
		else:
			_miss(c,row,id)
		c.mark_melee(element(p,effect),F.enemy_element(c.enemies[_defender(effect,id,primary)]))
		_after(c,effect,c.enemies[id].key,landed)
	Mastery.physical(c,row.id,powers,hits.size())
	if effect == "merge" and not p.testing_skills() and c.pet_health.get(p.pet,0) > 1:
		var cost := mini(500,c.pet_health[p.pet] - 1)
		c.set_pet_hp(p,p.pet,c.pet_health[p.pet] - cost)
		c.note("hero","pet","Merge cost your pet %d HP." % cost,"−%d" % cost)
