extends HBoxContainer
## Author project items separately from the game's built-in recipes and equipment.
signal changed
signal notice(message: String)

const UI = preload("res://scripts/editor/ui.gd")
const Items = preload("res://scripts/custom_items.gd")
const Profile = preload("res://scripts/profile.gd")
const KINDS = ["material", "consumable", "gear"]
const KIND_HELP = [
	"Stackable goods for collecting and selling.",
	"Restore health, mana or food from the bag.",
	"Equip a model and grant a stat bonus."
]

var data: Dictionary
var saved: Dictionary
var _id := ""
var _search := UI.line("Find by name, type or ID")
var _list := ItemList.new()
var _count := UI.hint("")
var _empty := UI.column(10)
var _body := UI.row(12)
var _name_field: LineEdit
var _identifier: Label
var _title: Label
var _details: Label
var _description: Label
var _portrait: TextureRect
var _icons: ItemList
var _validation: Label

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var side := UI.column(12)
	side.custom_minimum_size.x = 230
	side.add_child(UI.label("Custom items", 21))
	side.add_child(UI.button("+  New item", _select.bind(""), true))
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text): _index())
	side.add_child(_search)
	_empty.alignment = BoxContainer.ALIGNMENT_CENTER
	var badge := _image(56)
	badge.texture = Items.icon("bag")
	_empty.add_child(badge)
	var guide := UI.hint("Pick a starting point to create your first item.")
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.add_child(guide)
	side.add_child(UI.expand(_empty, true))
	_style_list(_list)
	_list.fixed_icon_size = Vector2i(34, 34)
	_list.item_selected.connect(func(index): _select(_list.get_item_metadata(index)))
	side.add_child(UI.expand(_list, true))
	side.add_child(_count)
	add_child(UI.panel(side))
	add_child(UI.expand(_body))
	refresh()

func refresh() -> void:
	if _id not in data:
		_id = "" if data.is_empty() else data.keys().back()
	_select(_id)

func after_save() -> void:
	refresh()

func preview_id() -> String:
	return _id

func _style_list(list: ItemList) -> void:
	list.add_theme_stylebox_override("panel", UI.box(UI.DEEP, UI.EDGE, 6, 6))
	list.add_theme_color_override("font_color", UI.TEXT)
	list.add_theme_color_override("guide_color", Color.TRANSPARENT)
	list.add_theme_constant_override("v_separation", 6)
	list.add_theme_constant_override("icon_margin", 8)
	for state in ["selected", "selected_focus"]:
		list.add_theme_stylebox_override(state, UI.box(Color("193d40"), UI.TEAL, 2, 2))

func _index() -> void:
	_list.clear()
	_empty.visible = data.is_empty()
	_list.visible = not data.is_empty()
	var query := _search.text.strip_edges()
	for id in data:
		var row: Dictionary = data[id]
		var status := "Archived" if row.get("archived", false) else "Gion Store"
		var metadata := "%s   ·   %s\n%s" % [row.kind.capitalize(), status, id]
		if query and not (row.name + " " + metadata).containsn(query): continue
		var label: String = row.name if not row.name.is_empty() else "Untitled"
		if row.get("archived", false): label = "Archived  ·  " + label
		var index := _list.add_item(label, Items.icon(row.icon))
		_list.set_item_metadata(index, id)
		_list.set_item_tooltip(index, label + "\n" + metadata)
		if row.get("archived", false): _list.set_item_custom_fg_color(index, UI.MUTED)
		if id == _id: _list.select(index)
	_list.ensure_current_is_visible()
	_count.text = "%d of %d items" % [_list.item_count, data.size()] if query else "%d items" % data.size()
	if not query and data.size() == 1: _count.text = "1 item"
	if data and not _list.item_count: _count.text = "No matches. Try a shorter name."

func _select(id: String) -> void:
	_id = id
	UI.clear(_body)
	_index()
	if _id.is_empty():
		_starters()
		return
	_form(data[_id])
	_preview()
	_sync()

func _image(width: int) -> TextureRect:
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2.ONE * width
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return image

func _starters() -> void:
	var content := UI.column(14)
	_body.add_child(UI.expand(UI.panel(content, 20)))
	content.add_child(UI.label("Choose a starting point", 23))
	content.add_child(UI.hint("After you save, restart the game to buy your items at Gion Store (#9)."))
	var cards := UI.row(12)
	content.add_child(cards)
	for i in KINDS.size():
		var row := Items.defaults(KINDS[i])
		var card := UI.column(10)
		var image := _image(72)
		image.texture = Items.icon(row.icon)
		card.add_child(image)
		var hint := UI.hint(KIND_HELP[i])
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(UI.expand(hint, true))
		card.add_child(UI.button("New " + row.kind, _create.bind(row)))
		cards.add_child(UI.expand(UI.panel(card, 14, UI.DEEP)))
	var header := UI.row()
	content.add_child(header)
	header.add_child(UI.expand(UI.heading("Copy a built-in item")))
	var templates := ItemList.new()
	_style_list(templates)
	templates.max_columns = 0
	templates.fixed_column_width = 202
	templates.fixed_icon_size = Vector2i(34, 34)
	for row in _templates():
		var i := templates.add_item(row.name, Items.icon(row.icon))
		templates.set_item_metadata(i, row)
		templates.set_item_tooltip(i, "Create a new " + row.kind + " using " + row.name)
	templates.select(0)
	templates.item_activated.connect(func(i): _duplicate(templates.get_item_metadata(i)))
	header.add_child(UI.button("Use selected", func():
		var indices := templates.get_selected_items()
		if indices.size(): _duplicate(templates.get_item_metadata(indices[0]))
		else: notice.emit("Select a built-in item to copy.")
	))
	content.add_child(UI.expand(templates, true))

func _templates() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for name_key in ["Ginger Tea", "Rice Wine", "Fish Fillet"] + Items.ICONS:
		if Profile.Work.find_item(name_key).is_empty(): continue
		var effect := Profile.Work.effect(name_key)
		var item := Items.defaults("material" if effect.is_empty() else "consumable")
		item.name = name_key
		if name_key in Items.ICONS: item.icon = name_key
		if not effect.is_empty():
			for stat in ["hp", "mp", "food"]: item[stat] = effect.get(stat, 0)
		item.price = 2 * Profile.Work.price(name_key)
		result.append(item)
	for key in Profile.GEAR_ITEMS.keys() + Profile.Loot.GEAR.keys():
		var from_loot: bool = key in Profile.Loot.GEAR
		var gear: Dictionary = Profile.Loot.GEAR[key] if from_loot else Profile.GEAR_ITEMS[key]
		var item := Items.defaults("gear")
		item.name = gear.name
		item.template = gear.slot if from_loot else key
		item.icon = key if from_loot else gear.visual
		item.attribute = gear.get("attribute", 5)
		item.bonus = gear.get("bonus", 1)
		if from_loot: item.price = 2 * Profile.Loot.VENDOR_PRICE[gear.rarity]
		result.append(item)
	return result

# Derive a readable save key from the name until the first save. Existing
# characters can keep referring to that key through later renames and archiving.
func _new_key(title: String) -> String:
	return UI.next_id(title, data, "item_", "custom", 48)

func _create(item: Dictionary) -> void:
	_search.clear()
	var key := _new_key(item.name)
	data[key] = item
	_select(key)
	changed.emit()
	_name_field.grab_focus()
	_name_field.select_all()

func _duplicate(item: Dictionary) -> void:
	var copy := item.duplicate(true)
	copy.archived = false
	copy.name = (item.name.left(35).strip_edges() if item.name else "Untitled") + " copy"
	_create(copy)

func _remove() -> void:
	var message := ""
	if _id in saved:
		var archived: bool = not data[_id].get("archived", false)
		data[_id].archived = archived
		message = "Archived. Existing copies stay usable." if archived else "Restored to the store list."
	else:
		data.erase(_id)
	refresh()
	changed.emit()
	if message: notice.emit(message)

func _form(item: Dictionary) -> void:
	var form := UI.column(8)
	_body.add_child(UI.expand(UI.panel(UI.scroll(form), 18)))
	var header := UI.row()
	form.add_child(header)
	header.add_child(UI.expand(UI.label("Item details", 20)))
	header.add_child(UI.button("Duplicate", _duplicate.bind(item)))
	var action := "Restore" if item.get("archived", false) else "Archive"
	var remove := UI.button(action if _id in saved else "Delete", _remove)
	remove.tooltip_text = "Hide or restore stock at Gion Store. Players keep their copies." if _id in saved else "Discard this new item."
	header.add_child(remove)
	_name_field = _text_field(form, "Display name", "name", 40)
	_identifier = UI.label("", 13, UI.MUTED)
	_identifier.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	form.add_child(_identifier)
	_text_field(form, "Description", "description", 160)
	var commerce := UI.row(12)
	form.add_child(commerce)
	var kind := OptionButton.new()
	for id in KINDS: kind.add_item(id.capitalize())
	kind.select(KINDS.find(item.kind))
	kind.item_selected.connect(_change_kind)
	kind.disabled = _id in saved
	kind.tooltip_text = "Duplicate to change a saved item's type."
	_field(commerce, "Type", kind)
	_number(commerce, "Buy price", "price", 1, 9999)
	if item.kind == "consumable":
		var stats := UI.row(12)
		form.add_child(stats)
		_number(stats, "Health", "hp", 0, 999)
		_number(stats, "Mana", "mp", 0, 999)
		_number(stats, "Food", "food", 0, 100)
		form.add_child(UI.hint("Using one item restores these amounts, up to the traveler's limits."))
	elif item.kind == "gear":
		var model := OptionButton.new()
		model.fit_to_longest_item = false
		for key in Profile.GEAR_ITEMS:
			var gear: Dictionary = Profile.GEAR_ITEMS[key]
			model.add_item("%s   ·   %s" % [gear.name, gear.get("job", "Any class")])
		model.select(Profile.GEAR_ITEMS.keys().find(item.template))
		model.item_selected.connect(_change_model)
		model.disabled = _id in saved
		model.tooltip_text = "Duplicate to change a saved item's model."
		_field(form, "Equipment model", model)
		var stats := UI.row(12)
		form.add_child(stats)
		var attribute := OptionButton.new()
		for stat in Profile.ATTRIBUTES: attribute.add_item(stat)
		attribute.select(int(item.attribute))
		attribute.item_selected.connect(func(value): _set_value("attribute", value))
		_field(stats, "Attribute", attribute)
		_number(stats, "Bonus", "bonus", 1, 99)
		form.add_child(UI.hint("The model sets the equipment slot, class and appearance."))
	else:
		form.add_child(UI.hint("Materials stack in groups of %d. Players can sell them to vendors." % Profile.STACK_SIZE))
	_validation = UI.hint("")
	_validation.add_theme_color_override("font_color", UI.RED)
	form.add_child(_validation)
	var availability := UI.column(4)
	availability.add_child(UI.heading("Gion Store   ·   #9"))
	var help := "Save and choose Playtest to try this item. In the store, use Next to see custom stock."
	if item.get("archived", false): help = "Archived items stay in players’ bags. Restore to sell this item again."
	availability.add_child(UI.hint(help))
	form.add_child(UI.panel(availability, 12, UI.DEEP))

func _field(parent: Container, caption: String, control: Control) -> void:
	var column := UI.column(4)
	column.add_child(UI.heading(caption))
	column.add_child(control)
	parent.add_child(UI.expand(column))

func _text_field(parent: Container, caption: String, key: String, limit: int) -> LineEdit:
	var line := UI.line(caption if key == "name" else "Optional inventory text")
	line.max_length = limit
	line.text = data[_id][key]
	line.text_changed.connect(func(value): _set_value(key, value.strip_edges()))
	_field(parent, caption, line)
	return line

func _number(parent: Container, caption: String, key: String, low: int, high: int) -> void:
	var spin := UI.number(data[_id][key],low,high,func(value): _set_value(key,value))
	_field(parent, caption, spin)

func _change_kind(index: int) -> void:
	if _id in saved: return
	var next := Items.defaults(KINDS[index])
	for key in ["name", "description", "price"]:
		next[key] = data[_id][key]
	data[_id] = next
	refresh()
	changed.emit()

func _change_model(index: int) -> void:
	if _id in saved: return
	var key: String = Profile.GEAR_ITEMS.keys()[index]
	var old_icon: String = Profile.GEAR_ITEMS[data[_id].template].visual
	data[_id].template = key
	_set_value("icon", Profile.GEAR_ITEMS[key].visual if data[_id].icon == old_icon else data[_id].icon)

func _set_value(key: String, value: Variant) -> void:
	var row: Dictionary = data[_id]
	row[key] = value
	if key == "name" and _id not in saved:
		data.erase(_id)
		_id = _new_key(value)
		data[_id] = row
	if key in ["icon", "name"]: _index()
	_sync()
	changed.emit()

func _preview() -> void:
	var panel := UI.column(12)
	panel.custom_minimum_size.x = 304
	_body.add_child(UI.panel(panel))
	panel.add_child(UI.heading("Inventory preview"))
	var preview := UI.column(6)
	var row := UI.row(12)
	_portrait = _image(58)
	row.add_child(_portrait)
	var info := UI.column(4)
	_title = UI.label("", 18, UI.GOLD)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_details = UI.hint("")
	_details.add_theme_color_override("font_color", UI.TEAL)
	info.add_child(_title)
	info.add_child(_details)
	row.add_child(UI.expand(info))
	preview.add_child(row)
	_description = UI.hint("")
	preview.add_child(_description)
	panel.add_child(UI.panel(preview, 12, UI.DEEP))
	panel.add_child(UI.heading("Inventory icon"))
	_icons = ItemList.new()
	_style_list(_icons)
	_icons.icon_mode = ItemList.ICON_MODE_TOP
	_icons.fixed_icon_size = Vector2i(36, 36)
	_icons.fixed_column_width = 42
	_icons.max_columns = 0
	for key in Items.ICONS:
		var index := _icons.add_icon_item(Items.icon(key))
		_icons.set_item_tooltip(index, key.capitalize())
	_icons.item_selected.connect(func(i): _set_value("icon", Items.ICONS[i]))
	panel.add_child(UI.expand(_icons, true))

func _sync() -> void:
	var row: Dictionary = data[_id]
	_identifier.text = "ID   " + _id
	_identifier.tooltip_text = "ID, type and model are fixed after saving. Duplicate to change them."
	_title.text = row.name if not row.name.is_empty() else "Untitled"
	_title.tooltip_text = _title.text
	_portrait.texture = Items.icon(row.icon)
	_icons.select(Items.ICONS.find(row.icon))
	_icons.ensure_current_is_visible()
	_details.text = "Material   ·   Stack %d" % Profile.STACK_SIZE
	if row.kind == "gear":
		var model: Dictionary = Profile.GEAR_ITEMS[row.template]
		_details.text = "%s   ·   %s\n+%d %s" % [model.slot.capitalize(), model.get("job", "Any class"), row.bonus, Profile.ATTRIBUTES[int(row.attribute)]]
	elif row.kind == "consumable":
		_details.text = Items.effect(row).get("note", "Consumable")
	var price := "Buy %d   ·   Sell %d" % [row.price, Items.resale(row.price)]
	if row.get("archived", false): price = "Archived   ·   Sell %d" % Items.resale(row.price)
	_description.text = (row.description + "\n\n" if row.description else "") + price + " coins"
	_validation.text = Items.validate({_id: row})
	_validation.visible = not _validation.text.is_empty()
