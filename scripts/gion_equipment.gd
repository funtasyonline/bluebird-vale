extends RefCounted
## Each workshop offers the same lines at three traveler levels. These IDs
## stay separate from the village head's gifts and the work recipe catalog.
const Equipment = preload("res://scripts/foe_equipment.gd")
const LEVELS := [1,5,10]
const MAJOR_PRICES := [24,60,120]
const SMALL_PRICES := [12,36,72]
const PREFIXES := {
	"gion_14":["Birch","Ash","Elder"],
	"gion_16":["Cadet","Guard","Elite"],
	"gion_05":["Linen","Satin","Silk"]
}
# Keys are permanent save identifiers. All classes can wear a piece without a job.
const LINES := {
	"gion_14":{
		"wand":{"slot":"weapon","visual":"staff","job":"Diviner","attribute":2,"bonus":3},
		"staff":{"slot":"weapon","visual":"wayfarer_staff","weapon_type":"staff","job":"Diviner","attribute":5,"bonus":3},
		"pendant":{"slot":"necklace","visual":"necklace","attribute":3,"bonus":1},
		"ring":{"slot":"ring","visual":"ring","attribute":4,"bonus":1}
	},
	"gion_16":{
		"sword":{"slot":"weapon","visual":"sword","job":"Soldier","attribute":0,"bonus":4},
		"axe":{"slot":"weapon","visual":"axe","job":"Soldier","attribute":0,"bonus":4},
		"blade":{"slot":"weapon","visual":"blade","job":"Soldier","attribute":1,"bonus":3},
		"armor":{"slot":"chest","visual":"armour","job":"Soldier","attribute":5,"bonus":3},
		"helm":{"slot":"head","visual":"helm","job":"Soldier","attribute":5,"bonus":1},
		"shield":{"slot":"offhand","visual":"shield","job":"Soldier","attribute":5,"bonus":1},
		"gauntlets":{"slot":"hands","visual":"soldier_gloves","job":"Soldier","attribute":0,"bonus":1},
		"boots":{"slot":"feet","visual":"soldier_boots","job":"Soldier","attribute":1,"bonus":1}
	},
	"gion_05":{
		"robe":{"slot":"chest","visual":"robe","job":"Diviner","attribute":5,"bonus":3},
		"jerkin":{"slot":"chest","visual":"jerkin","job":"Journeyman","attribute":5,"bonus":3},
		"hat":{"slot":"head","visual":"hat","attribute":4,"bonus":1},
		"gloves":{"slot":"hands","visual":"trail_gloves","attribute":1,"bonus":1},
		"shoes":{"slot":"feet","visual":"trail_boots","attribute":1,"bonus":1}
	}
}

# The carpenter also sells a row of specialties. Normal-quality levels
# from Database/Scripts/New modified table dumps/2025-06-16 equipment_quality.sql
# lines 1043, 1889 and 1901. Keep Vale's accessory prices and crafted stats.
const SPECIALTIES := {
	"shop_notebook_1":{"name":"Notebook","equip_level":1,"slot":"offhand","visual":"book","job":"Diviner","attribute":2,"bonus":1},
	"shop_amethyst_necklace_5":{"name":"Amethyst Necklace","equip_level":5,"slot":"necklace","visual":"necklace","attribute":4,"bonus":1,"gem":Color("#9e4cdb")},
	"shop_coral_necklace_10":{"name":"Coral Necklace","equip_level":10,"slot":"necklace","visual":"necklace","attribute":4,"bonus":1,"gem":Color("#ff745a")}
}

static var ITEMS: Dictionary[String, Dictionary] = {}
static var STOCK: Dictionary[String, Array] = {}

static func _static_init() -> void:
	for shop in LINES:
		STOCK[shop] = []
		for line in LINES[shop]:
			for tier in LEVELS.size():
				var id := "shop_%s_%d" % [line,LEVELS[tier]]
				var piece: Dictionary = LINES[shop][line].duplicate()
				piece.name = PREFIXES[shop][tier] + " " + line.capitalize()
				piece.merchant = shop
				piece.equip_level = LEVELS[tier]
				piece.bonus += tier
				piece.price = MAJOR_PRICES[tier] if piece.slot in ["weapon","chest"] else SMALL_PRICES[tier]
				ITEMS[id] = piece
				STOCK[shop].append(id)
	for id in SPECIALTIES:
		var piece: Dictionary = SPECIALTIES[id].duplicate()
		piece.merge(Equipment.BONUSES[piece.name])
		piece.merchant = "gion_14"
		piece.price = SMALL_PRICES[LEVELS.find(piece.equip_level)]
		ITEMS[id] = piece
		STOCK[piece.merchant].append(id)
