extends RefCounted
## Wild ratings live in enemy_stats.gd. Trained companions use the same
## attribute order as travelers.
const Progression = preload("res://scripts/foe_progression.gd")
const ATTRIBUTES = ["STR", "DEX", "INT", "CHA", "LUK", "CON"]
const GION = ["wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep"]
const LEGACY = ["slime","fox","hare"]
const SPECIES = {
	"slime":{"description":"Dew beads on its back as it bounces.",
		"name":"Dew Slime", "element":"Water",
		"base":[5,5,10,7,6,9], "growth":"INT", "secondary":"CON", "moves":["Bounce","Tidal Bell"]},
	"fox":{"description":"A bright tail guides travelers through the evening.",
		"name":"Cinder Fox", "element":"Fire",
		"base":[10,7,6,8,5,6], "growth":"STR", "secondary":"CHA", "moves":["Pounce","Ember Arc"]},
	"hare":{"description":"Its long ears catch the faintest rustle of clover.",
		"name":"Clover Hare", "element":"Wood",
		"base":[8,10,5,6,8,5], "growth":"DEX", "secondary":"LUK", "moves":["Double Kick","Briar Star"]},
	"wood_rat":{"description":"Only the thorns give it away when it hides its tail among the flower buds.","color":"568034",
		"name":"Wood Rat","element":"Wood",
		"base":[7,10,6,5,7,7],"growth":"DEX","secondary":"LUK","moves":["Bramble Dash","Seed Volley"]},
	"metal_slug":{"description":"Its brass shell rings like a bell when it bumps into a sleeping friend.","color":"955920",
		"name":"Metal Slug","element":"Metal",
		"base":[7,5,7,6,6,11],"growth":"CON","secondary":"STR","moves":["Alloy Rush","Silver Shards"]},
	"water_spider":{"description":"Two black eyes peeking through the ice are often your only warning.","color":"247fa2",
		"name":"Water Spider","element":"Water",
		"base":[6,8,10,6,6,6],"growth":"INT","secondary":"DEX","moves":["Web Strike","Tide Snare"]},
	"fire_beetle":{"description":"A flash of orange splits the rock just before its wing cases spring open.","color":"c9552c",
		"name":"Fire Beetle","element":"Fire",
		"base":[9,7,8,5,6,7],"growth":"STR","secondary":"INT","moves":["Horn Charge","Cinder Burst"]},
	"earth_slime":{"description":"Every scowl opens a new seam in its clay. Rain smooths them away.","color":"a05a2a",
		"name":"Earth Slime","element":"Earth",
		"base":[6,6,9,5,6,10],"growth":"CON","secondary":"INT","moves":["Mud Bounce","Stone Spire"]},
	"light_bull":{"description":"The little cross on its collar shines brightest when it stands guard.","color":"b2751b",
		"name":"Light Bull","element":"Light",
		"base":[10,5,6,7,5,9],"growth":"STR","secondary":"CON","moves":["Sun Stampede","Dawn Beam"]},
	"dark_sheep":{"description":"Lightning crawls along its horns. Red eyes watch from behind a cracked mask.","color":"5a4884",
		"name":"Dark Sheep","element":"Dark",
		"base":[6,6,9,9,6,6],"growth":"CHA","secondary":"INT","moves":["Night Ram","Dusk Veil"]},
}
const ADVANTAGE = {"Water":"Fire","Fire":"Metal","Metal":"Wood","Wood":"Earth","Earth":"Water","Light":"Dark","Dark":"Light"}
## Midtones for infused equipment, Magic orbs and function captions.
const TINTS := {
	"Fire":Color("#ef3235"), "Wood":Color("#2fbd60"), "Water":Color("#329cf2"),
	"Earth":Color("#c6803c"), "Metal":Color("#92c5d9"), "Light":Color("#ffdb69"),
	"Dark":Color("#9052da")
}
const OLD_BONUS = {"fox":"Wood","hare":"Water","slime":"Fire"}

static func collection(profile) -> Array:
	var ids := GION.duplicate()
	for id in LEGACY:
		if not profile.first_pet(id).is_empty() or id in profile.dolls: ids.append(id)
	return ids
const ELEMENT_BONUS := 25
const BASE_MP := 9
const MAX_LEVEL := 99
const NAME_LIMIT := 12
const BOND_GAIN := 3
const WALK_DISTANCE := 6000.0
const MAX_BOND := 100
const RELATIONSHIPS := {0:"New friend",10:"Friendly",30:"Trusting",50:"Devoted",60:"Loyal",80:"Kindred",100:"Inseparable"}
const ROLES = {"combat":0, "arms":30, "armor":50, "magic":60, "soul":80, "rest":0}
const SOUL_ROUNDS := 3

static func effect(stats: Dictionary, role: String) -> int:
	# Each support function draws from a different part of a pet's training.
	match role:
		"arms": return 1 + floori(stats.attributes[0] / 4.0)
		"armor": return 1 + floori(stats.attributes[5] / 7.0)
		"magic": return 1 + floori(stats.attributes[2] / 3.0)
		"soul": return 1 + floori((stats.attributes[2] + stats.attributes[3]) / 10.0)
	return 0

static func starter(hatched: bool) -> Dictionary:
	return {"level":1, "xp":0, "bond":10 if hatched else 0}

static func threshold(level: int) -> int:
	return 24 * level if level < MAX_LEVEL else 0

static func individual(species: String, origin: String, location: String, owner: String, id: String, progress: Dictionary) -> Dictionary:
	return {
		"species":species, "origin":origin, "location":location, "owner":owner,
		"level":progress.level, "xp":progress.xp, "bond":progress.bond,
		"nickname":progress.get("nickname",""), "favorite":false, "travel":0.0, "fed":false, "recent":"",
		"seed":id.sha256_text().left(8).hex_to_int(),
		"attributes":progress.get("attributes",_legacy_attributes(species,progress.level))
	}

static func valid(record: Variant) -> bool:
	if not valid_progress(record) or record.get("species") not in SPECIES: return false
	for key in ["nickname","owner","origin","location","recent"]:
		if not record.get(key) is String: return false
	if record.nickname.length() > NAME_LIMIT or record.nickname != record.nickname.strip_escapes(): return false
	if not record.get("favorite") is bool or not record.get("fed") is bool: return false
	if not record.get("seed") is int or not record.get("travel") is float or not is_finite(record.travel) or record.travel < 0 or record.travel >= WALK_DISTANCE: return false
	if not record.get("attributes") is Array or record.attributes.size() != 6: return false
	var gains: int = record.level - 1
	var total := 0
	for i in ATTRIBUTES.size():
		var stat = record.attributes[i]
		var base: int = SPECIES[record.species].base[i]
		if not stat is int or stat < base or stat > base + gains * 5: return false
		total += stat - base
	return total == gains * 5 or (gains > 0 and total == gains * 5 - 2)

static func valid_progress(record: Variant) -> bool:
	if not record is Dictionary: return false
	for key in ["level","xp","bond"]:
		if not record.get(key) is int: return false
	if record.level < 1 or record.level > MAX_LEVEL or record.bond < 0 or record.bond > MAX_BOND:
		return false
	return record.xp >= 0 and record.xp < maxi(1, threshold(record.level))

static func relationship(bond: int) -> String:
	var title := ""
	for threshold_value in RELATIONSHIPS:
		if bond >= threshold_value: title = RELATIONSHIPS[threshold_value]
	return title

static func next_role(bond: int) -> String:
	for role in ROLES:
		if ROLES[role] > bond:
			return "%s at %d Bond" % [role.capitalize(),ROLES[role]]
	return "All functions unlocked"

static func unlocks(before: int, after: int) -> String:
	var names := PackedStringArray()
	for role in ROLES:
		if before < ROLES[role] and ROLES[role] <= after: names.append(role.capitalize())
	return ", ".join(names)

static func add_bond(record: Dictionary, amount: int, source: String) -> int:
	var gained := clampi(amount,0,MAX_BOND - record.bond)
	if gained > 0:
		record.bond += gained
		record.recent = "%s +%d" % [source,gained]
	return gained

static func reward(record: Dictionary, amount: int) -> bool:
	if amount <= 0: return false
	var before: int = record.level
	record.fed = false
	add_bond(record,BOND_GAIN,"Victory")
	record.xp += Progression.pet_xp(amount)
	while record.level < MAX_LEVEL and record.xp >= threshold(record.level):
		record.xp -= threshold(record.level)
		_grow(record)
		record.level += 1
	if record.level == MAX_LEVEL: record.xp = 0
	return before != record.level

const BLOCK_LEVELS := 6

static func potential(record: Dictionary) -> Array:
	var species: Dictionary = SPECIES[record.species]
	var primary := ATTRIBUTES.find(species.growth)
	var secondary := ATTRIBUTES.find(species.secondary)
	var other := [0,1,2,3,4,5]
	other.erase(primary)
	other.erase(secondary)
	var rng := RandomNumberGenerator.new()
	rng.seed = record.seed
	var bias := rng.randi_range(-1,1)
	var weights := [3,3,3,3,3,3]
	weights[primary] = 12 + bias
	weights[secondary] = 6 - bias
	weights[other.pop_at(rng.randi_range(0,3))] += 1
	weights[other[rng.randi_range(0,2)]] -= 1
	return weights

static func _grow(record: Dictionary) -> void:
	var primary := ATTRIBUTES.find(SPECIES[record.species].growth)
	var pool := potential(record)
	pool[primary] -= BLOCK_LEVELS
	record.attributes[primary] += 1
	var offset: int = (record.level - 1) % BLOCK_LEVELS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([record.seed,record.level - offset])
	var prior_draws := 4 * offset
	for i in prior_draws + 4:
		var draw := rng.randi_range(1,4 * BLOCK_LEVELS - i)
		for stat in ATTRIBUTES.size():
			draw -= pool[stat]
			if draw <= 0:
				pool[stat] -= 1
				if i >= prior_draws: record.attributes[stat] += 1
				break

static func gains(before: Dictionary, after: Dictionary) -> String:
	var changes := PackedStringArray()
	for i in ATTRIBUTES.size():
		var added: int = after.attributes[i] - before.attributes[i]
		if added: changes.append("%s +%d" % [ATTRIBUTES[i],added])
	for pool in ["max_hp","max_mp"]:
		var added: int = after[pool] - before[pool]
		if added: changes.append("%s +%d" % [pool.right(2).to_upper(),added])
	return "   ".join(changes)

static func _legacy_attributes(id: String, level: int) -> Array:
	var species: Dictionary = SPECIES[id]
	var gains := maxi(0,level - 1)
	var attrs: Array = species.base.duplicate()
	for i in ATTRIBUTES.size():
		if ATTRIBUTES[i] == species.growth: attrs[i] += gains * 2
		elif ATTRIBUTES[i] == species.secondary: attrs[i] += gains
		else: attrs[i] += floori(gains / 2.0)
	return attrs

static func sheet(id: String, record: Dictionary, traveler_cha: int) -> Dictionary:
	var species: Dictionary = SPECIES[id]
	var gains: int = record.level - 1
	var attrs: Array = record.attributes.duplicate()
	var strength: int = attrs[0]
	var dex: int = attrs[1]
	var intelligence: int = attrs[2]
	var bond_bonus := floori((record.bond + 2 * attrs[3]) / 30.0)
	var support := floori(traveler_cha / 8.0) + bond_bonus
	var attack := 2 + floori(strength * .4) + support
	# Mana grows in complete casts. All species can use three moves at level 1.
	var mana_gains: int = gains + intelligence - species.base[2]
	return {
		"level":record.level, "xp":record.xp, "next_xp":threshold(record.level),
		"potential":potential(record), "bond":record.bond, "bond_bonus":bond_bonus, "attributes":attrs, "growth":species.growth,
		"max_hp":12 + 2 * attrs[5] + 2 * gains, "max_mp":BASE_MP + 3 * floori(mana_gains / 3.0),
		"attack":attack, "skill":attack + 2 + floori(dex / 3.0),
		"magic":5 + floori(intelligence * .6) + support,
		"guard":1 + floori(dex / 5.0), "crit":mini(25, attrs[4]),
		"strong_against":OLD_BONUS.get(id,ADVANTAGE[species.element]), "moves":species.moves
	}
