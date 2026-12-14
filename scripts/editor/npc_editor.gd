extends HBoxContainer
## Edits the NPC file independently. Maps and item prices come from the last
## saved versions so a discarded draft can never leave a broken reference.
signal changed
signal notice(message: String)

const UI = preload("res://scripts/editor/ui.gd")
const NPCs = preload("res://scripts/custom_npcs.gd")
const Maps = preload("res://scripts/custom_maps.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")

var data: Dictionary
var saved: Dictionary
var maps: Dictionary
var items: Dictionary
var current := ""
var area_id := ""
var canvas := preload("res://scripts/editor/npc_canvas.gd").new()
var inspector := preload("res://scripts/editor/npc_inspector.gd").new()
var _area := OptionButton.new()
var _search := UI.line("Find a character")
var _list := UI.column(6)
var _new := UI.button("+  New NPC",_mode.bind("Place"),true)
var _copy := UI.button("Duplicate",_mode.bind("Copy"))
var _move := UI.button("Move",_mode.bind("Move"))
var _delete := UI.button("Delete",_remove)
var _cancel := UI.button("Cancel",_mode.bind("Select"))
var _coords := UI.label("",14,UI.MUTED)
var _zoom := UI.label("",14)
var _hint := UI.hint("")

func _ready() -> void:
	add_theme_constant_override("separation",12)
	var sidebar := UI.column(12)
	sidebar.custom_minimum_size.x = 190
	sidebar.add_child(UI.label("Characters",21))
	sidebar.add_child(_new)
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_s): _index())
	sidebar.add_child(_search)
	sidebar.add_child(UI.scroll(_list))
	sidebar.add_child(UI.hint("Save new maps and items in their tabs to use them here."))
	add_child(UI.panel(sidebar,14))
	var middle := UI.column(10)
	var top := UI.row()
	top.add_child(UI.heading("Map"))
	_area.fit_to_longest_item = false
	_area.clip_text = true
	_area.custom_minimum_size.y = 34
	_area.item_selected.connect(func(i): open_map(_area.get_item_metadata(i)))
	top.add_child(UI.expand(_area))
	_coords.clip_text = true
	_coords.custom_minimum_size.x = 104
	_coords.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_coords)
	middle.add_child(top)
	var actions := UI.row(6)
	for b in [_move,_copy,_delete,_cancel]: actions.add_child(UI.expand(b))
	_delete.add_theme_color_override("font_color",UI.RED)
	middle.add_child(actions)
	canvas.placed.connect(_place)
	canvas.moved.connect(_relocate)
	canvas.person_picked.connect(_select)
	canvas.cursor.connect(_pointer)
	canvas.scaled.connect(func(value): _zoom.text = "%d%%" % value)
	middle.add_child(UI.expand(canvas,true))
	var controls := UI.row(6)
	var snap := CheckBox.new()
	snap.button_pressed = true
	snap.text = "Snap"
	snap.toggled.connect(func(on): canvas.snap = on)
	controls.add_child(snap)
	var collision := CheckBox.new()
	collision.text = "Collision"
	collision.toggled.connect(func(on):
		canvas.collisions = on
		canvas.queue_overlay())
	controls.add_child(collision)
	controls.add_child(UI.expand(Control.new()))
	controls.add_child(UI.button("−",canvas.zoom_by.bind(.8)))
	_zoom.custom_minimum_size.x = 44
	_zoom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(_zoom)
	controls.add_child(UI.button("+",canvas.zoom_by.bind(1.25)))
	controls.add_child(UI.button("Fit",canvas.fit))
	middle.add_child(controls)
	_hint.custom_minimum_size.y = 62
	middle.add_child(_hint)
	add_child(UI.expand(UI.panel(middle,12,UI.DEEP)))
	inspector.custom_minimum_size.x = 340
	add_child(UI.panel(inspector,14))
	inspector.changed.connect(_edited)
	refresh()

func preview_id() -> String:
	return current

func refresh() -> void:
	_area.clear()
	for id in maps.maps.keys()+Maps.BUILTINS:
		_area.add_item(Draft.title(id,maps))
		_area.set_item_metadata(_area.item_count-1,id)
	if current not in data:
		current = "" if data.is_empty() else data.keys().back()
	var id := area_id
	if current: id = data[current].area
	if id not in maps.maps and id not in Maps.BUILTINS: id = "gion"
	_show(id,id!=area_id or canvas.area==null)
	_select(current)
	if current and data[current].area==area_id: canvas.center_at(NPCs.feet(data[current]))

func after_save() -> void:
	_index()

func _show(id: String, reset: bool) -> void:
	area_id = id
	for i in _area.item_count:
		if _area.get_item_metadata(i)==id: _area.select(i)
	canvas.set_area(id,maps,reset)
	if reset and id=="gion": canvas.center_at(Draft.Areas.HOME.gion)

func open_map(id: String) -> void:
	_show(id,true)
	if canvas.tool!="Select":
		canvas.sync(data,current)
		_index()
		return
	var key := ""
	for candidate in data:
		if data[candidate].area == area_id:
			key = candidate
			break
	_select(key)
	if key: canvas.center_at(NPCs.feet(data[key]))

func _index() -> void:
	UI.clear(_list)
	var query := _search.text.strip_edges()
	var ids: Array = maps.maps.keys()+Maps.BUILTINS
	# Undo or a reload from disk can recover an NPC whose map is gone.
	# Keep them selectable so they can be moved to another map.
	for row in data.values():
		if row.area not in ids: ids.append(row.area)
	ids.erase(area_id)
	ids.push_front(area_id)
	for id in ids:
		var has_heading := false
		for key in data:
			var row: Dictionary = data[key]
			if row.area!=id: continue
			var title := Draft.title(id,maps) if _known(id) else "Missing map"
			if query and not (row.name+" "+row.role+" "+title).containsn(query): continue
			if not has_heading:
				var heading := UI.heading(title)
				heading.clip_text = true
				heading.tooltip_text = title
				_list.add_child(heading)
				has_heading = true
			var b := UI.button(row.name if row.name else "Untitled",_jump.bind(key))
			b.clip_text = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.toggle_mode = true
			b.set_pressed_no_signal(key == current)
			b.tooltip_text = "%s  ·  %s\n%s  ·  %d, %d" % [row.name,row.role,title,row.x,row.y]
			_list.add_child(b)
	if not _list.get_child_count():
		_list.add_child(UI.hint("No matching characters." if query else "Choose a map and click New NPC to place your first character."))

func _known(id: String) -> bool:
	return id in Maps.BUILTINS or id in maps.maps

func _jump(key: String) -> void:
	_select(key)
	if area_id == data[key].area: canvas.center_at(NPCs.feet(data[key]))

func _pointer(text: String) -> void:
	if current and canvas.tool=="Select":
		var row: Dictionary = data[current]
		_coords.text = "%d, %d" % [row.x,row.y]
	else: _coords.text = text

func _select(key: String) -> void:
	current = key
	_mode("Select")
	inspector.edit(data.get(key,{}),items)
	canvas.sync(data,current)
	_pointer("")
	_index()

func _mode(value: String) -> void:
	if value=="Select" and current and data[current].area!=area_id and _known(data[current].area):
		_show(data[current].area,true)
		canvas.sync(data,current)
		canvas.center_at(NPCs.feet(data[current]))
	canvas.set_tool(value,"")
	canvas.select("npc" if value=="Select" and current else "",-1)
	for b in [_move,_copy,_delete]: b.disabled = not current or value!="Select"
	_cancel.disabled = value=="Select"
	_new.disabled = value!="Select"
	_hint.add_theme_color_override("font_color",UI.MUTED if value=="Select" else UI.GOLD)
	if value=="Select" and current and data[current].area!=area_id:
		_hint.text = "This map no longer exists. Choose Move and click open ground to give this NPC a new home."
		_hint.add_theme_color_override("font_color",UI.RED)
	elif value=="Select":
		_hint.text = "Drag to move an NPC. The teal dot marks where travelers stand. Gray pins mark original NPCs. Right-drag to pan and scroll to zoom."
	else:
		var action: String = {"Place":"place a new NPC","Copy":"place a copy","Move":"move this NPC"}[value]
		_hint.text = "Click open ground to %s. Choose another map above or press Esc to cancel." % action

func _edited() -> void:
	canvas.sync(data,current)
	_index()
	_pointer("")
	changed.emit()

func _valid(point: Vector2, except := "") -> bool:
	var issue := NPCs.position_error(canvas.area,point,maps,data,except)
	if issue: notice.emit(issue)
	return issue.is_empty()

func _place(point: Vector2) -> void:
	if canvas.tool=="Move":
		_relocate(point)
		return
	if not _valid(point): return
	var row := NPCs.defaults("New character",area_id,point)
	if canvas.tool=="Copy":
		row = data[current].duplicate(true)
		row.name = row.name.left(19)+" copy"
		row.area = area_id
		row.x = int(point.x)
		row.y = int(point.y)
	# Never recycle a deleted NPC's delivery progress when reusing a name.
	var key := "npc_%08x%08x" % [randi(),randi()]
	data[key] = row
	_search.clear()
	_select(key)
	changed.emit()
	inspector.focus_name()

func _relocate(point: Vector2) -> void:
	if not current or not _valid(point,current): return
	data[current].area = area_id
	data[current].x = int(point.x)
	data[current].y = int(point.y)
	_mode("Select")
	_edited()

func _remove() -> void:
	if not current: return
	data.erase(current)
	_select("")
	changed.emit()
	notice.emit("Removed the NPC and their shop and assignments from this draft. Undo restores them.")

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo(): return
	if event.keycode==KEY_ESCAPE: _mode("Select")
	elif event.keycode==KEY_DELETE and canvas.has_focus() and canvas.tool=="Select": _remove()
	else: return
	get_viewport().set_input_as_handled()
