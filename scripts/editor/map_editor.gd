extends HBoxContainer
signal changed
signal notice(message: String)
signal edit_people(id: String)

const UI = preload("res://scripts/editor/ui.gd")
const Canvas = preload("res://scripts/editor/map_canvas.gd")
const Maps = preload("res://scripts/custom_maps.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")
const Prop = preload("res://scripts/props.gd")
const TOOLS = {
	"Select":"Select or drag an object. Click empty ground for map settings.",
	"Scenery":"Choose a prop, then click to stamp copies. Esc returns to Select.",
	"Block":"Drag a rectangle to block movement. Esc returns to Select.",
	"Spawn":"Click open ground to move the starting point.",
	"Link":"Choose a destination, then click open ground for the first portal."
}

var data: Dictionary
var saved: Dictionary
var current := ""
var canvas := Canvas.new()
var tool := "Select"
var brush := "oak"
var group := "Nature"
var target := ""
var first_end := []
var _tools := {}
var _sidebar := UI.column(8)
var _inspector := UI.column(10)
var _inspect_scroll := UI.scroll(_inspector)
var _title := UI.label("",20)
var _dimensions := UI.label("",14,UI.MUTED)
var _coords := UI.label("",13,UI.MUTED)
var _zoom := UI.label("",14)
var _tip := UI.hint("")
var _search := UI.line("Find a map")

func _ready() -> void:
	add_theme_constant_override("separation",12)
	var side := UI.column(12)
	side.custom_minimum_size.x = 190
	side.add_child(UI.label("World maps",21))
	side.add_child(UI.button("+  New map",_new_dialog,true))
	side.add_child(UI.button("Edit NPCs here",func(): edit_people.emit(current)))
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_q): _index())
	side.add_child(_search)
	side.add_child(UI.scroll(_sidebar))
	add_child(UI.panel(side,14))
	var center := UI.column(10)
	add_child(UI.expand(UI.panel(center,12,UI.DEEP)))
	var title_bar := UI.row(6)
	center.add_child(title_bar)
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_bar.add_child(UI.expand(_title))
	title_bar.add_child(_dimensions)
	var toolbar := UI.row(5)
	center.add_child(toolbar)
	for key in TOOLS:
		var b := UI.button(key,_tool.bind(key))
		b.toggle_mode = true
		b.tooltip_text = TOOLS[key]
		toolbar.add_child(UI.expand(b))
		_tools[key] = b
	center.add_child(UI.expand(canvas,true))
	canvas.picked.connect(_select)
	canvas.placed.connect(_place)
	canvas.moved.connect(_move)
	canvas.blocked.connect(_block)
	canvas.cursor.connect(func(text): _coords.text = text)
	canvas.scaled.connect(func(percent): _zoom.text = "%d%%" % percent)
	var controls := UI.row(6)
	center.add_child(controls)
	var snap := _check("Snap",true,func(on): canvas.snap = on)
	snap.tooltip_text = "Snap placements to the 12 px walking grid."
	controls.add_child(snap)
	controls.add_child(_check("Collision",false,func(on):
		canvas.collisions = on
		canvas.queue_overlay()))
	controls.add_child(UI.expand(_coords))
	_coords.clip_text = true
	_coords.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(UI.button("−",canvas.zoom_by.bind(.8)))
	_zoom.custom_minimum_size.x = 46
	_zoom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(_zoom)
	controls.add_child(UI.button("+",canvas.zoom_by.bind(1.25)))
	controls.add_child(UI.button("Fit",canvas.fit))
	_tip.custom_minimum_size.y = 40
	center.add_child(_tip)
	var right := UI.column(12)
	right.custom_minimum_size.x = 242
	right.add_child(UI.heading("Inspector"))
	right.add_child(_inspect_scroll)
	add_child(UI.panel(right,14))
	refresh()

func preview_id() -> String:
	return current

func refresh() -> void:
	if current not in _ids():
		current = "gion" if data.maps.is_empty() else data.maps.keys().back()
	_open(current,not canvas.area or current != canvas.area.id)

func after_save() -> void:
	_index()

func _ids() -> Array:
	return data.maps.keys() + Maps.BUILTINS

func _name(id: String) -> String:
	return Draft.title(id,data)

func _open(id: String, reset_view := true) -> void:
	current = id
	first_end = []
	canvas.set_area(id,data,reset_view)
	_index()
	_tool("Select")

func _index() -> void:
	UI.clear(_sidebar)
	_title.text = _name(current)
	_title.tooltip_text = _title.text
	_dimensions.text = "%d × %d" % [canvas.area.bounds.x,canvas.area.bounds.y]
	for category in ["Custom maps","Original maps"]:
		_sidebar.add_child(UI.heading(category))
		var ids: Array = data.maps.keys() if category == "Custom maps" else Maps.BUILTINS
		if ids.is_empty(): _sidebar.add_child(UI.hint("Create your first map with a two-way portal."))
		for id in ids:
			var query := _search.text.strip_edges()
			if query and not (_name(id)+" "+id).containsn(query): continue
			var b := UI.button(_name(id),_open.bind(id))
			b.toggle_mode = true
			b.set_pressed_no_signal(id == current)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.tooltip_text = id
			_sidebar.add_child(b)
	_sidebar.add_child(HSeparator.new())
	_sidebar.add_child(UI.heading("Custom portals"))
	var count := 0
	for i in data.links.size():
		var link: Dictionary = data.links[i]
		if Draft.local(link,current)[0] != current: continue
		var other := Draft.other(link,current)
		var b := UI.button("To " + _name(other[0]),_locate.bind(i))
		b.tooltip_text = "Find this portal on the canvas"
		b.clip_text = true
		_sidebar.add_child(b)
		count += 1
	if count == 0: _sidebar.add_child(UI.hint("No portals added here."))
	_sidebar.add_child(UI.button("+  Add portal",_tool.bind("Link")))

func _locate(i: int) -> void:
	_tool("Select")
	_select("link",i)
	canvas.center_at(Draft.point(Draft.local(data.links[i],current)))

func _tool(value: String) -> void:
	tool = value
	first_end = []
	_sync_tools()
	canvas.set_tool(tool,brush)
	_select("",-1)

func _sync_tools() -> void:
	for key in _tools:
		var b: Button = _tools[key]
		b.disabled = current in Maps.BUILTINS and key not in ["Select","Link"]
		b.set_pressed_no_signal(key == tool)
		if b.disabled: b.tooltip_text = "Available on custom maps"
		else: b.tooltip_text = TOOLS[key]

func _select(kind: String, i: int) -> void:
	canvas.select(kind,i)
	_inspect_scroll.scroll_vertical = 0
	_inspect()

func _inspect() -> void:
	UI.clear(_inspector)
	_tip.text = TOOLS[tool]
	if tool == "Scenery":
		_palette()
	elif tool == "Link":
		_link_form()
	elif tool in ["Spawn","Block"]:
		_inspector.add_child(UI.label("Spawn point" if tool == "Spawn" else "Collision rectangle",19))
		_inspector.add_child(UI.hint("The traveler starts here during a playtest. Portals have their own arrival points." if tool == "Spawn" else "Red rectangles keep travelers out. Use these for barriers that don't match the shape of a prop."))
		_inspector.add_child(UI.button("Done",_tool.bind("Select")))
	elif canvas.selected:
		_object_form()
	elif current in Maps.BUILTINS:
		_inspector.add_child(UI.label("Original map",20))
		_inspector.add_child(UI.hint("You can add portals to this map. Its scenery and story locations stay in the game scripts."))
		_inspector.add_child(UI.button("Create linked map",_new_dialog,true))
		_inspector.add_child(UI.button("Link another map",_tool.bind("Link")))
		_inspector.add_child(HSeparator.new())
		_inspector.add_child(UI.heading("Map key"))
		_inspector.add_child(UI.label("Spawn point",15,UI.TEAL))
		_inspector.add_child(UI.label("Portal or landmark",15,UI.GOLD))
		_inspector.add_child(UI.label("Blocked ground",15,UI.RED))
		_inspector.add_child(UI.hint("Turn on Collision to check blocked ground. Drag a portal to move it, or select it to visit the other end."))
		_tip.text = "Use the wheel to zoom and right-drag to pan. Choose New map to build from here."
	else:
		_map_form()

func _check(caption: String, checked: bool, on_toggle: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = caption
	c.button_pressed = checked
	if on_toggle.is_valid(): c.toggled.connect(on_toggle)
	return c

func _options(values: Array, value: String, maps := false) -> OptionButton:
	var choice := OptionButton.new()
	choice.fit_to_longest_item = false
	choice.clip_text = true
	choice.custom_minimum_size.y = 34
	for id in values:
		choice.add_item(_name(id) if maps else id.capitalize())
		choice.set_item_metadata(choice.item_count-1,id)
	choice.select(maxi(0,values.find(value)))
	return choice

func _pair(left: String, first: SpinBox, right: String, second: SpinBox) -> void:
	var row := UI.row()
	_inspector.add_child(row)
	for pair in [[left,first],[right,second]]:
		var col := UI.column(4)
		col.add_child(UI.heading(pair[0]))
		col.add_child(pair[1])
		row.add_child(UI.expand(col))

func _map_form() -> void:
	var row: Dictionary = data.maps[current]
	_inspector.add_child(UI.heading("Map name"))
	var field := UI.line()
	field.max_length = 40
	field.text = row.name
	field.text_changed.connect(func(s):
		row.name = s.strip_edges()
		_index()
		changed.emit())
	_inspector.add_child(field)
	_inspector.add_child(UI.hint(current))
	_inspector.add_child(UI.heading("Ground"))
	var style := _options(Maps.STYLES,row.style)
	style.item_selected.connect(func(i):
		row.style = Maps.STYLES[i]
		_commit())
	_inspector.add_child(style)
	_pair("Width",UI.number(row.width,960,4800,_resize.bind("width")),
		"Height",UI.number(row.height,720,3600,_resize.bind("height")))
	_inspector.add_child(UI.hint("%d props   ·   %d collision rectangles" % [row.props.size(),row.blocks.size()]))
	_inspector.add_child(UI.button("Place scenery",_tool.bind("Scenery"),true))
	_inspector.add_child(UI.button("Duplicate map",_new_dialog.bind(true)))
	var remove := UI.button("Delete map",_confirm_delete)
	remove.add_theme_color_override("font_color",UI.RED)
	_inspector.add_child(remove)
	_inspector.add_child(UI.hint("Wheel to zoom. Right-drag to pan. Drag an object to move it. Delete removes the selection."))

func _resize(value: int, key: String) -> void:
	data.maps[current][key] = value
	_commit()
	canvas.fit()

func _confirm_delete() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Delete map"
	dialog.dialog_text = "Remove %s and its portals from the draft?" % _name(current)
	dialog.ok_button_text = "Delete map"
	dialog.confirmed.connect(func():
		data.maps.erase(current)
		data.links = data.links.filter(func(link): return link.a[0]!=current and link.b[0]!=current)
		_open("gion")
		changed.emit())
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()

func _new_dialog(copy := false) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Duplicate map" if copy else "New map"
	dialog.ok_button_text = "Create map"
	dialog.dialog_hide_on_ok = false
	var content := UI.column(10)
	content.custom_minimum_size.x = 384
	dialog.add_child(content)
	content.add_child(UI.heading("Map name"))
	var title := UI.line("e.g. Lantern Grove")
	title.max_length = 40
	if copy: title.text = _name(current).left(35) + " copy"
	content.add_child(title)
	var style: OptionButton
	var decorate: CheckBox
	if not copy:
		style = _options(Maps.STYLES,"meadow")
		decorate = _check("Include starter scenery",true,Callable())
		content.add_child(UI.heading("Ground"))
		content.add_child(style)
		content.add_child(decorate)
	content.add_child(UI.heading("Connect to"))
	var source := _options(_ids(),current,true)
	content.add_child(source)
	# Give the dialog a fixed measure before its first minimum-size pass.
	var help := UI.label("A portal will connect both maps.\nDrag either end to reposition it.",14,UI.MUTED)
	content.add_child(help)
	dialog.confirmed.connect(func():
		var value := title.text.strip_edges()
		if value.is_empty() or _ids().any(func(id): return _name(id).nocasecmp_to(value)==0):
			help.text = "Enter a unique map name."
			return
		var row: Dictionary
		if copy:
			row = data.maps[current].duplicate(true)
			row.name = value
		else:
			row = Draft.template(value,Maps.STYLES[style.selected],decorate.button_pressed)
		var connected := _create(row,source.get_item_metadata(source.selected))
		if connected: dialog.hide()
		else: help.text = "No open ground for a portal.\nChoose another map or clear space first.")
	title.text_submitted.connect(func(_value): dialog.confirmed.emit())
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()
	title.grab_focus()

func _create(row: Dictionary, source: String) -> bool:
	var from_area := canvas.area if current==source else Draft.area_for(source,data)
	var origin := Draft.free_position(from_area,data)
	if not origin.is_finite(): return false
	var id := Draft.next_id(row.name,data.maps)
	data.maps[id] = row
	var arrival := Draft.free_position(Draft.area_for(id,data),data)
	if not arrival.is_finite():
		data.maps.erase(id)
		return false
	data.links.append({"a":Draft.endpoint(source,origin),"b":Draft.endpoint(id,arrival)})
	_search.clear()
	_open(id)
	changed.emit()
	notice.emit("Created %s with a two-way portal to %s. Save maps to playtest." % [_name(id),_name(source)])
	return true

func _palette() -> void:
	_inspector.add_child(UI.label("Scenery",20))
	var groups := _options(Draft.GROUPS.keys(),group)
	groups.item_selected.connect(func(i):
		group = Draft.GROUPS.keys()[i]
		brush = Draft.GROUPS[group][0]
		canvas.set_tool(tool,brush)
		_inspect())
	_inspector.add_child(groups)
	var grid := GridContainer.new()
	grid.columns = 3
	_inspector.add_child(grid)
	for key in Draft.GROUPS[group]:
		var b := UI.button("",func():
			brush = key
			canvas.set_tool(tool,brush)
			_inspect())
		var sample := Prop.new(key,Vector2.ZERO,48)
		var texture := AtlasTexture.new()
		texture.atlas = sample.sprite.texture
		texture.region = sample.sprite.region_rect
		texture.filter_clip = true
		sample.free()
		b.icon = texture
		b.expand_icon = true
		b.tooltip_text = key.capitalize()
		b.toggle_mode = true
		b.set_pressed_no_signal(key == brush)
		b.custom_minimum_size = Vector2(66,65)
		grid.add_child(UI.expand(b))
	_inspector.add_child(UI.label(brush.capitalize(),16,UI.GOLD))
	_inspector.add_child(UI.hint("Click the map to place a copy. Use Select to change size, collision or direction."))
	_inspector.add_child(UI.button("Done",_tool.bind("Select")))

func _object_form() -> void:
	var kind := canvas.selected
	var i := canvas.index
	var row: Dictionary = data.maps.get(current,{})
	var pos := Vector2.ZERO
	match kind:
		"prop":
			var prop: Dictionary = row.props[i]
			pos = Vector2(prop.x,prop.y)
			_inspector.add_child(UI.label(prop.kind.capitalize(),20))
			_inspector.add_child(UI.heading("Width"))
			_inspector.add_child(UI.number(prop.width,12,768,func(w):
				prop.width = w
				_commit()))
			_inspector.add_child(_check("Blocks movement",prop.solid,func(value):
				prop.solid = value
				_commit()))
			_inspector.add_child(_check("Flip horizontally",prop.flip,func(value):
				prop.flip = value
				_commit()))
		"block":
			var r: Array = row.blocks[i]
			pos = Vector2(r[0],r[1])
			_inspector.add_child(UI.label("Collision rectangle",19))
			_pair("Width",UI.number(r[2],1,row.width-r[0],func(w):
				r[2] = w
				_commit()),"Height",UI.number(r[3],1,row.height-r[1],func(h):
				r[3] = h
				_commit()))
		"spawn":
			pos = Vector2(row.spawn[0],row.spawn[1])
			_inspector.add_child(UI.label("Spawn point",20))
		"link":
			var link: Dictionary = data.links[i]
			var other := Draft.other(link,current)
			pos = Draft.point(Draft.local(link,current))
			_inspector.add_child(UI.label("Two-way portal",20))
			_inspector.add_child(UI.heading("Destination"))
			_inspector.add_child(UI.hint("%s   ·   %d, %d" % [_name(other[0]),other[1],other[2]]))
			_inspector.add_child(UI.button("Show other end",func():
				_open(other[0])
				_locate(i)))
	_pair("X",UI.number(pos.x,0,int(canvas.area.bounds.x),func(v): _move(Vector2(v,pos.y))),
		"Y",UI.number(pos.y,0,int(canvas.area.bounds.y),func(v): _move(Vector2(pos.x,v))))
	_inspector.add_child(UI.hint("Drag on the map or enter exact coordinates."))
	if kind != "spawn":
		var remove := UI.button("Remove both ends" if kind=="link" else "Delete selection",_delete)
		remove.add_theme_color_override("font_color",UI.RED)
		_inspector.add_child(remove)
	_inspector.add_child(UI.button("Map settings",_tool.bind("Select")))

func _link_form() -> void:
	_inspector.add_child(UI.label("Two-way portal",20))
	if first_end.is_empty():
		var ids := _ids()
		ids.erase(current)
		if target not in ids: target = ids[0]
		_inspector.add_child(UI.heading("Destination"))
		var destinations := _options(ids,target,true)
		destinations.item_selected.connect(func(i): target = ids[i])
		_inspector.add_child(destinations)
		_inspector.add_child(UI.hint("1. Click the portal location on this map.\n\n2. Click the arrival point on the destination map."))
	else:
		_tip.text = "Click open ground to place the return portal to %s." % _name(first_end[0])
		_inspector.add_child(UI.hint("First end placed in %s at %d, %d. Click this map to finish the link." % [_name(first_end[0]),first_end[1],first_end[2]]))
	_inspector.add_child(UI.hint("A teal circle marks open ground. Red means the location is blocked or too close to another point."))
	_inspector.add_child(UI.button("Cancel",_cancel))

func _cancel() -> void:
	if first_end: _open(first_end[0])
	else: _tool("Select")

func _place(p: Vector2) -> void:
	match tool:
		"Scenery":
			if not Rect2(Vector2.ZERO,canvas.area.bounds).has_point(p):
				notice.emit("Place scenery inside the map.")
				return
			data.maps[current].props.append(Draft.prop(brush,p))
			_commit()
		"Spawn":
			if not canvas.area.walkable(p):
				notice.emit("Choose open ground for the spawn point.")
				return
			data.maps[current].spawn = [int(p.x),int(p.y)]
			_tool("Select")
			_commit()
		"Link":
			var problem := Maps.endpoint_error(canvas.area,p,data.links)
			if problem:
				notice.emit(problem)
				return
			if first_end.is_empty():
				first_end = Draft.endpoint(current,p)
				current = target
				_sync_tools()
				canvas.set_area(current,data)
				_index()
				_inspect()
			else:
				data.links.append({"a":first_end,"b":Draft.endpoint(current,p)})
				_tool("Select")
				_commit()
				_select("link",data.links.size()-1)
				notice.emit("Added both portals. Use Show other end to check the route.")

func _block(r: Rect2) -> void:
	if not r.has_area() or not Rect2(Vector2.ZERO,canvas.area.bounds).encloses(r):
		notice.emit("Drag a rectangle inside the map to block movement.")
		return
	data.maps[current].blocks.append([int(r.position.x),int(r.position.y),int(r.size.x),int(r.size.y)])
	_commit()

func _move(p: Vector2) -> void:
	var i := canvas.index
	var row: Dictionary = data.maps.get(current,{})
	if not Rect2(Vector2.ZERO,canvas.area.bounds).has_point(p):
		notice.emit("Keep the selection inside the map.")
		_inspect()
		return
	match canvas.selected:
		"link":
			var rest: Array = data.links.duplicate()
			rest.remove_at(i)
			var error := Maps.endpoint_error(canvas.area,p,rest)
			if error:
				notice.emit(error)
				_inspect()
				return
			var end := Draft.local(data.links[i],current)
			end[1] = int(p.x)
			end[2] = int(p.y)
		"spawn":
			if not canvas.area.walkable(p):
				notice.emit("Choose open ground for the spawn point.")
				_inspect()
				return
			row.spawn = [int(p.x),int(p.y)]
		"prop":
			row.props[i].x = int(p.x)
			row.props[i].y = int(p.y)
		"block":
			var r: Array = row.blocks[i]
			if p.x+r[2] > row.width or p.y+r[3] > row.height:
				notice.emit("Keep the rectangle inside the map.")
				_inspect()
				return
			r[0] = int(p.x)
			r[1] = int(p.y)
	_commit()
	_inspect()

func _delete() -> void:
	match canvas.selected:
		"link": data.links.remove_at(canvas.index)
		"prop": data.maps[current].props.remove_at(canvas.index)
		"block": data.maps[current].blocks.remove_at(canvas.index)
		_: return
	_select("",-1)
	_commit()

func _commit() -> void:
	canvas.set_area(current,data,false)
	_index()
	changed.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo(): return
	if event.keycode == KEY_ESCAPE: _cancel()
	elif event.keycode == KEY_DELETE and canvas.has_focus(): _delete()
	else: return
	get_viewport().set_input_as_handled()
