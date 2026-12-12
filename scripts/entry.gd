extends Control
signal enter_world(traveler)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
var draft := Data.new()
var stage := ""
var selected := 0
var pages: Array = []
var slot_buttons: Array[Button] = []
var slot_note: Label
var name_edit: LineEdit
const Actor = preload("res://scripts/actor.gd")
var preview: Actor
var nick: LineEdit
var sliders: Array[HSlider] = []
var tint_key := "Suit"
var stats_labels: Array[Label] = []
var plus_buttons: Array[Button] = []
var minus_buttons: Array[Button] = []
var points_left: Label
var option_labels: Dictionary = {}
var local_profile := "Guest"

func _ready() -> void:
	size = Vector2(800, 600)
	realm()

func clean() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	sliders.clear()
	slot_buttons.clear()
	stats_labels.clear()
	plus_buttons.clear()
	minus_buttons.clear()
	option_labels.clear()

func backdrop(quilt: bool) -> void:
	S.tex(self, Rect2(0, 0, 800, 600), preload("res://assets/realm.webp") if quilt else preload("res://assets/creation.webp"), true)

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
	for i in range(8):
		var y := 211 + 44 * i
		var row := S.plate(self, Rect2(64, y, 421, 40), "jade")
		if i == 0:
			S.button(row, Rect2(5, 3, 203, 33), "SnowWhite", sign_in, true)
			S.label(self, Rect2(35, y, 27, 35), "▶", 24, Color("#ff5773"), true, true)
		else:
			S.plate(row, Rect2(5, 3, 203, 33), "amber")
		S.plate(row, Rect2(210, 3, 205, 33), "amber")
	var detail := S.plate(self, Rect2(485, 211, 207, 336), "jade")
	S.plate(detail, Rect2(5, 5, 197, 326), "amber")
	S.label(detail, Rect2(9, 18, 189, 29), "SnowWhite", 20, S.CREAM, true, true)
	S.label(detail, Rect2(9, 59, 189, 24), "Bluebird Channel", 14, S.CREAM, true)
	S.button(detail, Rect2(57, 285, 92, 32), "Enter", sign_in, true)

func sign_in() -> void:
	clean()
	stage = "login"
	backdrop(true)
	var f := S.plate(self, Rect2(220, 228, 360, 215), "amber")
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
	for i in range(3):
		var t := Data.new()
		t.local_profile = local_profile
		var exists := t.load_profile(i)
		pages.append(t if exists else null)
		var x := 90 + i * 216
		var base := S.plate(self, Rect2(x, 389, 186, 62), "jade")
		if exists:
			var doll := Actor.new()
			add_child(doll)
			doll.position = Vector2(x + 93, 385)
			doll.setup(t.race.to_lower(), 99, t.dye, t)
		S.label(base, Rect2(7, 3, 172, 21), t.hero_name if exists else "Empty", 16, S.CREAM, true, true)
		slot_buttons.append(S.button(base, Rect2(45, 29, 96, 27), "Continue" if exists else "Create", choose_slot.bind(i), true))
	S.button(self, Rect2(353, 506, 94, 33), "Back", sign_in)

func choose_slot(index: int) -> void:
	selected = index
	if pages[index] != null:
		enter_world.emit(pages[index])
		return
	draft = Data.new()
	draft.slot = index
	draft.local_profile = local_profile
	create_traveler()

func create_traveler() -> void:
	clean()
	stage = "create"
	backdrop(false)
	plaque("NEW CHARACTER")
	for i in range(10):
		S.label(self, Rect2(-3, 27 + i * 58, 19, 17), "◉", 16, Color("#a49469"), true, true)
	var head := S.plate(self, Rect2(32, 155, 215, 35), "indigo")
	S.label(head, Rect2(9, 0, 104, 34), "ATTRIB", 20, S.GOLD, true, true)
	points_left = S.label(head, Rect2(115, 1, 86, 32), "", 13, S.CREAM, true)
	stats_labels.resize(6)
	plus_buttons.resize(6)
	minus_buttons.resize(6)
	for i in range(6):
		var idx: int = [0, 1, 2, 3, 5, 4][i]
		var row := S.plate(self, Rect2(32, 193 + i * 41, 215, 38), "jade")
		S.label(row, Rect2(7, 1, 72, 34), ["STR", "DEX", "INT", "CHA", "CON", "LUK"][i], 18, S.CREAM, true, true)
		minus_buttons[idx] = S.button(row, Rect2(86, 7, 25, 24), "−", spend.bind(idx, -1), true)
		stats_labels[idx] = S.label(row, Rect2(112, 0, 42, 36), "", 18, S.GOLD, true, true)
		plus_buttons[idx] = S.button(row, Rect2(159, 7, 25, 24), "+", spend.bind(idx, 1), true)
	for i in range(4):
		var key: String = ["Race", "Sex", "Looks", "Apprenticeship"][i]
		var row := S.plate(self, Rect2(545, 155 + i * 38, 229, 36), "jade")
		S.label(row, Rect2(5, 1, 65, 33), ["RACE", "SEX", "LOOKS", "CLASS"][i], 14, S.CREAM, true, true)
		S.button(row, Rect2(74, 6, 24, 23), "‹", cycle.bind(key, -1), true)
		option_labels[key] = S.label(row, Rect2(99, 0, 97, 35), "", 14, S.GOLD, true)
		S.button(row, Rect2(198, 6, 24, 23), "›", cycle.bind(key, 1), true)
	var colors := S.plate(self, Rect2(545, 309, 229, 127), "jade")
	for i in range(3):
		var key: String = ["Suit", "Hair", "Skin"][i]
		S.button(colors, Rect2(6 + i * 72, 5, 70, 25), key.to_upper(), select_tint.bind(key), true)
		S.label(colors, Rect2(8, 34 + i * 27, 25, 24), ["R", "G", "B"][i], 15, [Color.SALMON, Color.GREEN_YELLOW, Color.LIGHT_BLUE][i], true, true)
		var slider := HSlider.new()
		slider.max_value = 255
		slider.step = 1
		S.place(colors, slider, Rect2(40, 38 + i * 27, 174, 16))
		sliders.append(slider)
		slider.value_changed.connect(change_tint)
	preview = Actor.new()
	add_child(preview)
	preview.position = Vector2(400, 425)
	var card := S.plate(self, Rect2(227, 462, 337, 90), "indigo")
	for i in range(2):
		var row := S.plate(card, Rect2(5, 5 + 40 * i, 327, 38), "jade")
		S.label(row, Rect2(5, 1, 103, 36), ["NAME", "NICKNAME"][i], 17, S.GOLD, true, true)
		var field := input_box(row, Rect2(113, 5, 205, 28), draft.hero_name if i == 0 else draft.nickname, 16)
		if i == 0:
			name_edit = field
		else:
			nick = field
	slot_note = S.label(self, Rect2(205, 552, 390, 24), "", 13, S.CREAM, true)
	S.button(self, Rect2(624, 478, 90, 32), "START", confirm, true)
	S.button(self, Rect2(624, 515, 90, 32), "EXIT", slots)
	name_edit.text_changed.connect(func(_v): slot_note.text = "")
	name_edit.text_submitted.connect(func(_s): confirm())
	update_preview()

func select_tint(key: String) -> void:
	tint_key = key
	var c: Color = draft.skin_color
	if key == "Suit":
		c = draft.suit_color if draft.suit_color.a else Actor.SUITS[draft.dye]
	if key == "Hair":
		c = draft.hair_color if draft.hair_color.a else Actor.HAIR[draft.race.to_lower()]
	for i in range(3):
		sliders[i].set_value_no_signal(c[i] * 255)

func change_tint(_v: float) -> void:
	draft.set(tint_key.to_lower() + "_color", Color.from_rgba8(int(sliders[0].value), int(sliders[1].value), int(sliders[2].value)))
	preview.setup(draft.race.to_lower(), 96, draft.dye, draft)

func cycle(key: String, direction: int) -> void:
	match key:
		"Race": draft.race = Data.RACES[posmod(Data.RACES.find(draft.race) + direction, 3)]
		"Apprenticeship": draft.job = Data.JOBS[posmod(Data.JOBS.find(draft.job) + direction, 3)]
		"Cloak dye":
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

func update_preview() -> void:
	preview.setup(draft.race.to_lower(), 96 if draft.race != "Dwarf" else 85, draft.dye, draft)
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
	option_labels.Apprenticeship.tooltip_text = Data.DESCRIPTIONS[draft.job]

func confirm() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a name to create your traveler."
		return
	draft.hero_name = chosen
	draft.nickname = nick.text.strip_edges()
	draft.rest()
	if draft.save_profile() != OK:
		slot_note.text = "The traveler could not be saved. Check the save folder."
		return
	enter_world.emit(draft)
