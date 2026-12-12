extends Node

const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Entry = preload("res://scripts/entry.gd")
const World = preload("res://scripts/world.gd")
const Arena = preload("res://scripts/arena.gd")
const Combat = preload("res://scripts/combat.gd")
var ui := CanvasLayer.new()
var entry: Entry
var profile: Data
var world: World
var hud: Control
var modal: Control
var arena: Arena
var modal_kind := ""
var logs: Array[String] = []
var labels := {}
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var xp_bar: ProgressBar
const Actor = preload("res://scripts/actor.gd")
const Map = preload("res://scripts/minimap.gd")
var map_panel: Panel
var map_view: Map
var chat: LineEdit
var item_key := ""
var item_action: Button
var bag_page := 0
var bag_held := ""
var bag_grid: Control
var page_buttons: Array[Button] = []
var clock := 0.0
var last_saved_spot := Vector2.ZERO

func _ready() -> void:
	add_child(ui)
	to_entry()

func to_entry() -> void:
	close_modal()
	if is_instance_valid(world):
		save()
		world.hide()
		world.freeze(true)
		world.queue_free()
		world = null
	if is_instance_valid(hud):
		hud.queue_free()
		hud = null
	profile = null
	entry = Entry.new()
	ui.add_child(entry)
	entry.enter_world.connect(enter_world)

func enter_world(traveler: Data) -> void:
	if is_instance_valid(entry):
		entry.hide()
		entry.queue_free()
		entry = null
	profile = traveler
	world = World.new()
	world.profile = profile
	add_child(world)
	world.portal.connect(change_area)
	world.encounter.connect(start_battle)
	world.arrived_at_fountain.connect(at_spring)
	world.location_changed.connect(location_changed)
	world.invalid_ground.connect(func(): log_line("Choose open ground."))
	logs.clear()
	make_hud()
	log_line("Walk east to find wild pets. Click the blue door to visit Bluebird." if profile.area == "basement" else "Click the cellar arch to return to Town Basement.")
	log_line("Open your bag [I] and hatch the egg." if profile.egg else "Welcome back, %s." % profile.hero_name)
	last_saved_spot = profile.spot
	refresh()

func change_area() -> void:
	world.freeze(true)
	world.hide()
	world.queue_free()
	hud.hide()
	hud.queue_free()
	profile.area = "village" if profile.area == "basement" else "basement"
	profile.spot = Vector2(240, 620) if profile.area == "village" else Vector2(399, 318)
	enter_world(profile)
	save()

func area_name() -> String:
	return "Town Basement" if profile.area == "basement" else "Bluebird Village"

func make_hud() -> void:
	hud = Control.new()
	hud.size = Vector2(800, 600)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var top := S.plate(hud, Rect2(0, 0, 800, 46), "azure")
	hp_bar = S.bar(top, Rect2(6, 6, 99, 8), 0, 1, Color("#dc343c"))
	mp_bar = S.bar(top, Rect2(6, 18, 99, 8), 0, 1, Color("#2679ee"))
	S.bar(top, Rect2(6, 30, 99, 8), 1, 1, Color("#eaa537"))
	for i in range(3):
		S.label(top, Rect2(106, 1 + i * 12, 24, 16), ["HP", "MP", "FP"][i], 10, S.CREAM, true, true)
	var lv := S.button(top, Rect2(131, 4, 43, 36), "", open_menu.bind("status"))
	S.label(lv, Rect2(1, 0, 41, 36), "LEVEL\nUP", 10, S.GOLD, true, true)
	S.tex(top, Rect2(185, 0, 46, 45), S.texture("sun"))
	var ribbon := S.plate(top, Rect2(230, 3, 308, 26), "amber")
	labels.location = S.label(ribbon, Rect2(6, 0, 296, 25), "", 13, S.CREAM, true, true)
	xp_bar = S.bar(top, Rect2(235, 34, 298, 6), 0, 24, Color("#58c869"))
	for i in range(7):
		var x := 543 + i * 36
		if i in [3, 4, 5]:
			var cell := S.plate(top, Rect2(x, 4, 35, 36), "ruby")
			S.label(cell, Rect2(1, 0, 32, 34), "×", 25, Color("#eda386"), true, true)
			cell.tooltip_text = "Unavailable slot"
		else:
			var key: String = ["dove", "map", "bag", "", "", "", "book"][i]
			S.icon(top, Rect2(x, 4, 35, 36), key, {"dove": "Travelers [Esc]", "map": "Minimap [M]", "bag": "Inventory [I]", "book": "Pets [P]"}[key], dispatch.bind(key))
	map_panel = S.plate(hud, Rect2(1, 48, 176, 180), "azure")
	S.titlebar(map_panel, area_name(), toggle_map)
	map_view = Map.new()
	map_view.world = world
	map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(map_panel, map_view, Rect2(5, 25, 166, 132))
	var base := S.plate(map_panel, Rect2(5, 157, 166, 18), "amber")
	labels.coords = S.label(base, Rect2(1, 0, 164, 18), "", 11, S.CREAM, true)
	labels.log = S.label(hud, Rect2(6, 457, 785, 85), "", 14, Color("#ffeb58"))
	labels.log.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	labels.log.add_theme_constant_override("line_spacing", 0)
	chat = S.dock(hud, dispatch)
	chat.text_submitted.connect(func(v):
		if not v.strip_edges().is_empty():
			log_line(profile.hero_name + ": " + v.strip_edges())
		chat.clear()
		chat.release_focus()
	)

func toggle_map() -> void:
	map_panel.visible = not map_panel.visible

func dispatch(key: String) -> void:
	match key:
		"map": toggle_map()
		"bag", "book": open_menu(key)
		"dove": open_menu("crest")
		"money": open_menu("status")
		"chat": chat.grab_focus()
		"smile": log_line("%s waves." % profile.hero_name)
		"herb", "stone", "egg":
			if modal_kind != "bag":
				open_menu("bag")
			select_item(key)

func log_line(message: String) -> void:
	if logs.is_empty() or logs[-1] != message:
		logs.append(message)
	while logs.size() > 4:
		logs.pop_front()
	if is_instance_valid(hud):
		labels.log.text = "\n".join(logs)

func refresh() -> void:
	for info in [[hp_bar, profile.hp, profile.max_hp()], [mp_bar, profile.mp, profile.max_mp()], [xp_bar, profile.xp, profile.level * 24]]:
		info[0].max_value = info[2]
		info[0].value = info[1]
		info[0].tooltip_text = "%d / %d" % [info[1], info[2]]
	location_changed(world.in_meadow)
	update_coords()

func update_coords() -> void:
	var pos := world.cell(world.hero.position)
	labels.coords.text = "%d , %d" % [pos.x, pos.y]
	map_view.queue_redraw()

func location_changed(_east: bool) -> void:
	labels.location.text = "Bluebird   •   %s   •   Lv. %d" % [area_name(), profile.level]

func save() -> void:
	if profile and profile.save_profile() != OK:
		log_line("Could not save this traveler to disk.")
	elif profile:
		last_saved_spot = profile.spot

func _process(delta: float) -> void:
	if not is_instance_valid(world) or is_instance_valid(arena):
		return
	clock += delta
	if clock > 0.22:
		update_coords()
		clock = 0
		if world.path.is_empty() and profile.spot.distance_to(last_saved_spot) > 2:
			save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and profile and not is_instance_valid(arena):
		save()

func at_spring() -> void:
	profile.rest()
	save()
	log_line("The keeper restored your HP, MP and supplies.")
	refresh()

func open_menu(which: String) -> void:
	if is_instance_valid(arena):
		return
	if is_instance_valid(modal):
		var prior := modal_kind
		close_modal()
		if prior == which:
			return
	world.freeze(true)
	modal_kind = which
	modal = Control.new()
	modal.size = Vector2(800, 600)
	ui.add_child(modal)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	match which:
		"bag": inventory()
		"book": pet_book()
		"crest": travel_menu()
		"status": status_window()

func window(title: String, w: int, h: int) -> Panel:
	var panel := S.plate(modal, Rect2((800 - w) * 0.58, (600 - h) * 0.48, w, h), "azure")
	S.titlebar(panel, title, close_modal)
	return panel

func close_modal() -> void:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal = null
		modal_kind = ""
		bag_held = ""
		if is_instance_valid(world):
			world.freeze(false)

func inventory() -> void:
	var f := Panel.new()
	f.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	S.place(modal, f, Rect2(257, 159, 354, 250))
	S.tex(f, Rect2(0, 0, 354, 250), preload("res://assets/bag_frame.png"))
	var title := Control.new()
	S.place(f, title, Rect2(54, 1, 247, 27))
	S.label(title, Rect2(0, 0, 247, 27), "Item", 16, Color("#fff0d2"), true, true)
	title.mouse_default_cursor_shape = Control.CURSOR_MOVE
	title.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			f.position = (f.position + e.relative).clamp(Vector2.ZERO, Vector2(800, 600) - f.size)
	)
	S.button(f, Rect2(331, 7, 18, 19), "×", close_modal, true)
	var doll := Actor.new()
	f.add_child(doll)
	doll.position = Vector2(68, 141)
	doll.setup(profile.race.to_lower(), 88, profile.dye, profile)
	for i in range(6):
		S.plate(f, Rect2(11 + (i % 2) * 91, 42 + floori(i / 2.0) * 33, 23, 26), "slot")
	S.label(f, Rect2(12, 143, 110, 17), profile.hero_name, 11, S.GOLD, true)
	for i in range(3):
		var y := 163 + 23 * i
		S.label(f, Rect2(14, y, 30, 21), ["HP", "MP", "Lv"][i], 12, S.GOLD)
		var val: String = ["%d / %d" % [profile.hp, profile.max_hp()], "%d / %d" % [profile.mp, profile.max_mp()], str(profile.level)][i]
		S.label(f, Rect2(45, y, 75, 21), val, 12, S.CREAM, true)
	page_buttons.clear()
	for i in range(4):
		page_buttons.append(S.button(f, Rect2(145 + i * 48, 36, 45, 22), ["I", "II", "III", "IV"][i], change_page.bind(i), true))
	bag_grid = Control.new()
	S.place(f, bag_grid, Rect2(140, 60, 200, 129))
	labels.item_note = S.label(f, Rect2(140, 188, 199, 17), "", 11, S.CREAM, true)
	item_action = S.button(f, Rect2(251, 211, 82, 23), "", func(): use_item(item_key), true)
	S.label(f, Rect2(141, 211, 104, 22), "Item   %d / 60" % [int(profile.egg) + int(profile.herbs > 0) + int(profile.stones > 0)], 12, S.GOLD, true, true)
	change_page(bag_page)
	select_item("egg" if profile.egg else "herb")

func change_page(which: int) -> void:
	bag_page = which
	for i in range(4):
		page_buttons[i].disabled = i == bag_page
	refresh_grid()

func refresh_grid() -> void:
	for child in bag_grid.get_children():
		bag_grid.remove_child(child)
		child.queue_free()
	for i in range(15):
		var index := bag_page * 15 + i
		var key: String = profile.bag_slots.find_key(index) if index in profile.bag_slots.values() else ""
		var qty: int = {"egg": int(profile.egg), "herb": profile.herbs, "stone": profile.stones, "": 0}[key]
		if qty == 0:
			key = ""
		var b := S.button(bag_grid, Rect2((i % 5) * 40, floori(i / 5.0) * 42, 40, 41), "", bag_click.bind(index, key))
		b.add_theme_stylebox_override("normal", S.frame("slot"))
		if key.is_empty():
			continue
		S.tex(b, Rect2(5, 4, 30, 31), S.texture(key))
		S.label(b, Rect2(16, 23, 20, 16), str(qty), 11, S.CREAM, true, true)
		b.tooltip_text = "Right-click to use. Left-click to move."
		b.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				use_item(key)
				b.accept_event()
		)

func bag_click(index: int, key: String) -> void:
	if bag_held.is_empty():
		if key.is_empty():
			return
		bag_held = key
		select_item(key)
		return
	var source: int = profile.bag_slots[bag_held]
	var other = profile.bag_slots.find_key(index)
	if other != null:
		profile.bag_slots[other] = source
	profile.bag_slots[bag_held] = index
	bag_held = ""
	save()
	refresh_grid()

func select_item(key: String) -> void:
	item_key = key
	labels.item_note.text = {"egg": "Pet egg · Ready to hatch", "herb": "Field herb · Restores 18 HP", "stone": "Seal stone · Weaken a wild pet first"}[key]
	item_action.text = {"egg": "Hatch", "herb": "Use", "stone": "In battle"}[key]
	item_action.disabled = (key == "egg" and not profile.egg) or (key == "herb" and (profile.herbs == 0 or profile.hp == profile.max_hp())) or key == "stone"

func use_item(key: String) -> void:
	var message := ""
	if key == "egg" and profile.hatch():
		world.refresh_pet()
		message = "A Dew Slime hatched! It will follow you into battle."
	elif key == "herb":
		var n := profile.use_herb()
		if n > 0:
			message = "Recovered %d HP." % n
	if not message.is_empty():
		log_line(message)
		save()
		refresh()
		close_modal()
		open_menu("bag")
		select_item("herb" if key == "egg" else key)

func pet_book() -> void:
	var f := window("Pet Book", 374, 199)
	for i in range(3):
		var key: String = ["slime", "fox", "hare"][i]
		var known := key in profile.roster
		var tile := S.plate(f, Rect2(7 + i * 120, 32, 117, 153), "inset")
		if known:
			var doll := Actor.new()
			tile.add_child(doll)
			doll.position = Vector2(58, 84)
			doll.setup(key, 59)
		S.label(tile, Rect2(3, 88, 111, 23), Data.PETS[key].name if known else "Unrecorded", 13, S.GOLD, true, true)
		S.button(tile, Rect2(8, 115, 101, 28), "Following" if profile.pet == key else "Call", choose_pet.bind(key), true).disabled = not known or profile.pet == key

func choose_pet(key: String) -> void:
	if key not in profile.roster:
		return
	profile.pet = key
	world.refresh_pet()
	save()
	log_line("%s is now your active companion." % Data.PETS[key].name)
	close_modal()
	open_menu("book")

func status_window() -> void:
	var f := window("Character", 274, 209)
	S.label(f, Rect2(10, 29, 254, 30), profile.hero_name + "   Lv. " + str(profile.level), 18, S.GOLD, true, true)
	S.label(f, Rect2(10, 60, 254, 22), profile.race + "   " + profile.job, 13, S.CREAM, true)
	var values := profile.stats()
	for i in range(6):
		S.label(f, Rect2(21 + (i % 2) * 124, 95 + floori(i / 2.0) * 29, 115, 23), "%s     %d" % [["STR", "DEX", "INT", "CHA", "LUK", "CON"][i], values[i]], 14, S.CREAM)

func travel_menu() -> void:
	var f := window("Traveler", 259, 142)
	S.button(f, Rect2(26, 39, 207, 34), "Keep exploring", close_modal)
	S.button(f, Rect2(26, 87, 207, 34), "Save and switch travelers", to_entry, true)

func start_battle(species: String) -> void:
	if is_instance_valid(arena):
		return
	world.freeze(true)
	save()
	world.hide()
	hud.hide()
	arena = Arena.new()
	arena.fight = Combat.new(profile, species)
	ui.add_child(arena)
	arena.finished.connect(return_from_battle)

func return_from_battle() -> void:
	var fight := arena.fight
	if fight.outcome.is_empty():
		return
	var last := fight.outcome
	if last == "Defeated":
		profile.rest()
		var home := Data.START if profile.area == "basement" else Vector2(491, 647)
		profile.spot = home
		world.hero.position = home
		world.ally.position = home + Vector2(-16, 4)
		world.trail.clear()
		world.last_trail = home
		world.camera.position = home
	world.in_meadow = world.hero.position.x > 895
	arena.hide()
	arena.queue_free()
	arena = null
	world.show()
	hud.show()
	world.freeze(false)
	world.refresh_pet()
	refresh()
	save()
	log_line("%s was recorded in the pet book." % Data.PETS[fight.species].name if last == "Sealed" else "%s. You are back in the field." % last)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or not is_instance_valid(world) or is_instance_valid(arena):
		return
	match event.keycode:
		KEY_M: toggle_map()
		KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12:
			dispatch(["bag", "book", "map", "herb", "egg", "chat", "smile", "money"][event.keycode - KEY_F5])
		KEY_I: open_menu("bag")
		KEY_P: open_menu("book")
		KEY_ESCAPE:
			if is_instance_valid(modal):
				close_modal()
			else:
				open_menu("crest")
		_: return
	get_viewport().set_input_as_handled()
