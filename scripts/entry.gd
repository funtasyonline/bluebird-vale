extends Control
signal enter_world(traveler)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
var draft := Data.new()
var stage := ""
var selected := 0
var pages: Array = []
var slot_buttons: Array[Button] = []
var blocked_slots: Array[int] = []
var slot_note: Label
var name_edit: LineEdit
const Actor = preload("res://scripts/actor.gd")
var preview: Actor
var walk_toggle: Button
var skill_note: Label
var swatch: ColorRect
var turn_drag := 0.0
var nick: LineEdit
var sliders: Array[HSlider] = []
var tint_buttons := {}
var tint_key := "Suit"
var stats_labels: Array[Label] = []
var plus_buttons: Array[Button] = []
var minus_buttons: Array[Button] = []
var points_left: Label
var option_labels: Dictionary = {}
var local_profile := "Guest"

func _ready() -> void:
	size = Vector2(800, 600)
	get_viewport().size_changed.connect(_center)
	_center()
	realm()

# Keep the compass and the traveler aligned at any aspect ratio. The edges
# extend the painting in soft focus without cropping the wordmark on 16:9.
var surround: TextureRect

func _center() -> void:
	position = ((get_viewport_rect().size - size) * 0.5).round()
	if is_instance_valid(surround):
		surround.position = -position
		surround.size = get_viewport_rect().size
		surround.visible = position != Vector2.ZERO

func clean() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	sliders.clear()
	tint_buttons.clear()
	slot_buttons.clear()
	stats_labels.clear()
	plus_buttons.clear()
	minus_buttons.clear()
	option_labels.clear()

func backdrop(title: bool) -> void:
	var art := preload("res://assets/vale/funtasy.webp") if title else preload("res://assets/creation.webp")
	surround = S.tex(self, Rect2(Vector2.ZERO,get_viewport_rect().size), art, true)
	var soft := ShaderMaterial.new()
	soft.shader = preload("res://assets/vale/margins.gdshader")
	surround.material = soft
	_center()
	var trim := ColorRect.new()
	trim.color = Color("#c79e55")
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(self, trim, Rect2(-2,-2,804,604))
	S.tex(self, Rect2(0, 0, 800, 600), art)

func plaque(title: String) -> void:
	var p := S.plate(self, Rect2(267, 16, 266, 49), "indigo")
	S.label(p, Rect2(3, 0, 260, 48), title, 22, S.CREAM, true, true)

func input_box(parent: Node, r: Rect2, value: String, limit: int) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.max_length = limit
	input.select_all_on_focus = true
	input.add_theme_font_size_override("font_size", 15)
	input.add_theme_stylebox_override("normal", S.edit_frame())
	S.place(parent, input, r)
	return input

func realm() -> void:
	clean()
	stage = "realm"
	backdrop(true)
	var f := S.plate(self, Rect2(441, 403, 325, 139), "indigo")
	S.label(f, Rect2(8, 10, 309, 32), "Choose a realm", 21, S.CREAM, true, true)
	var row := S.plate(f, Rect2(17, 51, 291, 69), "paper")
	S.tex(row, Rect2(15, 12, 45, 45), S.texture("dove"))
	S.button(row, Rect2(68, 16, 121, 37), "SnowWhite", sign_in, true)
	S.label(row, Rect2(190, 14, 91, 41), "Local play", 13, S.INK, true)

func sign_in() -> void:
	clean()
	stage = "login"
	backdrop(true)
	var f := S.plate(self, Rect2(419, 336, 360, 215), "indigo")
	S.titlebar(f, "SnowWhite", realm, false)
	S.label(f, Rect2(20, 44, 320, 31), "Local profile", 18, S.CREAM, true, true)
	name_edit = input_box(f, Rect2(53, 85, 254, 33), local_profile, 32)
	slot_note = S.label(f, Rect2(10, 125, 340, 25), "Progress is saved on this computer.", 13, S.CREAM, true)
	S.button(f, Rect2(53, 163, 103, 32), "Back", realm)
	S.button(f, Rect2(203, 163, 103, 32), "Sign in", accept_profile, true)
	name_edit.text_submitted.connect(func(_value): accept_profile())

func accept_profile() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a local profile name."
		return
	local_profile = chosen
	slots()

func slots() -> void:
	clean()
	stage = "slots"
	backdrop(false)
	plaque("SELECT CHARACTER")
	pages.clear()
	blocked_slots.clear()
	for i in range(3):
		var t := Data.new()
		t.local_profile = local_profile
		var exists := t.load_profile(i)
		if not exists and not t.error_message.is_empty():
			blocked_slots.append(i)
		pages.append(t if exists else null)
		var x := 90 + i * 216
		var base := S.plate(self, Rect2(x, 389, 186, 62), "jade")
		if exists:
			var doll := Actor.new()
			add_child(doll)
			doll.position = Vector2(x + 93, 385)
			doll.preview = true
			doll.facing = [1,0,7][i]
			doll.setup(t.race.to_lower(), 149 if t.race != "Dwarf" else 131, t.dye, t)
			var details := "Lv %d   ·   %s   ·   %s" % [t.level, t.race, t.job]
			S.label(self, Rect2(x-7, 451, 200, 24), details, 12, S.CREAM, true)
			if not t.pet.is_empty():
				var companion := Actor.new()
				add_child(companion)
				companion.position = Vector2(x + 154, 385)
				companion.facing = 7
				companion.setup(t.pet, 48)
		var title := t.hero_name if exists else "Empty"
		var button := S.button(base, Rect2(40, 29, 106, 27), "Continue" if exists else "Create", choose_slot.bind(i), true)
		if i in blocked_slots:
			title = "Unreadable save"
			button.text = "Unavailable"
			button.disabled = true
			base.tooltip_text = t.error_message
		S.label(base, Rect2(7, 3, 172, 21), title, 15, S.CREAM, true, true).clip_text = true
		slot_buttons.append(button)
	if not blocked_slots.is_empty():
		S.label(self, Rect2(90, 474, 618, 32), "Unavailable travelers are protected. Their save files have been kept.", 14, S.CREAM, true, true)
	S.button(self, Rect2(353, 506, 94, 33), "Back", sign_in)

func choose_slot(index: int) -> void:
	if index in blocked_slots:
		return
	selected = index
	if pages[index] != null:
		enter_world.emit(pages[index])
		return
	draft = Data.new()
	draft.slot = index
	draft.local_profile = local_profile
	tint_key = "Suit"
	create_traveler()

func create_traveler() -> void:
	clean()
	stage = "create"
	backdrop(false)
	plaque("New traveler")
	var skill_card := S.plate(self, Rect2(266, 80, 268, 68), "paper")
	skill_note = S.label(skill_card, Rect2(16, 7, 236, 54), "", 12, S.INK, true)
	skill_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := S.plate(self, Rect2(19, 139, 230, 310), "paper")
	var looks := S.plate(self, Rect2(543, 139, 238, 310), "paper")
	var head := S.plate(stats, Rect2(11, 12, 208, 39), "azure")
	S.label(head, Rect2(9, 0, 104, 34), "STATS", 20, S.GOLD, true, true)
	points_left = S.label(head, Rect2(115, 1, 86, 32), "", 13, S.CREAM, true)
	stats_labels.resize(6)
	plus_buttons.resize(6)
	minus_buttons.resize(6)
	for i in range(6):
		var idx: int = [0, 1, 2, 3, 5, 4][i]
		var row := _strip(stats, Rect2(12, 55 + i * 40, 205, 38), i)
		S.label(row, Rect2(7, 1, 72, 34), ["STR", "DEX", "INT", "CHA", "CON", "LUK"][i], 16, S.INK, true, true)
		minus_buttons[idx] = S.button(row, Rect2(86, 7, 25, 24), "−", spend.bind(idx, -1))
		stats_labels[idx] = S.label(row, Rect2(112, 0, 42, 36), "", 18, S.INK, true, true)
		plus_buttons[idx] = S.button(row, Rect2(159, 7, 25, 24), "+", spend.bind(idx, 1), true)
	for i in range(5):
		var key: String = ["Race", "Sex", "Looks", "Apprenticeship", "Cloak dye"][i]
		var row := _strip(looks, Rect2(7, 261 if i == 4 else 10 + i * 35, 224, 34), i)
		S.label(row, Rect2(5, 1, 65, 33), ["RACE", "SEX", "LOOKS", "CLASS", "DYE"][i], 13, S.INK, true, true)
		S.button(row, Rect2(74, 6, 24, 23), "‹", cycle.bind(key, -1))
		option_labels[key] = S.label(row, Rect2(99, 0, 97, 35), "", 14, S.INK, true)
		S.button(row, Rect2(198, 6, 24, 23), "›", cycle.bind(key, 1), true)
	var colors := S.plate(looks, Rect2(10, 151, 218, 108), "azure")
	swatch = ColorRect.new()
	S.place(colors, swatch, Rect2(187, 37, 20, 59))
	for i in range(3):
		var key: String = ["Suit", "Hair", "Skin"][i]
		tint_buttons[key] = S.button(colors, Rect2(7 + i * 69, 5, 66, 23), key.to_upper(), select_tint.bind(key))
		S.label(colors, Rect2(8, 30 + i * 24, 25, 24), ["R", "G", "B"][i], 15, [Color.SALMON, Color.GREEN_YELLOW, Color.LIGHT_BLUE][i], true, true)
		var slider := HSlider.new()
		slider.max_value = 255
		slider.step = 1
		S.place(colors, slider, Rect2(37, 34 + i * 24, 143, 16))
		sliders.append(slider)
		slider.value_changed.connect(change_tint)
	preview = Actor.new()
	preview.preview = true
	add_child(preview)
	preview.position = Vector2(400, 409)
	turn_drag = 0
	var handle := Control.new()
	S.place(self, handle, Rect2(259, 157, 277, 267))
	handle.mouse_default_cursor_shape = Control.CURSOR_DRAG
	handle.tooltip_text = "Drag to turn"
	handle.gui_input.connect(_spin)
	var left := S.button(self, Rect2(298, 425, 35, 30), "<", _turn.bind(-1))
	left.tooltip_text = "Turn left"
	walk_toggle = S.button(self, Rect2(344, 425, 112, 30), "Walk", _toggle_walk)
	var right := S.button(self, Rect2(467, 425, 35, 30), ">", _turn.bind(1))
	right.tooltip_text = "Turn right"
	var card := S.plate(self, Rect2(231, 474, 337, 98), "paper")
	for i in range(2):
		var row := _strip(card, Rect2(11, 10 + 40 * i, 315, 38), i)
		S.label(row, Rect2(5, 1, 103, 36), ["NAME", "NICKNAME"][i], 14, S.INK, true, true)
		var field := input_box(row, Rect2(109, 5, 198, 28), draft.hero_name if i == 0 else draft.nickname, 16)
		if i == 0:
			name_edit = field
		else:
			nick = field
	slot_note = S.label(self, Rect2(205, 572, 390, 24), "", 13, S.CREAM, true)
	S.button(self, Rect2(601, 485, 117, 35), "START", confirm, true)
	S.button(self, Rect2(601, 525, 117, 35), "EXIT", slots)
	name_edit.text_changed.connect(func(_v): slot_note.text = "")
	name_edit.text_submitted.connect(func(_s): confirm())
	update_preview()

func _strip(parent: Control, rect: Rect2, index: int) -> ColorRect:
	var row := ColorRect.new()
	row.color = Color("#b97b2020") if index % 2 == 0 else Color.TRANSPARENT
	S.place(parent, row, rect)
	return row

func _turn(step: int) -> void:
	preview.facing = posmod(preview.facing + step, 8)

func _spin(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		turn_drag = 0
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn_drag += event.relative.x
		var steps := int(turn_drag / 28.0)
		_turn(steps)
		turn_drag -= steps * 28

func _toggle_walk() -> void:
	preview.walk = not preview.walk
	walk_toggle.text = "Stand" if preview.walk else "Walk"

func select_tint(key: String) -> void:
	tint_key = key
	for name_of_tint in tint_buttons:
		tint_buttons[name_of_tint].add_theme_stylebox_override("normal", S.frame("amber" if key == name_of_tint else "azure"))
	var c: Color = draft.skin_color
	if key == "Suit":
		c = draft.suit_color if draft.suit_color.a else Actor.SUITS[draft.dye]
	if key == "Hair":
		c = draft.hair_color if draft.hair_color.a else Actor.HAIR[draft.race.to_lower()]
	swatch.color = c
	for i in range(3):
		sliders[i].set_value_no_signal(c[i] * 255)

func change_tint(_v: float) -> void:
	swatch.color = Color.from_rgba8(int(sliders[0].value), int(sliders[1].value), int(sliders[2].value))
	draft.set(tint_key.to_lower() + "_color", swatch.color)
	_show_model()

func cycle(key: String, direction: int) -> void:
	match key:
		"Race": draft.race = Data.RACES[posmod(Data.RACES.find(draft.race) + direction, 3)]
		"Apprenticeship": draft.job = Data.JOBS[posmod(Data.JOBS.find(draft.job) + direction, 3)]
		"Cloak dye":
			tint_key = "Suit"
			draft.dye = posmod(draft.dye + direction, 3)
			draft.suit_color = Color.TRANSPARENT
		"Sex": draft.feminine = not draft.feminine
		"Looks": draft.look = 1 - draft.look
	update_preview()

func spend(index: int, amount: int) -> void:
	if (amount > 0 and draft.bonus.reduce(func(a, b):
		return a + b, 0) >= 3) or draft.bonus[index] + amount < 0:
		return
	draft.bonus[index] += amount
	update_preview()

func _show_model() -> void:
	preview.setup(draft.race.to_lower(), 199 if draft.race != "Dwarf" else 176, draft.dye, draft)
	option_labels["Cloak dye"].text = "Custom" if draft.suit_color.a else Data.DYES[draft.dye]

func update_preview() -> void:
	_show_model()
	select_tint(tint_key)
	option_labels["Race"].text = draft.race
	option_labels["Apprenticeship"].text = draft.job
	option_labels.Sex.text = "Female" if draft.feminine else "Male"
	option_labels.Looks.text = "II" if draft.look else "I"
	var values := draft.stats()
	var remaining := 3 - int(draft.bonus.reduce(func(a, b): return a + b, 0))
	points_left.text = "%d points left" % remaining
	for i in range(stats_labels.size()):
		stats_labels[i].text = str(values[i])
		plus_buttons[i].disabled = remaining <= 0
		minus_buttons[i].disabled = draft.bonus[i] <= 0
	skill_note.text = Data.DESCRIPTIONS[draft.job]

func confirm() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a name to create your traveler."
		return
	draft.hero_name = chosen
	draft.nickname = nick.text.strip_edges()
	draft.rest()
	if FileAccess.file_exists(draft.file_path()):
		slot_note.text = "Slot already in use. Return to traveler selection."
		return
	if draft.save_profile() != OK:
		slot_note.text = "The traveler could not be saved. Check the save folder."
		return
	enter_world.emit(draft)
