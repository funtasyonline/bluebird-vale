extends VBoxContainer
## Edit the selected NPC in place. The map editor owns placement and history.
signal changed

const UI = preload("res://scripts/editor/ui.gd")
const Actor = preload("res://scripts/actor.gd")
const Items = preload("res://scripts/custom_items.gd")
const Quests = preload("res://scripts/quests.gd")
const TABS := ["Looks", "Dialogue", "Quests", "Shop"]
const RACES := ["human", "elf", "dwarf"]
const PERSONAS := ["resident", "merchant", "guide", "keeper", "head"]
const DYES := ["Blue", "Green", "Red"]

var _row: Dictionary
var _items: Dictionary
var _active: Array
var _tab := "Looks"
var _tabs := UI.row(4)
var _identity := UI.row(12)
var _portrait := Actor.new()
var _name := UI.line("Name")
var _role := UI.line("e.g. Innkeeper")
var _body := UI.column(10)
var _scroll := UI.scroll(_body)

func _ready() -> void:
	add_theme_constant_override("separation",12)
	add_child(_identity)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(92,106)
	stage.clip_contents = true
	_identity.add_child(UI.panel(stage,4,UI.DEEP))
	stage.add_child(_portrait)
	_portrait.position = Vector2(46,98)
	_portrait.preview = true
	_portrait.facing = 0
	var fields := UI.column(4)
	_identity.add_child(UI.expand(fields))
	fields.add_child(UI.heading("Name"))
	fields.add_child(_name)
	fields.add_child(UI.heading("Role"))
	fields.add_child(_role)
	_name.max_length = 24
	_role.max_length = 24
	_name.text_changed.connect(func(value): _set_field("name",value.strip_edges()))
	_role.text_changed.connect(func(value): _set_field("role",value.strip_edges()))
	add_child(_tabs)
	for tab in TABS:
		var button := UI.button(tab,_show_tab.bind(tab))
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size",14)
		_tabs.add_child(UI.expand(button))
	add_child(_scroll)
	edit({}, {})

func edit(row: Dictionary, items: Dictionary) -> void:
	_row = row
	_items = items
	_active = items.keys().filter(func(key): return not items[key].get("archived",false))
	_identity.visible = not row.is_empty()
	_tabs.visible = _identity.visible
	if row.is_empty():
		UI.clear(_body)
		_body.add_child(UI.label("NPC details",20))
		_body.add_child(UI.hint("Select an NPC or create one to edit their appearance, dialogue, quests and shop."))
		return
	_name.text = row.name
	_role.text = row.role
	_preview()
	_show_tab(_tab)

func focus_name() -> void:
	_name.grab_focus()
	_name.select_all()

func _set_field(key: String, value: Variant) -> void:
	_row[key] = value
	changed.emit()

func _preview() -> void:
	_portrait.persona = _row.persona
	_portrait.setup(_row.race,92,int(_row.dye))

func _show_tab(tab: String) -> void:
	_tab = tab
	for button in _tabs.get_children():
		button.set_pressed_no_signal(button.text == tab)
	UI.clear(_body)
	_scroll.scroll_vertical = 0
	match tab:
		"Looks": _looks()
		"Dialogue": _dialogue()
		"Quests": _quests()
		"Shop": _shop()

func _field(parent: Container, caption: String, control: Control) -> void:
	var column := UI.column(4)
	column.add_child(UI.heading(caption))
	column.add_child(control)
	parent.add_child(UI.expand(column))

func _appearance(key: String, options: Array) -> OptionButton:
	var choice := OptionButton.new()
	for value in options: choice.add_item(value.capitalize())
	choice.select(options.find(_row[key]))
	choice.item_selected.connect(func(i):
		_set_field(key,options[i])
		_preview()
		_show_tab("Looks"))
	return choice

func _looks() -> void:
	var appearance := UI.row()
	_body.add_child(appearance)
	_field(appearance,"Race",_appearance("race",RACES))
	_field(appearance,"Outfit",_appearance("persona",PERSONAS))
	# Figure fixes the coat color for some roles, regardless of the dye.
	var tintable: bool = _row.persona=="merchant" or (_row.persona=="resident" and _row.race!="human")
	_body.add_child(UI.heading("Coat dye"))
	var swatches := UI.row(6)
	_body.add_child(swatches)
	for i in DYES.size():
		var b := UI.button(DYES[i],_dye.bind(i))
		b.disabled = not tintable
		b.toggle_mode = true
		b.set_pressed_no_signal(tintable and int(_row.dye)==i)
		b.add_theme_color_override("font_pressed_color",UI.TEXT)
		b.add_theme_color_override("font_hover_pressed_color",UI.TEXT)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var color: Color = Actor.SUITS[i]
			var style := UI.box(color,UI.GOLD if "pressed" in state else color.lightened(.35))
			if "pressed" in state: style.set_border_width_all(2)
			b.add_theme_stylebox_override(state,style)
		swatches.add_child(UI.expand(b))
	if not tintable:
		_body.add_child(UI.hint("This outfit has a fixed color. Merchants and elf or dwarf residents can wear a dyed coat."))
	_body.add_child(HSeparator.new())
	_body.add_child(UI.heading("Greeting"))
	var greeting := UI.hint(_row.dialogue[0])
	greeting.add_theme_color_override("font_color",UI.TEXT)
	_body.add_child(UI.panel(greeting,12,UI.DEEP))
	var count: int = _row.quests.size() + int(not _row.delivery.is_empty())
	var stock: int = _row.shop.filter(func(id): return id in _active).size()
	_body.add_child(UI.hint("Pages  %d   ·   Quests  %d   ·   In stock  %d" % [_row.dialogue.size(),count,stock]))

func _dye(i: int) -> void:
	_set_field("dye",i)
	_preview()
	_show_tab("Looks")

func _text_area(title: String, source: Variant, key: Variant, limit: int, height: int) -> TextEdit:
	var header := UI.row()
	header.add_child(UI.expand(UI.heading(title)))
	var length := UI.label("",13)
	header.add_child(length)
	_body.add_child(header)
	var edit_box := TextEdit.new()
	edit_box.custom_minimum_size.y = height
	edit_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit_box.placeholder_text = "Write the NPC’s words here."
	edit_box.text = source[key]
	_body.add_child(edit_box)
	var update := func():
		var n := edit_box.text.strip_edges().length()
		length.text = "%d / %d" % [n,limit]
		length.add_theme_color_override("font_color",UI.RED if n==0 or n>limit else UI.MUTED)
	update.call()
	edit_box.text_changed.connect(func():
		update.call()
		source[key] = edit_box.text.strip_edges()
		changed.emit())
	return edit_box

func _dialogue() -> void:
	var pages: Array = _row.dialogue
	var add := UI.button("+  Add page",_add_page,true)
	add.disabled = pages.size()>=8
	var header := UI.row()
	header.add_child(UI.expand(UI.label("Dialogue",18)))
	header.add_child(add)
	_body.add_child(header)
	_body.add_child(UI.hint("Players read these pages in order. Add up to eight pages."))
	for i in pages.size():
		_text_area("Page %d" % (i+1),pages,i,220,113)
		if pages.size() == 1: continue
		var controls := UI.row(6)
		_body.add_child(controls)
		var earlier := UI.button("Earlier",_move_page.bind(i,-1))
		var later := UI.button("Later",_move_page.bind(i,1))
		earlier.disabled = i == 0
		later.disabled = i == pages.size()-1
		controls.add_child(UI.expand(earlier))
		controls.add_child(UI.expand(later))
		controls.add_child(UI.expand(UI.button("Remove",_move_page.bind(i,0))))

func _add_page() -> void:
	_row.dialogue.append("")
	_refresh_pages(_row.dialogue.size()-1)

func _move_page(index: int, delta: int) -> void:
	var pages: Array = _row.dialogue
	var text: String = pages.pop_at(index)
	if delta: pages.insert(index+delta,text)
	_refresh_pages(mini(index+delta,pages.size()-1))

func _refresh_pages(index: int) -> void:
	changed.emit()
	_show_tab("Dialogue")
	var fields := _body.find_children("*","TextEdit",false,false)
	# Wait for the scroll container to measure each new page.
	var page: TextEdit = fields[index]
	await get_tree().process_frame
	if is_instance_valid(page) and page.is_visible_in_tree():
		page.grab_focus()
		_scroll.ensure_control_visible(page)

func _checkbox(label: String, list: Array, key: String) -> CheckBox:
	var check := CheckBox.new()
	check.text = label
	check.clip_text = true
	check.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	check.custom_minimum_size.y = 34
	check.button_pressed = key in list
	check.toggled.connect(func(enabled):
		if enabled: list.append(key)
		else: list.erase(key)
		changed.emit())
	return check

func _shop() -> void:
	_body.add_child(UI.label("Shop stock",18))
	var ids := _active.duplicate()
	for id in _row.shop:
		if id not in ids: ids.append(id)
	if not ids:
		_body.add_child(UI.hint("Save an item in Items, then return here to stock this shop."))
		return
	_body.add_child(UI.hint("Choose what this NPC sells. Change prices in Items. Clear every check to close the shop."))
	var filter := UI.line("Search items")
	filter.clear_button_enabled = true
	_body.add_child(filter)
	var stock := UI.column(6)
	_body.add_child(stock)
	for id in ids:
		var item: Dictionary = _items.get(id,{})
		var line := UI.row(4)
		stock.add_child(line)
		var check := _checkbox(item.get("name",id),_row.shop,id)
		check.tooltip_text = check.text + "\n" + id
		if item:
			check.icon = Items.icon(item.icon)
			check.expand_icon = true
			check.add_theme_constant_override("icon_max_width",29)
		check.custom_minimum_size.y = 40
		line.add_child(UI.expand(check))
		if id in _active:
			line.add_child(UI.label("%d coins" % item.price,14,UI.GOLD))
		else:
			line.add_child(UI.label("Archived" if item else "Missing",14,UI.RED))
			check.toggled.connect(func(on): check.disabled = not on)
	var no_matches := UI.hint("No matches. Try a shorter name.")
	no_matches.hide()
	_body.add_child(no_matches)
	filter.text_changed.connect(func(query: String):
		var found := false
		for line in stock.get_children():
			line.visible = query.is_empty() or line.get_child(0).tooltip_text.containsn(query)
			found = found or line.visible
		no_matches.visible = not found)

func _quests() -> void:
	var toggle := CheckBox.new()
	toggle.text = "Offer a delivery quest"
	toggle.button_pressed = not _row.delivery.is_empty()
	toggle.disabled = not toggle.button_pressed and _active.is_empty()
	toggle.toggled.connect(_toggle_delivery)
	_body.add_child(toggle)
	if toggle.button_pressed: _delivery()
	elif toggle.disabled: _body.add_child(UI.hint("Save an item in Items to create a delivery quest."))
	_body.add_child(HSeparator.new())
	_body.add_child(UI.heading("Gion quests"))
	_body.add_child(UI.hint("Also offer these quests here. The original requirements and progress still apply."))
	for key in Quests.JOBS:
		var job: Dictionary = Quests.JOBS[key]
		var check := _checkbox(job.title,_row.quests,key)
		check.tooltip_text = job.description
		for required in job.get("requires",[]):
			check.tooltip_text += "\nComplete " + Quests.JOBS[required].title
		_body.add_child(check)

func _toggle_delivery(on: bool) -> void:
	var delivery := {}
	if on:
		delivery = {"title":"A small favor","description":"Bring me the supplies listed below.",
			"item":_active.front(),"count":1,"xp":10,"coins":15,"reward":""}
	_set_field("delivery",delivery)
	_show_tab("Quests")

func _item_choice(key: String) -> OptionButton:
	var selected: String = _row.delivery[key]
	var ids := _active.duplicate()
	if key == "reward": ids.push_front("")
	if selected not in ids: ids.append(selected)
	var choice := OptionButton.new()
	choice.fit_to_longest_item = false
	choice.clip_text = true
	for id in ids:
		var caption := "None"
		if id in _active: caption = _items[id].name
		elif id: caption = "Unavailable  ·  " + _items.get(id,{}).get("name",id)
		choice.add_item(caption)
		choice.set_item_metadata(choice.item_count-1,id)
		choice.get_popup().set_item_tooltip(choice.item_count-1,id)
	choice.select(ids.find(selected))
	choice.item_selected.connect(func(i):
		_row.delivery[key] = ids[i]
		changed.emit())
	return choice

func _delivery() -> void:
	var job: Dictionary = _row.delivery
	var title := UI.line("Quest title")
	title.max_length = 40
	title.text = job.title
	title.text_changed.connect(func(value):
		job.title = value.strip_edges()
		changed.emit())
	_field(_body,"Quest title",title)
	_text_area("Request",job,"description",180,90)
	_field(_body,"Required item",_item_choice("item"))
	var amounts := UI.row()
	_body.add_child(amounts)
	for key in ["count","xp","coins"]:
		var count: bool = key=="count"
		var field := UI.number(job[key],1 if count else 0,40 if count else 9999,func(n):
			job[key] = n
			changed.emit())
		_field(amounts,"Quantity" if count else key,field)
	_field(_body,"Reward item",_item_choice("reward"))
	_body.add_child(UI.hint("Travelers can complete this delivery once."))
