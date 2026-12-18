extends RefCounted
## Jobs stay stable for the save, wardrobe and pet systems. A specialization
## adds a branch to the job and promotion retains everything on that branch.
const Effects = preload("res://scripts/foe_effects.gd")
const F = preload("res://scripts/foe_formulas.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Areas = preload("res://scripts/areas.gd")
const WEAPONS = {"Axeman":"Oak Axe","Bladesman":"Oak Blade","Beastmaster":"Trail Whip","Trader":"Trail Abacus"}
const WEAPON_TRADES = {
	"Axeman":"axe","Bladesman":"blade","Swordsman":"swordmaking",
	"Beastmaster":"whipmaking","Trader":"abacus","Diviner":"macemaking"
}
# For quest entries with no quest on this map, demonstrate a related move
# and finish the encounter. Only victories after meeting the rank count.
const TRIALS = {
	"axe_flash":"axe_rain", "haymaker":"axe_flash", "air_blade":"blade_wave",
	"phoenix":"air_blade", "air_sword":"quaker", "draco":"air_sword",
	"merge":"synchron", "unleash":"merge", "qi_fist":"fist_wave", "morale":"fury",
	"holy_star":"holy_ghost", "angels_call":"bless", "weakness":"poison_cloud", "chaos_gate":"nightmare",
	"ares":"metal_crush", "ice_worm":"ice_spike", "hephaestus":"blood_boil",
	"atlas":"rock_spike", "force_of_nature":"pontifex_giant_mallet"
}
const HEALS = [
	"lesser_healing_force","healing_force","greater_healing_force","qi_flow","qi_heal",
	"recovery","holy_glow","miracle","cherubic_chorus","healing_spring"
]
const HOMES = ["town","gion","village"]

static func valid(p) -> bool:
	if (p.job == "" or p.apprentice) and p.specialization != "": return false
	if p.specialization == "":
		if p.advanced: return false
	elif p.specialization not in Skills.PATHS[p.job] or p.level < 10 or (p.advanced and p.level < 60): return false
	if p.sealed_count < 0 or p.prayer_ticks not in range(7) or p.charm_until < 0: return false
	if p.prayer_ticks > 0 and not p.knows("prayer"): return false
	if p.encounter_charm != "" and (p.encounter_charm not in ["innocent","magnet"] or not _saved_unlock(p,p.encounter_charm)): return false
	var checked := {}
	for id in p.trials:
		if id not in TRIALS or id in checked or not _saved_unlock(p,id) or not _saved_unlock(p,TRIALS[id]): return false
		checked[id] = true
	if not p.waypoints.is_empty() and not _saved_unlock(p,"rainbow_bridge"): return false
	for index in p.waypoints:
		var point = p.waypoints[index]
		if index not in ["0","1","2"] or not point is Dictionary: return false
		if point.get("area") not in Areas.HOME or not point.get("spot") is Vector2 or not point.spot.is_finite(): return false
	return true

# A pre-rank traveler can retain previously earned trial flags, destinations
# and active field charms. Casting still goes through the live school check.
static func _saved_unlock(p, id: String) -> bool:
	return p.knows(id) or legacy_unlock(p,id)

static func legacy_unlock(p, id: String) -> bool:
	var row := Skills.get_skill(id)
	if row.is_empty() or row.kind == "passive" or row.rank_school == "": return false
	if id in TRIALS and id not in p.trials: return false
	return row.job in [p.specialization,p.current_class()] and p.level >= row.rank

static func _rank_lock(p, row: Dictionary) -> String:
	if row.rank_school != "":
		if p.skill_rank(row.rank_school) < row.rank:
			return "Requires %s rank %d." % [row.rank_school.capitalize(),row.rank]
	elif p.level < row.rank: return "Requires level %d." % row.rank
	return ""

const APPRENTICE_SKILLS := {
	"Soldier":["impact","block"],
	"Journeyman":["acceleration","play_dead","hide"],
	"Diviner":["prayer","enchant_blade","timber_strike"]
}

static func apprentice_lessons(job: String) -> String:
	var names := PackedStringArray()
	for id in APPRENTICE_SKILLS[job]: names.append(Skills.get_skill(id).name)
	return ", ".join(names)

static func skill_lock(p, id: String) -> String:
	var row := Skills.get_skill(id)
	if row.is_empty(): return "Unknown technique."
	if p.testing_skills(): return ""
	if p.job == "": return "Visit the class trainer in Gion."
	if p.apprentice:
		return "" if id in APPRENTICE_SKILLS[p.job] else "Choose your class in Bluebird at level 10."
	if row.job not in [p.job, p.specialization, p.current_class()]:
		return "Requires %s." % row.job
	var locked := _rank_lock(p,row)
	if not locked.is_empty(): return locked
	if row.whip_rank > 0 and (not p.knows("whip_skill") or p.skill_rank("whip_skill") < row.whip_rank):
		return "Requires Whip rank %d." % row.whip_rank
	if row.requires != "" and not p.knows(row.requires):
		return "Learn %s first." % Skills.get_skill(row.requires).name
	# Keep Chaos Gate for dark casters who earned it under the old seal rule.
	if row.captures > 0 and p.sealed_count >= row.captures: return ""
	if id in TRIALS and id not in p.trials:
		return "Win using %s." % Skills.get_skill(TRIALS[id]).name
	if row.trainer_rank > 0 and Skills.trainer_rank(p,row.group) < row.trainer_rank:
		return "Requires %s grade %d." % [row.group,row.trainer_rank]
	return ""

static func complete_trials(p, moves: Array) -> Array[String]:
	var learned: Array[String] = []
	for id in TRIALS:
		if id in p.trials or TRIALS[id] not in moves: continue
		var row := Skills.get_skill(id)
		if row.captures > 0 and p.sealed_count >= row.captures: continue
		if row.job in [p.specialization,p.current_class()] and _rank_lock(p,row).is_empty():
			p.trials.append(id)
			learned.append(row.name)
	return learned

static func equipment_error(p, id: String) -> String:
	if p.testing_skills(): return "" if Skills.all().has(id) else "Unknown technique."
	var weapon: String = p.equipment.get("weapon","")
	match id:
		"block","protection","shield_strike":
			if p.gear_visual(p.equipment.get("offhand",""),p.job) != "shield": return "Equip your shield."
		"beastmaster_fist","fist","trader_fist","breaking_fist","smashing_fist","fist_bust","fist_wave","qi_fist":
			if weapon != "": return "Unequip your weapon first."
		"axe_skill","windy_axe","thunder_axe","axe_rain","axe_flash","haymaker", \
		"blade_skill","lightning_blade","slashing_blade","blade_wave","air_blade","phoenix", \
		"sword_skill","flying_sword","windy_sword","quaker","air_sword","draco", \
		"whip_skill","god_of_beast_impact","abacus","magic_wand":
			# An alternate staff can have its own mesh and still use Magic Wand.
			var kind: String = p.gear_item(weapon,p.job).get("weapon_type",p.gear_visual(weapon,p.job))
			if weapon in p.Quiz.WEAPONS or weapon in p.ShopGear.ITEMS:
				var expected: String = {"Axeman":"axe","Bladesman":"blade","Swordsman":"sword"}.get(p.specialization,"staff" if p.job == "Diviner" else "")
				if kind != expected: return "Equip your %s." % p.item_name("weapon")
			elif kind != p.gear_visual("weapon",p.job): return "Equip your %s." % p.item_name("weapon")
			# Several trades share a model. Keep crafted blades, swords and
			# axes distinct while the starter adapts to the chosen branch.
			var recipe: Array = p.Work.find_item(weapon)
			var path: String = p.job if p.job == "Diviner" else p.specialization
			if not recipe.is_empty() and recipe[0] != WEAPON_TRADES.get(path,""):
				return "Equip your %s." % p.item_name("weapon")
	return ""

static func spell_multiplier(p, element: String) -> float:
	if p.knows("divine_guardianship"): return 1.1
	match element:
		"Light": return 1.1 if p.knows("light_magic") else 1.0
		"Dark": return 1.1 if p.knows("dark_magic") else 1.0
		_: return 1.1 if p.knows("element_control") else 1.0

static func field_error(p, id: String) -> String:
	var reason := skill_lock(p,id)
	if reason != "": return reason
	var row := Skills.get_skill(id)
	if row.use not in ["both","field"]: return "Cannot use this in the field."
	# Test casts can repeat even at full health or during Prayer recovery.
	# Keep the normal area and destination checks for travel and encounters.
	if not p.testing_skills():
		var cost := Skills.mana(p,row,true)
		if p.mp < cost: return "Need %d MP." % cost
		if row.effect in HEALS and p.hp >= p.max_hp(): return "Your HP is full."
		if row.effect == "prayer":
			if p.prayer_ticks > 0: return "Already praying."
			if p.mp >= p.max_mp(): return "Your MP is full."
			if p.hp <= p.prayer_cost(): return "You need more HP to pray."
	match row.effect:
		"dark_ritual":
			if p.quest != "complete" or (p.area not in ["gion","village"] and p.area not in Areas.Grasslands.HOME):
				return "Use in the grasslands, Gion or Bluebird Village."
			if p.area=="gion" and Areas.Gion.sheltered(p.spot): return "Leave the village gates to start a battle."
		"chaos_gate","rainbow_bridge","town_portal":
			if p.quest != "complete": return "Finish the Village Head’s errand first."
		"bridge_of_light","home_portal":
			if p.area == "town" and p.spot == Areas.HOME.town: return "You are already home."
	return ""

static func apply_field(p, row: Dictionary, destination: String) -> bool:
	var effect: String = row.effect
	if effect in HEALS:
		p.hp = mini(p.max_hp(),p.hp + Effects.healing(p,effect,true))
	else:
		match effect:
			"prayer":
				p.hp -= p.prayer_cost()
				p.prayer_ticks = 6
			"innocent","magnet":
				p.encounter_charm = effect
				p.charm_until = p.minutes + F.CHARM_DURATION
			"rainbow_bridge":
				if destination not in p.waypoints: return false
				var point: Dictionary = p.waypoints[destination]
				if not Areas.new(point.area).walkable(point.spot): return false
				p.area = point.area
				p.spot = point.spot
			"bridge_of_light","home_portal","chaos_gate","town_portal":
				if effect == "chaos_gate":
					var places := HOMES.duplicate()
					places.erase(p.area)
					destination = places.pick_random()
				elif effect != "town_portal":
					destination = "town"
				if destination not in HOMES: return false
				p.area = destination
				p.spot = Areas.HOME[destination]
			"dark_ritual": pass # main.gd starts the encounter after the checkpoint.
			_: return false
	p.mp -= Skills.mana(p,row,true)
	return true
