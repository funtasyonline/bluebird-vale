extends RefCounted
## The field, recipe book and reward transaction share recipe indices.
## Stations outside Gion are identified by both their area and marker.
const RECIPES = preload("res://scripts/work_recipes.gd").RECIPES
const Equipment = preload("res://scripts/foe_equipment.gd")
const Buffs = preload("res://scripts/foe_buffs.gd")
const GROUPS = {
	"Gathering":["farming","fishing","harvesting","hunting","mining","woodcutting"],
	"Processing":["apothecary","brewing","cooking","gemcutting","metalworking","weaving"],
	"Weapons":["abacus","axe","blade","fightinggloves","macemaking","swordmaking","whipmaking"],
	"Equipment":["armors","magebook","glovemaking","jewelmakin","hatmaking","helmetmaking",
		"carpentry","leathermaking","robemaking","shieldmaking","shoemaking"]
}
const NAMES = {
	"farming":"Farming", "fishing":"Fishing", "harvesting":"Harvesting",
	"hunting":"Hunting", "mining":"Mining", "woodcutting":"Woodcutting",
	"apothecary":"Apothecary", "brewing":"Brewing", "cooking":"Cooking",
	"gemcutting":"Gem Cutting", "metalworking":"Metal Working", "weaving":"Weaving",
	"abacus":"Abacus Making", "axe":"Axe Making", "blade":"Blade Making",
	"fightinggloves":"Fighting Gloves Making", "macemaking":"Mace Making",
	"swordmaking":"Sword Making", "whipmaking":"Whip Making",
	"armors":"Armor Making", "magebook":"Book Writing", "glovemaking":"Glove Making",
	"jewelmakin":"Jewelry Making", "hatmaking":"Hat Making", "helmetmaking":"Helm Making",
	"carpentry":"Instrument Making", "leathermaking":"Leather Armor Making",
	"robemaking":"Robe Making", "shieldmaking":"Shield Making", "shoemaking":"Shoe Making"
}
# The gathering tools follow Item_Pages/tokenuses.php in the local guide.
# Each instructor stocks the tools for their own trades.
const TOOLS = {
	"farming":"Scissors", "fishing":"Fishing Pole", "harvesting":"Herb Digger",
	"hunting":"Hunting Knife", "mining":"Pickaxe", "woodcutting":"Woodcutting Axe",
	"apothecary":"Pestle", "brewing":"Mash Paddle", "cooking":"Ladle",
	"gemcutting":"Diamond File", "metalworking":"Tongs", "weaving":"Shuttle",
	"abacus":"Beading Rod", "axe":"Forge Hammer", "blade":"Polishing Pad",
	"fightinggloves":"Rivet Punch", "macemaking":"Carving Chisel",
	"swordmaking":"Smith's Hammer", "whipmaking":"Braiding Hook",
	"armors":"Planishing Hammer", "magebook":"Quill", "glovemaking":"Sewing Needle",
	"jewelmakin":"Jeweler's Pliers", "hatmaking":"Milliner's Brush",
	"helmetmaking":"Doming Mallet", "carpentry":"Wood Plane", "leathermaking":"Leather Roller",
	"robemaking":"Tailor's Shears", "shieldmaking":"Paintbrush", "shoemaking":"Cobbler's Awl"
}
const DURABILITY := 200
const TOOL_PRICE := 10
static func is_work_tool(item: String) -> bool:
	return item=="Hoe" or item in TOOLS.values() or (item.begins_with("Special ") and item.trim_prefix("Special ") in TOOLS.values())

static func supplies(skill: String) -> Array:
	var tools := [TOOLS[skill]]
	if skill=="farming": tools.append("Hoe")
	if skill in GROUPS.Gathering and RECIPES[skill].any(func(row):return row[1]>=80):
		tools.append("Special "+TOOLS[skill])
	return tools

const FIELD_CROPS = ["Rice","Cotton","Wheat","Flax","Sorghum","Bamboo Shoot"]
# Trades with no dedicated guild in town share a related local workshop.
# Gatherers study at a building, then practice at the outdoor site.
const TEACHERS = {
	"farming":"gion_04","fishing":"gion_18","harvesting":"gion_04",
	"hunting":"gion_03","mining":"gion_16","woodcutting":"gion_14"
}
const SHOPS = {
	"gion_05":["weaving","fightinggloves","glovemaking","hatmaking","robemaking"],
	"gion_08":["brewing"],
	"gion_09":["gemcutting","jewelmakin","magebook"],
	"gion_11":["cooking"],
	"gion_12":["apothecary"],
	"gion_14":["macemaking","carpentry"],
	"gion_15":["armors","helmetmaking","leathermaking","shieldmaking","shoemaking"],
	"gion_16":["metalworking","abacus","axe","blade","swordmaking","whipmaking"]
}
# The prototype has one set of models for each class. Crafting borrows the
# corresponding slot, outfit and job rule. The second column indexes ATTRIBUTES.
const PATTERNS = {
	"abacus":["trail_dagger",1], "whipmaking":["trail_dagger",1],
	"axe":["oak_sword",0], "blade":["oak_sword",0], "swordmaking":["oak_sword",0],
	"macemaking":["willow_staff",2], "fightinggloves":["trail_gloves",0],
	"armors":["scout_armour",5], "leathermaking":["trail_jerkin",5],
	"robemaking":["starlight_robes",5], "helmetmaking":["scout_helm",5],
	"hatmaking":["scout_hat",4], "shoemaking":["boots",1], "glovemaking":["gloves",1],
	"shieldmaking":["shield",5], "magebook":["book",2], "carpentry":["book",3],
	"jewelmakin":["necklace",4]
}
# Hat Making covers two classes. The finished product has the same
# requirement no matter who crafts, inspects, or receives it.
const DIVINER_HATS = [
	"Magic Crown","Crystal Crown","Holed Devilbane Feather Crown","Queen's Crown",
	"Mage Crown","Mage Cap","Holed Crystal Crown","Wisdom Crown","Confusion Crown",
	"Holed Rose Laurel","Dragon Crown","Imperial Crown","Evil Laurel","Element Laurel",
	"Soul Laurel","Lunar Crown","Dimis Crown","Joshra Crown","Elf Crown",
	"Circlet of Nobility","Hat of All Gods","Phyrole Coronet","Lucas Coronet",
	"Croft Coronet","Dragon God Feather Hat"
]
const RANGE := 72.0
const SECONDS := 4.0
# Total per recipe across all slots, including stock in legacy saves.
# The profile handles the smaller per-slot limit and assigns overflow.
const MAX_ITEM_COUNT := 999999
const XP_PER_LEVEL := 20
const MAX_LEVEL := 200
const MAX_XP := (MAX_LEVEL - 1) * XP_PER_LEVEL
static var _outputs := {}

static func tool(skill: String, index := 0) -> String:
	var row: Array = RECIPES[skill][index]
	if skill == "farming" and row[0] in FIELD_CROPS: return "Hoe"
	if skill in GROUPS.Gathering and row[1] >= 80: return "Special " + TOOLS[skill]
	return TOOLS[skill]

# The global recipe index is also used when older inventories are loaded.
# Geography is checked here and again at completion, never by deleting rows.
const RESOURCE_SITES = {
	"farming":{"Apple":"farming","Peach":"farming","Sheep Wool":"wool","Rice":"rice","Bamboo Shoot":"rice"},
	"fishing":{"Fish":"fishing","Carp":"fishing"},
	"harvesting":{"Ginger":"harvesting","Old Ginger":"harvesting","Pinellia":"harvesting","Yellow Herb":"harvesting","Honey":"harvesting"},
	"hunting":{"Chicken":"hunting","Meat":"hunting","Deer Meat":"hunting"},
	"woodcutting":{"Bamboo":"woodcutting","Rattan":"woodcutting","Poplar":"woodcutting"}
}
const REGIONAL_SITES = {
	"west":{
		"farming":["Flax","Flower"], "rice":["Sorghum"],
		"fishing":["Fish"], "fishing_2":["Sea Eel"],
		"hunting":["Deer Meat","Deer Skin"], "hunting_2":["Deer Horn"]
	},
	"valley":{
		"fishing":["Fish"], "mining":["Grinding Sand"], "mining_2":["Grinding Sand"],
		"hunting":["Chicken","Meat"], "hunting_2":["Mutton","Sheep Skin"]
	}
}
const TUITION = {"apothecary":["Shell Herb",20],"brewing":["Rice",10],"cooking":["Mutton",10],
	"metalworking":["Copper Ore",10],"weaving":["Sheep Wool",10]}

static func local_trade(skill: String) -> bool:
	return skill in NAMES

static func local_recipe(skill: String, index: int, region := "gion") -> bool:
	if not local_trade(skill) or index<0 or index>=RECIPES[skill].size(): return false
	var row: Array=RECIPES[skill][index]
	if region in REGIONAL_SITES:
		for items in REGIONAL_SITES[region].values():
			if row[0] in items: return true
		return false
	if skill in RESOURCE_SITES: return row[0] in RESOURCE_SITES[skill]
	return skill not in GROUPS.Processing or row[1]<30

static func station(skill: String, index := 0) -> String:
	if skill in RESOURCE_SITES and index>=0 and index<RECIPES[skill].size():
		return RESOURCE_SITES[skill].get(RECIPES[skill][index][0],skill)
	for key in SHOPS:
		if skill in SHOPS[key]: return key
	return skill

static func teacher(skill: String) -> String:
	return TEACHERS.get(skill,station(skill))

static func lessons(building: String) -> Array:
	var trades := []
	for id in NAMES:
		if local_trade(id) and teacher(id)==building: trades.append(id)
	return trades

static func can_study(profile, area, skill: String) -> bool:
	if not local_trade(skill) or profile.area != teacher(skill) or area.id!=profile.area: return false
	var point: Dictionary=area.points.get(teacher(skill),{})
	return point.get("kind")=="site" and profile.spot.distance_to(point.landing)<=RANGE

static func available(profile, skill: String, index: int) -> bool:
	return skill in profile.work_xp and local_recipe(skill,index,profile.area) and RECIPES[skill][index][1]<=level(profile,skill)

# The valley has two deposits of grinding sand. Always use the closer one,
# whether the player clicked the marker or opened the work book first.
static func regional_station(profile, area, skill: String, index: int) -> String:
	if profile.area!=area.id or area.id not in REGIONAL_SITES: return ""
	if not local_recipe(skill,index,area.id): return ""
	var nearest:=""
	var distance:=INF
	var item: String=RECIPES[skill][index][0]
	for key in REGIONAL_SITES[area.id]:
		if item not in REGIONAL_SITES[area.id][key]: continue
		var point: Dictionary=area.points.get(key,{})
		if point.get("kind")!="work" or point.get("trade")!=skill: continue
		var d:=minf(profile.spot.distance_to(point.pos),profile.spot.distance_to(point.landing))
		if d<distance:
			distance=d
			nearest=key
	return nearest

static func at_station(profile, area, skill: String, index := 0) -> bool:
	if skill not in RECIPES or area.id!=profile.area: return false
	var key := station(skill,index)
	if area.id in REGIONAL_SITES:
		key=regional_station(profile,area,skill,index)
		if key.is_empty(): return false
	elif profile.area not in ["gion",key]: return false
	if not area.points.has(key): return false
	var point: Dictionary = area.points[key]
	if point.kind=="site" and profile.area!=key: return false
	if point.kind=="work" and profile.spot.distance_to(point.pos)<=RANGE: return true
	return profile.spot.distance_to(point.landing) <= RANGE

static func level(profile, skill: String) -> int:
	if skill not in profile.work_xp: return 0
	return 1 + floori(profile.work_xp.get(skill,0) / float(XP_PER_LEVEL))

static func gain(skill: String) -> int:
	return 10 if skill in GROUPS.Gathering else 20

static func work_error(profile, area, skill: String, index: int) -> String:
	if skill not in RECIPES or index < 0 or index >= RECIPES[skill].size():
		return "Choose a recipe."
	if skill not in profile.work_xp: return "Learn this trade in Gion first."
	if profile.area in REGIONAL_SITES:
		if not local_recipe(skill,index,profile.area): return "Unavailable in this area."
		if not at_station(profile,area,skill,index): return "Go to the marked work site."
	else:
		if not local_recipe(skill,index): return "Not available in Gion."
		if not at_station(profile,area,skill,index): return "Go to the work site in Gion."
	var row: Array = RECIPES[skill][index]
	if level(profile,skill) < row[1]: return "Requires level %d." % row[1]
	var needed := tool(skill,index)
	if profile.durability(needed)<=0: return "Need "+needed
	if profile.bag_count(row[0]) >= MAX_ITEM_COUNT: return "Item quantity limit reached."
	for item in row[2]:
		if profile.bag_count(item) < row[2][item]: return "Need %d × %s" % [row[2][item],item]
	return ""

static func find_item(item: String) -> Array:
	if _outputs.is_empty():
		for skill in RECIPES:
			for index in RECIPES[skill].size():
				_outputs[RECIPES[skill][index][0]] = [skill,index]
	return _outputs.get(item,[])

static func source(item: String) -> String:
	var where := find_item(item)
	return NAMES[where[0]] if not where.is_empty() else ""

static func gear(item: String, templates: Dictionary, outfits: Dictionary, job: String) -> Dictionary:
	var where := find_item(item)
	if where.is_empty() or where[0] not in PATTERNS: return {}
	var skill: String = where[0]
	var pattern: Array = PATTERNS[skill]
	var base: String = pattern[0]
	if skill=="jewelmakin" and item.containsn("ring"): base = "ring"
	if skill=="hatmaking" and item in DIVINER_HATS: base = "starlight_hat"
	# Ordinary crafted gloves and shoes borrow the wearer's appearance.
	# Fighting gloves have their own fixed Journeyman template.
	var shared := base in outfits
	if shared:
		base = outfits[base].get(job,"")
		if base.is_empty(): return {}
	var outfit: Dictionary = templates[base].duplicate()
	if shared: outfit.erase("job")
	if skill=="carpentry": outfit.job = "Journeyman"
	outfit.erase("note")
	outfit.name = item
	outfit.attribute = pattern[1]
	var rank: int = RECIPES[skill][where[1]][1]
	outfit.bonus = outfit.get("bonus",0) + 1 + floori(rank/40.0)
	if item in Equipment.BONUSES: outfit.merge(Equipment.BONUSES[item])
	return outfit

static func effect(item: String) -> Dictionary:
	if item in ["Apple","Peach","herb"]:
		return {"food":20,"hp":12,"note":"Right-click · +20 Food, +12 HP over time"}
	if item in Buffs.ITEMS: return {"buff":item,"note":Buffs.description(item)}
	var where := find_item(item)
	if where.is_empty(): return {}
	var rank: int = RECIPES[where[0]][where[1]][1]
	match where[0]:
		"cooking":
			var heal := 11 + rank
			return {"hp":heal,"food":30,"note":"+%d HP over time · +30 Food" % heal}
		"apothecary":
			var heal := 17 + rank*2
			return {"hp":heal,"note":"+%d HP" % heal}
		"brewing":
			if item!="Vinegar":
				var mana := 5 + ceili(rank*.5)
				return {"mp":mana,"note":"+%d MP" % mana}
	return {}

static func price(item: String) -> int:
	var where := find_item(item)
	if where.is_empty(): return 0
	var recipe: Array = RECIPES[where[0]][where[1]]
	var coins := 1 + floori(recipe[1]/5.0)
	for input in recipe[2]:
		coins += price(input) * recipe[2][input]
	return coins

static func valid_save(stock, xp) -> bool:
	if not stock is Dictionary or not xp is Dictionary: return false
	for item in stock:
		if not item is String or find_item(item).is_empty(): return false
		if not stock[item] is int or stock[item] <= 0 or stock[item] > MAX_ITEM_COUNT: return false
	for skill in xp:
		if skill not in RECIPES or not xp[skill] is int or xp[skill] < 0 or xp[skill] > MAX_XP: return false
	return true
