extends RefCounted
## Resolve drops only after clearing a pack. The caller owns the save
## transaction, including quest progress, XP and any other combat rewards.
const Pets = preload("res://scripts/pet_stats.gd")
const Grasslands = preload("res://scripts/grasslands.gd")
const F = preload("res://scripts/foe_formulas.gd")

# Vale rolls each optional category once per cleared pack. Project settings
# use probabilities except for equipment, which scales the table percentages.
static func _rate(key: String, fallback: float, upper := 1.0) -> float:
	var value = ProjectSettings.get_setting("loot/"+key,fallback)
	if not (value is float or value is int) or not is_finite(value): return fallback
	return clampf(value,0.0,upper)

static func _defeated(foe: Dictionary) -> bool:
	return foe.hp <= 0 and not foe.sealed and not foe.fled

static func herb_roll(rng: RandomNumberGenerator, luck: int, collector) -> bool:
	var chance := _rate("herb_chance",0.05)
	if collector != null and collector.knows("looting"):
		chance = F.looting_chance(chance,luck,F.collecting_rank(collector,"looting"))
	elif luck < 8: return false
	return F.chance(rng,chance)

# The guide lists these as a regional pool, without per-species rates.
const SUBURBS := ["Mutton","Shell Herb","Ginger","Peach","Coal","Bronze Ore","Apple","Old Ginger","Yellow Herb","Chicken","Pinellia","Fish"]
const GRASSLANDS := {
	"north":["Apple","Peach","Chicken","Mutton","Meat","Fish"],
	"south":["Peach","Mutton","Sheep Wool","Cow Skin","Meat","Crystal Ore","Old Ginger","Yellow Herb","Shell Herb","Carp","Bronze Ore"],
	"west":["Rice","Peppermint","Peach","Mutton","Meat","Rattan","Sheep Wool","Pinellia","Beef","Cactus"],
	"valley":["Bronze Ore","Apple","Ginger","Coal","Peach","Old Ginger","Yellow Herb"]
}

# Both grassland rolls draw from the map's material list. The map guides
# don't give individual species equipment tables. Card and doll rolls
# still use each actual defeat, independently of these pack rolls.
static func _grassland(p, enemies: Array, rng: RandomNumberGenerator, chance: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var pool: Array = GRASSLANDS[p.area]
	var local := Grasslands.pool(p.area,p.spot)
	for foe in enemies:
		if not _defeated(foe) or foe.species not in local: continue
		if F.chance(rng,chance):
			result.append(grant(p,pool[rng.randi_range(0,pool.size()-1)]))
		break
	return result

static func regional(p,enemies: Array,rng: RandomNumberGenerator) -> Array[Dictionary]:
	if p.area in GRASSLANDS: return _grassland(p,enemies,rng,_rate("regional_chance",0.05))
	var bonus: Array[Dictionary] = []
	if p.area != "gion": return bonus
	for foe in enemies:
		if not _defeated(foe) or foe.species not in Pets.GION: continue
		if F.chance(rng,_rate("regional_chance",0.05)):
			bonus.append(grant(p,SUBURBS[rng.randi_range(0,SUBURBS.size()-1)]))
		break
	return bonus

const COLORS := {
	"Common":Color("#ede8db"), "Uncommon":Color("#81e6a4"), "Rare":Color("#78caff"),
	"Epic":Color("#d8a5ff"), "Legendary":Color("#ffd163")
}

# One material source and one equipment source per species. Ingredient
# IDs must match the Work recipe output exactly.
const TABLE := {
	"wood_rat":     {"material":"Apple",       "gear":"orchard_ring", "chance":15},
	"metal_slug":   {"material":"Copper Ore",  "gear":"ore_ring",     "chance":7},
	"water_spider": {"material":"Silk Cocoon", "gear":"tide_charm",   "chance":7},
	"fire_beetle":  {"material":"Coal",        "gear":"ember_ring",   "chance":3},
	"earth_slime":  {"material":"Crystal Ore", "gear":"ore_ring",     "chance":7},
	"light_bull":   {"material":"Cow Skin",    "gear":"sun_pendant",  "chance":1},
	"dark_sheep":   {"material":"Sheep Wool",  "gear":"moon_charm",   "chance":7},
}

# The same species across Bluebird's bridge carry local ingredients and gear.
const VILLAGE := {
	"water_spider":{"material":"Ginger", "gear":"tide_charm", "chance":7},
	"fire_beetle":{"material":"Meat", "gear":"ember_ring", "chance":3},
	"wood_rat":{"material":"Peach", "gear":"lucky_ring", "chance":15}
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
const VENDOR_PRICE := {"Uncommon":12,"Rare":30,"Epic":75,"Legendary":180}

static func color(rarity: String) -> Color:
	return COLORS.get(rarity,COLORS.Common)

static func sources(id: String) -> String:
	var names := PackedStringArray()
	for species in TABLE:
		var row: Dictionary = TABLE[species]
		if id == row.gear or id == row.material: names.append(Pets.SPECIES[species].name)
	for species in VILLAGE:
		var row: Dictionary = VILLAGE[species]
		if id in [row.gear,row.material]: names.append(Pets.SPECIES[species].name + " (Bluebird)")
	if id in GRASSLANDS.north: names.append("Northern Grassland")
	if id in GRASSLANDS.south: names.append("Southern Grassland")
	if id in GRASSLANDS.west: names.append("Western Grassland")
	if id in GRASSLANDS.valley: names.append("Valley of Fear")
	return ", ".join(names)

# Accepted deliveries use actual inventory counts. Each matching kill
# supplies at most one piece until the objective is met. The Sparks hunt
# supplies the two Coal needed for its follow-up before it can be accepted.
static func _needed(p) -> Dictionary:
	var needs := {}
	for id in p.contracts:
		if p.contracts[id] == p.Quests.CLAIMED: continue
		var job: Dictionary = p.Quests._job(p,id)
		if id == "sparks" and p.contracts[id] < job.total: job = p.Quests.JOBS.lantern
		if job.get("kind") == "delivery":
			needs[job.material] = maxi(needs.get(job.material,0),job.total)
	for id in p.stories:
		var items: Dictionary = p.Stories.materials(p,id)
		for item in items: needs[item] = maxi(needs.get(item,0),items[item])
	for item in needs: needs[item] -= p.bag_count(item)
	return needs

static func _pick(rows: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	return rows[0] if rows.size() == 1 else rows[rng.randi_range(0,rows.size()-1)]

# Card and doll rolls have their own stream so changing album rates
# never changes which equipment, ingredients or battle rewards drop.
static var album_rng := RandomNumberGenerator.new()
static func collectibles(p, enemies: Array, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for e in enemies:
		if not _defeated(e) or e.species not in Pets.SPECIES: continue
		for kind in ["card","doll"]:
			var rate := _rate(kind+"_chance",.01 if kind=="card" else .005)
			if rate>0 and rng.randf()<rate:
				result.append(grant(p,kind+":"+e.species))
	return result

static func award(p, enemies: Array, rng: RandomNumberGenerator) -> Array[Dictionary]:
	if p.area in GRASSLANDS: return _grassland(p,enemies,rng,_rate("material_chance",0.20))
	var drops: Array[Dictionary] = []
	var rows: Array[Dictionary] = []
	var table := VILLAGE if p.area=="village" else TABLE
	for enemy in enemies:
		if _defeated(enemy) and enemy.species in table: rows.append(table[enemy.species])
	if rows.is_empty(): return drops
	var needs := _needed(p)
	var counts := {}
	for row in rows:
		if needs.get(row.material,0) <= 0: continue
		counts[row.material] = counts.get(row.material,0) + 1
		needs[row.material] -= 1
	if counts.is_empty() and F.chance(rng,_rate("material_chance",0.20)):
		counts[_pick(rows,rng).material] = 1
	var multiplier := _rate("equipment_multiplier",0.25,100.0)
	if multiplier > 0:
		var gear := _pick(rows,rng)
		if F.chance(rng,gear.chance * 0.01 * multiplier): counts[gear.gear] = 1
	for id: String in counts:
		drops.append(grant(p,id,counts[id]))
	return drops

# Victory and quest rewards use the same slots, even for identical gear.
static func grant(p, id: String, count := 1) -> Dictionary:
	if count < 1: return {}
	if id not in ["herb","stone"] and not p.is_stock(id): return {}
	var rarity: String = GEAR[id].rarity if id in GEAR else "Rare" if p.collectible(id) else "Common"
	var kept: int = p.add_stack(id,count)
	var note := "Inventory" if kept == count else "Kept %d · limit reached" % kept
	return {"id":id, "name":p.item_name(id), "count":count, "rarity":rarity,
		"note":note, "kept":kept}
