extends Control
## All edits use coordinates at the feet, just like Areas. Render the same
## ground and prop nodes as the field, with a screen-space editing overlay.
const UI = preload("res://scripts/editor/ui.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")
const Maps = preload("res://scripts/custom_maps.gd")
const Areas = preload("res://scripts/areas.gd")
const Prop = preload("res://scripts/props.gd")
const GionProp = preload("res://scripts/gion_prop.gd")
const Landscape = preload("res://scripts/landscape.gd")
const GionGround = preload("res://scripts/gion_ground.gd")

signal picked(kind: String, index: int)
signal placed(point: Vector2)
signal moved(point: Vector2)
signal blocked(rect: Rect2)
signal cursor(text: String)
signal scaled(percent: int)

var area: Areas
var data: Dictionary
var people: Dictionary = {}
var tool := "Select"
var brush := "oak"
var selected := ""
var index := -1
var snap := true
var collisions := false
var zoom := 1.0
var offset := Vector2.ZERO
var _scene := Node2D.new()
var _portals := Node2D.new()
var _overlay := Node2D.new()
var _props: Array = []
var _ghost: Prop
var _pan := false
var _start := Vector2.INF
var _anchor := Vector2.ZERO
var _pointer := Vector2.INF
var _fitted := true
var _previous_size := Vector2.ZERO

func _ready() -> void:
	clip_contents = true
	focus_mode = FOCUS_CLICK
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_scene.z_index = 5
	add_child(_scene)
	_portals.z_index = 6
	add_child(_portals)
	_overlay.z_index = 9
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)
	resized.connect(func():
		if _fitted: fit()
		elif area:
			offset += (size-_previous_size)*.5
			_transform()
		_previous_size = size)
	mouse_exited.connect(func():
		_pointer = Vector2.INF
		cursor.emit("")
		_update_ghost()
		_overlay.queue_redraw())

func set_area(id: String, draft: Dictionary, reset_view := true) -> void:
	data = draft
	_start = Vector2.INF
	UI.clear(_portals)
	for link in data.links:
		var end := Draft.local(link,id)
		if end[0] == id:
			_portals.add_child(Prop.new("portal",Draft.point(end),Maps.PORTAL_WIDTH))
	if not reset_view and area and area.id == id and id in Maps.BUILTINS:
		_overlay.queue_redraw()
		return
	area = Draft.area_for(id,data)
	UI.clear(_scene)
	_ghost = null
	_props.clear()
	var ground: Node2D
	if id == "gion": ground = GionGround.new(area)
	else: ground = Landscape.new(area)
	ground.texture_repeat = TEXTURE_REPEAT_ENABLED
	_scene.add_child(ground)
	var depth := Node2D.new()
	depth.y_sort_enabled = true
	_scene.add_child(depth)
	var factory = GionProp if id == "gion" else Prop
	for entry in area.scenery:
		var prop: Node2D
		if entry.kind == "spring":
			prop = preload("res://scripts/gion_square.gd").new()
			prop.position = entry.pos
		elif entry.kind == "palisade":
			prop = preload("res://scripts/palisade.gd").new(entry.pos,entry.span)
		else:
			prop = factory.new(entry.kind,entry.pos,entry.width,entry.flip)
		depth.add_child(prop)
		_props.append(prop)
	if reset_view: fit()
	set_tool(tool,brush)

func set_tool(value: String, prop_kind: String) -> void:
	tool = value
	brush = prop_kind
	_start = Vector2.INF
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	mouse_default_cursor_shape = CURSOR_ARROW if tool=="Select" else CURSOR_CROSS
	if tool == "Scenery":
		_ghost = Prop.new(brush,Vector2.ZERO,Draft.prop(brush,Vector2.ZERO).width)
		_ghost.modulate.a = .68
		_scene.add_child(_ghost)
		_update_ghost()
	_overlay.queue_redraw()

func _update_ghost() -> void:
	if not _ghost: return
	_ghost.visible = _pointer.is_finite()
	if _ghost.visible: _ghost.position = _world(_pointer)

func select(kind: String, i: int) -> void:
	selected = kind
	index = i
	_overlay.queue_redraw()

func queue_overlay() -> void:
	_overlay.queue_redraw()

func fit() -> void:
	if not area or size.x < 40 or size.y < 40: return
	_fitted = true
	zoom = minf((size.x-28)/area.bounds.x,(size.y-28)/area.bounds.y)
	offset = (size - area.bounds*zoom)*.5
	_transform()

func zoom_by(factor: float, at := Vector2.INF) -> void:
	_fitted = false
	if not at.is_finite(): at = size*.5
	var next := clampf(zoom*factor,.04,2.5)
	offset = at - (at-offset)*next/zoom
	zoom = next
	_transform()

func center_at(point: Vector2) -> void:
	_fitted = false
	zoom = maxf(zoom,.55)
	offset = size*.5 - point*zoom
	_transform()

func _transform() -> void:
	offset = offset.clamp(Vector2(48,48)-area.bounds*zoom,size-Vector2(48,48))
	_scene.position = offset
	_scene.scale = Vector2.ONE*zoom
	_portals.transform = _scene.transform
	scaled.emit(roundi(zoom*100))
	_update_ghost()
	_overlay.queue_redraw()

func _screen(point: Vector2) -> Vector2:
	return offset + point*zoom

func _world(point: Vector2) -> Vector2:
	var raw := (point-offset)/zoom
	return raw.snapped(Vector2.ONE*12) if snap else raw.round()

func _prop_rect(i: int) -> Rect2:
	var p: Prop = _props[i]
	return Rect2(p.position - Vector2(p.width*.5,p.height),Vector2(p.width,p.height))

func _block_rect(i: int) -> Rect2:
	var r: Array = data.maps[area.id].blocks[i]
	return Rect2(r[0],r[1],r[2],r[3])

func _spawn() -> Vector2:
	if area.id in Maps.BUILTINS: return Areas.HOME[area.id]
	var pos: Array = data.maps[area.id].spawn
	return Vector2(pos[0],pos[1])

func _hit(at: Vector2) -> void:
	var p := (at-offset)/zoom
	var distance := maxf(11/zoom,26)
	# At overview scale, adjacent markers may be closer than a hit radius.
	# Prefer the closest portal, even if a second one also overlaps the click.
	var hit_link := -1
	var nearest := INF
	for i in data.links.size():
		var end := Draft.local(data.links[i],area.id)
		if end[0] != area.id: continue
		var portal := Draft.point(end)
		var d := portal.distance_to(p)
		if d < nearest and (d < distance or Rect2(portal-Vector2(38,80),Maps.PORTAL_HIT).has_point(p)):
			nearest = d
			hit_link = i
			_anchor = portal
	if hit_link != -1:
		picked.emit("link",hit_link)
		return
	if area.id in data.maps:
		_anchor = _spawn()
		if _anchor.distance_to(p) < distance:
			picked.emit("spawn",0)
			return
		for i in range(data.maps[area.id].blocks.size()-1,-1,-1):
			if _block_rect(i).has_point(p):
				_anchor = _block_rect(i).position
				picked.emit("block",i)
				return
		var hit := -1
		for i in _props.size():
			if _prop_rect(i).has_point(p) and (hit<0 or _props[i].position.y >= _props[hit].position.y):
				hit = i
		if hit >= 0:
			_anchor = _props[hit].position
			picked.emit("prop",hit)
			return
	picked.emit("",-1)

func _destination(at: Vector2) -> Vector2:
	return _world(_screen(_anchor)+at-_start)

func _gui_input(event: InputEvent) -> void:
	if not area: return
	if event is InputEventMouseMotion:
		_pointer = event.position
		if _pan:
			_fitted = false
			offset += event.relative
			_transform()
		var pos := _world(_pointer)
		cursor.emit("%d, %d" % [pos.x,pos.y])
		_update_ghost()
		_overlay.queue_redraw()
		return
	if not event is InputEventMouseButton: return
	var at: Vector2 = event.position
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: zoom_by(1.2,at)
		MOUSE_BUTTON_WHEEL_DOWN: zoom_by(1/1.2,at)
		MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			_pan = event.pressed
			if _pan: grab_focus()
		MOUSE_BUTTON_LEFT:
			_pointer = at
			if event.pressed:
				grab_focus()
				if tool == "Select": _hit(at)
				_start = at
			elif _start.is_finite():
				if Rect2(Vector2.ZERO,size).has_point(at):
					if tool == "Block":
						blocked.emit(Rect2(_world(_start),_world(at)-_world(_start)).abs())
					elif tool != "Select":
						placed.emit(_world(at))
					elif selected and at.distance_to(_start) > 3:
						moved.emit(_destination(at))
				_start = Vector2.INF
	_overlay.queue_redraw()
	accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("0b1119"))
	for x in range(12,int(size.x),24):
		for y in range(12,int(size.y),24):
			draw_circle(Vector2(x,y),1,Color("273241"))

func _rect(rect: Rect2, color: Color, fill := .2) -> void:
	var r := Rect2(_screen(rect.position),rect.size*zoom)
	_overlay.draw_rect(r,Color(color,fill))
	_overlay.draw_rect(r,color,false,1.5)

func _pin(pos: Vector2, title: String, color: Color, active := false, below := false) -> void:
	var at := _screen(pos)
	var font := get_theme_default_font()
	var w := minf(166,font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)
	var lift := maxf(13,Maps.PORTAL_HIT.y*zoom+3) if color==UI.GOLD else 13.0
	var rect := Rect2(at-Vector2(w/2+7,-13.0 if below else lift+23),Vector2(w+14,23))
	_overlay.draw_rect(rect,Color("101721ef"))
	_overlay.draw_rect(rect,color,false,2 if active else 1)
	_overlay.draw_string(font,rect.position+Vector2(7,16),title,HORIZONTAL_ALIGNMENT_LEFT,w+1,13,color)
	_overlay.draw_line(at-Vector2(0,-13.0 if below else lift),at,color,2,true)
	_overlay.draw_circle(at,9,UI.BG)
	_overlay.draw_circle(at,6,color)
	if active: _overlay.draw_circle(at,13,Color.WHITE,false,2,true)

func _draw_overlay() -> void:
	if not area: return
	var outline := PackedVector2Array()
	for point in area.floor_outline: outline.append(_screen(point))
	outline.append(outline[0])
	_overlay.draw_polyline(outline,Color(UI.TEAL,.58),1.5,true)
	if collisions or tool == "Block":
		for r in area.blocks: _rect(r,Color(UI.RED,.58))
		for door in area.thresholds.values(): _rect(door,UI.TEAL)
	if area.id in data.maps:
		for i in data.maps[area.id].blocks.size():
			_rect(_block_rect(i),UI.GOLD if selected=="block" and index==i else UI.RED)
		if selected == "prop":
			_rect(_prop_rect(index),UI.GOLD,.09)
			var solid := Maps.footprint(data.maps[area.id].props[index])
			if solid.has_area(): _rect(solid,UI.RED)
	else:
		for pin in area.points.values():
			var at := _screen(pin.pos)
			_overlay.draw_circle(at,3,UI.BG)
			_overlay.draw_circle(at,2,UI.GOLD)
	_pin(_spawn(),"Spawn",UI.TEAL,selected=="spawn",true)
	_draw_people()
	for i in data.links.size():
		var link: Dictionary = data.links[i]
		var end := Draft.local(link,area.id)
		if end[0] == area.id:
			var name_of_map := Draft.title(Draft.other(link,area.id)[0],data)
			_pin(Draft.point(end),"To " + name_of_map,UI.GOLD,selected=="link" and index==i)
	if not _pointer.is_finite(): return
	var position_at := _world(_pointer)
	if tool in ["Link","Spawn"]:
		var valid := area.walkable(position_at) if tool == "Spawn" else Maps.endpoint_error(area,position_at,data.links).is_empty()
		_overlay.draw_circle(_screen(position_at),10,UI.TEAL if valid else UI.RED,false,3,true)
	elif _start.is_finite() and tool == "Block":
		_rect(Rect2(_world(_start),position_at-_world(_start)).abs(),UI.RED)
	elif _start.is_finite() and selected and _start.distance_to(_pointer)>3:
		var dest := _destination(_pointer)
		_overlay.draw_line(_screen(_anchor),_screen(dest),Color.WHITE,1.5)
		_overlay.draw_circle(_screen(dest),9,UI.GOLD,false,2,true)
		if selected in ["prop","block"]:
			var r := _prop_rect(index) if selected=="prop" else _block_rect(index)
			r.position += dest-_anchor
			_rect(r,UI.TEAL)

func _draw_people() -> void:
	for key in people:
		var person: Dictionary = people[key]
		if person.area == area.id:
			_pin(Areas.CustomNPCs.feet(person),person.name,Color("b8b1ff"))
