extends "res://scripts/editor/map_canvas.gd"
## The placement canvas shares terrain, camera and gestures with Maps.
const NPCs = preload("res://scripts/custom_npcs.gd")
const Actor = preload("res://scripts/actor.gd")
const LILAC := Color("c8bcff")

signal person_picked(id: String)
var current := ""
var _actors := {}
var _layer := Node2D.new()

func _ready() -> void:
	super()
	_layer.z_index = 7
	_layer.y_sort_enabled = true
	add_child(_layer)

func sync(rows: Dictionary, key: String) -> void:
	people = rows
	current = key
	for id in _actors.keys():
		if id not in rows or rows[id].area != area.id:
			_actors[id].queue_free()
			_actors.erase(id)
	for id in rows:
		var row: Dictionary = rows[id]
		if row.area != area.id: continue
		if id not in _actors:
			var unit := Actor.new()
			_layer.add_child(unit)
			unit.facing = 0
			_actors[id] = unit
		var actor: Actor = _actors[id]
		actor.position = NPCs.feet(row)
		actor.persona = row.persona
		actor.setup(row.race,Actor.field_height(row.race),int(row.dye))
	queue_overlay()

func _transform() -> void:
	super()
	_layer.transform = _scene.transform

func _caption(row: Dictionary) -> Rect2:
	var width := clampf(get_theme_default_font().get_string_size(row.name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+16,38,180)
	var top := maxf(20,Actor.field_height(row.race)*zoom+6)
	return Rect2(_screen(NPCs.feet(row))-Vector2(width*.5,top+23),Vector2(width,23))

func _hit(at: Vector2) -> void:
	var best := ""
	var nearest := INF
	for id in _actors:
		var row: Dictionary = people[id]
		var pos := _screen(NPCs.feet(row))
		var box := Rect2(pos-Vector2(24,78)*zoom,Vector2(48,84)*zoom).grow(8)
		if not box.has_point(at) and not _caption(row).has_point(at): continue
		var distance := pos.distance_to(at)
		if distance < nearest:
			best = id
			nearest = distance
	if best: _anchor = NPCs.feet(people[best])
	select("npc" if best else "",-1)
	person_picked.emit(best)

func _draw_people() -> void:
	# Original NPCs have scripted roles. Show their occupied spots as
	# labeled pins without making them draggable or editable.
	if zoom >= .45:
		for key in area.points:
			if key not in Areas.ORIGINAL_NPCS: continue
			var pos: Vector2 = area.points[key].pos
			if Rect2(Vector2.ZERO,size).grow(36).has_point(_screen(pos)):
				_pin(pos,Areas.ORIGINAL_NPCS[key][0],UI.MUTED)
	for key in _actors:
		var row: Dictionary = people[key]
		var at := _screen(NPCs.feet(row))
		var tint := UI.GOLD if key==current else LILAC
		if collisions: _rect(Rect2(NPCs.feet(row)-NPCs.SIZE/2,NPCs.SIZE),UI.RED)
		if key==current:
			var stop := _screen(NPCs.landing(row))
			_overlay.draw_line(at,stop,UI.TEAL,1.5,true)
			_overlay.draw_circle(stop,5,UI.TEAL,true,-1,true)
		_overlay.draw_circle(at,clampf(16*zoom,6,24),tint,false,2,true)
		var rect := _caption(row)
		_overlay.draw_rect(rect,Color("151628ea"))
		_overlay.draw_rect(rect,tint,false,1)
		_overlay.draw_string(get_theme_default_font(),rect.position+Vector2(8,16),row.name,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-15,14,tint)
	if not _pointer.is_finite(): return
	var dragging := _start.is_finite() and selected=="npc" and _start.distance_to(_pointer)>3
	if tool=="Select" and not dragging: return
	var candidate := _destination(_pointer) if dragging else _world(_pointer)
	var skip := current if dragging or tool=="Move" else ""
	var color := UI.TEAL if NPCs.position_error(area,candidate,data,people,skip).is_empty() else UI.RED
	_overlay.draw_circle(_screen(candidate),10,color,false,3,true)
	_overlay.draw_circle(_screen(candidate+NPCs.OFFSET),4,color)
