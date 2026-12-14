extends Control
## F6 on ContentEditor.tscn. Each tab owns a draft, a disk revision and a
## separate undo stack. Switching tabs never writes or discards a draft.
const UI = preload("res://scripts/editor/ui.gd")
const Store = preload("res://scripts/content_file.gd")
const GameSkin = preload("res://scripts/skin.gd")
const NPCs = preload("res://scripts/custom_npcs.gd")
const TYPES = [preload("res://scripts/custom_maps.gd"), preload("res://scripts/custom_items.gd"), NPCs]
const VIEWS = [preload("res://scripts/editor/map_editor.gd"), preload("res://scripts/editor/item_editor.gd"),
	preload("res://scripts/editor/npc_editor.gd")]
const NAMES = ["Maps","Items","NPCs"]
const MAPS = 0
const ITEMS = 1
const PEOPLE = 2
const LIMIT = 60

var docs: Array[Dictionary] = []
var paths := [TYPES[MAPS].PATH,TYPES[ITEMS].PATH,NPCs.PATH]
var tabs: Array[Button] = []
var current := 0
var body := MarginContainer.new()
var status := UI.label("",14,UI.MUTED)
var undo_button := UI.button("Undo", _step.bind(-1))
var redo_button := UI.button("Redo", _step.bind(1))
var reload_button := UI.button("Reload", _reload)
var save_button := UI.button("Save maps", _save, true)
var test_button := UI.button("Playtest", _playtest)
var confirm := ConfirmationDialog.new()

func _ready() -> void:
	var window := get_window()
	window.title = "Funtasy Online  ·  Content editor"
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if Engine.is_embedded_in_editor():
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_size = Vector2i(1120,680)
	else:
		window.min_size = Vector2i(1120,680)
	if DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor():
		var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = Vector2i(1500,936).min(screen.size - Vector2i(48,84))
		window.position = screen.get_center() - Vector2i(Vector2(window.size) * 0.5)
	get_tree().auto_accept_quit = false
	theme = UI.theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var layout := UI.column(12)
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,16)
	add_child(layout)
	var bar := UI.row(8)
	layout.add_child(bar)
	var brand := UI.column(0)
	brand.custom_minimum_size.x = 198
	brand.add_child(UI.heading("Funtasy Online"))
	brand.add_child(UI.label("Content editor",22,UI.GOLD))
	bar.add_child(brand)
	for i in NAMES.size():
		var b := UI.button(NAMES[i], _switch.bind(i))
		b.custom_minimum_size = Vector2(111,42)
		b.toggle_mode = true
		b.icon = GameSkin.texture(["map","bag","chat"][i])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",27)
		b.add_theme_constant_override("h_separation",8)
		b.add_theme_font_size_override("font_size",16)
		bar.add_child(b)
		tabs.append(b)
		docs.append({"view":null, "dirty":false, "history":[], "cursor":0, "merge":0})
	bar.add_child(UI.expand(Control.new()))
	undo_button.tooltip_text = "Undo the last edit (Ctrl+Z)"
	redo_button.tooltip_text = "Redo (Ctrl+Y)"
	reload_button.tooltip_text = "Read this tab from disk again"
	test_button.tooltip_text = "Try the selected map, item or NPC with a temporary traveler"
	save_button.tooltip_text = "Validate and save this tab (Ctrl+S)"
	save_button.custom_minimum_size.x = 114
	for b in [undo_button,redo_button,reload_button,test_button,save_button]:
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.add_child(b)
	layout.add_child(UI.expand(body,true))
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.clip_text = true
	layout.add_child(status)
	add_child(confirm)
	get_viewport().gui_focus_changed.connect(func(focus):
		if focus is LineEdit and focus.get_parent() is SpinBox:
			save_button.disabled = false)
	_switch(0)

func _switch(index: int) -> void:
	current = index
	if not docs[current].view:
		_load_view()
	elif current==PEOPLE and not docs[current].has("problem"):
		var view = docs[current].view
		if _loaded(MAPS): view.maps = docs[MAPS].view.saved
		if _loaded(ITEMS): view.items = docs[ITEMS].view.saved
		view.refresh()
	for i in docs.size():
		if docs[i].view: docs[i].view.visible = i == current
	_update()
	_report()

func _loaded(index: int) -> bool:
	return docs[index].view != null and not docs[index].has("problem")

func _edit_people(id: String) -> void:
	if id not in NPCs.Maps.BUILTINS and id not in docs[MAPS].view.saved.maps:
		_notice("Save this map before placing NPCs.",true)
		return
	_switch(PEOPLE)
	if not docs[PEOPLE].has("problem"): docs[PEOPLE].view.open_map(id)

func _load_view() -> void:
	var doc := docs[current]
	var type = TYPES[current]
	var disk := Store.inspect(paths[current])
	var problem: String = disk.error
	var sources := {}
	if problem.is_empty():
		if current==PEOPLE:
			# The item tab may never have been opened. Validate its file before
			# passing item records to the inspector or checking references.
			for index in [MAPS,ITEMS]:
				if _loaded(index):
					sources[index] = docs[index].view.saved
					continue
				var source := Store.inspect(paths[index])
				problem = source.error
				if not problem: problem = TYPES[index].validate(source.data)
				if problem:
					problem = "Check %s first. %s" % [NAMES[index],problem]
					break
				sources[index] = source.data
			if not problem: problem = NPCs.validate(disk.data,sources[MAPS],sources[ITEMS])
		else: problem = type.validate(disk.data)
	if not problem.is_empty():
		if not doc.view:
			var message := UI.hint("Cannot open %s\n\n%s\n\nFix the file on disk, then choose Reload." % [type.PATH,problem])
			message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			doc.view = UI.panel(message)
			body.add_child(doc.view)
			doc.problem = problem
		_notice(problem,true)
		return
	if doc.view:
		body.remove_child(doc.view)
		doc.view.queue_free()
	doc.erase("problem")
	doc.revision = disk.revision
	doc.view = VIEWS[current].new()
	doc.view.data = disk.data
	doc.view.saved = disk.data.duplicate(true)
	if current==MAPS:
		doc.view.edit_people.connect(_edit_people)
		doc.view.canvas.people = docs[PEOPLE].view.saved if _loaded(PEOPLE) else NPCs.npcs
	elif current==PEOPLE:
		doc.view.maps = sources[MAPS]
		doc.view.items = sources[ITEMS]
	doc.view.changed.connect(_record.bind(current))
	doc.view.notice.connect(_notice)
	_reset(doc)
	body.add_child(doc.view)
	if current==PEOPLE: _show_people()

func _show_people() -> void:
	if _loaded(MAPS):
		var canvas = docs[MAPS].view.canvas
		canvas.people = docs[PEOPLE].view.saved
		canvas.queue_overlay()

func _reset(doc: Dictionary) -> void:
	doc.history = [doc.view.saved]
	doc.cursor = 0
	doc.merge = 0
	doc.dirty = false

func _record(index: int) -> void:
	var doc := docs[index]
	var data: Dictionary = doc.view.data
	if doc.history[doc.cursor] == data: return
	var focus := get_viewport().gui_get_focus_owner()
	var merge_id := focus.get_instance_id() if focus is LineEdit or focus is TextEdit else 0
	doc.history.resize(doc.cursor+1)
	if merge_id and doc.merge == merge_id:
		doc.history[doc.cursor] = data.duplicate(true)
	else:
		doc.history.append(data.duplicate(true))
		if doc.history.size() > LIMIT: doc.history.pop_front()
		doc.cursor = doc.history.size()-1
	doc.merge = merge_id
	doc.dirty = doc.view.saved != data
	_update()
	_report()

func _step(direction: int) -> void:
	var doc := docs[current]
	var index: int = doc.cursor + direction
	if index < 0 or index >= doc.history.size(): return
	doc.merge = 0
	doc.cursor = index
	doc.view.data = doc.history[index].duplicate(true)
	doc.view.refresh()
	doc.dirty = doc.view.data != doc.view.saved
	_update()
	_report()

func _update() -> void:
	var doc := docs[current]
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == current)
		tabs[i].text = NAMES[i] + (" *" if docs[i].dirty else "")
	undo_button.disabled = doc.cursor == 0
	redo_button.disabled = doc.cursor >= doc.history.size()-1
	save_button.text = "Save NPCs" if current==PEOPLE else "Save " + NAMES[current].to_lower()
	save_button.disabled = not doc.dirty
	test_button.disabled = "problem" in doc

func _report() -> void:
	var doc := docs[current]
	if "problem" in doc:
		_notice(doc.problem,true)
	else:
		_notice(("Unsaved changes   ·   " if doc.dirty else "Up to date   ·   ") + TYPES[current].PATH)

func _notice(message: String, error := false) -> void:
	status.text = message
	status.tooltip_text = message
	status.add_theme_color_override("font_color",UI.RED if error else UI.MUTED)

func _save() -> void:
	get_viewport().gui_release_focus()
	var doc := docs[current]
	if not doc.dirty:
		_update()
		return
	var type = TYPES[current]
	var problem := _validate_save(doc.view.data)
	if problem:
		_notice("Cannot save   ·   " + problem,true)
		return
	var disk := Store.save(paths[current],doc.view.data,doc.revision)
	if disk.error:
		_notice(disk.error,true)
		return
	doc.revision = disk.revision
	doc.view.saved = doc.view.data.duplicate(true)
	_reset(doc)
	doc.view.after_save()
	if current==PEOPLE: _show_people()
	_update()
	_notice("Saved %s   ·   Playtest to try your changes in a new game window." % type.PATH)

# Validate against the other files on disk, including edits made from another
# window. No tab can orphan a character, a delivery or a portal in another.
func _validate_save(draft: Dictionary) -> String:
	var payload := []
	for i in TYPES.size():
		if i==current:
			payload.append(draft)
			continue
		var disk := Store.inspect(paths[i])
		if disk.error: return disk.error
		payload.append(disk.data)
	for i in [MAPS,ITEMS]:
		if i==current or not payload[PEOPLE].is_empty():
			var problem: String = TYPES[i].validate(payload[i])
			if problem: return problem
	if current==MAPS and _loaded(PEOPLE) and docs[PEOPLE].dirty:
		for row in docs[PEOPLE].view.data.values():
			if row.area in docs[MAPS].view.saved.maps and row.area not in draft.maps:
				return "Move or remove %s in the NPC draft before deleting this map." % row.name
	return NPCs.validate(payload[PEOPLE],payload[MAPS],payload[ITEMS])

func _playtest() -> void:
	var doc := docs[current]
	if doc.dirty:
		_notice("Save this tab before playtesting.",true)
		return
	if "problem" in doc: return
	var id: String = doc.view.preview_id()
	if id.is_empty():
		_notice("Choose an NPC to playtest." if current==PEOPLE else "Choose an item to playtest.",true)
		return
	var flag: String = ["--map=","--item=","--npc="][current]
	var args := ["--path",ProjectSettings.globalize_path("res://"),"res://scenes/ContentPreview.tscn","--",flag+id]
	if OS.create_process(OS.get_executable_path(),args) == -1:
		_notice("Could not start Godot for the preview.",true)
	else:
		_notice("Opened a separate playtest window. Progress stays separate from your travelers.")

func _ask(message: String, action: Callable) -> void:
	confirm.title = "Unsaved changes"
	confirm.dialog_text = message
	confirm.ok_button_text = "Discard changes"
	for conn in confirm.confirmed.get_connections():
		confirm.confirmed.disconnect(conn.callable)
	confirm.confirmed.connect(action,CONNECT_ONE_SHOT)
	confirm.popup_centered()

func _reload() -> void:
	if docs[current].dirty:
		_ask("Discard unsaved edits to %s and reload the file?" % NAMES[current],_do_reload)
	else:
		_do_reload()

func _do_reload() -> void:
	var old = docs[current].view
	_load_view()
	_update()
	if old != docs[current].view: _report()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST: return
	get_viewport().gui_release_focus()
	if docs.any(func(doc): return doc.dirty):
		_ask("Discard unsaved edits in all tabs and close the editor?",get_tree().quit)
	else:
		get_tree().quit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.echo: return
	if not event.is_command_or_control_pressed(): return
	var focus := get_viewport().gui_get_focus_owner()
	if event.keycode == KEY_S:
		_save()
	elif focus is LineEdit or focus is TextEdit:
		return
	elif event.keycode == KEY_Z:
		_step(1 if event.shift_pressed else -1)
	elif event.keycode == KEY_Y:
		_step(1)
	else: return
	get_viewport().set_input_as_handled()
