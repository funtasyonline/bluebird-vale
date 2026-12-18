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

const Goods = preload("res://scripts/goods_art.gd")
const GEAR_ICONS = {
	"sword":"broadsword","staff":"wand","dagger":"dagger","armour":"armour",
	"robe":"robe","jerkin":"jerkin","ring":"ring","axe":"axe","blade":"blade",
	"soldier_gloves":"glove","soldier_boots":"boots",
	"diviner_gloves":"whiteglove","diviner_boots":"boot.purple",
	"trail_gloves":"redglove.bronze","trail_boots":"boot",
	"wayfarer_tunic":"shirt","wayfarer_gloves":"whiteglove.bronze",
	"wayfarer_boots":"boots.bronze","wayfarer_staff":"staff",
	"hat":"hat","helm":"helmet","diadem":"crown","necklace":"pendant","shield":"guard","book":"book"
}

const LOOT_ICONS := [
	"Apple","Copper Ore","Silk Cocoon","Coal","Crystal Ore","Cow Skin",
	"Sheep Wool","Ginger","Meat","Peach","orchard_ring","lucky_ring",
	"ore_ring","tide_charm","moon_charm","ember_ring","sun_pendant",
]

static func icon(id: String) -> Texture2D:
	if id in GEAR_ICONS: return S.Paint.icon(GEAR_ICONS[id])
	var design:=Goods.design(id)
	return S.Paint.icon(design) if not design.is_empty() else S.texture(id)
