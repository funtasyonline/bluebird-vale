extends Control
## Independent field windows. Empty space belongs to the field, each panel
## and its children stop clicks before they can reach the walk controls.
signal changed(message: String)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {"bag":"Inventory", "status":"Attributes", "work":"Work Skills",
	"book":"Pet List", "collection":"Pet Collection"}
const SPECIES = ["slime", "fox", "hare"]
const WEAPON_ICONS = {
	"Soldier":preload("res://assets/gear/oak.svg"),
	"Diviner":preload("res://assets/gear/willow.svg"),
	"Journeyman":preload("res://assets/gear/trail.svg")
}
const ARMOUR = preload("res://assets/gear/armour.svg")
const RING = preload("res://assets/gear/ring.svg")
const PAGE_SIZE = 15
var profile: Data
var windows := {}
var item_key := ""
var bag_held := ""
var bag_page := 0
var bag_grid: Control
var item_action: Button
var page_buttons: Array[Button] = []
var _gear_buttons := {}
var increases: Array[Button] = []
var _item_name: Label
var _item_note: Label
var _cell := 44

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_resize)
	_resize()

func _resize() -> void:
	var old_width := size.x
	size = get_viewport_rect().size
	_cell = 44 if size.x < 940 else 50
	for key in windows:
		var f: Panel = windows[key]
		if key == "bag":
			f.position.x += size.x - old_width + f.size.x - _bag_size().x
			f.size = _bag_size()
			_render(key)
		f.position = f.position.clamp(Vector2.ZERO, size - f.size)

func _bag_size() -> Vector2:
	return Vector2(5 * _cell + 26, 251 + 3 * _cell)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventMouseButton or not event.pressed:
		return
	for i in range(get_child_count() - 1, -1, -1):
		var f := get_child(i) as Panel
		if f.get_global_rect().has_point(event.position):
			f.move_to_front()
			return

func toggle(which: String) -> void:
	if which not in TITLES:
		return
	if windows.has(which):
		_close(which)
		return
	var bounds := Rect2(8, 212, 246, 246)
	if which == "bag":
		bounds.size = _bag_size()
		bounds.position = Vector2(size.x - bounds.size.x - 8, 82)
		if profile.egg:
			item_key = "egg"
			bag_page = floori(profile.bag_slots.egg / float(PAGE_SIZE))
	else:
		for key in windows.keys():
			if key != "bag":
				bounds.position = windows[key].position
				_close(key)
	windows[which] = S.plate(self, bounds, "azure")
	_render(which)

func _close(which: String) -> void:
	if not windows.has(which):
		return
	var f: Panel = windows[which]
	windows.erase(which)
	f.hide()
	remove_child(f)
	f.queue_free()
	if which == "bag":
		bag_held = ""
		item_key = ""

func close_top() -> bool:
	if windows.is_empty():
		return false
	_close(windows.find_key(get_child(-1)))
	return true

func close_all() -> void:
	for key in windows.keys():
		_close(key)

func refresh() -> void:
	for key in windows:
		_render(key)

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _tab(f: Panel, r: Rect2, text: String, callback: Callable) -> Button:
	var b := S.button(f, r, text, callback)
	b.add_theme_stylebox_override("disabled", S.frame("amber"))
	b.add_theme_color_override("font_disabled_color", S.CREAM)
	return b

func _render(key: String) -> void:
	var f: Panel = windows[key]
	_clear(f)
	var caption: String = TITLES[key]
	if key == "bag":
		var count := 0
		for item in profile.bag_slots:
			count += int(profile.quantity(item) > 0)
		caption += "   ·   %d / %d" % [count, Data.BAG_SIZE]
	elif key == "status":
		f.size.y = 278
	elif key == "book":
		f.size.y = 246 if profile.roster.is_empty() else 63 + 61 * profile.roster.size()
	f.position = f.position.clamp(Vector2.ZERO, size - f.size)
	S.titlebar(f, caption, _close.bind(key))
	if key == "bag":
		_inventory(f)
		return
	var x := 8
	for tab in [["status","Status",53], ["work","Work",48], ["book","Pets",45], ["collection","Collection",78]]:
		var b := _tab(f, Rect2(x,28,tab[2],24), tab[1], toggle.bind(tab[0]))
		b.disabled = key == tab[0]
		b.tooltip_text = TITLES[tab[0]]
		x += int(tab[2]) + 2
	match key:
		"status": _status(f)
		"work": _empty(f, "book", "No work skills learned", "Professions are unavailable.")
		"book": _pet_list(f)
		"collection": _collection(f)

func _status(f: Panel) -> void:
	var above := S.plate(f, Rect2(8,57,230,91), "inset")
	S.label(above, Rect2(4,2,222,21), "%s   Lv. %d" % [profile.hero_name, profile.level], 15, S.GOLD, true, true).clip_text = true
	S.label(above, Rect2(4,23,222,20), profile.race + "  •  " + profile.job, 13, S.CREAM, true)
	S.label(above, Rect2(6,44,218,19), "HP   %d/%d     MP   %d/%d" % [profile.hp, profile.max_hp(), profile.mp, profile.max_mp()], 13, S.CREAM, true)
	S.label(above, Rect2(6,64,218,19), "XP   %d / %d" % [profile.xp, profile.level * 24], 13, S.GOLD, true)
	var attrs := profile.stats()
	var points := profile.remaining_points()
	S.label(f,Rect2(6,149,234,24),"%d points available" % points,13,S.GOLD,true,true)
	increases.clear()
	for i in range(6):
		var row := S.plate(f, Rect2(8 + i % 2 * 116,175 + floori(i / 2.0) * 31,114,30), "slot")
		S.label(row, Rect2(6,1,38,27), Data.ATTRIBUTES[i], 12, S.CREAM)
		S.label(row, Rect2(44,1,39,27), str(attrs[i]), 14, S.GOLD, true, true)
		var b := S.button(row, Rect2(84,3,26,24), "+", _increase.bind(i),true)
		b.tooltip_text = ["Strength · physical attack","Dexterity · defense and Feint","Intelligence · mana and Fire Bolt","Charisma · companion damage","Luck · run chance and rewards","Constitution · maximum HP"][i]
		b.accessibility_name = "Raise "+Data.ATTRIBUTES[i]
		b.disabled = points<=0
		increases.append(b)

func _increase(index: int) -> void:
	if not profile.raise_attribute(index):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("%s +1   ·   %d points remaining" % [Data.ATTRIBUTES[index],profile.remaining_points()])

func _empty(f: Panel, icon: String, headline: String, sub: String) -> void:
	var p := S.plate(f, Rect2(8,57,230,181), "inset")
	S.tex(p, Rect2(86,26,58,58), S.texture(icon))
	S.label(p, Rect2(5,90,220,24), headline, 15, S.GOLD, true, true)
	S.label(p, Rect2(5,116,220,22), sub, 12, S.CREAM, true)

func _portrait(parent: Node, p: Vector2, species: String, known: bool) -> void:
	var actor := Actor.new()
	parent.add_child(actor)
	actor.position = p + (Vector2(5,0) if species == "fox" else Vector2.ZERO)
	actor.preview = known
	actor.setup(species, {"slime":31,"fox":36,"hare":44}[species])
	if not known:
		actor.modulate = Color("#050b1a")
		actor.set_process(false)

func _pet_list(f: Panel) -> void:
	if profile.roster.is_empty():
		_empty(f, "egg", "No companions yet", "Hatch a Beast Egg to meet one.")
		return
	for i in range(profile.roster.size()):
		var id := profile.roster[i]
		var info: Dictionary = Data.PETS[id]
		var active := profile.pet == id
		var row := S.plate(f, Rect2(8,57 + i * 61,230,59), "inset" if active else "slot")
		_portrait(row, Vector2(27,50), id, true)
		S.label(row, Rect2(60,6,162,23), info.name, 15, S.GOLD, false, true)
		S.label(row, Rect2(60,29,75,21), info.element, 12, S.CREAM)
		row.tooltip_text = "%s • Power %d" % [info.name,info.power]
		S.button(row, Rect2(139,25,85,27), "Following" if active else "Call", choose_pet.bind(id), true).disabled = active

func _collection(f: Panel) -> void:
	for i in range(SPECIES.size()):
		var id: String = SPECIES[i]
		var known := id in profile.roster
		var row := S.plate(f, Rect2(8,57 + i * 61,230,59), "slot")
		_portrait(row, Vector2(28,50), id, known)
		S.label(row, Rect2(57,7,40,22), "#%02d" % (i+1), 12, S.GOLD, true, true)
		S.label(row, Rect2(99,7,127,22), Data.PETS[id].name if known else "Unknown", 14, S.CREAM, false, true)
		var note := "Undiscovered"
		if known:
			note = "%s  •  Power %d" % [Data.PETS[id].element, Data.PETS[id].power]
		S.label(row, Rect2(64,30,158,20), note, 12, S.CREAM)

func choose_pet(id: String) -> void:
	if not profile.choose_pet(id):
		changed.emit(profile.error_message)
		return
	refresh()
	changed.emit("%s is following you." % Data.PETS[id].name)

func item_icon(id: String) -> Texture2D:
	match id:
		"weapon": return WEAPON_ICONS[profile.job]
		"armour": return ARMOUR
		"ring": return RING
		"egg", "herb", "stone": return S.texture(id)
	return S.texture("bag")

func _inventory(f: Panel) -> void:
	var w := f.size.x
	var sheet := S.plate(f, Rect2(10,29,w-20,115), "inset")
	var doll := Actor.new()
	sheet.add_child(doll)
	doll.position = Vector2(49,102)
	doll.preview = true
	doll.facing = 0
	doll.setup(profile.race.to_lower(), 80 if profile.race == "Dwarf" else 91, profile.dye, profile)
	var right := w-114
	S.label(sheet, Rect2(90,4,right,21), profile.hero_name, 14, S.GOLD, true, true).clip_text = true
	S.label(sheet, Rect2(90,24,right,19), "%s   Lv. %d" % [profile.job, profile.level], 12, S.CREAM, true)
	S.label(sheet, Rect2(90,43,right,19), "HP %d/%d   MP %d/%d" % [profile.hp,profile.max_hp(),profile.mp,profile.max_mp()], 11, S.CREAM, true)
	_gear_buttons.clear()
	for i in range(Data.GEAR.size()):
		var id: String = Data.GEAR[i]
		var equipped := profile.equipment.has(id)
		var b := S.button(sheet, Rect2(90+(right-128)*0.5+i*44,66,40,41), "", select_item.bind(id))
		b.add_theme_stylebox_override("normal", S.frame("slot"))
		S.tex(b, Rect2(4,4,32,32), item_icon(id)).modulate.a = 1.0 if equipped else 0.26
		if equipped:
			_gear_buttons[id] = b
			_bind_use(b, id)
		else:
			b.tooltip_text = "Empty %s slot" % id
			b.disabled = true
	page_buttons.clear()
	for i in range(4):
		var step := (w-24)/4.0
		page_buttons.append(_tab(f, Rect2(13+i*step,149,step-2,24), ["I","II","III","IV"][i], change_page.bind(i)))
	bag_grid = Control.new()
	S.place(f, bag_grid, Rect2(13,178,5*_cell,3*_cell))
	var details := S.plate(f, Rect2(10,f.size.y-68,w-20,58), "inset")
	_item_name = S.label(details, Rect2(8,5,w-112,24), "", 14, S.GOLD, false, true)
	_item_note = S.label(details, Rect2(8,29,w-36,23), "", 12, S.CREAM)
	item_action = S.button(details, Rect2(w-108,5,80,25), "", func(): use_item(item_key), true)
	for i in range(4):
		page_buttons[i].disabled = i == bag_page
	select_item(item_key)

func _bind_use(b: Button, id: String) -> void:
	b.tooltip_text = profile.item_name(id) + "\n" + profile.item_note(id)
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			b.accept_event()
			use_item(id)
	)

func change_page(which: int) -> void:
	if not windows.has("bag") or which not in range(4):
		return
	bag_page = which
	for i in range(4):
		page_buttons[i].disabled = i == which
	_refresh_grid()

func _refresh_grid() -> void:
	_clear(bag_grid)
	for i in range(PAGE_SIZE):
		var index := bag_page * PAGE_SIZE + i
		var id: String = profile.bag_slots.find_key(index) if index in profile.bag_slots.values() else ""
		var count := profile.quantity(id)
		if count == 0:
			id = ""
		var bounds := Rect2(i % 5 * _cell, floori(i / 5.0) * _cell, _cell - 1, _cell - 1)
		var b := S.button(bag_grid, bounds, "", bag_click.bind(index, id))
		b.accessibility_name = profile.item_name(id) if id != "" else "Empty slot %d" % (index + 1)
		b.add_theme_stylebox_override("normal", S.frame("amber" if id != "" and id == item_key else "slot"))
		if id.is_empty():
			if bag_held.is_empty():
				b.add_theme_stylebox_override("hover", S.frame("slot"))
			continue
		S.tex(b, Rect2(4,4,_cell-9,_cell-9), item_icon(id))
		if count > 1:
			S.label(b, Rect2(_cell-27,_cell-22,23,19), str(count), 12, S.CREAM, true, true)
		_bind_use(b, id)

func show_item(id: String) -> void:
	if not windows.has("bag"):
		toggle("bag")
	windows.bag.move_to_front()
	bag_held = ""
	if profile.bag_slots.has(id):
		change_page(floori(profile.bag_slots[id] / float(PAGE_SIZE)))
	select_item(id)

func bag_click(index: int, key: String) -> void:
	if bag_held.is_empty():
		if not key.is_empty():
			bag_held = key
			select_item(key)
		return
	if not profile.move_item(bag_held, index):
		changed.emit(profile.error_message)
	else:
		changed.emit("")
	bag_held = ""
	select_item(item_key)

func select_item(id: String) -> void:
	if not windows.has("bag"):
		return
	item_key = id
	if profile.equipment.has(id):
		bag_held = ""
	for gear in _gear_buttons:
		_gear_buttons[gear].add_theme_stylebox_override("normal", S.frame("amber" if gear == id else "slot"))
	_refresh_grid()
	if id.is_empty():
		_item_name.text = "Select an item"
		_item_note.text = "Click to move  •  Right-click to use"
		item_action.hide()
		return
	_item_name.text = profile.item_name(id)
	var note := profile.item_note(id)
	if bag_held == id:
		note += "  •  Pick a slot"
	_item_note.text = note
	item_action.show()
	item_action.disabled = false
	if profile.quantity(id) == 0:
		item_action.text = "None"
		item_action.disabled = true
	elif id in Data.GEAR:
		item_action.text = "Unequip" if profile.equipment.has(id) else "Equip"
	elif id == "egg":
		item_action.text = "Hatch"
	elif id == "herb":
		item_action.text = "Use"
		item_action.disabled = profile.hp >= profile.max_hp()
	else:
		item_action.text = "In battle"
		item_action.disabled = true

func use_item(id: String) -> void:
	if not windows.has("bag"):
		return
	var ok := false
	var message := ""
	bag_held = ""
	if id == "egg":
		ok = profile.hatch()
		if ok:
			message = "%s hatched and is following you!" % Data.PETS[profile.hatched_species].name
			if not windows.has("book") and not windows.has("collection"):
				toggle("book")
	elif id == "herb":
		var before := profile.hp
		ok = profile.field_herb()
		message = "Recovered %d HP." % (profile.hp - before)
	elif id in Data.GEAR:
		if profile.equipment.has(id):
			ok = profile.unequip(id)
			if ok:
				bag_page = floori(profile.bag_slots[id] / float(PAGE_SIZE))
			message = "Unequipped %s." % profile.item_name(id)
		else:
			ok = profile.equip(id)
			message = "Equipped %s." % profile.item_name(id)
	else:
		select_item(id)
		return
	item_key = id if profile.quantity(id) > 0 else ""
	refresh()
	changed.emit(message if ok else profile.error_message)
