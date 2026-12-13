extends CanvasLayer
## Cover the camera, field HUD and arena together, including during a resize.
const FADE_OUT := 0.22
const HOLD := 0.06
const FADE_IN := 0.32

var cover := ColorRect.new()

func _ready() -> void:
	layer = 2
	add_child(cover)
	cover.color = Color(0,0,0,0)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _input(_event: InputEvent) -> void:
	# Also swallow shortcuts and Enter on the focused return button.
	if visible: get_viewport().set_input_as_handled()

func play(change_view: Callable, windup := 0.) -> void:
	show()
	await _fade_to(1.0,FADE_OUT,windup)
	change_view.call()
	# Start a fresh tween so a slow frame cannot skip past the blackout.
	await _fade_to(0.0,FADE_IN,HOLD)
	hide()

func _fade_to(alpha: float, duration: float, delay := 0.0) -> void:
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(cover,"color:a",alpha,duration).set_delay(delay)
	await fade.finished
