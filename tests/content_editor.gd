extends "res://tests/playtest.gd"
## Use real viewport input and private JSON files. Never write the working content.
const Editor = preload("res://scenes/ContentEditor.tscn")
const Draft = preload("res://scripts/editor/map_draft.gd")
const Maps = preload("res://scripts/custom_maps.gd")
const Store = preload("res://scripts/content_file.gd")
var maps
var items

func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _layout(title: String) -> void:
	for _frame in 4: await process_frame
	var panel: Control = game.body
	check(panel.get_global_rect().end.x <= root.size.x and panel.get_global_rect().end.y <= root.size.y,"Body fits at " + title)
	await shot(title)
	if shots and DisplayServer.get_name()!="headless" and title in ["palette","tonic"]:
		var file := "map-editor.webp" if title=="palette" else "item-editor.webp"
		check(root.get_texture().get_image().save_webp(shots.path_join(file),true,.95)==OK,"Guide screenshot")

func _draw_from(point: Vector2, end := Vector2.INF) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = maps.canvas.global_position + maps.canvas._screen(point if down or not end.is_finite() else end)
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame
	await process_frame

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	test_dir = OS.get_temp_dir().path_join("editor-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	game = Editor.instantiate()
	game.paths = [test_dir.path_join("maps.json"),test_dir.path_join("items.json"),test_dir.path_join("npcs.json")]
	_write(game.paths[0],JSON.stringify({"maps":{},"links":[]}))
	_write(game.paths[1],"{}")
	_write(game.paths[2],"{}")
	root.add_child(game)
	root.size = Vector2i(1440,860)
	maps = game.docs[0].view
	await _layout("world")
	check(maps.current=="gion" and not game.docs[0].dirty,"Opens Gion without editing it")
	press(maps,"+  New map")
	await _layout("new-map")
	var dialog: ConfirmationDialog
	for node in maps.get_children():
		if node is ConfirmationDialog: dialog = node
	var field: LineEdit = dialog.find_children("*","LineEdit",true,false)[0]
	field.text = "Lantern Grove"
	check(dialog.position.y >= 0 and dialog.position.y + dialog.size.y <= root.size.y,"Dialog fits the window")
	var ok := dialog.get_ok_button()
	var center := Vector2(dialog.position) + ok.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await _layout("grove")
	if not check(maps.current=="map_lantern_grove" and game.docs[0].dirty,"Create via dialog"):
		finish()
		return
	check(maps.data.links.size()==1 and Maps.validate(maps.data)=="","Starter and portal are playable")
	press(maps,"Scenery")
	await _layout("palette")
	for group in Draft.GROUPS:
		maps.group = group
		maps._inspect()
		await process_frame
	var n: int = maps.data.maps[maps.current].props.size()
	await _draw_from(Vector2(840,840))
	check(maps.data.maps[maps.current].props.size()==n+1,"Stamp oak via canvas")
	await tap(KEY_ESCAPE)
	await _draw_from(Vector2(840,816),Vector2(912,816))
	check(maps.data.maps[maps.current].props.back().x==912,"Select and drag scenery")
	await _layout("selected")
	await tap(KEY_DELETE)
	check(maps.data.maps[maps.current].props.size()==n,"Delete selected scenery")
	await tap(KEY_Z,true)
	check(maps.data.maps[maps.current].props.size()==n+1,"Undo delete")
	await tap(KEY_Y,true)
	check(maps.data.maps[maps.current].props.size()==n,"Redo delete")
	press(maps,"Spawn")
	await _draw_from(Vector2(720,552))
	check(maps.data.maps[maps.current].spawn==[720,552],"Set spawn")
	press(maps,"Block")
	await _draw_from(Vector2(660,516),Vector2(816,648))
	await tap(KEY_S,true)
	check(game.docs[0].dirty and Store.read(game.paths[0]).maps.is_empty(),"Blocked spawn prevents disk write")
	await tap(KEY_Z,true)
	await tap(KEY_S,true)
	check(not game.docs[0].dirty and Store.read(game.paths[0]).maps.size()==1,"Save maps after undo")
	var first: String = maps.current
	for style in ["hall","dungeon"]:
		check(maps._create(Draft.template(style.capitalize(),style,true),maps.current),"Create " + style)
		await _layout(style)
		check(Maps.validate(maps.data)=="","Linked " + style + " has a route")
	press(maps,"Link")
	var destinations: OptionButton = maps._inspector.find_children("*","OptionButton",true,false)[0]
	for i in destinations.item_count:
		if destinations.get_item_metadata(i) == first:
			destinations.select(i)
			destinations.item_selected.emit(i)
	await _draw_from(Vector2(540,516))
	check(maps.current==first and not maps.first_end.is_empty(),"First click moves to target")
	await _draw_from(Vector2(528,612))
	check(maps.data.links.size()==4 and Maps.validate(maps.data)=="","Second click links both ends")
	await _layout("portal")
	press(maps,"Show other end")
	check(maps.current=="map_dungeon" and maps.canvas.selected=="link","Jump to matching endpoint")
	root.size = Vector2i(1120,680)
	await _layout("small")
	await click_control(game.tabs[1])
	items = game.docs[1].view
	await _layout("items")
	press(items,"New consumable")
	await _layout("consumable")
	items._name_field.text = "Orchard Tonic"
	items._name_field.text_changed.emit("Orchard Tonic")
	items._set_value("description","Brewed with ripe peaches from Lantern Grove.")
	items._set_value("icon","Peach")
	items._set_value("mp",6)
	items.refresh()
	root.size = Vector2i(1440,860)
	await _layout("tonic")
	check(game.docs[0].dirty and game.docs[1].dirty,"Independent drafts on both tabs")
	await tap(KEY_S,true)
	check(Store.read(game.paths[1]).size()==1 and not game.docs[1].dirty and game.docs[0].dirty,"Save only active tab")
	var price: SpinBox = items.find_children("*","SpinBox",true,false)[0]
	price.get_line_edit().grab_focus()
	price.get_line_edit().text = "77"
	await tap(KEY_S,true)
	check(Store.read(game.paths[1]).item_orchard_tonic.price==77,"Save pending spin box edit")
	await click_control(game.tabs[0])
	await click_control(game.save_button)
	check(Store.read(game.paths[0]).links.size()==4 and not game.docs[0].dirty,"Save portal graph")
	game._reload()
	maps = game.docs[0].view
	check(maps.data.maps.size()==3 and maps.data.links.size()==4,"Reopen saved map file")
	maps._open(first)
	maps._locate(0)
	await process_frame
	var x: SpinBox = maps._inspector.find_children("*","SpinBox",true,false)[0]
	x.get_line_edit().grab_focus()
	x.get_line_edit().text = "996"
	await tap(KEY_S,true)
	var saved := Store.read(game.paths[0])
	check(saved.links[0].b[1]==996 and saved.links[0].a[0]=="gion","Edit one portal end without moving the other")
	maps._tool("Select")
	press(maps,"Duplicate map")
	await process_frame
	for node in maps.get_children():
		if node is ConfirmationDialog and node.visible:
			node.confirmed.emit()
			break
	check(maps.data.maps.size()==4 and maps.data.links.size()==5,"Duplicate layout with its own return link")
	press(maps,"Delete map")
	await process_frame
	for node in maps.get_children():
		if node is ConfirmationDialog and node.visible:
			node.get_ok_button().pressed.emit()
			break
	check(maps.data.maps.size()==3 and maps.data.links.size()==4,"Delete removes both ends of associated portals")
	maps._create(Draft.template("Extra","hall",false),first)
	_write(game.paths[0],"{}")
	game._save()
	check(game.docs[0].dirty and Store.read(game.paths[0]).is_empty(),"Detect external changes")
	_write(game.paths[0],"bad json")
	game._do_reload()
	check(game.docs[0].dirty and maps.data.maps.size()==4,"Broken reload preserves the draft")
	game._reload()
	check(game.confirm.visible,"Reload asks before dropping a draft")
	game.confirm.hide()
	game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(game.confirm.visible and game.confirm.dialog_text.contains("close"),"Close asks about all edits")
	game.confirm.hide()
	await process_frame
	finish()
