extends Node2D
signal interact(key: String)
signal encounter(species: String)
signal invalid_ground
const Data = preload("res://scripts/profile.gd")
const Areas = preload("res://scripts/areas.gd")
const Landscape = preload("res://scripts/landscape.gd")
const Actor = preload("res://scripts/actor.gd")
const Prop = preload("res://scripts/props.gd")
const S = preload("res://scripts/skin.gd")
const CELL = 12
const SPEED = 212.0
var profile: Data
var area: Areas
var nav := AStarGrid2D.new()
var path := PackedVector2Array()
var trail := PackedVector2Array()
const FOLLOW_GAP := 39.0
var _field_zoom := 1.0
var trail_length := 0.0
var travel_time := 0.0
var steering := false
var hold_time := 0.0
var marker := Vector2.ZERO
var arrival := ""
var blocked := false
var hero := Actor.new()
var ally := Actor.new()
var camera := Camera2D.new()
var depth := Node2D.new()
var units := {}
var signs := {}
var chests := {}
var large: Array[Node2D] = []
var roaming := 0.0
var last_species := ""
var _names := true
var _in_battle := false
var _cursor := ""

func _ready() -> void:
	area = Areas.new(profile.area)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var environment: Node2D = preload("res://scripts/gion_ground.gd").new(area) if area.id=="gion" else Landscape.new(area)
	environment.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(environment)
	if area.id in ["gion","village"]: add_child(preload("res://scripts/breeze.gd").new())
	add_child(depth)
	depth.y_sort_enabled = true
	for s in area.scenery:
		var prop := Prop.new(s.kind,s.pos,s.width,s.flip)
		depth.add_child(prop)
		if prop.height > 112: large.append(prop)
	for key in area.points:
		var t: Dictionary = area.points[key]
		match t.kind:
			"npc","wild":
				var unit := Actor.new()
				depth.add_child(unit)
				units[key] = unit
				unit.position = t.pos
				unit.phase = unit.position.x
				if t.kind == "npc":
					var n: Array = Areas.NPCS[key]
					unit.persona = n[4]
					unit.setup(n[5],Actor.field_height(n[5]),n[6])
				else:
					unit.setup(key,Actor.field_height(key))
				unit.facing = 7 if unit.position.x>profile.spot.x else 1
			"chest":
				chests[key] = Prop.new("closed",t.pos,46)
				depth.add_child(chests[key])
			"door":
				if key in ["up","stairs"]:
					var stair := Prop.new("stairs",t.pos,126)
					depth.add_child(stair)
		var above: int = {"npc":82,"wild":38,"chest":52,"door":55,"site":57}[t.kind]
		if t.kind=="npc": above = roundi(units[key]._height) + 9
		if key == "street": above = 44
		if area.id=="gion" and t.has("number"): above=22
		var label := S.label(self,Rect2(t.pos-Vector2(127,above+16),Vector2(254,22)),"",12,S.CREAM,true,true)
		label.z_index = 4
		label.add_theme_constant_override("outline_size",4)
		signs[key] = label
	for unit in [hero,ally]: depth.add_child(unit)
	hero.facing = 1 if profile.area == "town" else 2
	var name_tag := S.label(hero, Rect2(-90,-94,180,19),profile.hero_name,12,Color("#fff492"),true,true)
	name_tag.add_theme_constant_override("outline_size",4)
	name_tag.z_index = 4
	signs["hero"] = name_tag
	refresh()
	_setup_grid()
	if area.id=="gion":
		camera.offset=Vector2(0,-48)
	elif area.id=="town":
		camera.offset=Vector2(0,-19)
	camera.limit_left = 0
	camera.limit_top = -int(camera.offset.y)
	camera.limit_right = int(area.bounds.x)
	camera.limit_bottom = int(area.bounds.y)
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	relocate(profile.spot)
	roaming = randf_range(135,215)

func set_field_zoom(value: float) -> void:
	_field_zoom = value
	_fit_camera()

func _fit_camera() -> void:
	# UI density changes logical coordinates. Keep the world framing independent.
	var view := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(view.x / 800.0, view.y / 600.0) * _field_zoom
	camera.force_update_scroll()

func refresh() -> void:
	var model := profile.race.to_lower()
	hero.setup(model,Actor.field_height(model),profile.dye,profile)
	signs["hero"].position.y = -roundi(hero._height)-22
	ally.visible = not profile.pet.is_empty()
	if ally.visible:
		ally.setup(profile.pet,Actor.field_height(profile.pet))
	for key in chests:
		chests[key].set_kind("open" if key in profile.claimed else "closed")
	var target := Areas.objective(profile)
	for key in area.points:
		var t: Dictionary = area.points[key]
		var label: Label = signs[key]
		var caption: String = t.title
		var col := Color("#f3eed6")
		if t.kind == "door":
			var free := Areas.can_travel(profile,key)
			caption = ("›  " if free else "Locked  ·  ")+caption
			col = Color("#b2ffdb") if free else Color("#ffc6a4")
		if t.kind == "chest" and key in profile.claimed:
			caption = "Opened"
			col = Color("#c6d2da")
		if key in Data.Errands.JOBS and profile.errands.get(key,0)==0:
			caption="!  "+caption
			col=Color("#ffdc82")
		if key == target:
			caption = "◆   "+caption
			col = Color("#ffe579")
		label.text = caption
		label.add_theme_color_override("font_color",col)
	queue_redraw()

func show_tags(value: bool) -> void:
	_names = value
	for label in signs.values(): label.visible = value and not _in_battle

func battle_view(value: bool) -> void:
	_in_battle = value
	freeze(value)
	hero.visible = not value
	ally.visible = not value and not profile.pet.is_empty()
	for unit in units.values(): unit.visible = not value
	show_tags(_names)

func relocate(point: Vector2) -> void:
	var start := point
	if not point.is_finite() or not walkable(point) or _near_cell(point)==Vector2i(-1,-1):
		start = Areas.HOME[area.id]
	hero.position = start
	profile.spot = start
	var behind := start+Vector2(-34,15)
	ally.position = behind if walkable(behind) and clear_segment(behind,start) else start
	trail_length = start.distance_to(ally.position)
	trail = PackedVector2Array([ally.position,start]) if trail_length>0 else PackedVector2Array([start])
	camera.position = start
	camera.force_update_scroll()
	_fade_scenery(1.0)

func walkable(point: Vector2) -> bool:
	return area.walkable(point)

func cell(point: Vector2) -> Vector2i:
	return Vector2i((point/CELL).round())

func _setup_grid() -> void:
	nav.region = Rect2i(Vector2i.ZERO,Vector2i(area.bounds/CELL))
	nav.cell_size = Vector2.ONE*CELL
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	# Rasterize each footprint once. Avoid testing every house and tree
	# at each of the 284,089 grid points in Gion.
	for y in nav.region.size.y:
		for x in nav.region.size.x:
			if not Geometry2D.is_point_in_polygon(Vector2(x,y)*CELL,area.floor_outline):
				nav.set_point_solid(Vector2i(x,y),true)
	for rect in area.blocks:
		var start := Vector2i((rect.position/CELL).ceil())
		var end := Vector2i((rect.end/CELL).ceil())
		var region := Rect2i(start,end-start).intersection(nav.region)
		if region.has_area(): nav.fill_solid_region(region,true)

func clear_segment(a: Vector2, b: Vector2) -> bool:
	# A sampled line can miss a corner entirely. Clip the segment against
	# each footprint's x/y intervals, respecting Rect2's open far edges.
	var bounds := Rect2(a, b - a).abs()
	for block in area.blocks:
		if bounds.intersects(block, true) and _crosses_block(a, b, block):
			return false
	var outline := area.floor_outline
	if not Geometry2D.is_point_in_polygon(a, outline) or not Geometry2D.is_point_in_polygon(b, outline):
		return false
	if a == b:
		return true
	# A bend in the hall or the river bank can separate two valid floor
	# points. Test the intervening spans, including travel along a wall.
	var crossings := PackedFloat32Array([0.0, 1.0])
	var direction := b - a
	for i in outline.size():
		var cut = Geometry2D.segment_intersects_segment(a, b, outline[i-1], outline[i])
		if cut != null:
			crossings.append(direction.dot(cut - a) / direction.length_squared())
	if crossings.size() > 2:
		crossings.sort()
		for i in range(1, crossings.size()):
			var mid := (crossings[i-1] + crossings[i]) * 0.5
			if not Geometry2D.is_point_in_polygon(a.lerp(b, mid), outline):
				return false
	return true

func _crosses_block(a: Vector2, b: Vector2, block: Rect2) -> bool:
	var first := 0.0
	var last := 1.0
	for axis in 2:
		var delta := b[axis] - a[axis]
		var low := block.position[axis]
		var high := block.end[axis]
		if delta == 0:
			if a[axis] < low or a[axis] >= high:
				return false
			continue
		var near := (low - a[axis]) / delta
		var far := (high - a[axis]) / delta
		first = maxf(first, minf(near, far))
		last = minf(last, maxf(near, far))
		if first > last:
			return false
	return first < last or block.has_point(a.lerp(b, first))

func _near_cell(p: Vector2) -> Vector2i:
	# A valid point on a smoothed route can round into a solid cell.
	var origin := cell(p)
	var best := Vector2i(-1,-1)
	var distance := INF
	for y in range(-2,3):
		for x in range(-2,3):
			var candidate := origin+Vector2i(x,y)
			if not nav.region.has_point(candidate) or nav.is_point_solid(candidate): continue
			var dest := Vector2(candidate)*CELL
			var d := p.distance_squared_to(dest)
			if d < distance and clear_segment(p,dest):
				best = candidate
				distance = d
	return best

func navigate(point: Vector2, intent := "") -> bool:
	if blocked: return false
	if not walkable(point):
		invalid_ground.emit()
		return false
	# A direct click must still leave the player at a restorable point from
	# which the grid can plan the next route around a building.
	var dest := _near_cell(point)
	if dest.x < 0:
		invalid_ground.emit()
		return false
	if clear_segment(hero.position, point):
		_follow_route(PackedVector2Array([point]), intent)
		return true
	var start := _near_cell(hero.position)
	if start.x<0: return false
	var raw := nav.get_point_path(start,dest)
	if raw.is_empty(): return false
	var route := PackedVector2Array()
	var anchor := hero.position
	var i := 0
	while i < raw.size():
		var next := i
		while next+1 < raw.size() and clear_segment(anchor,raw[next+1]): next+=1
		if not clear_segment(anchor,raw[next]): return false
		anchor = raw[next]
		route.append(anchor)
		i = next+1
	# The clicked point and the last grid center are both valid. Finish on
	# the actual click even when it was a fraction of a cell from a wall.
	if route[-1] != point:
		if not clear_segment(route[-1],point): return false
		route.append(point)
	_follow_route(route, intent)
	return true

func _follow_route(route: PackedVector2Array, intent: String) -> void:
	if path.is_empty() or not steering: travel_time = 0.0
	path = route
	arrival = intent
	marker = path[-1]
	queue_redraw()

func approach(key: String) -> bool:
	if not area.points.has(key): return false
	return navigate(area.points[key].landing,key)

func _at(p: Vector2) -> String:
	for key in area.points:
		if area.points[key].hit.has_point(p): return key
	return ""

func _unhandled_input(event: InputEvent) -> void:
	if blocked or not visible or not (event is InputEventMouseButton and event.pressed): return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	if event.button_index==MOUSE_BUTTON_LEFT or (event.button_index==MOUSE_BUTTON_RIGHT and _at(point)=="keeper"):
		steering = event.button_index == MOUSE_BUTTON_LEFT and _at(point).is_empty() and walkable(point)
		hold_time = 0.0
		click_world(point)
		get_viewport().set_input_as_handled()

func click_world(point: Vector2) -> void:
	var key := _at(point)
	if key.is_empty(): navigate(point)
	else: approach(key)

func freeze(value: bool) -> void:
	blocked = value
	if value:
		steering = false
		_cursor = ""
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		path.clear()
		arrival = ""
		hero.walk = false
		ally.walk = false
		queue_redraw()

func _physics_process(delta: float) -> void:
	if blocked: return
	if steering:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or get_viewport().gui_get_hovered_control():
			steering = false
		else:
			hold_time += delta
			if hold_time >= 0.27:
				hold_time = 0.18
				var ground := get_local_mouse_position()
				if _at(ground).is_empty() and walkable(ground) and ground.distance_to(marker) > 9:
					navigate(ground)
	camera.position = camera.position.lerp(hero.position,1.0-exp(-delta*11))
	hero.walk = not path.is_empty()
	if not hero.walk:
		ally.walk = false
		return
	var previous := hero.position
	var step := SPEED*delta
	while step>0.0 and not path.is_empty():
		var target := path[0]
		var diff := target-hero.position
		var distance := (diff/Vector2(1,0.67)).length()
		hero.position = target if distance<=step else hero.position+diff*step/distance
		_record_step(hero.position)
		step-=distance
		if hero.position == target: path.remove_at(0)
	hero.step_direction(hero.position-previous)
	profile.spot = hero.position
	travel_time += delta
	queue_redraw()
	var wild := (area.id=="village" and Areas.MEADOW.has_point(hero.position)) or (area.id=="gion" and Areas.Gion.GLADE.has_point(hero.position/Areas.Gion.UNIT))
	if wild and arrival.is_empty():
		roaming -= hero.position.distance_to(previous)
		if roaming<=0:
			_start("hare" if last_species=="fox" else "fox")
			return
	if path.is_empty():
		var key := arrival
		arrival = ""
		queue_redraw()
		if key.is_empty(): return
		var info: Dictionary = area.points[key]
		if hero.position.distance_to(info.landing)>14: return
		hero.step_direction(info.pos-hero.position)
		if info.kind=="wild": _start(key)
		else: interact.emit(key)

# Follow actual foot positions, including corners. A fixed frame delay makes
# pets jitter when moving diagonally or changing direction on a shallow slope.
func _record_step(at: Vector2) -> void:
	var length := trail[-1].distance_to(at)
	if length < 0.0001: return
	trail.append(at)
	trail_length += length
	if trail_length <= FOLLOW_GAP: return
	while trail.size() > 1:
		var span := trail[0].distance_to(trail[1])
		if trail_length - span < FOLLOW_GAP: break
		trail.remove_at(0)
		trail_length -= span
	var next := trail[0].move_toward(trail[1],trail_length-FOLLOW_GAP) if trail.size()>1 else trail[0]
	ally.step_direction(next-ally.position)
	ally.position = next
	ally.walk = true

func _start(species: String) -> void:
	last_species = species
	roaming = randf_range(164,258)
	freeze(true)
	encounter.emit(species)

func _process(delta: float) -> void:
	if _names and not _in_battle:
		# Fade the entire caption before its first or last letter is clipped.
		var screen := get_viewport_rect().size
		for label: Label in signs.values():
			var center := label.get_global_transform_with_canvas() * (label.size*.5)
			var margin := center.min(screen-center) - label.get_minimum_size()*camera.zoom*.5
			label.modulate.a = clampf(minf(margin.x,margin.y)/12.0,0.0,1.0)
	if blocked: return
	var over := _at(get_local_mouse_position()) if not get_viewport().gui_get_hovered_control() else ""
	if _cursor != over:
		_cursor = over
		queue_redraw()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not over.is_empty() else Input.CURSOR_ARROW)
	_fade_scenery(delta*4)

func _fade_scenery(step: float) -> void:
	for prop in large:
		var offset := prop.position-hero.position
		var covers: bool = offset.y>0 and offset.y<prop.height-8 and absf(offset.x)<prop.width*0.5
		prop.modulate.a = move_toward(prop.modulate.a,0.34 if covers else 1.0,step)

func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _draw() -> void:
	if _in_battle or not area: return
	if area.id=="town":
		var locked := profile.quest!="complete"
		var tint := Color("#f1ad64") if locked else Color("#82ffe6")
		for i in 3:
			var p := Vector2(768,757+i*9)
			draw_polyline(PackedVector2Array([p+Vector2(-17,0),p+Vector2(0,5),p+Vector2(17,0)]),tint,2.0,true)
		if locked:
			for x in [697,839]:
				draw_line(Vector2(x,762),Vector2(x,728),Color("#8b512f"),6)
				draw_circle(Vector2(x,728),6,Color("#ffce72"))
			draw_polyline(PackedVector2Array([Vector2(697,730),Vector2(768,745),Vector2(839,730)]),Color("#ffc778"),3.5,true)
	if _cursor != "" and _names:
		draw_set_transform(area.points[_cursor].pos,0,Vector2(1,0.42))
		draw_arc(Vector2.ZERO,25,0,TAU,40,Color("#4a302c98"),4,true)
		draw_arc(Vector2.ZERO,25,0,TAU,40,Color("#fff19d"),2,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if path.is_empty(): return
	var glow := Color("#fff195") if arrival else Color("#a2fffb")
	draw_set_transform(marker,0,Vector2(1,0.52))
	var pulse := fmod(travel_time*1.85,1.0)
	draw_arc(Vector2.ZERO,16,0,TAU,48,Color("#39202d9c"),4,true)
	draw_arc(Vector2.ZERO,16,0,TAU,48,glow,2,true)
	draw_arc(Vector2.ZERO,16+15*pulse,0,TAU,48,Color(glow,1.0-pulse),2,true)
	for i in 4:
		var outer := Vector2.from_angle(i*PI*.5+travel_time*1.8)
		draw_colored_polygon(PackedVector2Array([outer*9,outer*3+outer.orthogonal()*2.5,Vector2.ZERO,outer*3-outer.orthogonal()*2.5]),glow)
