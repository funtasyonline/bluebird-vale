extends Node2D
## One orthographic, foot-anchored stage per visible miniature. The stage is
## allocated on first appearance and redrawn only when a pose changes.
const Figure = preload("res://scripts/figure.gd")
const SUITS = [Color("#31549d"), Color("#286653"), Color("#ad3942")]
const HAIR = {"human": Color("#74381f"), "elf": Color("#d9a350"), "dwarf": Color("#9a492b")}
const HEIGHTS = {"human": 2.37, "elf": 2.37, "dwarf": 2.09, "fox": 1.75, "hare": 1.93, "slime": 0.955}
# Measured on the standing cast in Blender. A 2.605-unit human is 1.78 m
# including boots and hair. HEIGHTS is the portrait framing, not the silhouette.
const METRES_PER_UNIT = {"human":.684, "elf":.684, "dwarf":.684, "fox":.36, "hare":.309, "slime":.458}
const PIXELS_PER_METRE := 44.0

static func field_height(id: String) -> float:
	return HEIGHTS[id] * METRES_PER_UNIT[id] * PIXELS_PER_METRE

const FRUSTUM := 3.68
const ELEVATION := 0.42
const FOCUS := 1.15
const ACTION_SECONDS := 0.24

var walk := false
var phase := 0.0
var facing := 1
var model := ""
var persona := ""
var preview := false
var portrait: SubViewport
var figure: Figure
var art: Sprite2D
var shadow: Sprite2D
var appearance: Array = []
var _height := 0.0
var _age := 0.0
var _stride := 0.0
var _hit := 0.0
var _frame := -1
var _heading := -1
var _moving := false
var _gesture := ""
var _gesture_time := 0.0
var _bubble: Label
static var _outline: ShaderMaterial
static var _shade: ShaderMaterial

# A soft, warm silhouette stroke makes the sprites readable over both dark
# carpet and pale stone. The same alpha mask projects a short cast shadow.
static func _ink(source: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type canvas_item; " + source
	return material

func _stage() -> void:
	portrait = SubViewport.new()
	portrait.transparent_bg = true
	portrait.world_3d = World3D.new()
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	portrait.msaa_3d = Viewport.MSAA_2X
	add_child(portrait)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	portrait.world_3d.environment = env
	var camera := Camera3D.new()
	portrait.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FRUSTUM
	var aim := Vector3.UP * FOCUS
	camera.look_at_from_position(aim + Vector3(0, sin(ELEVATION), cos(ELEVATION)) * 8, aim, Vector3.UP)
	camera.current = true
	if not _outline:
		_outline = _ink("""
			varying vec4 tint;
			void vertex(){ tint = COLOR; }
			void fragment() {
				vec2 d = TEXTURE_PIXEL_SIZE * 1.15;
				vec4 p = texture(TEXTURE, UV);
				float rim = texture(TEXTURE, UV + vec2(d.x, 0.0)).a + texture(TEXTURE, UV - vec2(d.x, 0.0)).a
					+ texture(TEXTURE, UV + vec2(0.0, d.y)).a + texture(TEXTURE, UV - vec2(0.0, d.y)).a;
				float a = p.a + (1.0-p.a) * min(0.84, rim * 0.45);
				COLOR = vec4(mix(vec3(0.105,0.052,0.083), p.rgb, p.a), a) * tint;
			}
		""")
		_shade = _ink("""
			void fragment() {
				vec2 d = TEXTURE_PIXEL_SIZE * vec2(2.4, 5.0);
				float a = texture(TEXTURE,UV).a * 2.0 + texture(TEXTURE, UV+d).a + texture(TEXTURE, UV-d).a
					+ texture(TEXTURE, UV+vec2(-d.x,d.y)).a + texture(TEXTURE,UV+vec2(d.x,-d.y)).a;
				COLOR = vec4(0.067, 0.032, 0.075, a * 0.081);
			}
		""")
	shadow = Sprite2D.new()
	art = Sprite2D.new()
	shadow.material = _shade
	art.material = _outline
	for layer in [shadow, art]:
		layer.centered = false
		layer.texture = portrait.get_texture()
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(layer)
	get_viewport().size_changed.connect(_resize_portrait)

func _resize_portrait() -> void:
	# Keep the world-space height independent of the supersampling factor.
	if not is_inside_tree():
		return
	var big := _height > 115 or get_viewport().get_window().size.y >= 1000
	# A fox at full extension needs another tail's width at headings 2/6.
	var width := 336 if model == "fox" else 256
	portrait.size = Vector2i(width * 3 / 2, 432) if big else Vector2i(width, 288)
	var origin := Vector2(0.5, 0.5 + FOCUS * cos(ELEVATION) / FRUSTUM)
	art.offset = -origin * Vector2(portrait.size)
	shadow.offset = art.offset
	var native: float = HEIGHTS.get(model, 2.30)
	var k := _height * FRUSTUM / (portrait.size.y * native)
	art.scale = Vector2.ONE * k
	shadow.transform = Transform2D(Vector2(k, 0), Vector2(-0.34 * k, 0.18 * k), Vector2(0, 1))
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()

func _draw() -> void:
	if not portrait:
		return
	var foot := _height * (0.44 if model == "slime" else 0.34 if model in ["fox", "hare"] else 0.21)
	draw_set_transform(Vector2(1, 0), 0, Vector2(1, 0.39))
	for i in range(9):
		draw_circle(Vector2.ZERO, foot * (1.15 - 0.072 * i), Color(0.085, 0.04, 0.08, 0.066), true, -1, true)

func setup(key: String, height: float, dye: int = -1, p = null) -> void:
	if not portrait:
		_stage()
	var suit: Color = SUITS[clampi(dye, 0, 2)]
	var hair: Color = HAIR.get(key, Color.BROWN)
	var skin := Color("#f2b98d")
	var look := 0
	var feminine := false
	var job := ""
	var equipment: Dictionary = {}
	if p != null:
		if p.suit_color.a > 0:
			suit = p.suit_color
		if p.hair_color.a > 0:
			hair = p.hair_color
		skin = p.skin_color
		look = p.look
		feminine = p.feminine
		job = p.job
		equipment = p.equipment.duplicate()
	# Include a snapshot of the gear because the profile is mutated in place.
	var signature := [key, height, suit, hair, skin, look, feminine, job, equipment, persona]
	if signature == appearance:
		return
	appearance = signature
	if figure:
		portrait.remove_child(figure)
		figure.queue_free()
	model = key
	_height = height
	_resize_portrait()
	figure = Figure.new()
	portrait.add_child(figure)
	figure.build(key, suit, hair, skin, look, feminine, persona, job, equipment)
	_pose()

func step_direction(motion: Vector2) -> void:
	if motion.length_squared() > 0.001:
		facing = posmod(roundi(atan2(motion.x, motion.y / 0.64) / (PI / 4)), 8)

func face(delta_x: float) -> void:
	step_direction(Vector2(delta_x, absf(delta_x) * 0.35))

func strike() -> void:
	_hit = 1.0
	_pose()

func recoil() -> void:
	_hit = -1.0
	_pose()

func perform(expression: String) -> void:
	if is_instance_valid(_bubble): _bubble.queue_free()
	if expression in ["Joy","Sad","Surprise","Heart"]:
		var text: String = {"Joy":"^‿^","Sad":"T_T","Surprise":"!","Heart":"♥"}[expression]
		_bubble = preload("res://scripts/skin.gd").label(self,Rect2(-34,-_height-58,68,34),text,24,Color("#ff98ae") if expression=="Heart" else Color("#ffe578"),true)
		_bubble.z_index = 6
		var fx := _bubble.create_tween()
		fx.tween_property(_bubble,"position:y",-_height-67,0.28)
		fx.tween_property(_bubble,"modulate:a",0.,.34).set_delay(.92)
		fx.tween_callback(_bubble.queue_free)
	else:
		_gesture = expression
		_gesture_time = 1.35

func _process(delta: float) -> void:
	if not figure or not is_visible_in_tree():
		return
	_age += delta
	if walk:
		_stride = fmod(_stride + delta * 15.5, TAU)
	var changing := _hit != 0.0 or _gesture_time>0.0
	_gesture_time = maxf(0.,_gesture_time-delta)
	_hit = move_toward(_hit, 0.0, delta / ACTION_SECONDS)
	var frame := floori((_age + phase) * (24.0 if walk or changing else 12.0 if preview else 7.0))
	if frame == _frame and facing == _heading and walk == _moving and not changing:
		return
	# Hidden villagers outside the camera should not render idle frames.
	var screen := get_global_transform_with_canvas().origin
	if not get_viewport_rect().grow(_height * 1.5).has_point(screen):
		return
	_frame = frame
	_pose()

func _pose() -> void:
	if not figure:
		return
	_heading = facing
	_moving = walk
	figure.rotation.y = facing * PI / 4
	figure.pose(_stride, walk, (_age + phase) * (1.35 if preview else 1.0), _hit)
	if _gesture_time>0:
		var t := 1.0-_gesture_time/1.35
		var amount := sin(t*PI)
		match _gesture:
			"Spin": figure.rotation.y += TAU*t
			"Bow": figure.chest.rotation.x += amount*.84
			"Wave":
				figure.arms[1].rotation.z += 1.62*amount
				figure.elbows[1].rotation.z += (1.04+.57*sin(t*TAU*3))*amount
			"Cheer":
				for i in 2: figure.arms[i].rotation.z += (2*i-1)*2.38*amount
				figure.body.position.y += absf(sin(t*TAU))*.18
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
