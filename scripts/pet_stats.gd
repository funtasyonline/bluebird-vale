extends RefCounted
## Wild ratings live in enemy_stats.gd. Trained companions use the same
## attribute order as travelers. Only progress is stored in a save slot.
const ATTRIBUTES = ["STR", "DEX", "INT", "CHA", "LUK", "CON"]
const GION = ["wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep"]
const LEGACY = ["slime","fox","hare"]
const SPECIES = {
	"slime":{"name":"Dew Slime", "element":"Water",
		"base":[5,5,10,7,6,9], "growth":"INT", "secondary":"CON", "moves":["Bounce","Tidal Bell"]},
	"fox":{"name":"Cinder Fox", "element":"Fire",
		"base":[10,7,6,8,5,6], "growth":"STR", "secondary":"CHA", "moves":["Pounce","Ember Arc"]},
	"hare":{"name":"Clover Hare", "element":"Wood",
		"base":[8,10,5,6,8,5], "growth":"DEX", "secondary":"LUK", "moves":["Double Kick","Briar Star"]},
	"wood_rat":{"name":"Wood Rat","element":"Wood",
		"base":[7,10,6,5,7,7],"growth":"DEX","secondary":"LUK","moves":["Bramble Dash","Seed Volley"]},
	"metal_slug":{"name":"Metal Slug","element":"Metal",
		"base":[7,5,7,6,6,11],"growth":"CON","secondary":"STR","moves":["Alloy Rush","Silver Shards"]},
	"water_spider":{"name":"Water Spider","element":"Water",
		"base":[6,8,10,6,6,6],"growth":"INT","secondary":"DEX","moves":["Web Strike","Tide Snare"]},
	"fire_beetle":{"name":"Fire Beetle","element":"Fire",
		"base":[9,7,8,5,6,7],"growth":"STR","secondary":"INT","moves":["Horn Charge","Cinder Burst"]},
	"earth_slime":{"name":"Earth Slime","element":"Earth",
		"base":[6,6,9,5,6,10],"growth":"CON","secondary":"INT","moves":["Mud Bounce","Stone Spire"]},
	"light_bull":{"name":"Light Bull","element":"Light",
		"base":[10,5,6,7,5,9],"growth":"STR","secondary":"CON","moves":["Sun Stampede","Dawn Beam"]},
	"dark_sheep":{"name":"Dark Sheep","element":"Dark",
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
		if id in profile.roster or id in profile.dolls: ids.append(id)
	return ids
const ELEMENT_BONUS := 25
const BASE_MP := 9
const MAX_LEVEL := 99
const BOND_GAIN := 3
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

static func valid(record: Variant) -> bool:
	if not record is Dictionary or record.size() != 3: return false
	for key in ["level","xp","bond"]:
		if not record.get(key) is int: return false
	if record.level < 1 or record.level > MAX_LEVEL or record.bond < 0 or record.bond > 100:
		return false
	return record.xp >= 0 and record.xp < maxi(1, threshold(record.level))

static func reward(record: Dictionary, amount: int) -> bool:
	if amount <= 0: return false
	var before: int = record.level
	record.bond = mini(100, record.bond + BOND_GAIN)
	record.xp += amount
	while record.level < MAX_LEVEL and record.xp >= threshold(record.level):
		record.xp -= threshold(record.level)
		record.level += 1
	if record.level == MAX_LEVEL: record.xp = 0
	return before != record.level

static func attributes_at(id: String, level: int) -> Array:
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
	var attrs := attributes_at(id,record.level)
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
		"bond":record.bond, "bond_bonus":bond_bonus, "attributes":attrs, "growth":species.growth,
		"max_hp":12 + 2 * attrs[5] + 2 * gains, "max_mp":BASE_MP + 3 * floori(mana_gains / 3.0),
		"attack":attack, "skill":attack + 2 + floori(dex / 3.0),
		"magic":5 + floori(intelligence * .6) + support,
		"guard":1 + floori(dex / 5.0), "crit":mini(25, attrs[4]),
		"strong_against":OLD_BONUS.get(id,ADVANTAGE[species.element]), "moves":species.moves
	}
