extends RefCounted
## Resolve drops only after clearing a pack. The caller owns the save
## transaction, including quest progress, XP and any other combat rewards.
const Work = preload("res://scripts/work_skills.gd")
const Pets = preload("res://scripts/pet_stats.gd")

const COLORS := {
	"Common":Color("#ede8db"), "Uncommon":Color("#81e6a4"), "Rare":Color("#78caff"),
	"Epic":Color("#d8a5ff"), "Legendary":Color("#ffd163")
}

# One crafting ingredient per defeated enemy and an independent chance
# of a wearable. Ingredient IDs must match the Work recipe output exactly.
const TABLE := {
	"wood_rat":     {"material":"Apple",       "gear":"orchard_ring", "chance":15},
	"metal_slug":   {"material":"Copper Ore",  "gear":"ore_ring",     "chance":7},
	"water_spider": {"material":"Silk Cocoon", "gear":"tide_charm",   "chance":7},
	"fire_beetle":  {"material":"Coal",        "gear":"ember_ring",   "chance":3},
	"earth_slime":  {"material":"Crystal Ore", "gear":"ore_ring",     "chance":7},
	"light_bull":   {"material":"Cow Skin",    "gear":"sun_pendant",  "chance":1},
	"dark_sheep":   {"material":"Sheep Wool",  "gear":"moon_charm",   "chance":7},
	"slime":        {"material":"Ginger",      "gear":"tide_charm",   "chance":7},
	"fox":          {"material":"Meat",        "gear":"ember_ring",   "chance":3},
	"hare":         {"material":"Peach",       "gear":"lucky_ring",   "chance":15},
}

# Unlike a weapon or armour, these two accessory slots are open to every job.
# Keep the item IDs separate from the required tutorial ring and necklace.
const GEAR := {
	"orchard_ring":{"name":"Orchard Ring", "slot":"ring","visual":"ring","attribute":1,"bonus":2,"rarity":"Uncommon"},
	"lucky_ring":{"name":"Clover Loop", "slot":"ring","visual":"ring","attribute":4,"bonus":2,"rarity":"Uncommon"},
	"ore_ring":{"name":"Quartz Band", "slot":"ring","visual":"ring","attribute":5,"bonus":3,"rarity":"Rare"},
	"tide_charm":{"name":"Tide Charm", "slot":"necklace","visual":"necklace","attribute":2,"bonus":3,"rarity":"Rare"},
	"moon_charm":{"name":"Moon Charm", "slot":"necklace","visual":"necklace","attribute":3,"bonus":3,"rarity":"Rare"},
	"ember_ring":{"name":"Ember Signet", "slot":"ring","visual":"ring","attribute":0,"bonus":4,"rarity":"Epic"},
	"sun_pendant":{"name":"Sun Pendant", "slot":"necklace","visual":"necklace","attribute":5,"bonus":5,"rarity":"Legendary"},
}
const DUPLICATE_VALUE := {"Uncommon":12,"Rare":30,"Epic":75,"Legendary":180}

static func color(rarity: String) -> Color:
	return COLORS.get(rarity,COLORS.Common)

static func sources(id: String) -> String:
	var names := PackedStringArray()
	for species in TABLE:
		var row: Dictionary = TABLE[species]
		if id == row.gear or id == row.material: names.append(Pets.SPECIES[species].name)
	return ", ".join(names)

static func award(p, enemies: Array, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var counts := {}
	for enemy in enemies:
		if enemy.fled or enemy.sealed or enemy.hp > 0 or not TABLE.has(enemy.species): continue
		var row: Dictionary = TABLE[enemy.species]
		counts[row.material] = counts.get(row.material,0) + 1
		if rng.randi_range(1,100) <= row.chance:
			counts[row.gear] = counts.get(row.gear,0) + 1
	var drops: Array[Dictionary] = []
	for id: String in counts:
		drops.append(grant(p,id,counts[id]))
	return drops

# Shared with quest hand-ins. Report both the total rolled and the part kept,
# so an auto-sold duplicate is never presented as a second wearable.
static func grant(p, id: String, count := 1) -> Dictionary:
	if count < 1: return {}
	var rarity := "Common"
	var note := "Inventory"
	var kept := count
	var coins := 0
	if id in GEAR:
		rarity = GEAR[id].rarity
		kept = int(p.quantity(id) == 0 and id not in p.pending_gear)
		if kept:
			# Serve older deliveries first. The queue persists if the bag is
			# full and is tried again by the next successful inventory action.
			p.pending_gear.append(id)
			p._deliver_pending_gear()
			if id in p.pending_gear: note = "Bag full · queued"
		coins = (count-kept) * DUPLICATE_VALUE[rarity]
	elif id == "herb":
		p.herbs += count
	elif id == "stone":
		p.stones += count
	elif not Work.find_item(id).is_empty():
		var before: int = p.work_items.get(id,0)
		kept = mini(count,Work.STACK_LIMIT-before)
		p.work_items[id] = before+kept
		note = "Work pouch"
		if kept < count: coins = (count-kept) * Work.price(id)
	else:
		return {}
	if coins:
		p.gion_coins += coins
		var sold := "Sold %d · +%d coins" % [count-kept,coins]
		note = note + " • " + sold if kept else sold
	return {"id":id, "name":p.item_name(id), "count":count, "rarity":rarity,
		"note":note, "coins":coins, "kept":kept}
