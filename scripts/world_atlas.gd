extends VBoxContainer
## Native companion to the offline HTML atlas; both use the same export.
const S = preload("res://scripts/skin.gd")
const SOURCE = preload("res://assets/vale/world_atlas.tres")
static var _textures: Dictionary = {}

var data: Dictionary = SOURCE.get_meta("atlas")
var current := "gion"
var selected := "gion"
var origin := ""
var steps: Array[String] = []
var board: Panel
var details: VBoxContainer
var notes_scroll: ScrollContainer
var jump: OptionButton
var show_closed: CheckButton
var markers: Dictionary = {}
var centers: Dictionary = {}
var roads: Array = []

func setup(area: String) -> void:
	name = "WorldAtlas"
	size_flags_horizontal = SIZE_EXPAND_FILL
	current = area if data.routes.has(area) else ""
	selected = current if not current.is_empty() else "gion"
	var heading := Label.new()
	heading.text = "World atlas"
	heading.add_theme_font_size_override("font_size",21)
	heading.add_theme_color_override("font_color",S.GOLD)
	add_child(heading)
	var controls := HBoxContainer.new()
	add_child(controls)
	jump = OptionButton.new()
	jump.name = "AtlasDestinations"
	jump.size_flags_horizontal = SIZE_EXPAND_FILL
	jump.fit_to_longest_item = false
	controls.add_child(jump)
	jump.item_selected.connect(func(i: int): select(str(jump.get_item_metadata(i))))
	show_closed = CheckButton.new()
	show_closed.text = "Closed roads"
	show_closed.button_pressed = true
	controls.add_child(show_closed)
	show_closed.toggled.connect(func(_on: bool):
		if not show_closed.button_pressed and data.closed.has(selected): selected = current if not current.is_empty() else "gion"
		_refresh()
	)
	var hint := Label.new()
	hint.text = "Select a landmark to inspect it. Routes show travel after the starter quest."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size",12)
	hint.add_theme_color_override("font_color",S.CREAM)
	add_child(hint)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",8)
	add_child(columns)
	board = Panel.new()
	board.name = "AtlasGraph"
	board.custom_minimum_size.y = 368
	board.size_flags_horizontal = SIZE_EXPAND_FILL
	board.add_theme_stylebox_override("panel",S.box(Color("422920"),Color("9d7445")))
	board.clip_contents = true
	columns.add_child(board)
	board.draw.connect(_draw_graph)
	board.resized.connect(_position_markers)
	notes_scroll = ScrollContainer.new()
	notes_scroll.custom_minimum_size.x = 218
	notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	notes_scroll.follow_focus = true
	columns.add_child(notes_scroll)
	details = VBoxContainer.new()
	details.size_flags_horizontal = SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",5)
	notes_scroll.add_child(details)
	_build_graph()
	_refresh()

func _inside(id: String) -> bool:
	return data.parents.has(id) and not data.layout.has(id)

func _principal(id: String) -> String:
	return str(data.parents[id]) if _inside(id) else id

func _sorted(ids: Array) -> Array:
	var result := ids.duplicate()
	result.sort_custom(func(a: String,b: String): return str(data.places[a]).naturalnocasecmp_to(str(data.places[b])) < 0)
	return result

func _icon(id: String) -> Texture2D:
	var layout: Array = data.layout.get(id,[])
	var key: String = layout[4] if not layout.is_empty() else data.icons.get(id,"sign")
	if not data.art.has(key): key = "sign"
	if not _textures.has(key):
		var encoded: String = data.art[key]
		var image := Image.new()
		if image.load_webp_from_buffer(Marshalls.base64_to_raw(encoded.get_slice(",",1))) == OK:
			_textures[key] = ImageTexture.create_from_image(image)
	return _textures.get(key)

func _build_graph() -> void:
	var graph: Array = data.routes.keys().filter(func(id: String): return not _inside(id))
	for from in graph:
		for to in data.routes[from]:
			if not graph.has(to): continue
			var reverse: bool = data.routes[to].has(from)
			if not reverse or str(from) < str(to): roads.append([from,to,1 if not reverse else 0])
	for to in data.closed:
		for from in data.closed[to]:
			if graph.has(from): roads.append([from,to,2])
	graph.append_array(data.closed.keys())
	for id in graph:
		var key: String = id
		var marker := Button.new()
		marker.toggle_mode = true
		marker.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		marker.name = "Landmark_" + key
		marker.text = data.places[key]
		marker.icon = _icon(key)
		marker.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		marker.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marker.expand_icon = true
		marker.clip_text = true
		marker.add_theme_constant_override("icon_max_width",32)
		marker.add_theme_constant_override("h_separation",1)
		marker.add_theme_font_size_override("font_size",11)
		marker.add_theme_stylebox_override("normal",S.box(Color("62452e"),Color("a37b48")))
		marker.add_theme_stylebox_override("hover",S.box(Color("795633"),Color("ecd190")))
		marker.add_theme_stylebox_override("pressed",S.box(Color("76502c"),S.GOLD,6,2))
		marker.tooltip_text = str(data.places[key]) + (" (closed)" if data.closed.has(key) else "")
		marker.pressed.connect(select.bind(key))
		board.add_child(marker)
		markers[key] = marker
	_position_markers()

func _position_markers() -> void:
	var extra := 0
	var extra_count := markers.keys().filter(func(id: String): return not data.layout.has(id)).size()
	var chart_height := 730.0 + ceilf(extra_count/4.0)*125.0
	for id in markers:
		var xy: Array = data.layout.get(id,[])
		var at: Vector2
		if xy.is_empty():
			at = Vector2(130 + (extra % 4)*255,745 + floorf(extra/4.0)*125)
			extra += 1
		else:
			at = Vector2(xy[0],xy[1])
		var marker: Button = markers[id]
		var w := clampf(marker.get_theme_font("font").get_string_size(marker.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x+12,58,100)
		var width := maxf(board.size.x,112)
		at = at/Vector2(1030,chart_height)*Vector2(width,340) + Vector2(0,10)
		at.x = clampf(at.x,w/2+3,width-w/2-3)
		centers[id] = at
		marker.position = (at-Vector2(w/2,23)).round()
		marker.size = Vector2(w,46)
	board.queue_redraw()

func _draw_graph() -> void:
	for x in range(16,int(board.size.x),28):
		board.draw_line(Vector2(x,0),Vector2(x,board.size.y),Color("9d744528"))
	for y in range(16,int(board.size.y),28):
		board.draw_line(Vector2(0,y),Vector2(board.size.x,y),Color("9d744528"))
	var traced := {}
	for i in range(1,steps.size()):
		var a := _principal(steps[i-1])
		var b := _principal(steps[i])
		traced[[a,b]] = true
	for road in roads:
		if road[2] == 2 and not show_closed.button_pressed: continue
		if not centers.has_all([road[0],road[1]]): continue
		var a: Vector2 = centers[road[0]]
		var b: Vector2 = centers[road[1]]
		var lit: bool = traced.has([road[0],road[1]]) or (road[2] == 0 and traced.has([road[1],road[0]]))
		var tint := S.GOLD if lit else Color("c5a773" if road[2]!=2 else "987e60")
		if road[2] == 2:
			board.draw_dashed_line(a,b,tint,1.5,5,true,true)
		else:
			board.draw_line(a,b,tint,3 if lit else 1.7,true)
		if road[2] == 1:
			var along := a.direction_to(b)
			var mid := a.lerp(b,.5)
			var edge := along.orthogonal()*4
			board.draw_colored_polygon(PackedVector2Array([mid+along*6,mid-along*4+edge,mid-along*4-edge]),tint)

func _fill_choices(menu: OptionButton, allow_closed: bool, choice: String) -> void:
	menu.clear()
	var ids: Array = data.routes.keys()
	if allow_closed: ids.append_array(data.closed.keys())
	for id in _sorted(ids):
		var label: String = data.places[id]
		if data.closed.has(id): label += " (closed)"
		if id == current: label += " (your area)"
		menu.add_item(label)
		var i := menu.item_count-1
		menu.set_item_metadata(i,id)
		if id == choice: menu.select(i)

func select(id: String) -> void:
	if not data.places.has(id): return
	selected = id
	if data.closed.has(id): origin = ""
	_refresh()
	notes_scroll.set_deferred("scroll_vertical",0)

func _refresh() -> void:
	steps = route_between(origin,selected)
	_fill_choices(jump,show_closed.button_pressed,selected)
	for key in markers:
		var marker: Button = markers[key]
		marker.visible = show_closed.button_pressed or not data.closed.has(key)
		marker.set_pressed_no_signal(_principal(selected)==key)
	board.queue_redraw()
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var entry: Array = data.layout.get(selected,[])
	var locked: bool = data.closed.has(selected)
	var title: String = data.places[selected]
	if selected == current: title += " · You are here"
	_label(title,16,S.GOLD)
	var category: String = entry[5] if not entry.is_empty() else ("Interior" if _inside(selected) else "Area")
	_label(category + (" · Closed" if locked else " · Playable") + (" · Gion #" + str(data.numbers[selected]) if data.numbers.has(selected) else ""),12)
	var description: String = entry[6] if not entry.is_empty() else data.notes.get(selected,"")
	if not description.is_empty(): _label(description,12)
	if locked:
		_visits("Approach from",data.closed[selected])
		return
	if origin.is_empty():
		_button("Find a route here",func():
			origin = current if not current.is_empty() else "gion"
			_refresh()
		)
	else:
		_label("Route from",12,S.GOLD)
		var start := OptionButton.new()
		start.fit_to_longest_item = false
		details.add_child(start)
		_fill_choices(start,false,origin)
		start.item_selected.connect(func(i: int):
			origin = str(start.get_item_metadata(i))
			_refresh()
		)
		if steps.size()==1: _label("Already at this destination.",12)
		elif steps.is_empty(): _label("No open route.",12)
		else:
			for i in range(1,steps.size()):
				_label("%d. %s → %s" % [i,_door(steps[i-1],steps[i]),data.places[steps[i]]],12)
		_button("Clear route",func():
			origin = ""
			_refresh()
		)
	var exits: Array = data.routes.get(selected,{}).keys()
	_visits("Exits",exits.filter(func(id: String): return not _inside(id)))
	_visits("Interiors",exits.filter(func(id: String): return _inside(id)))
	if data.wildlife.has(selected):
		_label("Wild encounters",13,S.GOLD)
		var groups: Array = data.wildlife[selected]
		var names := ["West","East"] if groups.size()==2 else ["West","Middle","East"]
		for i in groups.size():
			var animals := PackedStringArray()
			for animal in groups[i]:
				animals.append("%s Lv. %s–%s" % animal)
			_label("%s: %s" % [names[i] if i<names.size() else "Band %d" % (i+1),", ".join(animals)],12)
	if show_closed.button_pressed:
		_visits("Closed roads",data.closed.keys().filter(func(id: String): return selected in data.closed[id]))

func _visits(heading: String, ids: Array) -> void:
	if ids.is_empty(): return
	_label(heading,13,S.GOLD)
	for id in _sorted(ids):
		var subtitle := _door(selected,id) if data.routes.get(selected,{}).has(id) else ""
		if not subtitle.is_empty() and not data.routes.get(id,{}).has(selected): subtitle += " · One-way"
		var name_text: String = data.places[id]
		var button := _button(name_text,select.bind(id))
		button.tooltip_text = name_text + ("\n" + subtitle if not subtitle.is_empty() else "")
		if not subtitle.is_empty(): _label(subtitle,11)

func _button(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.clip_text = true
	button.add_theme_font_size_override("font_size",12)
	button.pressed.connect(callback)
	details.add_child(button)
	return button

func _label(value: String, px: int, tint: Color = S.CREAM) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",tint)
	details.add_child(label)

func _door(from: String,to: String) -> String:
	var key: String = data.routes[from][to]
	var pin := "Pin " + str(data.numbers[to]) + " · " if from=="gion" and data.numbers.has(to) else ""
	return pin + str(data.tips.get(key,"Front door"))

func route_between(from: String,to: String) -> Array[String]:
	if not data.routes.has(from) or not data.routes.has(to): return []
	var queue: Array[String] = [from]
	var prev := {from:""}
	var i := 0
	while i<queue.size():
		var here := queue[i]
		if here==to:
			var path: Array[String] = [here]
			while here!=from:
				here = prev[here]
				path.push_front(here)
			return path
		for next in data.routes[here]:
			if not prev.has(next):
				prev[next] = here
				queue.append(next)
		i += 1
	return []
