extends "res://tests/playtest.gd"
## Author a character against real JSON files, then launch the preview scene
## with the same stable ID. All project data stays in a temporary directory.
const Editor = preload("res://scenes/ContentEditor.tscn")
const Preview = preload("res://scenes/ContentPreview.tscn")
const Store = preload("res://scripts/content_file.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")
const Items = preload("res://scripts/custom_items.gd")
const NPCs = preload("res://scripts/custom_npcs.gd")
var view
var maps_path: String
var items_path: String
var people_path: String

func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _draw_at(start: Vector2, end := Vector2.INF) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = view.canvas.global_position + view.canvas._screen(start if down or not end.is_finite() else end)
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await process_frame
	await process_frame

func _layout(id: String) -> void:
	for frame in 4: await process_frame
	check(game.body.get_global_rect().end.x<=root.size.x and game.body.get_global_rect().end.y<=root.size.y,"Panel fits at "+id)
	if shots and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_webp(shots.path_join(id+".webp"),true,.94)==OK,"Screenshot "+id)

func _toggle(title: String) -> void:
	for b in view.inspector.find_children("*","CheckBox",true,false):
		if b.text==title and b.visible:
			b.button_pressed = not b.button_pressed
			return
	check(false,"Check box "+title)

func _edit(field: Control, value: String) -> void:
	field.text = value
	if field is TextEdit: field.text_changed.emit()
	else: field.text_changed.emit(value)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	test_dir = OS.get_temp_dir().path_join("npc-edit-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	maps_path = test_dir.path_join("maps.json")
	items_path = test_dir.path_join("items.json")
	people_path = test_dir.path_join("npcs.json")
	_write(maps_path,{"maps":{"map_grove":Draft.template("Lantern Grove","meadow",true)},
		"links":[{"a":["gion",2580,3192],"b":["map_grove",1008,576]}]})
	var tonic := Items.defaults("consumable")
	tonic.merge({"name":"Orchard Tonic","icon":"Peach","mp":6},true)
	var herb := Items.defaults("material")
	herb.merge({"name":"Wild Ginger","icon":"Ginger","price":4},true)
	_write(items_path,{"item_ginger":herb,"item_tonic":tonic})
	_write(people_path,{})
	game = Editor.instantiate()
	game.paths = [maps_path,items_path,people_path]
	root.add_child(game)
	root.size = Vector2i(1440,860)
	await process_frame
	await click_control(game.tabs[2])
	view = game.docs[2].view
	await _layout("empty")
	check(view.area_id=="gion" and not game.docs[2].dirty,"NPC tab does not create records on open")
	var smith: Vector2 = view.canvas.area.points.gion_16.front
	var placement := NPCs.position_error(view.canvas.area,smith+Vector2(100,44),view.canvas.data,{})
	check(not placement.is_empty(),"Keep NPC footprints off the blacksmith's steps")
	await click_control(game.tabs[0])
	press(game,"Edit NPCs here")
	await _layout("place")
	check(view.area_id=="map_grove","Maps shortcut opens the current map")
	await click_control(view._new)
	await _draw_at(Vector2(408,396))
	check(view.data.is_empty(),"Reject NPC inside a cottage")
	await _draw_at(Vector2(624,552))
	if not check(view.data.size()==1,"Create NPC by clicking ground"):
		finish()
		return
	var key: String = view.current
	var detached := {"maps":{},"links":[]}
	game._switch(0)
	check(not game._validate_save(detached).is_empty(),"Do not orphan a new, unsaved NPC")
	game._switch(2)
	var inspector = view.inspector
	_edit(inspector._name,"Nell")
	_edit(inspector._role,"Herbalist")
	press(inspector,"Dialogue")
	var box = inspector._body.find_children("*","TextEdit",false,false)[0]
	_edit(box,"Follow the scent of wild ginger past the old cherry tree. That's where I gather it for the tonic.")
	press(inspector,"+  Add page")
	await click_control(game.save_button)
	check(game.docs[2].dirty and Store.read(people_path).is_empty(),"Prevent blank dialogue from being saved")
	box = inspector._body.find_children("*","TextEdit",false,false)[1]
	_edit(box,"If you bring me some, I'll show you what it can do.")
	press(inspector,"Shop")
	_toggle("Orchard Tonic")
	_toggle("Wild Ginger")
	await _layout("npc-stock")
	press(inspector,"Quests")
	_toggle("Trouble in the Orchard")
	_toggle("Offer a delivery quest")
	_edit(inspector._body.find_children("*","LineEdit",true,false)[0],"A warming brew")
	_edit(inspector._body.find_children("*","TextEdit",true,false)[0],"Bring me some wild ginger and I'll brew you a tonic.")
	var reward: OptionButton = inspector._body.find_children("*","OptionButton",true,false).back()
	reward.select(2)
	reward.item_selected.emit(2)
	await _layout("npc-quest")
	press(inspector,"Looks")
	await _draw_at(Vector2(624,552),Vector2(600,588))
	check(NPCs.feet(view.data[key])==Vector2(600,588),"Drag the character")
	await tap(KEY_Z,true)
	check(NPCs.feet(view.data[key])==Vector2(624,552),"Undo movement")
	await tap(KEY_Y,true)
	view.canvas.center_at(Vector2(720,528))
	view.canvas.zoom_by(1.45)
	await tap(KEY_S,true)
	var saved := Store.read(people_path)
	if not check(not game.docs[2].dirty and key in saved,"Save all services. "+game.status.text):
		finish()
		return
	check(saved[key].quests==["orchard"] and saved[key].shop.size()==2 and saved[key].delivery.reward=="item_tonic","References use stable keys")
	await _layout("npc-editor")
	press(inspector,"Dialogue")
	await _layout("npc-dialogue")
	root.size = Vector2i(1120,680)
	await _layout("small")
	press(view,"Duplicate")
	await _draw_at(Vector2(852,552))
	check(view.data.size()==2 and view.current!=key,"Duplicate into distinct character")
	press(view,"Delete")
	check(view.data.size()==1,"Remove draft NPC")
	game._do_reload()
	view = game.docs[2].view
	check(view.current==key and view.data[key].dialogue.size()==2,"Reload saved NPC and both lines")
	press(view,"Move")
	view.open_map("town")
	view._relocate(Areas.LINKS.center[2])
	check(view.data[key].area=="map_grove","Keep the arrival from Gion clear")
	view._relocate(Vector2(612,516))
	check(view.data[key].area=="town","Move to a second map")
	game._step(-1)
	check(view.data[key].area=="map_grove","Undo map change")
	game._switch(0)
	check(not game._validate_save(detached).is_empty(),"Do not orphan characters when deleting maps")
	var wall := Store.read(maps_path)
	wall.maps.map_grove.blocks.append([564,540,84,108])
	check(not game._validate_save(wall).is_empty(),"Prevent blocking an NPC by changing map geometry")
	game._switch(1)
	var stock := Store.read(items_path)
	stock.item_ginger.archived = true
	check(not game._validate_save(stock).is_empty(),"Do not archive a required delivery item")
	game.free()
	_write(items_path,{"item_invalid":null})
	game = Editor.instantiate()
	game.paths = [maps_path,items_path,people_path]
	root.add_child(game)
	game._switch(2)
	check("problem" in game.docs[2] and game.test_button.disabled,"Report malformed item data before opening the NPC inspector")
	_write(items_path,{"item_ginger":herb,"item_tonic":tonic})
	game._do_reload()
	check(game._loaded(2) and game.docs[2].view.current==key,"Recover the NPC after fixing item data")
	game.free()
	Items.items = Items.load_items(items_path)
	check(Areas.install_maps(Store.read(maps_path)).is_empty(),"Load saved map into field")
	check(Areas.install_npcs(saved).is_empty(),"Load saved character into field")
	game = Preview.instantiate()
	game.arguments = PackedStringArray(["--npc="+key])
	root.add_child(game)
	await process_frame
	check(game.profile.area=="map_grove" and game.profile.spot==NPCs.landing(saved[key]),"Playtest beside selected character")
	if check(game.modal!=null,"Talk on NPC preview launch"):
		press(game.modal,"Next")
		press(game.modal,"Shop")
		press(game.modal,"4 coins")
		check(game.profile.quantity("item_ginger")==1,"Purchase a created item from the authored NPC")
	finish()
