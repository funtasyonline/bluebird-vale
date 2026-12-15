extends RefCounted
## The NPC catalog uses stable keys so edits to a name or home don't break
## quest progress. Positions are measured at the feet, as in Areas.NPCS.
const PATH := "res://content/npcs.json"
const Maps = preload("res://scripts/custom_maps.gd")
const Items = preload("res://scripts/custom_items.gd")
const Quests = preload("res://scripts/quests.gd")
const Navigation = preload("res://scripts/field_navigation.gd")
const OFFSET := Vector2(0,48)
const SIZE := Vector2(34,24)
static var npcs := {}

static func feet(row: Dictionary) -> Vector2:
	return Vector2(row.x,row.y)

static func landing(row: Dictionary) -> Vector2:
	return feet(row)+OFFSET

static func defaults(title: String, area: String, point: Vector2) -> Dictionary:
	return {"name":title,"role":"Shopkeeper","area":area,"x":int(point.x),"y":int(point.y),
		"race":"human","persona":"merchant","dye":0,"dialogue":["Welcome, traveler!"],
		"shop":[],"quests":[],"delivery":{}}

static func _text(value, limit: int) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length()<=limit

static func _integer(value, low: int, high: int) -> bool:
	return (value is int or value is float) and value>=low and value<=high and value==int(value)

static func _list(value, choices: Dictionary) -> bool:
	if not value is Array: return false
	var used := {}
	for key in value:
		if not key is String or key not in choices or key in used: return false
		used[key] = true
	return true

static func _details(row: Dictionary, items: Dictionary) -> String:
	if not _text(row.get("name"),24) or not _text(row.get("role"),24):
		return "Enter a name and role of 1–24 characters each."
	if row.get("race") not in ["human","elf","dwarf"] or row.get("persona") not in ["head","merchant","resident","keeper","guide"] or not _integer(row.get("dye"),0,2):
		return "Choose a valid race, outfit and color."
	if not row.get("dialogue") is Array or row.dialogue.size() not in range(1,9):
		return "Add 1–8 dialogue pages."
	for page in row.dialogue:
		if not _text(page,220): return "Each dialogue page needs 1–220 characters."
	if not _list(row.get("shop"),items): return "Choose each shop item once and save it in Items first."
	if not _list(row.get("quests"),Quests.JOBS): return "Check assigned quest IDs."
	if not row.get("delivery") is Dictionary: return "Check the delivery quest."
	var job: Dictionary = row.delivery
	if job.is_empty(): return ""
	if not _text(job.get("title"),40) or not _text(job.get("description"),180):
		return "Give the delivery a title and description."
	if not _integer(job.get("xp"),0,9999) or not _integer(job.get("coins"),0,9999) or not _integer(job.get("count"),1,40):
		return "Choose 1–40 items and rewards of 0–9999 XP and coins."
	if job.get("item") not in items or (job.get("reward") != "" and job.get("reward") not in items):
		return "Save the delivery items in Items first."
	for key in [job.item,job.reward]:
		if key != "" and items[key].get("archived",false):
			return "Change the delivery assignment before archiving " + items[key].name + "."
	return ""

# Use unmodified map geometry here. The caller adds all NPC footprints together
# before checking paths so two placements cannot silently seal a narrow route.
static func position_error(area, pos: Vector2, maps: Dictionary, people: Dictionary, except := "") -> String:
	var stop := pos+OFFSET
	if not area.walkable(pos) or not area.walkable(stop):
		return "Choose open ground with space to stand just below the NPC."
	var home: Vector2
	if area.id in maps.maps:
		var spawn: Array = maps.maps[area.id].spawn
		home = Vector2(spawn[0],spawn[1])
	else: home = area.HOME[area.id]
	if pos.distance_to(home)<36: return "Move away from the spawn point."
	for entrance in area.LINKS.values():
		if entrance[1] == area.id and pos.distance_to(entrance[2])<36:
			return "Leave space for travelers arriving from another map."
	var footprint := Rect2(pos-SIZE*.5,SIZE)
	for door in area.thresholds.values():
		if footprint.intersects(door): return "Leave the doorway clear."
	for pin in area.points.values():
		if pin.pos.distance_to(pos)<72 or pin.landing.distance_to(pos)<36 or pin.hit.has_point(pos-Vector2(0,30)):
			return "Move farther from %s." % pin.title
	for link in maps.links:
		for side in [link.a,link.b]:
			if side[0]==area.id and Vector2(side[1],side[2]).distance_to(pos)<86:
				return "Move farther from the portal."
	for key in people:
		if key!=except and people[key].area==area.id and feet(people[key]).distance_to(pos)<80:
			return "Move farther from %s." % people[key].name
	return ""

static func validate(source: Dictionary, maps: Dictionary = Maps.data, items: Dictionary = Items.items, make_area := Callable()) -> String:
	var groups := {}
	for key in source:
		var row = source[key]
		if not key is String or not key.begins_with("npc_") or key.length()<5 or key.length()>64 or not key.is_valid_ascii_identifier() or key.to_lower()!=key or not row is Dictionary:
			return "Invalid NPC key or record (%s)." % str(key)
		var problem := _details(row,items)
		if problem: return "%s — %s" % [row.get("name",key),problem]
		if row.get("area") not in Maps.BUILTINS and row.get("area") not in maps.maps:
			return "%s needs a saved map. Move or remove this NPC before deleting its map." % row.name
		if not _integer(row.get("x"),0,6400) or not _integer(row.get("y"),0,6400):
			return "Choose a valid position for %s." % row.name
		if not groups.has(row.area): groups[row.area] = []
		groups[row.area].append(key)
	for id in groups:
		var area = make_area.call(id) if make_area.is_valid() else load("res://scripts/areas.gd").new(id,false)
		var home: Vector2
		if id in maps.maps:
			var map: Dictionary = maps.maps[id]
			Maps.build(area,map)
			home = Vector2(map.spawn[0],map.spawn[1])
		else: home = area.HOME[id]
		var nav := Navigation.new()
		nav.area = area
		for key in groups[id]:
			var row: Dictionary = source[key]
			var msg := position_error(area,feet(row),maps,source,key)
			if msg: return "%s — %s" % [row.name,msg]
			if not nav.clear_segment(landing(row),feet(row)): return "Clear the space in front of %s." % row.name
			area._block(feet(row),SIZE)
		nav.setup(area)
		for key in groups[id]:
			var row: Dictionary = source[key]
			if nav.route(home,landing(row)).is_empty() or nav.route(landing(row),home).is_empty():
				return "Clear a path from the spawn to %s." % row.name
		for link in maps.links:
			for side in [link.a,link.b]:
				if side[0] != id: continue
				var portal := Vector2(side[1],side[2])
				if nav.route(home,portal).is_empty() or nav.route(portal,home).is_empty():
					return "An NPC blocks a portal on %s. Move the NPC or clear a path." % id
	return ""
