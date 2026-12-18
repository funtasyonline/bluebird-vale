extends CanvasLayer
## Cover the camera, field HUD and arena together, including during a resize.
const FADE_OUT := 0.22
const HOLD := 0.06
const FADE_IN := 0.32

var cover := ColorRect.new()
var sweep := AudioStreamPlayer.new()
var fanfare := AudioStreamPlayer.new()
var variant := -1
var _sounds: Array[AudioStreamWAV] = []
const WIPE = """
shader_type canvas_item;
uniform int shape;
void fragment() {
	float t = COLOR.a;
	vec2 p = abs(UV * 2.0 - 1.0);
	float d = 0.0;
	if (shape == 0) {
		// Interlaced shutters, closing from the middle.
		d = p.x * 0.64 + 0.32 * step(0.5, fract(UV.y * 38.0));
	} else if (shape == 1) {
		// Diamond iris.
		d = 1.0 - (p.x + p.y) * 0.5;
	} else if (shape == 2) {
		vec2 cell = floor(UV * vec2(14.0,10.0));
		d = (cell.x + cell.y) / 32.0 + mod(cell.x + cell.y, 2.0) * 0.24;
	}
	if (shape >= 0) {
		COLOR.a = smoothstep(d, d + 0.16, t * 1.17);
	}
}
"""

func _ready() -> void:
	layer = 2
	add_child(sweep)
	sweep.bus = "Sound"
	sweep.volume_db = -10.
	add_child(fanfare)
	fanfare.bus = "Music"
	fanfare.stream = preload("res://assets/audio/victory.wav")
	var shader := Shader.new()
	shader.code = WIPE
	cover.material = ShaderMaterial.new()
	cover.material.shader = shader
	for i in 3: _sounds.append(_rush(i))
	add_child(cover)
	cover.color = Color(0,0,0,0)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _input(_event: InputEvent) -> void:
	# Also swallow shortcuts and Enter on the focused return button.
	if visible: get_viewport().set_input_as_handled()

func play(change_view: Callable, windup := 0., entering := true) -> void:
	show()
	if entering:
		variant = (variant + 1) % _sounds.size()
		sweep.stream = _sounds[variant]
	cover.material.set_shader_parameter("shape",variant if entering else -1)
	if windup > 0.: await get_tree().create_timer(windup).timeout
	if entering and DisplayServer.get_name() != "headless": sweep.play()
	await _fade_to(1.0,FADE_OUT)
	change_view.call()
	# Start a fresh tween so a slow frame cannot skip past the blackout.
	await _fade_to(0.0,FADE_IN,HOLD)
	hide()

func victory(change_view: Callable) -> void:
	# Keep the cue alive across the scene change and finish at field reveal.
	var cheers := maxf(0.,fanfare.stream.get_length()-FADE_OUT-HOLD-FADE_IN)
	if DisplayServer.get_name()!="headless": fanfare.play()
	await play(change_view,cheers,false)
	fanfare.stop()

func rescue(profile, change_view: Callable) -> void:
	show()
	cover.material.set_shader_parameter("shape",-1)
	await _fade_to(1.,FADE_OUT)
	var rescue_scene := preload("res://scripts/rescue.gd").new()
	cover.add_child(rescue_scene)
	await rescue_scene.carry(profile)
	rescue_scene.queue_free()
	change_view.call()
	await _fade_to(0.,FADE_IN,HOLD)
	hide()

func _fade_to(alpha: float, duration: float, delay := 0.0) -> void:
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(cover,"color:a",alpha,duration).set_delay(delay)
	await fade.finished

# A short, non-tonal sweep. The low transient lands at full blackout.
func _rush(kind: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var bytes := PackedByteArray()
	var count := int((FADE_OUT+HOLD+FADE_IN)*stream.mix_rate)
	bytes.resize(count*2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 708+kind
	var wind := 0.
	var low := 0.
	for i in count:
		var t := float(i)/stream.mix_rate
		var x := noise.randf_range(-1.,1.)
		var peak := smoothstep(0.,FADE_OUT,t)*(1.-smoothstep(FADE_OUT,.56,t))
		wind += (x-wind)*(.04+(.15+kind*.1)*peak)
		low += (x-low)*.028
		var pulse := 1. if kind == 1 else .77+.23*sin((95. if kind == 0 else 52.)*t)
		var thud := exp(-absf(FADE_OUT-t)*27.)
		var value := wind*peak*pulse + low*thud*3.
		bytes.encode_s16(i*2,int(clampf(value,-1.,1.)*30500))
	stream.data = bytes
	return stream
