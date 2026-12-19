extends RefCounted
## Wild ratings live in enemy_stats.gd. Trained companions use the same
## attribute order as travelers.
const Progression = preload("res://scripts/foe_progression.gd")
const Growth = preload("res://scripts/foe_pet_growth.gd")
const ATTRIBUTES = ["STR", "DEX", "INT", "CHA", "LUK", "CON"]
const GION = ["wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep"]
const VALE = ["water_spider","fire_beetle","wood_rat"]
# Scripts/Items/BeastEgg.cs:65–72. The wider Gion roster stays catchable.
const EGG_POOL := ["earth_slime","wood_rat","water_spider","fire_beetle","metal_slug"]
# mob_data.sql (2025-02-09), rows 47–53,124,342,874. The type selects a
# growth profile, not a guaranteed highest percentage. Pet.cs:177–184.
const HATCH_STATS := [2,2,2,2,2,2]
const SPECIES = {
	"wood_rat":{"description":"Only the thorns give it away when it hides its tail among the flower buds.","color":"568034",
		"name":"Wood Rat","element":"Wood",
		"base":HATCH_STATS, "growth":"INT", "secondary":"CON", "moves":["Bramble Dash","Seed Volley"]},
	"metal_slug":{"description":"Its brass shell rings like a bell when it bumps into a sleeping friend.","color":"955920",
		"name":"Metal Slug","element":"Metal",
		"base":HATCH_STATS, "growth":"CON", "secondary":"STR", "moves":["Alloy Rush","Silver Shards"]},
	"water_spider":{"description":"Two black eyes peeking through the ice are often your only warning.","color":"247fa2",
		"name":"Water Spider","element":"Water",
		"base":HATCH_STATS, "growth":"CON", "secondary":"DEX", "moves":["Web Strike","Tide Snare"]},
	"fire_beetle":{"description":"A flash of orange splits the rock just before its wing cases spring open.","color":"c9552c",
		"name":"Fire Beetle","element":"Fire",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"STR", "moves":["Horn Charge","Cinder Burst"]},
	"earth_slime":{"description":"Every scowl opens a new seam in its clay. Rain smooths them away.","color":"a05a2a",
		"name":"Earth Slime","element":"Earth",
		"base":HATCH_STATS, "growth":"LUK", "secondary":"CON", "moves":["Mud Bounce","Stone Spire"]},
	"light_bull":{"description":"The little cross on its collar shines brightest when it stands guard.","color":"b2751b",
		"name":"Light Bull","element":"Light",
		"base":HATCH_STATS, "growth":"CON", "secondary":"DEX", "moves":["Sun Stampede","Dawn Beam"]},
	"dark_sheep":{"description":"Lightning crawls along its horns. Red eyes watch from behind a cracked mask.","color":"5a4884",
		"name":"Dark Sheep","element":"Dark",
		"base":HATCH_STATS, "growth":"INT", "secondary":"CHA", "moves":["Night Ram","Dusk Veil"]},
	"metal_rat":{"description":"Its brass tail blooms into a sunburst whenever it hears a bell.","color":"ab7017",
		"name":"Metal Rat","element":"Metal",
		"base":HATCH_STATS, "growth":"INT", "secondary":"DEX", "moves":["Lotus Rush","Clockwork Volley"]},
	"earth_hedgehog":{"description":"Stone spines tuck together like roof tiles when it curls up for a nap.","color":"905e39",
		"name":"Earth Hedgehog","element":"Earth",
		"base":HATCH_STATS, "growth":"LUK", "secondary":"CON", "moves":["Quill Roll","Boulder Burst"]},
	"metal_spider":{"description":"Its needle feet weave strands of gold between the grass stems.","color":"b2731f",
		"name":"Metal Spider","element":"Metal",
		"base":HATCH_STATS, "growth":"CON", "secondary":"INT", "moves":["Wire Snare","Gilded Web"]},
	"earth_butterfly":{"description":"A dusting of ochre trails behind its wings like golden pollen.","color":"a16728",
		"name":"Earth Butterfly","element":"Earth",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"LUK", "moves":["Dust Wing","Amber Gust"]},
	"metal_wolf":{"description":"A sentinel in bright armor. Its ears catch even the softest footsteps.","color":"aa730f",
		"name":"Metal Wolf","element":"Metal",
		"base":HATCH_STATS, "growth":"INT", "secondary":"STR", "moves":["Steel Claw","Silver Howl"]},
	"earth_lion":{"description":"A low rumble rolls through the ground when its crystal mane rattles.","color":"874426",
		"name":"Earth Lion","element":"Earth",
		"base":HATCH_STATS, "growth":"STR", "secondary":"CON", "moves":["Crag Pounce","Quaking Roar"]},
	"fire_bull":{"description":"A single stamp sends sparks dancing up its smoldering horns.","color":"b53827",
		"name":"Fire Bull","element":"Fire",
		"base":HATCH_STATS, "growth":"CON", "secondary":"STR", "moves":["Ember Charge","Blazing Stampede"]},
	"earth_poli":{"description":"It sharpens its twin blades on the very stones it rolls over.","color":"915d35",
		"name":"Earth Poli","element":"Earth",
		"base":HATCH_STATS, "growth":"CON", "secondary":"INT", "moves":["Twin Cut","Shale Storm"]},
	"fire_crab":{"description":"Lava glows through the cracks in its mighty pincers at dusk.","color":"bf4122",
		"name":"Fire Crab","element":"Fire",
		"base":HATCH_STATS, "growth":"CON", "secondary":"STR", "moves":["Pincer Snap","Magma Surge"]},
	"mud_eagle":{"description":"It watches for movement from a high perch before diving feet first.","color":"704637",
		"name":"Earth Vulture","element":"Earth",
		"base":HATCH_STATS, "growth":"LUK", "secondary":"DEX", "moves":["Talon Dive","Dust Squall"]},
	"dark_beetle":{"description":"Smoke seeps out through silver seams each time its wing cases open.","color":"695380",
		"name":"Dark Beetle","element":"Dark",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"INT", "moves":["Midnight Cut","Smoke Burst"]},
	"angel_butterfly":{"description":"Threads of gold catch the light along the edges of its pearl wings.","color":"cd9737",
		"name":"Angel Butterfly","element":"Light",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"CHA", "moves":["Halo Flutter","Opal Gale"]},
	"light_mouse":{"description":"A white lotus on its tail unfolds at the first sound of running water.","color":"ca8c36",
		"name":"Light Mouse","element":"Light",
		"base":HATCH_STATS, "growth":"INT", "secondary":"DEX", "moves":["Petal Dash","Lotus Flare"]},
	"black_bull":{"description":"Its bell makes no sound until it lowers its head to charge.","color":"524564",
		"name":"Black Bull","element":"Dark",
		"base":HATCH_STATS, "growth":"CON", "secondary":"STR", "moves":["Iron Horn","Shadow Stampede"]},
	"night_monkey":{"description":"Two red eyes and a curled tail give it away in the canopy.","color":"7e4979",
		"name":"Night Monkey","element":"Dark",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"INT", "moves":["Hook Claw","Lantern Snatch"]},
	"wisp":{"description":"It sticks out a golden tongue whenever its halo slips.","color":"c08b1f",
		"name":"Wisp","element":"Light",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"INT", "moves":["Ghost Tap","Guiding Light"]},
	"evil_vulture":{"description":"Its hooked beak cracks stones to get at the beetles beneath.","color":"68466c",
		"name":"Evil Vulture","element":"Dark",
		"base":HATCH_STATS, "growth":"LUK", "secondary":"DEX", "moves":["Beak Dive","Gloom Gust"]},
	"light_beetle":{"description":"Soft white feathers unfold from beneath its spotted shell.","color":"b78824",
		"name":"Light Beetle","element":"Light",
		"base":HATCH_STATS, "growth":"DEX", "secondary":"INT", "moves":["Silver Wing","Dawn Flash"]},
	"light_sheep":{"description":"Its silver horns ring like bells when two lambs bump heads.","color":"bd8229",
		"name":"Light Sheep","element":"Light",
		"base":HATCH_STATS, "growth":"INT", "secondary":"CHA", "moves":["Sunlit Ram","Daybreak"]},
	"night_eagle":{"description":"The violet spiral on its breast glows just before it swoops.","color":"72349c",
		"name":"Night Eagle","element":"Dark",
		"base":HATCH_STATS, "growth":"INT", "secondary":"DEX", "moves":["Twilight Talons","Moonless Sky"]},
}
const ADVANTAGE = {"Water":"Fire","Fire":"Metal","Metal":"Wood","Wood":"Earth","Earth":"Water","Light":"Dark","Dark":"Light"}
## Midtones for infused equipment, Magic orbs and function captions.
const TINTS := {
	"Fire":Color("#ef3235"), "Wood":Color("#2fbd60"), "Water":Color("#329cf2"),
	"Earth":Color("#c6803c"), "Metal":Color("#92c5d9"), "Light":Color("#ffdb69"),
	"Dark":Color("#9052da")
}

static func collection(_profile) -> Array:
	return SPECIES.keys()

const MAX_LEVEL := Progression.MAX_LEVEL
const NAME_LIMIT := 12
const WALK_DISTANCE := 1060.0 # A five-second field tick at 212 px/s.
const MAX_BOND := 100
const RELATIONSHIPS := {0:"New friend",10:"Friendly",30:"Trusting",50:"Devoted",60:"Loyal",80:"Kindred",100:"Inseparable"}
const ROLES = {"combat":0, "arms":30, "armor":50, "magic":60, "soul":80, "walk":0, "rest":0}
const SOUL_SECONDS := 3600
# Database/Scripts/foe.sql:3336–3341; Scripts/NPC/Sole.cs:19–22,238–246.
# Keep FOE requirements and stats. Vale prices the first carpets for
# levels 10 and 15, and a finished starter cart for the early twenties.
const STARTER_CART_PRICE := 20000
const ACCESSORIES := {
	"Volks Carpet":{"level":10,"attribute":1,"bonus":2,"price":1200},
	"Advanced Carpet":{"level":15,"attribute":1,"bonus":4,"price":4000},
	"Cool Carpet":{"level":20,"attribute":1,"bonus":30,"price":9990},
	"Smart Carpet":{"level":30,"attribute":1,"bonus":40,"price":9990},
	"Spiffy Carpet":{"level":40,"attribute":1,"bonus":50,"price":9990},
	"Dream Carpet":{"level":50,"attribute":1,"bonus":60,"price":9990},
	"Fairy Alpha":{"level":5,"attribute":2,"bonus":3,"price":STARTER_CART_PRICE,"cart":{"hp":40,"mp":20,"encounter":10}},
	"Wind Warrior":{"level":5,"attribute":1,"bonus":3,"price":STARTER_CART_PRICE,"cart":{"hp":40,"mp":20,"encounter":10}},
	"Fiero I":{"level":5,"attribute":0,"bonus":3,"price":STARTER_CART_PRICE,"cart":{"hp":40,"mp":20,"encounter":10}},
	"Earth A":{"level":5,"attribute":5,"bonus":3,"price":STARTER_CART_PRICE,"cart":{"hp":40,"mp":20,"encounter":10}}
}

static func effect_note(stats: Dictionary, role: String) -> String:
	var a: Array = stats.attributes
	match role:
		"arms": return "+%.2f%% damage, +%.2f%% hit" % [a[0] * 0.28,a[1] * 0.2]
		"armor": return "+%.2f%% defense, +%.2f%% dodge" % [a[5] * 0.5,a[4] * 0.2]
		"magic": return "+%.2f%% base spell power" % (a[2] * 0.25)
		"soul": return "+%.2f%% matching resist, +%.2f%% other, +%.1f MP per hour" % [a[2] * 0.05,a[2] * 0.02,5 + a[2] * 0.2]
	return ""

static func effect(stats: Dictionary, role: String) -> int:
	# Whole percentages for the compact comparison panel. The battle formulas
	# apply the exact fractional rates to the owner's ratings.
	var a: Array = stats.attributes
	match role:
		"arms": return roundi(a[0] * 0.28)
		"armor": return roundi(a[5] * 0.5)
		"magic": return roundi(a[2] * 0.25)
		"soul": return roundi(a[2] * 0.05)
	return 0

static func starter(_hatched: bool, level := 1) -> Dictionary:
	return {"level":level, "xp":0, "bond":30}

static func threshold(level: int) -> int:
	return Progression.character_cost(level)

static func individual(species: String, origin: String, location: String, owner: String, id: String, progress: Dictionary) -> Dictionary:
	var hatched := origin == "Hatched"
	var level: int = progress.level
	var attrs := Growth.starting_stats(species,level,hatched)
	var hp := Growth.starting_hp(level,attrs[5],hatched)
	return {
		"species":species, "origin":origin, "location":location, "owner":owner,
		"level":level, "xp":progress.xp, "bond":progress.bond, "bond_fraction":0.0,
		"nickname":progress.get("nickname",""), "favorite":false, "travel":0.0, "fed":false, "recent":"",
		"seed":id.sha256_text().left(8).hex_to_int(), "attributes":attrs,
		"growth":SPECIES[species].growth,"element_growth":SPECIES[species].element,
		"hp":hp, "max_hp":hp,"start_level":level,"accessory":"","skills":[],
		"soul_until":0,"soul_ready":0
	}

static func valid(record: Variant) -> bool:
	if not valid_progress(record) or record.get("species") not in SPECIES: return false
	for key in ["nickname","owner","origin","location","recent","accessory"]:
		if not record.get(key) is String: return false
	if record.nickname.length() > NAME_LIMIT or record.nickname != record.nickname.strip_escapes(): return false
	if not record.get("favorite") is bool or not record.get("fed") is bool: return false
	if not record.get("seed") is int or not record.get("travel") is float or not is_finite(record.travel) or record.travel < 0 or record.travel >= WALK_DISTANCE: return false
	if not record.get("bond_fraction") is float or not is_finite(record.bond_fraction) or record.bond_fraction < 0 or record.bond_fraction > 1: return false
	if record.get("growth") not in Growth.TYPES or record.get("element_growth") not in Growth.PROFILES: return false
	if not record.get("skills") is Array: return false
	for key in ["hp","max_hp","start_level","soul_until","soul_ready"]:
		if not record.get(key) is int or record[key] < 0: return false
	if record.hp < 1 or record.hp > record.max_hp or record.start_level < 1 or record.start_level > record.level: return false
	if record.accessory != "" and (record.accessory not in ACCESSORIES or ACCESSORIES[record.accessory].level > record.level): return false
	if not record.get("attributes") is Array or record.attributes.size() != 6: return false
	var base := Growth.starting_stats(record.species,record.start_level,record.origin == "Hatched")
	var total := 0
	for i in ATTRIBUTES.size():
		var stat = record.attributes[i]
		if not stat is int or stat < base[i]: return false
		total += stat - base[i]
	return total == (record.level - record.start_level) * 7

static func valid_progress(record: Variant) -> bool:
	if not record is Dictionary: return false
	for key in ["level","xp","bond"]:
		if not record.get(key) is int: return false
	if record.level < 1 or record.level > MAX_LEVEL or record.bond < 0 or record.bond > MAX_BOND: return false
	return record.xp >= 0 and (record.xp < threshold(record.level) or (record.level == MAX_LEVEL and record.xp == threshold(MAX_LEVEL)))

# Older slots lack a capture level and a permanent HP roll. Start at level
# one and rebuild the saved number of levels once from the individual ID.
# Keep earned XP, identity, care and roles. Never mutate the source dictionary.
static func import_legacy(record: Dictionary, old: Variant) -> Dictionary:
	if not valid_progress(old) or old.level > 99 or old.xp >= 24 * old.level: return {}
	if old.has("attributes"):
		if not old.attributes is Array or old.attributes.size() != 6: return {}
		for value in old.attributes:
			if not value is int or value < 1: return {}
	for key in ["nickname","favorite","fed","recent","bond","seed"]:
		if old.has(key): record[key] = old[key]
	if not valid(record): return {}
	while record.level < old.level:
		reward(record,threshold(record.level))
	record.xp = old.xp
	return record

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

# Pet.cs:780–815. Exactly 1.0 does not cross the threshold. Any
# excess is discarded when the point is granted.
static func intimacy(record: Dictionary, amount: float, source: String) -> int:
	if record.bond >= MAX_BOND or amount <= 0: return 0
	# ConfigFile writes decimal values. Retain the same value on reload,
	# including the exact threshold before a point can be granted.
	record.bond_fraction = round((record.bond_fraction + amount) * 100000000.0) / 100000000.0
	if record.bond_fraction <= 1.0: return 0
	record.bond_fraction = 0.0
	return add_bond(record,1,source)

static func reduce_bond(record: Dictionary, amount: int, source: String) -> void:
	if amount <= 0 or record.bond <= 1: return
	var loss: int = mini(amount,record.bond - 1)
	record.bond -= loss
	record.recent = "%s −%d" % [source,loss]

static func reward(record: Dictionary, amount: int) -> bool:
	var accessory: Dictionary = ACCESSORIES.get(record.accessory,{})
	var con: int = accessory.bonus if accessory.get("attribute") == 5 else 0
	return Growth.award(record,amount,con)

static func potential(record: Dictionary) -> Array:
	return Growth.chances(record.element_growth,record.growth)

static func gains(before: Dictionary, after: Dictionary) -> String:
	var changes := PackedStringArray()
	for i in ATTRIBUTES.size():
		var added: int = after.attributes[i] - before.attributes[i]
		if added: changes.append("%s +%d" % [ATTRIBUTES[i],added])
	var hp: int = after.max_hp - before.max_hp
	if hp: changes.append("HP +%d" % hp)
	return "   ".join(changes)

# Pet.cs:430–493,524–550. The hit expression for Animal Training really
# does include a second copy of the base rating; see line 492.
static func sheet(_id: String, record: Dictionary, training := 0) -> Dictionary:
	var a: Array = record.attributes.duplicate()
	var accessory: Dictionary = ACCESSORIES.get(record.accessory,{})
	if not accessory.is_empty(): a[accessory.attribute] += accessory.bonus
	var level: int = record.level
	var damage: int = 4 * a[0] + int(a[0] / 50.0) * level
	var hit: int = 4 * (a[1] + a[4])
	var dodge := Growth.Enemies.dodge(level,a)
	if training > 0:
		dodge += int(dodge * training * 0.02)
		hit += int(hit + training * 0.02)
	return {
		"level":level, "xp":record.xp, "next_xp":threshold(level),
		"potential":potential(record),"bond":record.bond,"bond_fraction":record.bond_fraction,
		"attributes":a,"growth":record.growth,"hp":record.hp,"max_hp":record.max_hp,
		"damage":damage,"hit":hit,"dodge":dodge,"defense":10 * a[5],
		"skills":record.skills.duplicate(),"accessory":record.accessory
	}
