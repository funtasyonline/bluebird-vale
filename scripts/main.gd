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
	world.encounter.connect(start_battle)
	world.arrived_at_fountain.connect(at_spring)
	world.location_changed.connect(location_changed)
	world.invalid_ground.connect(func(): log_line("Choose open ground."))
	logs.clear()
	make_hud()
	log_line("Walk east into the meadow to encounter wild pets.")
	log_line("Open your bag [I] and hatch the egg." if profile.egg else "Welcome back, %s." % profile.hero_name)
	last_saved_spot = profile.spot
	refresh()

func make_hud() -> void:
	hud = Control.new()
	hud.size = Vector2(1152,768)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var vitals := S.panel(hud,Rect2(18,16,307,121),Color("#233f42f5"))
	S.tex(vitals,Rect2(9,13,73,91),S.texture(profile.race.to_lower())).material = S.dye_material(profile.dye)
	labels.name = S.label(vitals,Rect2(91,5,204,32),"",21,S.GOLD,false,true)
	labels.job = S.label(vitals,Rect2(91,35,206,19),"",13,S.PALE)
	hp_bar = S.bar(vitals,Rect2(125,58,159,13),1,10,Color("#cc6659"))
	mp_bar = S.bar(vitals,Rect2(125,79,159,13),1,10,Color("#70a8c7"))
	xp_bar = S.bar(vitals,Rect2(125,99,159,8),1,24,Color("#cfad53"))
	for row in [["HP",50],["MP",72],["XP",91]]:
		S.label(vitals,Rect2(90,row[1],32,26),row[0],12,S.CREAM)
	var zone := S.panel(hud,Rect2(827,16,306,73),Color("#213c40ed"))
	labels.location = S.label(zone,Rect2(12,4,282,36),"Bluebird Village",22,S.CREAM,true,true)
	labels.coords = S.label(zone,Rect2(10,41,286,22),"",13,S.PALE,true)
	for row in [["bag","Bag","I",127],["book","Pets","P",215],["crest","Travelers","Esc",303]]:
		var slot := S.button(hud,Rect2(1044,row[3],89,75),"",open_menu.bind(row[0]))
		S.tex(slot,Rect2(24,3,42,41),S.texture(row[0]))
		S.label(slot,Rect2(1,44,86,22),row[1],14,S.CREAM,true)
		slot.tooltip_text = "%s [%s]" % [row[1],row[2]]
	var journal := S.panel(hud,Rect2(18,646,668,104),Color("#193338e5"),Color("#a28c64"))
	S.label(journal,Rect2(14,3,638,24),"Field journal",15,S.GOLD)
	labels.log = S.label(journal,Rect2(14,28,640,69),"",14,S.CREAM)
	var hint := S.panel(hud,Rect2(707,690,426,60),Color("#193338ed"))
	labels.hint = S.label(hint,Rect2(8,3,410,52),"",14,S.CREAM,true)
	labels.hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func log_line(message: String) -> void:
	if logs.is_empty() or logs[-1] != message:
		logs.append(message)
	while logs.size() > 3:
		logs.pop_front()
	if is_instance_valid(hud):
		labels.log.text = "\n".join(logs)

func refresh() -> void:
	labels.name.text = profile.hero_name
	labels.job.text = "Lv. %d   ·   %s" % [profile.level,profile.job]
	for info in [[hp_bar,profile.hp,profile.max_hp()],[mp_bar,profile.mp,profile.max_mp()],[xp_bar,profile.xp,profile.level*24]]:
		info[0].max_value = info[2]
		info[0].value = info[1]
		info[0].tooltip_text = "%d / %d" % [info[1],info[2]]
	labels.hint.text = "Open your bag [I] to hatch your first companion." if profile.egg else "Left-click to walk   ·   Click a wild pet to battle"
	location_changed(world.hero.position.x > 895)
	update_coords()

func update_coords() -> void:
	var pos := world.cell(world.hero.position)
	labels.coords.text = "Bluebird channel   ·   %d, %d" % [pos.x,pos.y]

func location_changed(meadow: bool) -> void:
	labels.location.text = "Eastern Meadow" if meadow else "Bluebird Village"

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
	log_line("The fountain restored HP and MP and replenished your supplies.")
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
	modal.size = Vector2(1152,768)
	ui.add_child(modal)
	S.shade(modal,0.26,true)
	match which:
		"bag": inventory()
		"book": pet_book()
		"crest": travel_menu()

func window(title: String, height: int) -> Panel:
	var panel := S.panel(modal,Rect2(272,(768-height)/2.0,608,height))
	S.label(panel,Rect2(26,13,500,48),title,32,S.GOLD,false,true)
	S.button(panel,Rect2(535,18,48,38),"×",close_modal)
	return panel

func close_modal() -> void:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal = null
		modal_kind = ""
		if is_instance_valid(world):
			world.freeze(false)

func inventory() -> void:
	var panel := window("Travel bag",400)
	var items := [["egg","Pet egg",1 if profile.egg else 0],["herb","Field herb",profile.herbs],["stone","Seal stone",profile.stones]]
	for i in range(3):
		var item: Array = items[i]
		var tile := S.panel(panel,Rect2(25+i*187,80,177,209),S.DEEP)
		S.tex(tile,Rect2(45,16,87,87),S.texture(item[0]))
		S.label(tile,Rect2(3,105,171,33),item[1],19,S.CREAM,true,true)
		S.label(tile,Rect2(5,139,167,23),"Quantity   %d" % item[2],14,S.PALE,true)
		var b := S.button(tile,Rect2(15,169,147,31),["Hatch","Use","In battle"][i],use_item.bind(item[0]))
		b.disabled = item[2] <= 0 or i == 2 or (i == 1 and profile.hp >= profile.max_hp())
	labels.item_note = S.label(panel,Rect2(29,310,549,63),"Herbs restore 18 HP. Use seal stones in battle when a wild pet reaches half HP. The village fountain refreshes supplies.",16,S.PALE)
	labels.item_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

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
		labels.item_note.text = message

func pet_book() -> void:
	var panel := window("Pet book",412)
	S.label(panel,Rect2(26,64,554,28),"Recorded companions    %d / 3" % profile.roster.size(),15,S.PALE)
	var ids := ["slime","fox","hare"]
	for i in range(3):
		var key: String = ids[i]
		var known := key in profile.roster
		var tile := S.panel(panel,Rect2(25+i*187,112,177,225),S.DEEP)
		var t := S.tex(tile,Rect2(34,11,108,104),S.texture(key))
		if not known:
			t.modulate = Color(0.15,0.22,0.22,0.7)
		S.label(tile,Rect2(4,119,169,30),Data.PETS[key].name if known else "Unrecorded",18,S.CREAM,true,true)
		S.label(tile,Rect2(2,150,173,24),Data.PETS[key].element if known else "?",14,S.PALE,true)
		var b := S.button(tile,Rect2(14,184,149,30),"Following" if profile.pet==key else "Call companion",choose_pet.bind(key))
		b.disabled = not known or profile.pet==key
	S.label(panel,Rect2(27,353,554,39),"One companion follows you and acts each round.",16,S.PALE,true)

func choose_pet(key: String) -> void:
	if key not in profile.roster:
		return
	profile.pet = key
	world.refresh_pet()
	save()
	log_line("%s is now your active companion." % Data.PETS[key].name)
	close_modal()
	open_menu("book")

func travel_menu() -> void:
	var panel := window("Traveler menu",273)
	S.label(panel,Rect2(25,72,556,60),"Return to traveler selection to try another race or apprenticeship. Your current traveler is saved.",16,S.PALE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	S.button(panel,Rect2(27,168,233,50),"Keep exploring",close_modal)
	S.button(panel,Rect2(277,168,303,50),"Save and switch travelers",to_entry,true)

func start_battle(species: String) -> void:
	if is_instance_valid(arena):
		return
	world.freeze(true)
	save()
	world.hide()
	hud.hide()
	arena = Arena.new()
	arena.fight = Combat.new(profile,species)
	ui.add_child(arena)
	arena.finished.connect(return_from_battle)

func return_from_battle() -> void:
	var fight := arena.fight
	if fight.outcome.is_empty():
		return
	var last := fight.outcome
	if last == "Defeated":
		profile.rest()
		profile.spot = Data.START
		world.hero.position = Data.START
		world.ally.position = Data.START + Vector2(-16,4)
		world.trail.clear()
		world.last_trail = Data.START
		world.camera.position = Data.START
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
		KEY_I: open_menu("bag")
		KEY_P: open_menu("book")
		KEY_ESCAPE:
			if is_instance_valid(modal):
				close_modal()
			else:
				open_menu("crest")
		_: return
	get_viewport().set_input_as_handled()

