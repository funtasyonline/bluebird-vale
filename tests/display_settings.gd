extends SceneTree
## godot --headless --script res://tests/display_settings.gd
const Display = preload("res://scripts/display_settings.gd")
var display: Display
var changes := 0
var clicks := 0
var closes := 0
var errors := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(message)

func _click(target: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = target
		event.global_position = target
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func _press(caption: String) -> void:
	for button in display.find_children("*","Button",true,false):
		if button.text == caption and not button.disabled:
			_click(button.get_global_rect().get_center())
			return
	_check(false,"Missing display control " + caption)

func _key(code: Key, alt := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.alt_pressed = alt
	root.push_input(event,true)

func _run() -> void:
	root.size = Vector2i(800,600)
	var underlay := Button.new()
	root.add_child(underlay)
	underlay.size = Vector2(100,100)
	underlay.pressed.connect(func(): clicks += 1)
	underlay.grab_focus()
	display = Display.new()
	root.add_child(display)
	display.changed.connect(func(): changes += 1)
	display.closed.connect(func(): closes += 1)
	await process_frame
	_check(not display._persistent,"Tests skip local display preferences")
	_check(root.size == Vector2i(800,600),"Leave the test window at 800 × 600")
	_check(root.get_visible_rect().size == Vector2(800,600),"Original 4:3 logical layout")
	_check(not display.is_open(),"Settings start hidden")
	display.toggle_menu()
	await process_frame
	_check(display.is_open() and not underlay.has_focus(),"Opening display takes keyboard focus")
	_check(display._note.text.contains("960 × 720"),"Balanced explains the minimum window size")
	_click(Vector2(50,50))
	_key(KEY_ENTER)
	_check(clicks == 0,"Modal blocks field input")
	_key(KEY_TAB)
	_check(display._panel.is_ancestor_of(root.gui_get_focus_owner()),"Tab stays within the modal")
	_key(KEY_LEFT)
	_key(KEY_SPACE)
	_check(not display.is_open() and closes == 1,"Keyboard can reach Done and dismiss the modal")
	display.toggle_menu()
	root.size = Vector2i(640,480)
	await process_frame
	_check(root.get_visible_rect().size == Vector2(800,600),"Even a tiny window keeps the full layout")
	var small := display._settings()
	# The headless display driver always reports a minimized window.
	if DisplayServer.get_name() == "headless":
		small.set_value("display","window_size",root.size)
	display._window_size = Vector2i(800,600)
	display._read_settings(small)
	_check(display._window_size == Vector2i(640,480),"Small physical window survives a restart")
	root.size = Vector2i(800,600)
	await process_frame
	for pixels in Display.SIZES.slice(3):
		if not display._fits(pixels): continue
		root.size = pixels
		await process_frame
		_check(root.get_visible_rect().size.is_equal_approx(Vector2(1280,720)),"Stable balanced layout at " + str(pixels))
		_check(display._panel.get_global_rect().get_center().is_equal_approx(root.get_visible_rect().get_center()),"Centered after resize")
		if root.mode == Window.MODE_WINDOWED:
			_check(display._window_size == pixels,"Remember manual window resize")
	_press("Compact")
	await process_frame
	_check(root.content_scale_size.y == mini(root.size.y,840),"Compact interface")
	_press("110%")
	_check(is_equal_approx(display.field_zoom,1.1) and root.content_scale_size.y == mini(root.size.y,840),"Field zoom is independent")
	_check(changes == 2,"One signal per selection")
	_press("800 × 600")
	await process_frame
	_check(root.size == Vector2i(800,600) and root.content_scale_size == root.size,"Small window adapts to native pixels")
	_check(display._note.text.contains("1120 × 840"),"Compact explains the minimum window size")
	_press("Large")
	if display._fits(Vector2i(1280,720)): _press("1280 × 720")
	await process_frame
	_check(root.content_scale_size == Vector2i(800,600),"Large interface")
	_press("90%")
	var file := ConfigFile.new()
	_check(file.parse(display._settings().encode_to_text()) == OK,"Config round trip")
	_press("Balanced")
	_press("100%")
	display._read_settings(file)
	_check(display.ui_height == 600 and is_equal_approx(display.field_zoom,0.9),"Saved interface and zoom restored")
	_check(file.get_value("display","window_size") == root.size,"Remember chosen window size")
	file.set_value("display","ui_height",19)
	file.set_value("display","field_zoom","invalid")
	file.set_value("display","window_size",Vector2i(-1,0))
	display._read_settings(file)
	_check(display.ui_height == 600 and display.field_zoom == 0.9 and display._window_size == root.size,"Malformed values ignored")
	_key(KEY_ESCAPE)
	_check(not display.is_open() and underlay.has_focus(),"Escape restores keyboard focus")
	_click(Vector2(50,50))
	_check(clicks == 1,"Closing releases pointer input")
	display.toggle_menu()
	_press("Done")
	display.close()
	_check(not display.is_open() and closes == 3,"Done dismisses display settings exactly once")
	var before := changes
	var original_size := root.size
	_key(KEY_ENTER,true)
	await process_frame
	_check(changes == before + 1,"Alt+Enter handled while closed")
	if DisplayServer.get_name() != "headless":
		_check(display._fullscreen(),"Alt+Enter enables fullscreen")
		_key(KEY_ENTER,true)
		await process_frame
		_check(not display._fullscreen() and root.size == original_size,"Alt+Enter restores window size")
		for i in 4: _key(KEY_ENTER,true)
		await process_frame
		_check(not display._fullscreen() and root.size == original_size,"Rapid toggling preserves the window")
		root.mode = Window.MODE_MAXIMIZED
		await process_frame
		_key(KEY_ENTER,true)
		_key(KEY_ENTER,true)
		await process_frame
		_check(root.mode == Window.MODE_MAXIMIZED,"Alt+Enter restores maximized windows")
		root.mode = Window.MODE_WINDOWED
		await process_frame
		_check(root.size == original_size,"Restoring maximized window preserves prior size")
	print("Display settings: %d checks, %d failures" % [checks,errors])
	quit(1 if errors > 0 else 0)
