extends RefCounted
## One set of wearable templates and inventory art for the game and editor.
const S = preload("res://scripts/skin.gd")
const GEAR_ITEMS = {
	"oak_sword":{"slot":"weapon", "job":"Soldier", "visual":"sword", "name":"Oak Sword", "attribute":0, "bonus":3},
	"willow_staff":{"slot":"weapon", "job":"Diviner", "visual":"staff", "name":"Willow Staff", "attribute":2, "bonus":2},
	"trail_dagger":{"slot":"weapon", "job":"Journeyman", "visual":"dagger", "name":"Trail Dagger", "attribute":1, "bonus":2},
	"scout_helm":{"slot":"head", "job":"Soldier", "visual":"helm", "name":"Scout Helm", "note":"Plumed steel helm"},
	"starlight_hat":{"slot":"head", "job":"Diviner", "visual":"diadem", "name":"Starlight Hat", "note":"Star-embroidered hat"},
	"scout_hat":{"slot":"head", "job":"Journeyman", "visual":"hat", "name":"Scout Hat", "note":"Feathered travel hat"},
	"scout_armour":{"slot":"chest", "job":"Soldier", "visual":"armour", "name":"Scout Armour", "attribute":5, "bonus":2, "note":"+2 CON (defense and HP growth)"},
	"starlight_robes":{"slot":"chest", "job":"Diviner", "visual":"robe", "name":"Starlight Robes", "attribute":5, "bonus":2, "note":"+2 CON (defense and HP growth)"},
	"trail_jerkin":{"slot":"chest", "job":"Journeyman", "visual":"jerkin", "name":"Trail Jerkin", "attribute":5, "bonus":2, "note":"+2 CON (defense and HP growth)"},
	"necklace":{"slot":"necklace", "visual":"necklace", "name":"Jade Pendant", "note":"Polished jade"},
	"shield":{"slot":"offhand", "visual":"shield", "name":"Scout Shield", "job":"Soldier", "note":"Soldier offhand"},
	"book":{"slot":"offhand", "visual":"book", "name":"Spellbook", "job":"Diviner", "note":"Diviner offhand"},
	"ring":{"slot":"ring", "visual":"ring", "name":"Clover Ring", "attribute":4, "bonus":1},
	"soldier_gloves":{"slot":"hands", "job":"Soldier", "visual":"soldier_gloves", "name":"Scout Gauntlets", "note":"Gold-edged steel plates"},
	"soldier_boots":{"slot":"feet", "job":"Soldier", "visual":"soldier_boots", "name":"Scout Sabatons", "note":"Articulated steel boots"},
	"diviner_gloves":{"slot":"hands", "job":"Diviner", "visual":"diviner_gloves", "name":"Starlight Gloves", "note":"Ivory with indigo cuffs"},
	"diviner_boots":{"slot":"feet", "job":"Diviner", "visual":"diviner_boots", "name":"Starlight Boots", "note":"Gold stars on violet boots"},
	"wayfarer_tunic":{"slot":"chest", "job":"Diviner", "visual":"wayfarer_tunic", "name":"Wayfarer Tunic", "attribute":5, "bonus":2, "note":"+2 CON (defense and HP growth)"},
	"wayfarer_gloves":{"slot":"hands", "job":"Diviner", "visual":"wayfarer_gloves", "name":"Wayfarer Gloves", "note":"Brown leather gloves"},
	"wayfarer_boots":{"slot":"feet", "job":"Diviner", "visual":"wayfarer_boots", "name":"Wayfarer Boots", "note":"Cuffed leather boots"},
	"wayfarer_staff":{"slot":"weapon", "job":"Diviner", "visual":"wayfarer_staff", "weapon_type":"staff", "name":"Wayfarer Staff", "attribute":2, "bonus":2},
	"trail_gloves":{"slot":"hands", "job":"Journeyman", "visual":"trail_gloves", "name":"Trail Gloves", "note":"Supple chestnut leather"},
	"trail_boots":{"slot":"feet", "job":"Journeyman", "visual":"trail_boots", "name":"Trail Boots", "note":"Leather with folded cuffs"}
}

const GEAR_ICONS = {
	"sword":preload("res://assets/gear/oak.svg"),
	"staff":preload("res://assets/gear/willow.svg"),
	"dagger":preload("res://assets/gear/trail.svg"),
	"armour":preload("res://assets/gear/armour.svg"),
	"robe":preload("res://assets/gear/robe.svg"),
	"jerkin":preload("res://assets/gear/jerkin.svg"),
	"ring":preload("res://assets/gear/ring.svg"),
	"soldier_gloves":preload("res://assets/gear/soldier_gloves.svg"),
	"soldier_boots":preload("res://assets/gear/soldier_boots.svg"),
	"diviner_gloves":preload("res://assets/gear/diviner_gloves.svg"),
	"diviner_boots":preload("res://assets/gear/diviner_boots.svg"),
	"trail_gloves":preload("res://assets/gear/trail_gloves.svg"),
	"trail_boots":preload("res://assets/gear/trail_boots.svg"),
	"wayfarer_tunic":preload("res://assets/gear/wayfarer_tunic.svg"),
	"wayfarer_gloves":preload("res://assets/gear/wayfarer_gloves.svg"),
	"wayfarer_boots":preload("res://assets/gear/wayfarer_boots.svg"),
	"wayfarer_staff":preload("res://assets/gear/wayfarer_staff.svg"),
	"hat":preload("res://assets/gear/hat.svg"),
	"helm":preload("res://assets/gear/helm.svg"),
	"diadem":preload("res://assets/gear/diadem.svg"),
	"necklace":preload("res://assets/gear/necklace.svg"),
	"shield":preload("res://assets/gear/shield.svg"),
	"book":preload("res://assets/gear/book.svg")
}

# Row-major 64 px cells, shared with battle rewards and vendors.
const LOOT_ATLAS = preload("res://assets/gear/loot.svg")
const LOOT_ICONS := [
	"Apple","Copper Ore","Silk Cocoon","Coal","Crystal Ore","Cow Skin",
	"Sheep Wool","Ginger","Meat","Peach","orchard_ring","lucky_ring",
	"ore_ring","tide_charm","moon_charm","ember_ring","sun_pendant",
]
static var _loot_icons := {}

static func icon(id: String) -> Texture2D:
	if id=="Apple": return S.emblem("red apple")
	if id in ["Copper Ore","Coal","Crystal Ore","Silk Cocoon","Sheep Wool","Meat","Peach"]:
		return S.emblem({"Copper Ore":"orange rock","Coal":"steel rock","Crystal Ore":"violet crystal","Silk Cocoon":"steel loop","Sheep Wool":"steel spiral","Meat":"red roast","Peach":"pink apple"}[id])
	var cell := LOOT_ICONS.find(id)
	if cell >= 0:
		if not _loot_icons.has(id):
			var texture := AtlasTexture.new()
			texture.atlas = LOOT_ATLAS
			texture.region = Rect2((cell%6)*64,floori(cell/6.0)*64,64,64)
			texture.filter_clip = true
			_loot_icons[id] = texture
		return _loot_icons[id]
	if id in GEAR_ICONS: return GEAR_ICONS[id]
	return S.texture(id)
