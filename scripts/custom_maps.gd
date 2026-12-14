extends RefCounted
## A link stores two map IDs and two points at the traveler's feet. Each end
## is both an entrance and the landing for the opposite direction.
const PATH := "res://content/maps.json"
const BUILTINS := ["gion","town","village","dungeon"]
const STYLES := ["meadow","hall","dungeon"]
const INSET := 96
const PORTAL_WIDTH := 76
const PORTAL_HIT := Vector2(PORTAL_WIDTH,84)
const Prop = preload("res://scripts/props.gd")
const Navigation = preload("res://scripts/field_navigation.gd")
static var data := {"maps":{},"links":[]}
static var portals := {}
static var exits := {}

static func outline(row: Dictionary) -> PackedVector2Array:
	var right := int(row.width)-INSET
	var bottom := int(row.height)-INSET
	return [Vector2(INSET,INSET),Vector2(right,INSET),Vector2(right,bottom),Vector2(INSET,bottom)]

static func footprint(prop: Dictionary) -> Rect2:
	if not prop.solid: return Rect2()
	var scale := Vector2(.76,.36)
	match prop.kind:
		"oak","cherry","pine","old_oak","apple","fir","sakura","crown","elm":
			scale = Vector2(.26,.17)
		"fence","hedge","bridge":
			scale = Vector2(.94,.24)
		"sign","lamp","cedar_lantern","plant":
			scale = Vector2(.55,.40)
		_:
			if prop.kind in ["hall","inn","cottage","forge","smith"] or Prop.RECT[prop.kind][0] in Prop.GION_BUILDINGS:
				scale = Vector2(.83,.57)
	var size: Vector2 = (scale*prop.width).max(Vector2(12,12))
	return Rect2(Vector2(prop.x,prop.y)-size*Vector2(.5,.85),size)

static func build(area, row: Dictionary) -> void:
	area.style = row.style
	area.bounds = Vector2(row.width,row.height)
	area.floor_outline = outline(row)
	for block in row.blocks:
		area.blocks.append(Rect2(block[0],block[1],block[2],block[3]))
	for prop in row.props:
		area._add(prop.kind,prop.x,prop.y,prop.width,Vector2.ZERO,prop.flip)
		if prop.solid: area.blocks.append(footprint(prop))

static func endpoint_error(area, point: Vector2, links: Array) -> String:
	if not area.walkable(point): return "Place the portal on open ground."
	for pin in area.points.values():
		if point.distance_to(pin.pos)<84 or pin.hit.has_point(point-Vector2(0,PORTAL_HIT.y*.5-6)):
			return "Move the portal away from %s." % pin.title
	for link in links:
		for side in [link.a,link.b]:
			if side[0]==area.id and point.distance_to(Vector2(side[1],side[2]))<84:
				return "Keep portals at least 84 pixels apart."
	return ""

static func _whole(value, low: int, high: int) -> bool:
	return (value is int or value is float) and value>=low and value<=high and value==int(value)

static func _row_error(row: Dictionary) -> String:
	if not row.get("name") is String or row.name.strip_edges().is_empty() or row.name.length()>40 or "\n" in row.name:
		return "Enter a map name of 1–40 characters."
	if row.get("style") not in STYLES: return "Choose a floor style."
	if not _whole(row.get("width"),960,4800) or not _whole(row.get("height"),720,3600):
		return "Set width to 960–4800 and height to 720–3600."
	if not row.get("spawn") is Array or row.spawn.size()!=2 or not _whole(row.spawn[0],0,row.width) or not _whole(row.spawn[1],0,row.height):
		return "Set a spawn point inside the map."
	if not row.get("props") is Array or not row.get("blocks") is Array:
		return "Missing scenery or collision list."
	for i in row.props.size():
		var p = row.props[i]
		if not p is Dictionary or not p.get("kind") is String or p.kind not in Prop.RECT or p.kind=="spring" \
				or not p.get("solid") is bool or not p.get("flip") is bool or not _whole(p.get("width"),12,768):
			return "Check scenery #%d and its width (12–768)." % (i+1)
		if not _whole(p.get("x"),0,row.width) or not _whole(p.get("y"),0,row.height):
			return "Move %s #%d inside the map." % [p.kind,i+1]
	for i in row.blocks.size():
		var r = row.blocks[i]
		if not r is Array or r.size()!=4 or not _whole(r[0],0,row.width) or not _whole(r[1],0,row.height) \
				or not _whole(r[2],1,row.width-r[0]) or not _whole(r[3],1,row.height-r[1]):
			return "Keep collision rectangle #%d inside the map." % (i+1)
	return ""

static func _network(links: Array) -> Dictionary:
	var result := {}
	for i in links.size():
		var pair := [links[i].a,links[i].b]
		for side in 2:
			var from: Array = pair[side]
			var to: Array = pair[1-side]
			if from[0] not in result: result[from[0]] = {}
			result[from[0]]["portal_%d"%i] = {
				"pos":Vector2(from[1],from[2]), "to":to[0], "landing":Vector2(to[1],to[2])
			}
	return result

## Walk outward from all original areas. The first incoming edge for each
## new map is also a shortest way back to the original world.
static func _return_routes(graph: Dictionary) -> Dictionary:
	var paths := {}
	var queue := BUILTINS.duplicate()
	while not queue.is_empty():
		var id: String = queue.pop_front()
		for key in graph.get(id,{}):
			var dest: String = graph[id][key].to
			if dest in BUILTINS or dest in paths: continue
			paths[dest] = key
			queue.append(dest)
	return paths

static func validate(source: Dictionary, make_area := Callable()) -> String:
	if not source.get("maps") is Dictionary or not source.get("links") is Array:
		return "Expected a maps object and a links list."
	var names := {}
	for id in source.maps:
		if not id is String or not id.begins_with("map_") or id.length()<5 or id.length()>64 \
				or not id.is_valid_ascii_identifier() or id.to_lower()!=id or not source.maps[id] is Dictionary:
			return "Invalid map record or ID (%s)." % str(id)
		var problem := _row_error(source.maps[id])
		if problem: return "%s — %s" % [id,problem]
		var title: String = source.maps[id].name.strip_edges().to_lower()
		if title in names: return "%s — Choose a different name. %s is already in use." % [id,source.maps[id].name]
		names[title] = true
	for i in source.links.size():
		var link = source.links[i]
		var message := "Link %d needs points on two different maps." % (i+1)
		if not link is Dictionary: return message
		for side in [link.get("a"),link.get("b")]:
			if not side is Array or side.size()!=3 or not side[0] is String \
					or (side[0] not in BUILTINS and side[0] not in source.maps) \
					or not _whole(side[1],0,6400) or not _whole(side[2],0,6400):
				return message
		if link.a[0]==link.b[0]: return message
	var graph := _network(source.links)
	var paths := _return_routes(graph)
	for id in source.maps:
		if id not in paths: return "Connect %s to the existing world, directly or through another map." % source.maps[id].name
	# Build one grid at a time, using original scenery and the draft's portals.
	# During Areas' static initialization its constructor is passed in directly.
	for id in graph:
		var area = make_area.call(id) if make_area.is_valid() else load("res://scripts/areas.gd").new(id,false)
		var home: Vector2
		var title: String
		if id in source.maps:
			var row: Dictionary = source.maps[id]
			build(area,row)
			home = Vector2(row.spawn[0],row.spawn[1])
			title = row.name
			for original in BUILTINS:
				if title.strip_edges().nocasecmp_to(area.TITLES[original])==0:
					return "%s — Choose a different name. %s is an original map." % [id,area.TITLES[original]]
		else:
			home = area.HOME[id]
			title = area.TITLES[id]
		var nav := Navigation.new()
		nav.setup(area)
		if not area.walkable(home) or nav.near_cell(home).x<0:
			return "%s — Move the spawn point to open ground." % title
		for key in graph[id]:
			var pos: Vector2 = graph[id][key].pos
			var problem := endpoint_error(area,pos,[])
			if not problem and (nav.route(home,pos).is_empty() or nav.route(pos,home).is_empty()):
				problem = "Clear a route between the spawn and the portal."
			if problem: return "%s at (%d, %d) — %s" % [title,pos.x,pos.y,problem]
			area._point(key,"another portal",pos,PORTAL_HIT,Vector2.ZERO,"door")
	return ""

static func install(source: Dictionary) -> void:
	data = source
	portals = _network(source.links)
	exits = _return_routes(portals)
