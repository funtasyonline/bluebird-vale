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
var last_trail := Vector2.ZERO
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
	var environment := Landscape.new(area)
	environment.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(environment)
	if area.id=="village": add_child(preload("res://scripts/breeze.gd").new())
	add_child(depth)
	depth.y_sort_enabled = true
	for s in area.scenery:
		var prop := Prop.new(s.kind,s.pos,s.width,s.flip)
		depth.add_child(prop)
		if s.width>135: large.append(prop)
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
					unit.setup(n[5],69 if n[5]=="dwarf" else 77,n[6])
				else:
					unit.setup(key,47)
				unit.facing = 7 if unit.position.x>profile.spot.x else 1
			"chest":
				chests[key] = Prop.new("closed",t.pos,51)
				depth.add_child(chests[key])
			"door":
				if key in ["up","stairs"]:
					var stair := Prop.new("stairs",t.pos,126)
					depth.add_child(stair)
		var above: int = {"npc":83,"wild":50,"chest":60,"door":55}[t.kind]
		if key == "street": above = 44
		var label := S.label(self,Rect2(t.pos-Vector2(127,above+16),Vector2(254,22)),"",12,S.CREAM,true,true)
		label.z_index = 4
		label.add_theme_constant_override("outline_size",4)
		signs[key] = label
	for unit in [hero,ally]: depth.add_child(unit)
	hero.facing = 3 if profile.area == "town" else 2
	var name_tag := S.label(hero, Rect2(-90,0,180,19),profile.hero_name,12,S.GOLD,true,true)
	name_tag.z_index = 4
	signs["hero"] = name_tag
	refresh()
	_setup_grid()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(area.bounds.x)
	camera.limit_bottom = int(area.bounds.y)
	add_child(camera)
	camera.make_current()
	relocate(profile.spot)
	roaming = randf_range(135,215)

func refresh() -> void:
	hero.setup(profile.race.to_lower(),68 if profile.race=="Dwarf" else 79,profile.dye,profile)
	ally.visible = not profile.pet.is_empty()
	if ally.visible:
		ally.setup(profile.pet,{"slime":28,"fox":37,"hare":39}[profile.pet])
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
	ally.position = start+Vector2(-34,15) if walkable(start+Vector2(-34,15)) else start
	last_trail = start
	trail.clear()
	camera.position = start
	camera.force_update_scroll()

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
	for y in nav.region.size.y:
		for x in nav.region.size.x:
			var id := Vector2i(x,y)
			nav.set_point_solid(id,not walkable(Vector2(id)*CELL))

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
	var start := _near_cell(hero.position)
	var dest := _near_cell(point)
	if start.x<0 or dest.x<0: return false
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
	path = route
	arrival = intent
	marker = path[-1]
	queue_redraw()
	return true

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
		click_world(point)
		get_viewport().set_input_as_handled()

func click_world(point: Vector2) -> void:
	var key := _at(point)
	if key.is_empty(): navigate(point)
	else: approach(key)

func freeze(value: bool) -> void:
	blocked = value
	if value:
		_cursor = ""
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		path.clear()
		arrival = ""
		hero.walk = false
		ally.walk = false
		queue_redraw()

func _physics_process(delta: float) -> void:
	if blocked: return
	camera.position = camera.position.lerp(hero.position,clampf(delta*10,0,1))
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
		step-=distance
		if hero.position == target: path.remove_at(0)
	hero.step_direction(hero.position-previous)
	profile.spot = hero.position
	if hero.position.distance_to(last_trail)>=5:
		trail.append(last_trail)
		last_trail = hero.position
	if trail.size()>7:
		var hop := trail[0]
		trail.remove_at(0)
		ally.step_direction(hop-ally.position)
		ally.position = hop
		ally.walk = true
	if area.id=="village" and Areas.MEADOW.has_point(hero.position) and arrival.is_empty():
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

func _start(species: String) -> void:
	last_species = species
	roaming = randf_range(164,258)
	freeze(true)
	encounter.emit(species)

func _process(delta: float) -> void:
	if blocked: return
	var over := _at(get_local_mouse_position()) if not get_viewport().gui_get_hovered_control() else ""
	if _cursor != over:
		_cursor = over
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not over.is_empty() else Input.CURSOR_ARROW)
	for prop in large:
		var offset := prop.position-hero.position
		var covers: bool = offset.y>0 and offset.y<prop.width*0.86 and absf(offset.x)<prop.width*0.5
		prop.modulate.a = move_toward(prop.modulate.a,0.34 if covers else 1.0,delta*4)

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
	if path.is_empty(): return
	draw_set_transform(marker,0,Vector2(1,0.48))
	draw_arc(Vector2.ZERO,14,0,TAU,40,Color("#fff3ac"),2.3,true)
	draw_circle(Vector2.ZERO,3,Color("#fff3ac"))
