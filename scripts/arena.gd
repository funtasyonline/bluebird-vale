extends Control

signal finished

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const BattleMenu = preload("res://scripts/battle_menu.gd")
const Art = preload("res://scripts/hud_art.gd")
const QuickBar = preload("res://scripts/action_bar.gd")
const Formation = preload("res://scripts/battle_stage.gd")
const SHORTCUTS = ["strike", "skill", "guard", "herb", "stone", "book", "flee", "chat"]
const COMMANDS = [
	["strike", "strike", "Strike  ·  F5"],
	["guard", "guard", "Guard  ·  F7"],
	["magic", "magic", "Magical Skills"],
	["skills", "skills", "Class Skills"],
	["bag", "bag", "Items  ·  Herb F8  /  Stone F9"],
	["pets", "book", "Pet List  ·  Change order F10"],
	["flee", "flee", "Flee  ·  F11"],
	["log", "log", "Battle log"]
]

var fight: Combat
var order := "Assist"
var pending := ""
var busy := false
var pace := 1.0
var current_action := ""
var panel_key := ""
var history: Array[String] = []
var foe_name: String
var decision_seconds := 25.0:
	set(value):
		value = maxf(0.01, value)
		if _round > 0 and not _submitted:
			_deadline += value - decision_seconds
		decision_seconds = value
var _clock: Callable
var _deadline := 0.0
var _round := 0
var _target_round := 0
var _submitted := true

var stage := Formation.new()
var actors: Dictionary
var target_button: Button
var command_menu := BattleMenu.new()
var strip: Panel
var commands: Array[Button] = []
var dock_buttons: Array[Button] = []
var quick := QuickBar.new()
var reward_panel: Panel
var log_text: Label
var info: Label
var pet_info: Label
var chat: LineEdit
var round_text: Label
var time_label: Label
var timer_bar: ProgressBar
var hp_top: ProgressBar
var mana_bar: ProgressBar
var hp_text: Label
var mp_text: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var field := ColorRect.new()
	var tint := ShaderMaterial.new()
	tint.shader = preload("res://assets/battle_field.gdshader")
	field.material = tint
	add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if fight.profile.preferences.pet_guard and not fight.profile.pet.is_empty(): order = "Guard"
	foe_name = "%s   Lv. %d" % [Data.PETS[fight.species].name, fight.enemy_level]
	add_child(stage)
	stage.build(fight, foe_name)
	actors = stage.actors
	target_button = stage.target_button
	target_button.pressed.connect(commit_target)
	stage.impact.connect(_on_impact)
	stage.seal_requested.connect(dispatch.bind("stone"))
	_build_vitals()
	_build_commands()
	_build_dock()
	add_log("A wild %s appeared." % Data.PETS[fight.species].name)
	_begin_turn()

func _build_vitals() -> void:
	var f := S.plate(self, Rect2(7, 7, 224, 95), "azure")
	round_text = S.label(f, Rect2(9, 2, 206, 22), "", 13, S.GOLD, true, true)
	hp_top = Art.meter(f, Rect2(34, 30, 112, 9), "green")
	mana_bar = Art.meter(f, Rect2(34, 47, 112, 9), "blue")
	hp_text = S.label(f, Rect2(149, 24, 68, 19), "", 12, S.CREAM, true)
	mp_text = S.label(f, Rect2(149, 41, 68, 19), "", 12, S.CREAM, true)
	S.label(f, Rect2(7, 24, 24, 19), "HP", 11, S.CREAM, true)
	S.label(f, Rect2(7, 41, 24, 19), "MP", 11, S.CREAM, true)
	var track := S.plate(f, Rect2(6, 62, 212, 27), "inset")
	timer_bar = S.bar(track, Rect2(6, 8, 151, 11), 0, 1, Color("#32a9ff"))
	timer_bar.step = 0.0
	time_label = S.label(track, Rect2(159, 0, 50, 26), "", 14, S.CREAM, true, true)

func _build_commands() -> void:
	strip = S.plate(self, Rect2(size.x - 56, 7, 49, 354), "azure")
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	for i in COMMANDS.size():
		var data: Array = COMMANDS[i]
		var b := S.icon(strip, Rect2(4, 4 + i * 43, 41, 41), data[1], data[2], dispatch.bind(data[0]))
		b.focus_mode = Control.FOCUS_ALL
		b.accessibility_name = data[2]
		# A press held during a timeout cannot trigger on next round's release.
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		commands.append(b)
	add_child(command_menu)
	command_menu.selected.connect(_on_choice)
	command_menu.dismissed.connect(close_panel)

func _build_dock() -> void:
	var bottom := Control.new()
	add_child(bottom)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shortcuts := Art.plate(bottom,Rect2(0,size.y-56,419,56))
	shortcuts.set_anchors_preset(PRESET_BOTTOM_LEFT)
	for i in SHORTCUTS.size():
		var key: String = SHORTCUTS[i]
		var label: String = ["Strike","Skill","Guard","Herb","Seal","Pet order","Flee","Chat"][i]
		var b := Art.keycap(shortcuts,Rect2(3+i*52,2,49,27),"",label+" · F%d" % (5+i),dispatch.bind(key),"glass")
		S.label(b,Rect2(1,1,23,25),"F%d" % (5+i),10,S.GOLD,true)
		S.tex(b,Rect2(23,2,23,23),S.texture(key))
	chat = Art.field(shortcuts,Rect2(4,31,410,22),"Local chat",120)
	chat.text_submitted.connect(func(value: String):
		if not value.strip_edges().is_empty():
			add_log("%s · %s" % [fight.profile.hero_name, value.strip_edges()])
		chat.clear()
		chat.release_focus()
	)
	for b in bottom.find_children("*", "Button", true, false):
		dock_buttons.append(b)
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	log_text = S.label(self, Rect2(10, size.y - 128, size.x - 20, 42), "", 13, Color("#fff3ac"))
	log_text.add_theme_constant_override("outline_size", 4)
	log_text.add_theme_color_override("font_outline_color", Color("#211c26"))
	log_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	log_text.clip_text = true
	log_text.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	var band := S.plate(self, Rect2(1, size.y - 84, size.x - 2, 27), "inset")
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info = S.label(band, Rect2(11, 1, band.size.x - 286, 25), "", 13)
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	info.clip_text = true
	pet_info = S.label(band, Rect2(band.size.x - 274, 1, 197, 25), "", 13, S.GOLD)
	pet_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pet_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	S.place(self,quick,Rect2(size.x-368,size.y-46,368,46))
	quick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quick.build(fight.profile,true)
	quick.chosen.connect(_shortcut)
	quick.notice.connect(add_log)

func _shortcut(key: String) -> void:
	if not _accepts_input(): return
	match key:
		"Assist","Guard": _set_order(key)
		"book": show_panel("pets")
		"skill": select_action("skill")
		"eat","wave","map","fox","hare","slime": add_log("Use that shortcut in the field.")
		_: dispatch(key)

func add_log(message: String) -> void:
	history.append(message)
	log_text.text = "\n".join(history.slice(maxi(0, history.size() - 2)))
	if panel_key == "log":
		command_menu.log_view.add_text("\n" + message)

func _on_impact(event: Dictionary) -> void:
	add_log(event.text)
	_set_vitals(event.hp, event.max_hp, event.mp, event.max_mp, event.enemy_hp)

func _set_vitals(hp: int, max_hp: int, mp: int, max_mp: int, enemy_hp: int) -> void:
	for stat in [[stage.bars.hero, hp, max_hp], [hp_top, hp, max_hp], [mana_bar, mp, max_mp], [stage.bars.enemy, enemy_hp, fight.enemy_max]]:
		stat[0].max_value = stat[2]
		stat[0].value = stat[1]
	hp_text.text = "%d / %d" % [hp, max_hp]
	mp_text.text = "%d / %d" % [mp, max_mp]

func _show_hint() -> void:
	stage.update_inspection(fight, pending.is_empty())
	var subject := "%s    ·    %d / %d HP    ·    Seal at ≤ %d" % [foe_name, fight.enemy_hp, fight.enemy_max, fight.seal_limit()]
	if pending.is_empty():
		info.text = subject
	else:
		var move: String = {"attack": "Strike", "seal": "Seal", "skill": Data.SKILL[fight.profile.job]}[pending]
		info.text = "%s  →  %s    ·    Esc cancels" % [move, subject]
	pet_info.text = "No companion" if fight.profile.pet.is_empty() else "%s   ·   %s" % [Data.PETS[fight.profile.pet].name, order]

func _set_controls(active: bool) -> void:
	quick.locked = not active
	if not active: quick.close_picker()
	for b in quick.slots + quick.tabs: b.disabled = not active
	strip.modulate.a = 1.0 if active else 0.38
	for b in commands:
		b.disabled = not active
	for b in dock_buttons:
		b.disabled = not active
	stage.set_ready_for_input(active)

func _begin_turn() -> void:
	var p := fight.profile
	_round = fight.round_no
	_submitted = false
	current_action = ""
	_set_vitals(p.hp, p.max_hp(), p.mp, p.max_mp(), fight.enemy_hp)
	_set_controls(true)
	_show_hint()
	_deadline = _now() + decision_seconds
	_update_clock(decision_seconds)

func _now() -> float:
	return float(_clock.call()) if _clock.is_valid() else Time.get_ticks_usec() * 0.000001

## Install a test clock in seconds. Gameplay never resets a live deadline.
func use_clock(source: Callable) -> void:
	_clock = source
	if _round > 0 and not _submitted:
		_deadline = _now() + decision_seconds
		_update_clock(decision_seconds)

func time_left() -> float:
	return 0.0 if _submitted else maxf(0.0, _deadline - _now())

func _update_clock(left: float) -> void:
	timer_bar.value = left / decision_seconds
	var urgent := left <= 5.0
	var seconds := "%d s" % ceili(left)
	if time_label.text == seconds:
		return
	time_label.text = seconds
	time_label.add_theme_color_override("font_color", Color("#ff9970") if urgent else S.CREAM)
	round_text.text = "Round %02d    ·    %s" % [_round, "Time is short!" if urgent else "Your turn"]

func _process(_delta: float) -> void:
	tick_clock()

func tick_clock() -> void:
	if _submitted:
		return
	var left := time_left()
	if left <= 0.0:
		submit("timeout", _round)
	else:
		_update_clock(left)

func _accepts_input() -> bool:
	if _submitted:
		return false
	if _now() >= _deadline:
		submit("timeout", _round)
		return false
	return true

func dispatch(key: String) -> void:
	if not _accepts_input():
		return
	quick.close_picker()
	match key:
		"strike": select_action("attack")
		"guard", "herb", "flee": select_action(key)
		"stone": select_action("seal")
		"skill": show_panel("magic" if fight.profile.job == "Diviner" else "skills")
		"magic", "skills", "bag", "pets", "log": show_panel(key)
		"book": toggle_order()
		"map", "dove": add_log("Finish the encounter to return to the field.")
		"chat": chat.grab_focus()
		"smile": add_log(fight.profile.hero_name + " waves.")

func show_panel(key: String) -> void:
	_cancel_target()
	if panel_key == key:
		close_panel()
		return
	panel_key = key
	command_menu.show_list(key, fight, order, history)

func close_panel() -> void:
	panel_key = ""
	command_menu.hide()

func _on_choice(action: String, expected_round: int) -> void:
	if panel_key.is_empty() or expected_round != _round or not _accepts_input():
		return
	if action in ["Assist", "Guard"]:
		_set_order(action)
	else:
		select_action(action)

func toggle_order() -> void:
	if _accepts_input():
		_set_order("Guard" if order == "Assist" else "Assist")

func _set_order(value: String) -> void:
	if fight.profile.pet.is_empty():
		add_log("No active companion.")
		return
	order = value
	add_log("Companion order · " + order)
	_show_hint()
	if panel_key == "pets":
		command_menu.show_list(panel_key, fight, order, history)

func select_action(action: String) -> void:
	if not _accepts_input():
		return
	close_panel()
	_cancel_target()
	var reason := fight.unavailable(action)
	if not reason.is_empty():
		add_log(reason)
		return
	if action in ["attack", "skill", "seal"]:
		pending = action
		_target_round = _round
		stage.set_targeting(true)
		_show_hint()
	else:
		submit(action, _round)

func _cancel_target() -> void:
	pending = ""
	_target_round = 0
	stage.set_targeting(false)
	if not _submitted:
		_show_hint()

func commit_target() -> void:
	if not pending.is_empty():
		submit(pending, _target_round)

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if e.keycode >= KEY_1 and e.keycode <= KEY_8:
		if _accepts_input(): quick.activate(e.keycode-KEY_1)
	elif e.keycode >= KEY_F5 and e.keycode <= KEY_F12:
		dispatch(SHORTCUTS[e.keycode - KEY_F5])
	elif e.keycode == KEY_ESCAPE:
		if _accepts_input():
			if quick.close_picker(): pass
			elif pending.is_empty():
				close_panel()
			else:
				_cancel_target()
	else:
		return
	get_viewport().set_input_as_handled()

## The only route to Combat.resolve. Capture the turn number in menu and
## target callbacks. Recheck the monotonic deadline even before a frame tick.
func submit(action: String, expected_round: int) -> bool:
	if _submitted or _round != expected_round or not fight.outcome.is_empty():
		return false
	if _now() >= _deadline:
		action = "timeout"
	elif action == "timeout":
		return false
	if not fight.resolve(action, order):
		return false
	_submitted = true
	busy = true
	current_action = action
	close_panel()
	_cancel_target()
	_set_controls(false)
	info.text = "Time expired. The enemy moves." if action == "timeout" else "Resolving actions…"
	round_text.text = "Round %02d    ·    Resolving" % _round
	timer_bar.value = 0.0
	time_label.text = "—"
	_play_turn()
	return true

func _play_turn() -> void:
	for event in fight.events:
		await stage.play_event(event, current_action, fight.profile.job, pace)
	busy = false
	if fight.outcome.is_empty():
		_begin_turn()
	else:
		result()

func result() -> void:
	var p := fight.profile
	round_text.text = "Round %02d    ·    %s" % [_round, fight.outcome]
	info.text = fight.outcome
	var dim := S.shade(self, 0.24, true)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Keep both silhouettes visible behind the outcome, even at 800 × 600.
	reward_panel = S.plate(dim, Rect2((size.x - 276) * 0.5, 81, 276, 168), "paper")
	reward_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var cap := S.plate(reward_panel, Rect2(7, 7, 262, 32), "azure")
	S.label(cap, Rect2(1, 0, 260, 32), fight.outcome, 18, S.GOLD, true, true)
	var msg := "Gained 12 XP."
	match fight.outcome:
		"Sealed": msg = "%s recorded.   +12 XP" % Data.PETS[fight.species].name
		"Defeated": msg = "The Keeper will help you recover."
		"Escaped": msg = "You escaped safely."
	S.label(reward_panel, Rect2(9, 42, 258, 30), msg, 14, S.INK, true)
	S.label(reward_panel, Rect2(9, 73, 258, 24), "Lv. %d    ·    %d / %d XP" % [p.level, p.xp, p.level * 24], 13, S.INK, true)
	var back := S.button(reward_panel, Rect2(61, 115, 154, 33), "Return to field", finished.emit, true)
	back.focus_mode = Control.FOCUS_ALL
	back.grab_focus()
