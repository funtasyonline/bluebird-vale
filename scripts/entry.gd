extends Control
signal enter_world(traveler)
signal display_requested
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const BASE := Vector2(800, 600)
const TITLE := preload("res://assets/vale/funtasy.webp")
const HILLS := preload("res://assets/creation.webp")
const NAVY := Color("#101e36")
const BRASS := Color("#d8b56b")
var draft := Data.new()
var test_all_skills := false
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
var page: Control
var left_wing: Control
var right_wing: Control
var menu: Panel
var display_button: Button

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_viewport().size_changed.connect(_center)
	realm()

# Use one transform for controls, the drag surface and the live actors.
# Reposition the columns in place so a resize preserves focus and edits.
func _center() -> void:
	var viewport := get_viewport_rect().size
	var factor := minf(viewport.x / BASE.x, viewport.y / BASE.y)
	if factor <= 0.0: return
	scale = Vector2.ONE * factor
	size = viewport / factor
	var extra := size - BASE
	page.position = extra * 0.5
	if is_instance_valid(menu):
		# Slide out of the river and into the right margin as it opens up.
		var wide := smoothstep(825.0, 1050.0, size.x)
		var x := minf(size.x - 200, (BASE.x + size.x) * 0.5)
		var y := size.y * 0.5 + lerpf(148, 0, wide)
		var gap := 14.0
		var stack := menu.size + Vector2(0, display_button.size.y + gap)
		menu.position = Vector2(x, y) - stack * 0.5
		display_button.position = Vector2(x - display_button.size.x * 0.5, menu.get_rect().end.y + gap)
	else:
		var spread := minf(extra.x * 0.32, 164)
		left_wing.position.x = -spread
		right_wing.position.x = spread
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(menu):
		# The painted wordmark sits close to the upper left corner. Keep
		# that corner intact and fade the river into the menu on wide screens.
		draw_rect(Rect2(Vector2.ZERO, size), NAVY)
		var width := minf(size.x, BASE.x + 64)
		var art := Rect2(0, page.position.y, width, width * BASE.y / BASE.x)
		draw_texture_rect(TITLE, art, false)
		var extra := size.x - BASE.x
		var fade := minf(207, extra * 1.4)
		if fade > 0:
			var edge := Rect2(width - fade, art.position.y, fade, art.size.y)
			_gradient(edge, Color(NAVY, 0), Color(NAVY, minf(extra / 64, 1)))
		if size.x >= 1000:
			var x := menu.get_rect().get_center().x
			_rule(Vector2(x, menu.position.y - 29), 110)
			_rule(Vector2(x, display_button.get_rect().end.y + 29), 110)
	else:
		# Hold the painted compass at its original height under the preview.
		var cover := maxf(size.x / BASE.x, size.y / BASE.y)
		var art_size := BASE * cover
		var y := clampf(page.position.y + 428 * (1 - cover), size.y - art_size.y, 0)
		var origin := Vector2((size.x - art_size.x) * 0.5, y)
		draw_texture_rect(HILLS, Rect2(origin, art_size), false)
		var center := page.position + Vector2(400, 40)
		for side in [-1, 1]:
			_rule(center + Vector2(193 * side, 0), 50)

func _gradient(rect: Rect2, start: Color, end: Color) -> void:
	var across := Vector2(rect.size.x, 0)
	draw_polygon(PackedVector2Array([rect.position, rect.position + across, rect.end, rect.end - across]),
			PackedColorArray([start, end, end, start]))

func _rule(center: Vector2, radius: float) -> void:
	for side in [-1, 1]:
		var start := center + Vector2(10 * side, 0)
		var end := center + Vector2(radius * side, 0)
		draw_line(start, end, Color(NAVY, 0.75), 3, true)
		draw_line(start, end, BRASS, 1.5, true)
	draw_set_transform(center, PI / 4)
	draw_rect(Rect2(-6, -6, 12, 12), NAVY)
	draw_rect(Rect2(-4, -4, 8, 8), BRASS)
	draw_set_transform(Vector2.ZERO, 0)

func clean() -> void:
	menu = null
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
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(self, page, Rect2(Vector2.ZERO, BASE))
	if title:
		var extent := Vector2(325, 193) if stage == "realm" else Vector2(360, 215)
		menu = S.plate(self, Rect2(Vector2.ZERO, extent), "indigo")
		display_button = S.button(self, Rect2(0, 0, 146, 36), "Display", display_requested.emit)
		display_button.tooltip_text = "Display settings"
		display_button.add_theme_font_size_override("font_size", 15)
	else:
		left_wing = Control.new()
		right_wing = Control.new()
		for wing in [left_wing, right_wing]:
			wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
			S.place(page, wing, Rect2(Vector2.ZERO, BASE))
	_center()

func plaque(title: String) -> void:
	var p := S.plate(page, Rect2(267, 16, 266, 49), "indigo")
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
	var f := menu
	S.label(f, Rect2(8, 10, 309, 32), "Choose a realm", 21, S.CREAM, true, true)
	var row := S.plate(f, Rect2(17, 51, 291, 69), "paper")
	S.tex(row, Rect2(15, 12, 45, 45), preload("res://scripts/hud_art.gd").texture("mail"))
	S.button(row, Rect2(68, 16, 121, 37), "SnowWhite", sign_in, true)
	S.label(row, Rect2(190, 14, 91, 41), "Local play", 13, S.INK, true)
	S.label(f, Rect2(24, 126, 198, 24), "Test all skills", 16, S.GOLD, false, true)
	var note := "Separate test saves" if test_all_skills else "Normal saves and progression"
	S.label(f, Rect2(24, 150, 204, 22), note, 13, S.CREAM)
	var toggle := S.button(f, Rect2(231, 133, 70, 34), "On" if test_all_skills else "Off", _toggle_testing)
	if test_all_skills: toggle.add_theme_stylebox_override("normal", S.frame("jade"))
	toggle.tooltip_text = "Try every class on a separate copy of each traveler. Switch off for your usual saves."

func _toggle_testing() -> void:
	test_all_skills = not test_all_skills
	realm()

func sign_in() -> void:
	clean()
	stage = "login"
	backdrop(true)
	var f := menu
	S.titlebar(f, "SnowWhite", realm, false)
	S.label(f, Rect2(20, 44, 320, 31), "Local profile", 18, S.CREAM, true, true)
	name_edit = input_box(f, Rect2(53, 85, 254, 33), local_profile, 32)
	var note := "All skills unlocked · Separate test saves" if test_all_skills else "Progress is saved on this computer."
	slot_note = S.label(f, Rect2(10, 125, 340, 25), note, 13, S.CREAM, true)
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

func _slot_model(column: Control, at: Vector2, t: Data, direction: int) -> void:
	var doll := Actor.new()
	column.add_child(doll)
	doll.position = at - Vector2(0 if t.pet.is_empty() else 16, 0)
	doll.preview = true
	doll.facing = direction
	doll.setup(t.race.to_lower(), 166 if t.race != "Dwarf" else 146, t.dye, t)
	if not t.pet.is_empty():
		var companion := Actor.new()
		column.add_child(companion)
		companion.position = at + Vector2(60, 1)
		companion.preview = true
		companion.facing = 7
		companion.setup(t.pet, 53)

func slots(notice := "") -> void:
	clean()
	stage = "slots"
	backdrop(false)
	plaque("TEST TRAVELER" if test_all_skills else "SELECT CHARACTER")
	pages.clear()
	blocked_slots.clear()
	for i in range(3):
		var t := Data.new(test_all_skills)
		t.local_profile = local_profile
		var exists := t.load_slot(i)
		if not exists and not t.error_message.is_empty():
			blocked_slots.append(i)
		pages.append(t if exists else null)
		var column: Control = [left_wing, page, right_wing][i]
		var x := 184 + i * 216
		var base := S.plate(column, Rect2(x - 102, 389, 204, 92), "indigo")
		var details := "Slot %d" % (i + 1)
		if exists:
			_slot_model(column, Vector2(x, 379), t, [1,0,7][i])
			details = "Lv %d  ·  %s" % [t.level, t.current_class()]
			if t.current_class() == t.job:
				details = "Lv %d  ·  %s  ·  %s" % [t.level, t.race, t.job]
		var title := t.hero_name if exists else "Empty"
		var rect := Rect2(10, 51, 103, 31) if exists else Rect2(36, 51, 132, 31)
		var button := S.button(base, rect, "Continue" if exists else "Create", choose_slot.bind(i), true)
		if exists:
			var action := "Clear" if t.test_preview else "Delete"
			var remove := S.button(base, Rect2(121, 51, 73, 31), action, _ask_delete.bind(i))
			remove.add_theme_stylebox_override("normal", S.frame("ruby"))
			remove.accessibility_name = "%s %s in slot %d" % [action, title, i + 1]
			remove.tooltip_text = "Free this test slot and keep the regular character." if t.test_preview else (
					"Delete this test copy only." if test_all_skills else "Delete this regular character.")
		if i in blocked_slots:
			title = "Unreadable save"
			button.text = "Unavailable"
			button.disabled = true
			base.tooltip_text = t.error_message
		var name_label := S.label(base, Rect2(9, 6, 186, 23), "", 16, S.CREAM, true, true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.text = title
		if exists: button.tooltip_text = "Continue as " + title
		S.label(base, Rect2(7, 28, 190, 20), details, 12, S.GOLD, true).clip_text = true
		slot_buttons.append(button)
	if notice.is_empty() and not blocked_slots.is_empty():
		notice = "Unreadable saves are protected."
	if not notice.is_empty():
		var strip := S.plate(page, Rect2(122, 488, 556, 29), "indigo")
		S.label(strip, Rect2(5, 0, 546, 29), notice, 14, S.CREAM, true)
	S.button(page, Rect2(337, 524, 126, 36), "Back", sign_in)

func _ask_delete(index: int) -> void:
	if stage != "slots" or pages[index] == null: return
	var t: Data = pages[index]
	clean()
	stage = "delete"
	backdrop(false)
	plaque("Clear test slot?" if t.test_preview else "Delete character?")
	_slot_model(page, Vector2(400, 311), t, 0)
	var card := S.plate(page, Rect2(163, 324, 474, 220), "indigo")
	var mode := "Test" if test_all_skills else "Regular"
	var info := "%s slot %d   ·   Lv %d   ·   %s" % [mode, index + 1, t.level, t.current_class()]
	S.label(card, Rect2(12, 12, 450, 36), t.hero_name, 23, S.CREAM, true, true).clip_text = true
	S.label(card, Rect2(12, 48, 450, 23), info, 15, S.GOLD, true)
	var message := "Permanently delete this character, including all pets, items and progress? This cannot be undone."
	if t.test_preview:
		message = "Free this test slot for a new character? Your regular character and progress will stay saved."
	elif test_all_skills:
		message = "Permanently delete this test character and all test progress? Regular saves will stay unchanged."
	var text := S.label(card, Rect2(27, 75, 420, 72), "", 16, S.CREAM, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.text = message
	var cancel := S.button(card, Rect2(60, 162, 145, 38), "Cancel", slots, true)
	var confirm := S.button(card, Rect2(219, 162, 195, 38), "Clear test slot" if t.test_preview else "Delete character", _delete_slot.bind(index))
	confirm.add_theme_stylebox_override("normal", S.frame("ruby"))
	cancel.focus_mode = Control.FOCUS_ALL
	confirm.focus_mode = Control.FOCUS_ALL
	cancel.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if stage == "delete" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		slots()

func _delete_slot(index: int) -> void:
	if stage != "delete": return
	var t: Data = pages[index]
	if not t.delete_character():
		slots(t.error_message)
		return
	slots("Slot %d is ready for a new character." % (index + 1))

func choose_slot(index: int) -> void:
	if stage != "slots" or index in blocked_slots:
		return
	selected = index
	if pages[index] != null:
		enter_world.emit(pages[index])
		return
	draft = Data.new(test_all_skills)
	draft.slot = index
	draft.local_profile = local_profile
	tint_key = "Suit"
	create_traveler()

func create_traveler() -> void:
	clean()
	stage = "create"
	backdrop(false)
	plaque("New traveler")
	var skill_card := S.plate(page, Rect2(259, 80, 282, 72), "paper")
	skill_note = S.label(skill_card, Rect2(16, 7, 250, 58), "", 13, S.INK, true)
	skill_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := S.plate(left_wing, Rect2(19, 139, 230, 310), "paper")
	var looks := S.plate(right_wing, Rect2(543, 139, 238, 310), "paper")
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
		var key: String = ["Race", "Sex", "Looks", "Apprenticeship", "Trim dye"][i]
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
	page.add_child(preview)
	preview.position = Vector2(400, 409)
	turn_drag = 0
	var handle := Control.new()
	S.place(page, handle, Rect2(259, 157, 282, 267))
	handle.mouse_default_cursor_shape = Control.CURSOR_DRAG
	handle.tooltip_text = "Drag to turn"
	handle.gui_input.connect(_spin)
	var left := S.button(page, Rect2(298, 425, 35, 30), "<", _turn.bind(-1))
	left.tooltip_text = "Turn left"
	walk_toggle = S.button(page, Rect2(344, 425, 112, 30), "Walk", _toggle_walk)
	var right := S.button(page, Rect2(467, 425, 35, 30), ">", _turn.bind(1))
	right.tooltip_text = "Turn right"
	var card := S.plate(page, Rect2(231, 474, 338, 98), "paper")
	for i in range(2):
		var row := _strip(card, Rect2(11, 10 + 40 * i, 315, 38), i)
		S.label(row, Rect2(5, 1, 103, 36), ["NAME", "NICKNAME"][i], 14, S.INK, true, true)
		var field := input_box(row, Rect2(109, 5, 198, 28), draft.hero_name if i == 0 else draft.nickname, 16)
		if i == 0:
			name_edit = field
		else:
			nick = field
	slot_note = S.label(page, Rect2(110, 572, 580, 24), "", 13, S.CREAM, true)
	S.button(right_wing, Rect2(594, 502, 144, 42), "START", confirm, true)
	S.button(left_wing, Rect2(62, 502, 144, 42), "EXIT", slots)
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
		"Trim dye":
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
	option_labels["Trim dye"].text = "Custom" if draft.suit_color.a else Data.DYES[draft.dye]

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
	skill_note.text = "Test save · Start in Gion with a pet. Press Ctrl+X for all class skills." if test_all_skills else Data.DESCRIPTIONS[draft.job]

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
