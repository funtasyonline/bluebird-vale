extends CanvasLayer
## Device settings are independent of the selected traveler.
signal changed
signal closed

const S = preload("res://scripts/skin.gd")
const PATH = "user://display.cfg"
const SIZES = [
	Vector2i(800,600), Vector2i(960,720), Vector2i(1024,768), Vector2i(1280,720),
	Vector2i(1600,900), Vector2i(1920,1080), Vector2i(2560,1440), Vector2i(3840,2160)
]
const UI_HEIGHTS = {"Compact":840, "Balanced":720, "Large":600}
const ZOOMS = [0.9, 1.0, 1.1]

var field_zoom := 1.0
var ui_height := 720
var _window: Window
var _window_size: Vector2i
var _decoration := Vector2i.ZERO
var _switching_mode := false
var _was_maximized := false
var _persistent := false
var _resize_timer := Timer.new()
var _shade: ColorRect
var _panel: Panel
var _resolution: Label
var _note: Label
var _buttons := {}
var _done: Button
var _previous_focus: Control

func _ready() -> void:
	layer = 50
	_window = get_tree().root
	_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_window_size = Vector2i(
		ProjectSettings.get_setting("display/window/size/window_width_override"),
		ProjectSettings.get_setting("display/window/size/window_height_override")
	)
	# Scripted playtests must never read or change the player's preferences.
	_persistent = DisplayServer.get_name() != "headless" and get_tree().get_script() == null
	_resize_timer.one_shot = true
	_resize_timer.wait_time = 0.4
	_resize_timer.timeout.connect(_save)
	add_child(_resize_timer)
	var startup_size := _window_size
	if _window.mode == Window.MODE_WINDOWED:
		_window_size = _window.size
		_decoration = _window.get_size_with_decorations() - _window.size
	if _persistent:
		var cfg := ConfigFile.new()
		if cfg.load(PATH) == OK:
			# Respect a custom launch resolution when the default would have fit.
			# On smaller desktops Windows can clip the initial window itself.
			var custom_size := _window_size != startup_size and _fits(startup_size)
			_read_settings(cfg)
			var fullscreen = cfg.get_value("display","fullscreen",false)
			if custom_size:
				_window_size = _window.size
			elif fullscreen is bool and fullscreen:
				_window.mode = Window.MODE_FULLSCREEN
		if _window.mode == Window.MODE_WINDOWED and (_window.size != _window_size or not _fits(_window_size)):
			_set_windowed(_window_size)
	_window.size_changed.connect(_resize)
	_resize()

func _read_settings(cfg: ConfigFile) -> void:
	var size = cfg.get_value("display","window_size",_window_size)
	if size is Vector2i and size.x >= 640 and size.y >= 480:
		_window_size = size
	var height = cfg.get_value("display","ui_height",ui_height)
	if height is int and height in UI_HEIGHTS.values():
		ui_height = height
	var zoom = cfg.get_value("display","field_zoom",field_zoom)
	if zoom is float and zoom in ZOOMS:
		field_zoom = zoom

func _settings() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("display","fullscreen",_fullscreen())
	cfg.set_value("display","window_size",_window_size)
	cfg.set_value("display","ui_height",ui_height)
	cfg.set_value("display","field_zoom",field_zoom)
	return cfg

func _save() -> void:
	if not _persistent: return
	_resize_timer.stop()
	var result := _settings().save(PATH)
	if result != OK:
		push_warning("Could not save display settings. " + error_string(result))
		if _note: _note.text = "Changes apply only to this session."

func _exit_tree() -> void:
	if not _resize_timer.is_stopped(): _save()

func _fullscreen() -> bool:
	return _window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func _desktop() -> Rect2i:
	if DisplayServer.get_name() == "headless": return Rect2i(0,0,3840,2160)
	return DisplayServer.screen_get_usable_rect(_window.current_screen)

func _fits(size: Vector2i) -> bool:
	var available := _desktop().size - _decoration
	return size.x <= available.x and size.y <= available.y

func _set_windowed(size: Vector2i) -> void:
	var bounds := _desktop()
	_window.mode = Window.MODE_WINDOWED
	_decoration = _window.get_size_with_decorations() - _window.size
	var available := bounds.size - _decoration
	_window.size = size.min(available)
	_window_size = _window.size
	if Engine.is_embedded_in_editor(): return
	var frame_offset := _window.position - _window.get_position_with_decorations()
	var half_margin := Vector2(available - _window_size) * 0.5
	_window.position = bounds.position + frame_offset + Vector2i(half_margin)

func _resize() -> void:
	# Windows reports intermediate client sizes while removing the title bar.
	# Only the final client area should affect layout and saved preferences.
	if _switching_mode: return
	var pixels := _window.size
	# Keep a 4:3 layout baseline. EXPAND exposes more of the scene on wide
	# monitors. Cap the baseline at native pixels on smaller displays.
	var height := maxi(600, mini(ui_height, mini(pixels.y, floori(pixels.x * 0.75))))
	height -= height % 3
	var logical := Vector2i(roundi(height * 4.0 / 3.0), height)
	if _window.content_scale_size != logical:
		_window.content_scale_size = logical
	if _window.mode == Window.MODE_WINDOWED and pixels != _window_size:
		_window_size = pixels
		if _persistent: _resize_timer.start()
	if is_open(): _refresh()

func toggle_fullscreen() -> void:
	if _switching_mode: return
	_switching_mode = true
	if _fullscreen():
		_set_windowed(_window_size)
		if _was_maximized: _window.mode = Window.MODE_MAXIMIZED
	else:
		_was_maximized = _window.mode == Window.MODE_MAXIMIZED
		_window.mode = Window.MODE_FULLSCREEN
	_switching_mode = false
	_commit()

func _select(option: Variant) -> void:
	if option is bool:
		if option != _fullscreen(): toggle_fullscreen()
		return
	if option is Vector2i:
		_set_windowed(option)
	elif option is String:
		ui_height = UI_HEIGHTS[option]
	else:
		field_zoom = option
	_commit()

func _commit() -> void:
	_resize()
	_save()
	changed.emit()

func is_open() -> bool:
	return _shade != null and _shade.visible

func toggle_menu() -> void:
	if is_open():
		close()
		return
	if not _shade: _build()
	_previous_focus = get_viewport().gui_get_focus_owner()
	get_viewport().gui_release_focus()
	_shade.show()
	_refresh()

func close() -> void:
	if not is_open(): return
	_shade.hide()
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey: return
	var shortcut: bool = event.alt_pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]
	if not is_open() and not shortcut: return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	if shortcut:
		toggle_fullscreen()
	elif event.keycode == KEY_ESCAPE:
		close()
	elif event.keycode in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		var back: bool = event.shift_pressed or event.keycode in [KEY_LEFT, KEY_UP]
		_cycle_focus(-1 if back else 1)
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		var button := get_viewport().gui_get_focus_owner() as Button
		if button and _panel.is_ancestor_of(button) and not button.disabled:
			button.pressed.emit()

func _cycle_focus(direction: int) -> void:
	# Keep tab navigation inside this modal even when entry fields are visible.
	var order := _buttons.values()
	order.append(_done)
	var index := order.find(get_viewport().gui_get_focus_owner())
	if index == -1 and direction < 0: index = 0
	for i in order.size():
		index = posmod(index + direction, order.size())
		if not order[index].disabled:
			order[index].grab_focus()
			return

func _choice(bounds: Rect2, text: String, key: Variant) -> void:
	_buttons[key] = S.button(_panel,bounds,text,_select.bind(key))
	_buttons[key].focus_mode = Control.FOCUS_ALL

func _build() -> void:
	_shade = S.shade(self,0.62,true)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_force_pass_scroll_events = false
	_panel = S.plate(_shade,Rect2(0,0,526,388),"indigo")
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	S.label(_panel,Rect2(25,15,300,32),"Display settings",22,S.GOLD,false,true)
	_resolution = S.label(_panel,Rect2(302,18,197,26),"",14,S.CREAM)
	_resolution.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	S.label(_panel,Rect2(26,60,123,32),"Screen mode",14)
	_choice(Rect2(151,60,111,32),"Windowed",false)
	_choice(Rect2(270,60,111,32),"Fullscreen",true)
	S.label(_panel,Rect2(387,60,114,32),"Alt + Enter",13,S.PALE,true)
	S.label(_panel,Rect2(26,104,460,24),"Window size",14)
	for i in SIZES.size():
		var size: Vector2i = SIZES[i]
		_choice(Rect2(25 + i%4 * 121,135 + floori(i/4.0) * 38,113,31),"%d × %d" % [size.x,size.y],size)
	S.label(_panel,Rect2(26,225,120,32),"Interface size",14)
	S.label(_panel,Rect2(26,269,120,32),"Field zoom",14)
	for i in 3:
		var title: String = UI_HEIGHTS.keys()[i]
		_choice(Rect2(151+i*119,225,111,32),title,title)
		_choice(Rect2(151+i*119,269,111,32),"%d%%" % roundi(ZOOMS[i]*100),ZOOMS[i])
	_note = S.label(_panel,Rect2(26,326,350,34),"Applies to all travelers on this device.",13,S.PALE)
	_done = S.button(_panel,Rect2(389,326,111,34),"Done",close,true)
	_done.focus_mode = Control.FOCUS_ALL

func _refresh() -> void:
	_resolution.text = "%d × %d" % [_window.size.x,_window.size.y]
	_note.text = "Applies to all travelers on this device."
	if _window.content_scale_size.y < ui_height:
		_note.text = "For %s, use %d × %d or larger." % [
			UI_HEIGHTS.find_key(ui_height), roundi(ui_height * 4.0 / 3.0), ui_height
		]
	for key in _buttons:
		var button: Button = _buttons[key]
		var active := false
		if key is bool: active = key == _fullscreen()
		elif key is String: active = UI_HEIGHTS[key] == ui_height
		elif key is Vector2i:
			active = not _fullscreen() and key == _window.size
			button.disabled = not _fits(key)
			button.tooltip_text = "This window would exceed the desktop." if button.disabled else "Use this window size"
		else: active = key == field_zoom
		button.add_theme_stylebox_override("normal",S.frame("amber" if active else "key"))
		button.add_theme_stylebox_override("hover",S.frame("amber" if active else "sky"))
