extends Control
## A fixed formation over the live field. Unit movement and all effects use
## local coordinates so resizing mid-charge also moves the attack's destination.

signal impact(event: Dictionary)

const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Combat = preload("res://scripts/combat.gd")
const Data = preload("res://scripts/profile.gd")
const Spell = preload("res://scripts/spell.gd")
const Sound = preload("res://scripts/battle_sound.gd")
const PLACES = {"enemy": Vector2(218, 241), "hero": Vector2(520, 368), "pet": Vector2(624, 420)}
const HEIGHTS = {"fox": 77, "hare": 78, "slime": 53, "dwarf": 95}
const IDLE := Color("#edeadcbd")
const TARGET := Color("#ffdc51")
signal seal_requested
var actors := {}
var bars := {}
var target_button: Button
var ring: Line2D
var nameplate: Label
var indicator: Polygon2D
var seal_button: Button
var inspect: Panel
var inspector_text: Label
var hitbox := Rect2()
var choosing := false
var target_frame: Panel
var sound := Sound.new()

func build(fight: Combat, foe_name: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	size = Vector2(800, 600)
	position = (get_parent().size - size) * 0.5
	add_child(sound)
	var p := fight.profile
	var models := {"enemy": fight.species, "hero": p.race.to_lower(), "pet": p.pet}
	var units := Node2D.new()
	units.y_sort_enabled = true
	for key in models:
		var model: String = models[key]
		if model.is_empty():
			continue
		var loop := Line2D.new()
		var radius := 48 if key == "enemy" else 39 if key == "hero" else 34
		for i in range(49):
			var angle := TAU * i / 48
			loop.add_point(Vector2(cos(angle) * radius, sin(angle) * radius * .34))
		loop.width = 1.6
		loop.default_color = IDLE
		loop.position = PLACES[key]
		loop.antialiased = true
		add_child(loop)
		if key == "enemy":
			ring = loop
		var unit := Actor.new()
		units.add_child(unit)
		unit.position = PLACES[key]
		actors[key] = unit
	add_child(units)
	for key in actors:
		var unit: Actor = actors[key]
		var model: String = models[key]
		var height: int = HEIGHTS.get(model, 108)
		if key == "enemy": height += 16
		unit.setup(model, height, p.dye if key == "hero" else -1, p if key == "hero" else null)
		unit.step_direction(Vector2(1, 0.65) if key == "enemy" else Vector2(-1, -0.65))
		if key != "pet":
			bars[key] = S.bar(unit, Rect2(-37, 18, 74, 6), 1, 1, Color("#ed4947" if key=="enemy" else "#26cc75"))
	indicator = Polygon2D.new()
	indicator.polygon = PackedVector2Array([Vector2(-8, -4), Vector2(0, -1), Vector2(8, -4), Vector2(0, 7)])
	indicator.color = TARGET
	indicator.position = PLACES.hero + Vector2(0, -132)
	add_child(indicator)
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(indicator, "position:y", indicator.position.y - 5, 0.55)
	bob.tween_property(indicator, "position:y", indicator.position.y, 0.55)
	target_frame = S.plate(self, Rect2(PLACES.enemy + Vector2(-83, -132), Vector2(166, 26)), "azure")
	target_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nameplate = S.label(target_frame, Rect2(3, 0, 160, 26), foe_name, 13, S.CREAM, true, true)
	hitbox = Rect2(PLACES.enemy + Vector2(-60, -102), Vector2(120, 118))
	inspect = S.plate(self, Rect2(PLACES.enemy + Vector2(64,-90), Vector2(164,60)), "paper")
	inspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspector_text = S.label(inspect,Rect2(8,5,148,50),"",12,S.INK,true)
	inspect.hide()
	seal_button = S.button(self, Rect2(PLACES.enemy + Vector2(-62,31),Vector2(124,28)), "Seal   ·   F9", seal_requested.emit,true)
	seal_button.tooltip_text = "Choose Seal, then select the wild pet to use one stone."
	seal_button.hide()
	target_button = Button.new()
	target_button.flat = true
	target_button.modulate.a = 0
	target_button.accessibility_name = foe_name
	target_button.mouse_default_cursor_shape = Control.CURSOR_CROSS
	S.place(self, target_button, hitbox)
	target_button.focus_mode = Control.FOCUS_ALL
	target_button.focus_entered.connect(highlight.bind(true))
	target_button.focus_exited.connect(highlight.bind(false))
	target_button.mouse_entered.connect(highlight.bind(true))
	target_button.mouse_exited.connect(func(): highlight(target_button.has_focus()))
	target_button.hide()

func update_inspection(fight: Combat, show_seal: bool) -> void:
	var element: String = Data.PETS[fight.species].element
	inspector_text.text = "%s  ·  %d / %d HP\nSeal at %d HP or less" % [element, fight.enemy_hp, fight.enemy_max, fight.seal_limit()]
	seal_button.visible = choosing and show_seal and fight.allowed("seal")

func _process(_delta: float) -> void:
	if not choosing: return
	inspect.visible = hitbox.has_point(get_local_mouse_position()) or target_button.visible

func highlight(active: bool) -> void:
	active = active and target_button.visible
	ring.default_color = TARGET if active else IDLE
	ring.width = 3.2 if active else 1.6
	nameplate.add_theme_color_override("font_color", TARGET if active else S.CREAM)

func set_targeting(active: bool) -> void:
	target_button.visible = active
	target_button.disabled = not active
	if active:
		target_button.grab_focus()
	highlight(active)

func set_ready_for_input(ready_for_input: bool) -> void:
	indicator.visible = ready_for_input
	target_frame.visible = ready_for_input
	choosing = ready_for_input
	if not choosing:
		inspect.hide()
		seal_button.hide()

func projectile(start: Vector2, end: Vector2, effect: String, pace: float) -> void:
	var spell := Spell.new()
	spell.effect = effect
	spell.position = start
	spell.rotation = start.angle_to_point(end)
	add_child(spell)
	var launch := create_tween().set_parallel()
	launch.tween_property(spell, "position", end, 0.39 * pace)
	launch.tween_property(spell, "progress", 1.0, 0.39 * pace)
	await launch.finished
	spell.queue_free()

func burst(point: Vector2, effect: String, pace: float) -> void:
	var spark := Spell.new()
	spark.effect = effect
	spark.position = point
	add_child(spark)
	var rise := create_tween()
	rise.tween_property(spark, "progress", 1.0, (0.53 if effect == "swirl" else 0.16) * pace)
	rise.tween_callback(spark.queue_free)

func floating_word(target: Actor, value: String, pace: float) -> void:
	var color := Color("#98ffb0") if value.begins_with("+") else S.CREAM
	var word := S.label(self, Rect2(target.position + Vector2(-78, -130), Vector2(156, 32)), value, 22, color, true, true)
	word.add_theme_constant_override("outline_size", 5)
	var rise := create_tween().set_parallel()
	rise.tween_property(word, "position:y", word.position.y - 24, 0.46 * pace)
	rise.tween_property(word, "modulate:a", 0.0, 0.17 * pace).set_delay(0.29 * pace)
	rise.chain().tween_callback(word.queue_free)

func play_event(event: Dictionary, action: String, job: String, pace: float) -> void:
	var unit: Actor = actors[event.actor]
	var target: Actor = actors[event.target]
	var start := unit.position
	var ranged: bool = event.actor == "hero" and (action == "seal" or (action == "skill" and job == "Diviner"))
	var center := target.position + Vector2(0, -42)
	if unit != target:
		unit.step_direction(target.position - start)
		if ranged:
			unit.strike()
			await projectile(start + Vector2(0, -46), center, "stone" if action == "seal" else "fire", pace)
		else:
			var end := target.position + target.position.direction_to(start) * 55
			unit.walk = true
			var charge := create_tween()
			charge.tween_property(unit, "position", end, 0.39 * pace)
			await charge.finished
			unit.walk = false
			unit.strike()
	impact.emit(event)
	var missed: bool = event.get("miss", false) or event.amount == "Miss"
	if missed:
		sound.cue("miss")
	elif unit != target:
		if action == "seal":
			sound.cue("seal")
			burst(target.position, "swirl", pace)
		else:
			sound.cue("fire" if ranged else "hit")
			burst(center, "hit", pace)
			target.recoil()
		target.modulate = Color(1.6, 1.28, 0.94)
		create_tween().tween_property(target, "modulate", Color.WHITE, 0.20 * pace)
	elif not event.amount.is_empty():
		sound.cue("guard" if event.amount == "Guard" else "timeout" if action == "timeout" else "heal")
	if missed or not event.amount.is_empty():
		floating_word(target, "Miss" if missed else event.amount, pace)
	if unit != target and not ranged:
		await get_tree().create_timer(0.23 * pace).timeout
		unit.walk = true
		var retreat := create_tween()
		retreat.tween_property(unit, "position", start, 0.31 * pace)
		await retreat.finished
		unit.walk = false
	else:
		await get_tree().create_timer((0.55 if missed or not event.amount.is_empty() else 0.20) * pace).timeout
