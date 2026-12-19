extends RefCounted
## The field, map and guide all use these world coordinates. Points are at the feet.
const Gion = preload("res://scripts/gion.gd")
const Grasslands = preload("res://scripts/grasslands.gd")
const Temples = preload("res://scripts/temples.gd")
const Rooms=preload("res://scripts/gion_rooms.gd")
const CustomMaps = preload("res://scripts/custom_maps.gd")
const CustomNPCs = preload("res://scripts/custom_npcs.gd")
const ContentFile = preload("res://scripts/content_file.gd")
static var TITLES = {"gion":"Gion", "town":"Town Center", "dungeon":"Newbie Dungeon", "village":"Bluebird Village"}
static var HOME = {"gion":Gion.HOME, "town":Vector2(768,540), "dungeon":Vector2(384,432), "village":Vector2(680,864)}
static var ROOM_PARENTS: Dictionary[String, String] = {}
const CHESTS = ["armory", "storeroom", "hatchery"]
const MEADOW = Rect2(3024,552,800,700)
const POND = Rect2(1490,1140,370,188)
# Doors in the roofs atlas are offset from the center of each sprite.
const VILLAGE_DOOR_OFFSET := {"inn":.03, "cottage":.11, "forge":.25}
const VILLAGE_RETURN := Vector2(0,60)
const VILLAGE_ROOMS := {
	"west_inn": {"title":"West Inn", "model":"inn", "base":Vector2(967,1284), "width":457, "footprint":Vector2(404,223), "rug":"945135", "plan":"tavern"},
	"south_cottage": {"title":"Modrey's House", "model":"cottage", "base":Vector2(487,1488), "width":382, "footprint":Vector2(348,214), "rug":"85638c", "plan":"cottage"},
	"north_cottage": {"title":"North Cottage", "model":"cottage", "base":Vector2(456,404), "width":366, "footprint":Vector2(318,104), "rug":"597c55", "plan":"orchard"},
	"pond_cottage": {"title":"Pond Cottage", "model":"cottage", "base":Vector2(1668,702), "width":354, "footprint":Vector2(310,155), "rug":"377687", "plan":"study"},
	"pottery": {"title":"Pottery Studio", "model":"forge", "base":Vector2(1980,486), "width":463, "footprint":Vector2(396,185), "rug":"a75035", "plan":"forge"},
	"bridge_cottage": {"title":"Bridge Cottage", "model":"cottage", "base":Vector2(2220,732), "width":354, "footprint":Vector2(308,150), "rug":"875963", "plan":"spinner"},
	"east_inn": {"title":"East Inn", "model":"inn", "base":Vector2(2100,1314), "width":440, "footprint":Vector2(384,202), "rug":"425d8c", "plan":"tavern"}
}
const Work = preload("res://scripts/work_skills.gd")
static var ORIGINAL_NPCS: Dictionary = {
	"stranger":["Strange old man","Traveler","gion",Vector2(29,279)*Gion.TILE,"head","human",0],
	"granny":["Old woman","Orchard","gion",Vector2(84,49)*Gion.TILE,"resident","elf",1],
	"bern":["Bern","Grandfather","gion",Vector2(49,215)*Gion.TILE,"head","dwarf",2],
	"fruit":["Goldie","Apprentice","gion",Vector2(52,165)*Gion.TILE,"resident","elf",0],
	"moore":["Moore","Witch","gion",Vector2(18,48)*Gion.TILE,"witch","human",1],
	"earth_sage":["Angelica","Earth Witch","earth_temple",Temples.ALTAR,"witch","elf",1],
	"fire_sage":["Fulami","Fire Witch","fire_temple",Temples.ALTAR,"witch","human",0],
	"fanny":["Fanny","Courier","gion",Vector2(56,186)*Gion.TILE,"guide","human",2],
	"rob":["Rob","Watchman","gion",Vector2(49,53)*Gion.TILE,"merchant","dwarf",0],
	"al":["Al","Herdsman","gion",Vector2(48,187)*Gion.TILE,"keeper","dwarf",1],
	"sepp":["Sepp","Letter writer","gion",Vector2(30,259)*Gion.TILE,"merchant","human",2],
	"amy":["Amy","Herbalist","gion",Vector2(52,108)*Gion.TILE,"guide","elf",0],
	"claire":["Claire","Baker","gion",Vector2(65,195)*Gion.TILE,"resident","human",1],
	"linda":["Linda","Farmer","gion",Vector2(42,103)*Gion.TILE,"resident","human",2],
	"fro":["Fro","Apprentice","gion",Vector2(48,213)*Gion.TILE,"merchant","dwarf",0],
	"ken":["Ken","Field cook","gion",Vector2(32,103)*Gion.TILE,"merchant","human",1],
	"agnes":["Agnes","Gardener","gion",Vector2(69,283)*Gion.TILE+Vector2(-67,-85),"guide","elf",2],
	"tree":["Old Tree","Whispering oak","gion",Vector2(15,21)*Gion.TILE,"head","dwarf",0],
	"bobo":["Bobo’s trail","Lost puppy notice","gion",Vector2(74,224)*Gion.TILE,"resident","human",1],
	"melanie":["Melanie","Fisher","gion",Vector2(69,257)*Gion.TILE,"resident","elf",2],
	"bernard":["Bernard","Farmer","gion",Vector2(41,137)*Gion.TILE,"keeper","dwarf",0],
	"stein":["Stein","Wainwright","gion",Vector2(35,198)*Gion.TILE,"keeper","human",1],
	"kirk":["Kirk","Carpenter","gion",Vector2(35,375)*Gion.TILE,"resident","dwarf",2],
	"angie":["Angie","Orchardist","gion",Vector2(48,275)*Gion.TILE,"guide","elf",0],
	"mark":["Mark","Vendor","gion",Vector2(46,167)*Gion.TILE,"keeper","human",1],
	"katz":["Katz","Cook","gion",Vector2(67,190)*Gion.TILE,"merchant","dwarf",2],
	"lars":["Lars","Lookout","gion",Vector2(15,27)*Gion.TILE,"keeper","human",0],
	"mentor":["Mae", "Class trainer", "gion", Vector2(39,194)*Gion.TILE, "resident", "elf", 1],
	"guildmaster":["Orin", "Class master", "village", Vector2(840,852), "head", "dwarf", 2],
	"host":["Mika", "Town guide", "gion", Vector2(41,192)*Gion.TILE, "guide", "human", 2],
	"angler":["Lio", "Angler", "gion", Vector2(63,288)*Gion.TILE, "merchant", "dwarf", 0],
	"ranger":["Taro", "Companion guide", "gion", Vector2(35,322)*Gion.TILE, "keeper", "elf", 1],
	"head":["Jeff", "Village Head", "town", Vector2(864,480), "head", "human", 1],
	"clerk":["Garbon", "Archivist", "town", Vector2(1050,420), "merchant", "elf", 0],
	"porter":["Oren", "Porter", "town", Vector2(1056,672), "resident", "dwarf", 2],
	"naco":["Naco", "Healer", "dungeon", Vector2(564,348), "keeper", "human", 2],
	"inn":["Emi", "Innkeeper", "village", Vector2(1200,1224), "guide", "human", 2],
	"wayfinder":["Yui", "Village guide", "village", Vector2(936,804), "guide", "elf", 1],
	"gardener":["Ren", "Gardener", "village", Vector2(480,864), "resident", "human", 1],
	"keeper":["Ivo", "Keeper", "village", Vector2(1536,816), "keeper", "dwarf", 0],
	"market":["Sora", "Potter", "village", Vector2(1596,396), "merchant", "human", 0],
	"modrey":["Modrey", "Combo teacher", "south_cottage", Vector2(768,438), "guide", "elf", 1],
	"trainer":["Kai", "Pet guide", "village", Vector2(2136,862), "keeper", "elf", 2]
}.merged(Grasslands.NPCS)
static var NPCS: Dictionary = ORIGINAL_NPCS.duplicate()
static var LINKS: Dictionary = {
	"gion_21":["gion","north",Grasslands.HOME.north],
	"gion_20":["gion","south",Grasslands.HOME.south],
	"north_gion":["north","gion",Vector2(10,30)*Gion.TILE],
	"south_gion":["south","gion",Vector2(34,388)*Gion.TILE],
	"stairs":["town","dungeon",Vector2(384,432)],
	"up":["dungeon","town",Vector2(1284,456)],
	"street":["town","gion",Gion.HOME],
	"center":["gion","town",Vector2(768,648)],
	"bluebird":["gion","village",Vector2(680,864)],
	"hall":["village","town",Vector2(768,648)]
}.merged(Grasslands.CONNECTIONS)
static var TALK: Dictionary = {
	"stranger":"Red apples keep better in the cool air behind the forge.",
	"granny":"I count the windfalls before the birds get to them.",
	"bern":"Goldie knows this town better than I ever will.",
	"fruit":"The farmhouse teaches two trades. Ask about herbs as well as fruit.",
	"moore":"Your pass is ready. The city crossing is still closed.",
	"fanny":"Rob keeps watch at the bend in the north road.",
	"rob":"I can see the fields all the way to the city gate.",
	"al":"Once you reach level 3, come help me find my bull.",
	"sepp":"My ink dries before the post leaves Gion.",
	"amy":"Honey for sweetness, ginger for warmth.",
	"claire":"My sister lives near the Temple of Earth.",
	"linda":"Roos always said he would take the north road.",
	"fro":"Fresh bread arrives at the Deli every morning.",
	"ken":"Meet me here once you have earned 30 fame.",
	"agnes":"Cloudie has a house just west of the market.",
	"tree":"The leaves rustle in the breeze.",
	"bobo":"A small collar hangs below a notice about a missing puppy.",
	"melanie":"Have you seen a puppy on the eastern lane?",
	"bernard":"Once your Farming reaches 40, I can use your help.",
	"host":"Welcome to Gion! Follow the road east to the fountain and hospital. The pasture is northwest. Meet Taro in the southwest meadow for companion quests or visit Ravel at house #13 for pet skills.",
	"angler":"You can see the fish market from here. They hang lanterns over the water for the last boats home.",
	"ranger":"Walk through golden grass outside town to find wild pets. Roads and shops are safe. For pet lessons visit Ravel at house #13. Modrey teaches Combo in Bluebird.",
	"clerk":"New arrivals sign the ledger with the Village Head. Look for the gold diamond beside the reception desk.",
	"porter":"The stairwell is through the east passage. The red carpet leads outside once the elder has your report.",
	"inn":"Walk east and you’ll find the lily pond. The lane turns north beyond it, all the way to the workshop.",
	"wayfinder":"The fountain marks the crossroads. North for the market, south for the inn, east over the bridge for wild pets.",
	"gardener":"That green roof belongs to Town Center. Cross its threshold to visit Jeff again.",
	"market":"I fire these pots in the workshop east of here. The back lane loops around to the inn.",
	"trainer":"Modrey teaches Combo at the southwest cottage. For other lessons, visit Ravel’s House in Gion. Look for wild pets across the bridge."
}.merged(Grasslands.TALK)

var id: String
var style := "hall"
var rug_tint := Color.TRANSPARENT
var bounds: Vector2
var floor_outline: PackedVector2Array
var points := {}
var thresholds: Dictionary[String, Rect2] = {}
var crossings: Dictionary[String, Rect2] = {}
var scenery: Array[Dictionary] = []
var blocks: Array[Rect2] = []

static func _static_init() -> void:
	HOME.merge(Grasslands.HOME)
	TITLES.west="Western Grassland"
	TITLES.valley="Valley of Fear"
	TITLES.north=Gion.PINS[20][2]
	TITLES.south=Gion.PINS[19][2]
	for key in Temples.REGIONS:
		ROOM_PARENTS[key]=Temples.REGIONS[key]
		TITLES[key]=Temples.title(key)
	for room in Rooms.ROOMS:
		ROOM_PARENTS[room] = "gion"
		TITLES[room]="Orchard Cottage" if room=="orchard_cottage" else Gion.PINS[room.right(2).to_int()-1][2]
	for room in VILLAGE_ROOMS:
		ROOM_PARENTS[room] = "village"
		TITLES[room] = VILLAGE_ROOMS[room].title
	for room in ROOM_PARENTS:
		HOME[room] = Rooms.SPAWN
	var problem := install_maps(ContentFile.read(CustomMaps.PATH))
	if problem: push_warning("Ignoring %s. %s" % [CustomMaps.PATH,problem])
	problem = install_npcs(ContentFile.read(CustomNPCs.PATH))
	if problem: push_warning("Ignoring %s. %s" % [CustomNPCs.PATH,problem])

static func install_npcs(source: Dictionary) -> String:
	var problem := CustomNPCs.validate(source,CustomMaps.data,CustomNPCs.Items.items,func(key): return new(key,false))
	if problem: return problem
	CustomNPCs.npcs = source
	NPCS = ORIGINAL_NPCS.duplicate()
	for key in source:
		var row: Dictionary = source[key]
		NPCS[key] = [row.name,row.role,row.area,CustomNPCs.feet(row),row.persona,row.race,int(row.dye)]
	return ""

static func install_maps(source: Dictionary) -> String:
	var problem := CustomMaps.validate(source,func(key): return new(key,false))
	if problem: return problem
	for key in CustomMaps.data.maps:
		HOME.erase(key)
		TITLES.erase(key)
	CustomMaps.install(source)
	for key in source.maps:
		var row: Dictionary = source.maps[key]
		HOME[key] = Vector2(row.spawn[0],row.spawn[1])
		TITLES[key] = row.name
	return ""

# The early quest sees the visitor's own village head. Jeff remains the
# host for the later Gion stories. Never modify shared NPC templates.
static func npc_for(key: String, p) -> Array:
	var npc: Array = NPCS[key]
	if key != "head" or p.quest == "complete" or p.race == "Human": return npc
	var host := npc.duplicate()
	host[0] = p.Quiz.HEADS[p.race]
	host[5] = p.race.to_lower()
	return host

static func link_to(p,via:String) -> Array:
	if via==Rooms.DOOR and p.area in Temples.REGIONS:
		var region:String=Temples.REGIONS[p.area]
		return [p.area,region,Grasslands.ARCHES[region]*Grasslands.UNIT+Grasslands.TEMPLE_STEP]
	if via in CustomMaps.portals.get(p.area,{}):
		var door: Dictionary = CustomMaps.portals[p.area][via]
		return [p.area,door.to,door.landing]
	if via==Rooms.DOOR and p.area in VILLAGE_ROOMS:
		return [p.area,"village",_village_door(VILLAGE_ROOMS[p.area])+VILLAGE_RETURN]
	if via==Rooms.DOOR and p.area in Rooms.ROOMS:
		if p.area=="orchard_cottage": return [p.area,"gion",Gion.COTTAGE_STEP]
		var row:Array=Gion.PINS[p.area.right(2).to_int()-1]
		var at:=Vector2(row[5],row[6])*Gion.TILE if row.size()>5 else Vector2(row[0],row[1])*Gion.UNIT+Vector2(0,92)
		return [p.area,"gion",at]
	if via in ROOM_PARENTS and p.area == ROOM_PARENTS[via]: return [p.area,via,Rooms.SPAWN]
	return LINKS.get(via,[])

static func can_travel(p, via: String) -> bool:
	if via in CustomMaps.portals.get(p.area,{}): return p.quest=="complete"
	if via in ROOM_PARENTS or via==Rooms.DOOR:
		return p.quest=="complete" and not link_to(p,via).is_empty()
	if not LINKS.has(via) or LINKS[via][0] != p.area:
		return false
	if via in ["street","hall","center","bluebird"] or LINKS[via][1] in Grasslands.HOME or p.area in Grasslands.HOME:
		return p.quest == "complete"
	return via == "up" or p.quest != "new"

# Quest guidance crosses the same directed doors and two-way portals as
# ordinary travel. Store the first step for each map reached by the search.
static func route_to(source_area: String, target_area: String) -> String:
	if source_area == target_area: return ""
	if source_area in ROOM_PARENTS: return Rooms.DOOR
	if target_area in ROOM_PARENTS:
		if source_area == ROOM_PARENTS[target_area]: return target_area
		target_area = ROOM_PARENTS[target_area]
	var first := {source_area:""}
	var queue := [source_area]
	while queue:
		var here: String = queue.pop_front()
		var neighbors := {}
		for key in LINKS:
			if LINKS[key][0] == here: neighbors[key] = LINKS[key][1]
		for key in CustomMaps.portals.get(here,{}):
			neighbors[key] = CustomMaps.portals[here][key].to
		for key in neighbors:
			var next: String = neighbors[key]
			if next in first: continue
			first[next] = key if here == source_area else first[here]
			if next == target_area: return first[next]
			queue.append(next)
	return ""

static func objective(p) -> String:
	if p.area in ROOM_PARENTS: return p.Quests.target(p)
	if p.quest == "complete":
		var next: String = p.Quests.target(p)
		if next != "": return next
		if p.area in CustomMaps.exits: return CustomMaps.exits[p.area]
		if p.area in Grasslands.RETURN: return Grasslands.RETURN[p.area]
		if p.area=="gion": return "ranger"
		return "street" if p.area == "town" else "up" if p.area == "dungeon" else "trainer"
	if p.area == "town":
		if p.quest in ["ready","new"]: return "head"
		return "" if p.egg else "stairs"
	if p.area == "dungeon":
		for chest in CHESTS:
			if chest not in p.claimed: return chest
		return "" if p.egg else "up"
	return ""

func _init(area: String, include_custom := true):
	id = area
	match area:
		"town": _hall()
		"dungeon":
			style = "dungeon"
			_dungeon()
		"village":
			style = "meadow"
			_village()
		"gion":
			style = "meadow"
			Gion.build(self)
		"north","south","west","valley":
			style = "meadow"
			Grasslands.build(self)
			for site in Work.REGIONAL_SITES.get(id,{}):
				var items: Array = Work.REGIONAL_SITES[id][site]
				var point: Dictionary = points[site]
				point.trade = Work.find_item(items[0])[0]
				point.resource = items[0]
				point.title = " · ".join(items)
		_:
			if area in Temples.REGIONS: Temples.build(self,Rooms.DOOR,TITLES[ROOM_PARENTS[area]])
			elif area in Rooms.ROOMS: Rooms.build(self)
			elif area in VILLAGE_ROOMS:
				var room: Dictionary = VILLAGE_ROOMS[area]
				Rooms.furnish(self,TITLES.village,room.rug,room.plan)
			elif include_custom and id in CustomMaps.data.maps: CustomMaps.build(self,CustomMaps.data.maps[id])
	for key in (NPCS if include_custom else ORIGINAL_NPCS):
		var n: Array = NPCS[key]
		if n[2] == id:
			_point(key,n[0] + " · " + n[1],n[3],Vector2(48,74 if n[5]=="dwarf" else 84),Vector2(-60,24) if key in ["head","naco","keeper","wayfinder","porter"] else Vector2(0,48),"npc")
			if key=="tree": points[key].hit=Rect2(n[3]-Vector2(96,233),Vector2(192,235))
			_block(n[3],Vector2(72,36) if key=="tree" else CustomNPCs.SIZE)
	if id == "gion":
		Gion.scatter(self)
		Gion.prepare_wilds(points)
	if include_custom:
		for key in CustomMaps.portals.get(id,{}):
			var portal: Dictionary = CustomMaps.portals[id][key]
			_point(key,TITLES[portal.to],portal.pos,CustomMaps.PORTAL_HIT,Vector2.ZERO,"door")
			_add("portal",portal.pos.x,portal.pos.y,CustomMaps.PORTAL_WIDTH)

func wild_at(position: Vector2) -> bool:
	if id == "dungeon":
		# The stairs, healer, and the three chest alcoves are quiet.
		if position.x < 900 and position.y < 720: return false
		for key in CHESTS:
			if position.distance_to(points[key].pos) < 170: return false
		return walkable(position)
	if id == "gion": return Gion.wild_at(position)
	if id in Grasslands.HOME: return Grasslands.wild_at(self,position)
	return id == "village" and MEADOW.has_point(position)

func _point(key: String, title: String, pos: Vector2, size: Vector2, approach: Vector2, kind: String) -> void:
	points[key] = {"pos":pos,"title":title,"hit":Rect2(pos-Vector2(size.x/2,size.y-6),size),"landing":pos+approach,"kind":kind}

func approach_point(key: String) -> Vector2:
	return thresholds[key].get_center() if key in thresholds else points[key].landing

func in_reach(key: String, at: Vector2) -> bool:
	if key in crossings and crossings[key].has_point(at): return true
	if key in thresholds: return thresholds[key].has_point(at)
	return at.distance_to(points[key].landing) <= 15

func _block(center: Vector2, size: Vector2) -> void:
	blocks.append(Rect2(center-size/2,size))

func _add(kind: String, x: float, y: float, width: float, solid := Vector2.ZERO, flip := false) -> void:
	scenery.append({"kind":kind,"pos":Vector2(x,y),"width":width,"flip":flip})
	if solid.x > 0:
		_block(Vector2(x,y-solid.y*0.35),solid)

func _building(key: String, model: String, base: Vector2, width: float, footprint: Vector2, door: Vector2, flip := false) -> void:
	_add(model,base.x,base.y,width,Vector2.ZERO,flip)
	# Stop the wall just short of the walkable strip at the painted door.
	_block(base+Vector2(0,2-footprint.y*.5),footprint+Vector2(0,4))
	thresholds[key] = Rect2(door+Vector2(-40,6),Vector2(80,32))

func _hall() -> void:
	bounds = Vector2(1680,1056)
	floor_outline = PackedVector2Array([Vector2(240,312),Vector2(360,228),Vector2(948,228),Vector2(1044,300),Vector2(1452,300),Vector2(1452,516),Vector2(1164,516),Vector2(1164,636),Vector2(1008,756),Vector2(912,792),Vector2(600,792),Vector2(444,732),Vector2(240,576)])
	_point("stairs","Newbie Dungeon",Vector2(1356,396),Vector2(132,132),Vector2(-72,48),"door")
	_point("street","Gion",Vector2(768,768),Vector2(166,98),Vector2(0,-72),"door")
	thresholds.street = Rect2(708,712,120,56)
	_block(Vector2(1356,348),Vector2(116,108))
	_add("desk",744,410,220,Vector2(208,78))
	for x in [504,984]:
		_add("table",x,612,110,Vector2(110,65))
		_add("chair",x,525,41,Vector2(40,32))
		_add("chair",x+(-85 if x==504 else 85),596,41,Vector2(40,32),x==984)
	for x in [624,912]: _add("plant",x,744,50,Vector2(38,28))
	for x in [370,474,913]: _add("books",x,300,101,Vector2(96,60))
	for x in [636,876]: _add("lamp",x,322,46,Vector2(32,24))
	_add("plant",305,467,55,Vector2(36,26))
	_add("plant",1130,502,48,Vector2(34,25))
	_add("lamp",1220,354,40,Vector2(28,25))

# The small reference map uses one unit per navigation cell. The east spur
# doubles back to the entrance. The south path branches at the middle vault.
const DUNGEON_PETS := {
	"water_spider":["Water Spider",93,46],
	"metal_slug":["Metal Slug",140,58],
	"wood_rat":["Wood Rat",53,85],
	"earth_slime":["Mud Slime",53,132],
	"fire_beetle":["Red Beetle",81,177]
}

func _dungeon() -> void:
	bounds = Vector2(2304,2904)
	var rim := [
		[7,21],[69,21],[74,26],[74,39],[108,39],[126,49],[164,49],[164,36],
		[151,36],[148,32],[148,15],[152,12],[176,12],[181,16],[181,61],[176,66],
		[124,66],[105,55],[49,55],[49,72],[62,78],[89,78],[96,85],[96,117],
		[109,117],[114,122],[114,142],[110,146],[93,146],[90,142],[90,135],
		[85,135],[85,172],[112,172],[124,180],[124,202],[131,202],[135,207],
		[135,221],[130,226],[106,226],[101,221],[101,207],[106,202],[110,202],
		[110,190],[104,187],[77,187],[70,181],[70,135],[65,135],[65,142],
		[46,142],[42,138],[42,123],[47,118],[80,118],[80,93],[57,93],
		[33,82],[33,42],[11,42],[6,37],[6,25]
	]
	for point in rim: floor_outline.append(Vector2(point[0],point[1])*12.)
	_point("up","Gion Village House",Vector2(216,384),Vector2(128,178),Vector2(72,36),"door")
	_block(Vector2(216,324),Vector2(126,114))
	for row in [["armory","Armory",166,26],["storeroom","Storeroom",104,132],["hatchery","Hatchery",118,214]]:
		var at := Vector2(row[2],row[3])*12.
		_point(row[0],row[1],at,Vector2(67,57),Vector2(-60,24),"chest")
		_block(at-Vector2(0,9),Vector2(63,42))
	for species in DUNGEON_PETS:
		var row: Array = DUNGEON_PETS[species]
		var at := Vector2(row[1],row[2])*12.
		_point(species,row[0]+" · Lv. 1",at,Vector2(58,52),Vector2(-48,12),"wild")
	for pos in [Vector2(66,26),Vector2(154,20),Vector2(48,124),Vector2(131,208)]:
		_add("stores",pos.x*12,pos.y*12,84,Vector2(76,44))
	for pos in [Vector2(27,24),Vector2(112,45),Vector2(177,19),Vector2(40,76),Vector2(86,121),Vector2(106,207)]:
		_add("lamp",pos.x*12,pos.y*12,44,Vector2(28,24))

static func _village_mirrored(room: Dictionary) -> bool:
	# Face the cottages and workshops on the east bank toward the square.
	return room.base.x > 1350

static func _village_door(room: Dictionary) -> Vector2:
	var side := -1 if _village_mirrored(room) else 1
	return room.base + Vector2(roundf(room.width*VILLAGE_DOOR_OFFSET[room.model])*side,0)

func _village() -> void:
	bounds = Vector2(4176,1800)
	floor_outline = PackedVector2Array([Vector2(204,300),Vector2(2364,300),Vector2(2436,432),Vector2(2436,792),Vector2(2700,792),Vector2(2700,492),Vector2(3012,336),Vector2(3792,336),Vector2(3996,492),Vector2(3996,1236),Vector2(3720,1452),Vector2(2880,1452),Vector2(2700,1272),Vector2(2700,936),Vector2(2436,936),Vector2(2436,1428),Vector2(2160,1560),Vector2(444,1560),Vector2(204,1416)])
	var hall := Vector2(600,744)
	_point("hall","Town Center",hall,Vector2(143,161),VILLAGE_RETURN,"door")
	_building("hall","hall",hall,565,Vector2(493,234),hall)
	for key in VILLAGE_ROOMS:
		var room: Dictionary = VILLAGE_ROOMS[key]
		var door := _village_door(room)
		_point(key,room.title,door,Vector2(112,120),VILLAGE_RETURN,"door")
		_building(key,room.model,room.base,room.width,room.footprint,door,_village_mirrored(room))
	_point("fire_beetle","Fire Beetle",Vector2(3264,876),Vector2(56,45),Vector2(-48,0),"wild")
	_point("wood_rat","Wood Rat",Vector2(3648,1032),Vector2(48,43),Vector2(-48,0),"wild")
	_add("fountain",1344,888,156,Vector2(142,76))
	_add("sign",1452,924,56,Vector2(30,22))
	_add("sign",2360,804,61,Vector2(30,21))
	_add("sign",2856,745,60,Vector2(35,24))
	_add("fruit",1104,470,176,Vector2(156,88))
	_add("wares",1500,402,156,Vector2(140,82))
	_add("fruit",1074,676,164,Vector2(135,80),true)
	_add("stores",2227,457,100,Vector2(98,56))
	# 3.10 m orthographic frame at 44 px/m. The plinth is only 0.74 m across.
	for pos in [Vector2(446,774),Vector2(754,774),Vector2(1234,580),Vector2(1454,580),Vector2(2458,951),Vector2(2678,951)]:
		_add("cedar_lantern",pos.x,pos.y,68.2,Vector2(30,20))
	_block(POND.get_center(),POND.size)
	for i in 3:
		_add("fence",298+84*i,1092,92,Vector2(83,26))
		_add("fence",1710+84*i,1032,92,Vector2(83,26))
	for x in [430,783,1508,1800,2050,2312]:
		_add("bush",x,757 if x<800 else 730,80,Vector2(57,24))
	for pos in [Vector2(293,723),Vector2(317,1140),Vector2(708,1300),Vector2(946,550),Vector2(1216,708),Vector2(1860,748),Vector2(1940,1354),Vector2(1480,1439),Vector2(2304,1197),Vector2(2904,684),Vector2(2796,1248),Vector2(3096,1404),Vector2(3840,1404),Vector2(3696,552),Vector2(3960,816)]:
		_add("cherry" if int(pos.x)%3 else "oak",pos.x,pos.y,230,Vector2(63,50))
		_add("bush",pos.x-37,pos.y+20,76,Vector2(47,24))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11982
	for x in range(30,4250,111):
		for y in [240,1700,1820]:
			if x >= 2410 and x < 2680: continue
			_add(["oak","pine","cherry"][rng.randi_range(0,2)],x+rng.randf_range(-24,24),y+rng.randf_range(-24,24),rng.randf_range(180,265))
	for y in range(294,1650,103):
		for x in [115,4110]: _add(["oak","pine"][rng.randi_range(0,1)],x,y,255)
	for i in 125:
		var x := rng.randf_range(220,4020)
		var y := rng.randf_range(360,1520)
		if (x>2400 and x<2750) or POND.has_point(Vector2(x,y)) or absf(y-864)<110 or absf(x-1344)<80: continue
		_add("flowers" if i%5 else "stones", x,y,rng.randf_range(24,58))

func walkable(point: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(point,floor_outline):
		return false
	for r in blocks:
		if r.has_point(point): return false
	return true
