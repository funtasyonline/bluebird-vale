extends Control

signal finished
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var fight: Combat
var busy := false
var order := "Assist"
var actors := {}
var hero_hp_bar: ProgressBar
var enemy_hp_bar: ProgressBar
var round_text: Label
var log_text: Label
var commands: Array[Button] = []
var pet_button: Button
var history: Array[String] = []
var pace := 1.0
var reward_panel: Panel

var chat: LineEdit
var command_menu: Panel
var target_button: Button
var pending := ""
var current_action := ""
var mana_bar: ProgressBar
var hp_top: ProgressBar
var ring: Line2D

func _ready() -> void:
	size = Vector2(800, 600)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var p := fight.profile
	var floor_tex := AtlasTexture.new()
	floor_tex.atlas = preload("res://assets/basement.webp") if p.area == "basement" else preload("res://assets/village.webp")
	floor_tex.region = Rect2(310, 194, 800, 600) if p.area == "basement" else Rect2(440, 370, 800, 600)
	S.tex(self, Rect2(0, 0, 800, 600), floor_tex, true)
	for info in [["enemy", fight.species, Vector2(224, 232), 78], ["hero", p.race.to_lower(), Vector2(523, 381), 103], ["pet", p.pet, Vector2(602, 434), 62]]:
		var key: String = info[0]
		if str(info[1]).is_empty():
			continue
		var loop := Line2D.new()
		for i in range(49):
			var turn := TAU * i / 48
			loop.add_point(Vector2(cos(turn) * 34, sin(turn) * 12))
		loop.width = 1.7
		loop.default_color = Color("#fff4d1")
		loop.position = info[2]
		add_child(loop)
		if key == "enemy":
			ring = loop
		var unit := Actor.new()
		add_child(unit)
		unit.position = info[2]
		unit.setup(info[1], info[3], p.dye if key == "hero" else - 1, p if key == "hero" else null)
		unit.step_direction(Vector2(1, 0.65) if key == "enemy" else Vector2(-1, -0.65))
		actors[key] = unit
		var vitals := S.bar(self, Rect2(unit.position + Vector2(-30, 13), Vector2(60, 5)), 1, 1, Color("#ef372d"))
		if key == "hero":
			hero_hp_bar = vitals
		if key == "enemy":
			enemy_hp_bar = vitals
	var turn_bar := S.plate(self, Rect2(0, 0, 200, 23), "azure")
	round_text = S.label(turn_bar, Rect2(7, 0, 185, 22), "", 13, S.CREAM, true, true)
	var vitals := S.plate(self, Rect2(0, 22, 133, 45), "azure")
	hp_top = S.bar(vitals, Rect2(5, 6, 96, 8), 1, 1, Color("#e64342"))
	mana_bar = S.bar(vitals, Rect2(5, 18, 96, 8), 1, 1, Color("#258aff"))
	S.bar(vitals, Rect2(5, 30, 96, 8), 1, 1, Color("#e8a13c"))
	for i in range(3):
		S.label(vitals, Rect2(101, 1 + i * 12, 28, 16), ["HP", "MP", "FP"][i], 10, S.CREAM, true, true)
	for i in range(3):
		var key: String = ["strike", "guard", "skill"][i]
		commands.append(S.icon(self, Rect2(760, 2 + i * 39, 39, 39), key, ["Attack • choose target", "Defend", "Skills and items"][i], dispatch.bind(key)))
	target_button = Button.new()
	target_button.flat = true
	target_button.focus_mode = Control.FOCUS_NONE
	target_button.modulate = Color(1, 1, 1, 0)
	target_button.mouse_default_cursor_shape = Control.CURSOR_CROSS
	S.place(self, target_button, Rect2(176, 133, 99, 117))
	target_button.pressed.connect(commit_target)
	command_menu = S.plate(self, Rect2(568, 83, 188, 222), "azure")
	S.titlebar(command_menu, "Battle commands", command_menu.hide, false)
	var actions := ["skill", "herb", "seal", "order", "flee"]
	var titles := [str(Data.SKILL[p.job]), "Field herb", "Seal stone", "Pet order", "Flee"]
	for i in actions.size():
		var b := S.button(command_menu, Rect2(9, 29 + 36 * i, 170, 32), titles[i], select_action.bind(actions[i]), true)
		b.set_meta("action", actions[i])
		if actions[i] == "order":
			pet_button = b
	command_menu.hide()
	log_text = S.label(self, Rect2(6, 444, 780, 97), "", 14, Color("#ffec62"))
	log_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	chat = S.dock(self, dispatch, true)
	chat.text_submitted.connect(func(v):
		if not v.strip_edges().is_empty():
			add_log(p.hero_name + ": " + v.strip_edges())
		chat.clear()
		chat.release_focus()
	)
	add_log("A wild %s appeared." % Data.PETS[fight.species].name)
	refresh()

func dispatch(key: String) -> void:
	if busy or not fight.outcome.is_empty():
		return
	match key:
		"strike": select_action("attack")
		"guard", "herb", "flee": select_action(key)
		"stone": select_action("seal")
		"skill": command_menu.visible = not command_menu.visible
		"book": toggle_order()
		"bag": command_menu.visible = not command_menu.visible
		"map", "dove": add_log("Finish the encounter to return to the field.")
		"chat": chat.grab_focus()
		"smile": add_log(fight.profile.hero_name + " waves.")
		"egg": add_log("Eggs hatch in the field.")

func select_action(action: String) -> void:
	if busy:
		return
	command_menu.hide()
	if action == "order":
		toggle_order()
		return
	if not fight.allowed(action):
		add_log("Weaken the target to half HP to use a seal stone." if action == "seal" else "That command is unavailable.")
		return
	if action in ["attack", "skill", "seal"]:
		pending = action
		ring.default_color = Color("#ffda40")
		add_log("Select %s." % Data.PETS[fight.species].name)
	else:
		pending = ""
		act(action)

func commit_target() -> void:
	if pending.is_empty() or busy:
		return
	var action := pending
	pending = ""
	ring.default_color = Color("#fff4d1")
	act(action)

func toggle_order() -> void:
	if busy or fight.profile.pet.is_empty():
		return
	order = "Guard" if order == "Assist" else "Assist"
	add_log("Companion order: " + order)
	refresh()

func add_log(message: String) -> void:
	history.append(message)
	log_text.text = "\n".join(history.slice(maxi(0, history.size() - 4)))

func set_vitals(hp: int, mp: int, enemy_hp: int) -> void:
	for info in [[hero_hp_bar, hp, fight.profile.max_hp()], [hp_top, hp, fight.profile.max_hp()], [mana_bar, mp, fight.profile.max_mp()], [enemy_hp_bar, enemy_hp, fight.enemy_max]]:
		info[0].max_value = info[2]
		info[0].value = info[1]

func refresh() -> void:
	set_vitals(fight.profile.hp, fight.profile.mp, fight.enemy_hp)
	round_text.text = "Round %02d    •    %s" % ( [fight.round_no, "Resolving" if busy else "Choose command"] )
	for b in commands:
		b.disabled = busy
	for b in command_menu.find_children("*", "Button", true, false):
		if not b.has_meta("action"):
			continue
		var key: String = b.get_meta("action")
		b.disabled = busy or (fight.profile.pet.is_empty() if key == "order" else not fight.allowed(key))
	pet_button.text = "Pet: %s" % order
	target_button.disabled = busy

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode >= KEY_F5 and e.keycode <= KEY_F12:
		dispatch(["strike", "skill", "guard", "herb", "stone", "book", "flee", "chat"][e.keycode - KEY_F5])
	elif e.keycode == KEY_ESCAPE:
		pending = ""
		command_menu.hide()
		ring.default_color = Color("#fff4d1")
	else:
		return
	get_viewport().set_input_as_handled()

func act(action: String) -> void:
	if busy or not fight.resolve(action, order):
		return
	busy = true
	current_action = action
	pending = ""
	command_menu.hide()
	ring.default_color = Color("#fff4d1")
	refresh()
	for b in commands:
		b.disabled = true
	pet_button.disabled = true
	for event in fight.events:
		await animate_event(event)
	busy = false
	refresh()
	if not fight.outcome.is_empty():
		result()

func animate_event(event: Dictionary) -> void:
	var unit: Actor = actors[event.actor]
	var target: Actor = actors[event.target]
	var start := unit.position
	var ranged: bool = event.actor == "hero" and (current_action == "seal" or (current_action == "skill" and fight.profile.job == "Diviner"))
	if unit != target:
		unit.step_direction(target.position - start)
		if ranged:
			var spell := preload("res://scripts/spell.gd").new()
			spell.seal = current_action == "seal"
			spell.position = start + Vector2(0, -49)
			add_child(spell)
			var end := target.position + Vector2(0, -32)
			spell.rotation = spell.position.angle_to_point(end)
			var launch := create_tween()
			launch.tween_property(spell, "position", end, 0.35 * pace)
			await launch.finished
			spell.queue_free()
		else:
			var end := target.position + target.position.direction_to(start) * 48
			unit.walk = true
			var charge := create_tween()
			charge.tween_property(unit, "position", end, 0.32 * pace)
			await charge.finished
			unit.walk = false
	add_log(event.text)
	set_vitals(event.hp, event.mp, event.enemy_hp)
	if unit != target:
		var flash := create_tween()
		target.modulate = Color(1.6, 1.28, 0.94)
		flash.tween_property(target, "modulate", Color.WHITE, 0.18 * pace)
	if not str(event.amount).is_empty():
		var word := S.label(self, Rect2(target.position.x - 75, target.position.y - 115, 150, 32), event.amount, 22, S.CREAM, true, true)
		word.add_theme_constant_override("outline_size", 5)
		var rise := create_tween().set_parallel(true)
		rise.tween_property(word, "position:y", word.position.y - 23, 0.48 * pace)
		rise.tween_property(word, "modulate:a", 0.0, 0.19 * pace).set_delay(0.29 * pace)
		rise.chain().tween_callback(word.queue_free)
	await get_tree().create_timer(0.17 * pace).timeout
	if unit != target and not ranged:
		unit.walk = true
		var retreat := create_tween()
		retreat.tween_property(unit, "position", start, 0.28 * pace)
		await retreat.finished
		unit.walk = false
	await get_tree().create_timer(0.14 * pace).timeout

func result() -> void:
	var p := fight.profile
	var dim := S.shade(self, 0.13, true)
	reward_panel = S.plate(dim, Rect2(239, 194, 322, 160), "amber")
	var cap := S.plate(reward_panel, Rect2(3, 3, 316, 31), "azure")
	S.label(cap, Rect2(2, 0, 312, 30), fight.outcome, 18, S.GOLD, true, true)
	var msg := "Gained 12 XP."
	match fight.outcome:
		"Sealed": msg = "%s joined your pet book.  +12 XP" % Data.PETS[fight.species].name
		"Defeated": msg = "The keeper will help you recover."
		"Escaped": msg = "You escaped safely."
	S.label(reward_panel, Rect2(9, 44, 304, 30), msg, 13, S.CREAM, true)
	S.label(reward_panel, Rect2(9, 75, 304, 23), "Lv. %d    %d / %d XP" % [p.level, p.xp, p.level * 24], 13, S.CREAM, true)
	S.button(reward_panel, Rect2(88, 112, 146, 31), "Return to field", func(): finished.emit(), true)
