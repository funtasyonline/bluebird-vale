extends Node2D
const Figure = preload("res://scripts/figure.gd")
const SUITS = [Color("#3461b1"), Color("#32895a"), Color("#ba414c")]
const HAIR = {"human": Color("#79462c"), "elf": Color("#ecc376"), "dwarf": Color("#ae5a36")}
var art := Sprite2D.new()
var walk := false
var phase := 0.0
var clock := 0.0
var facing := 1
var model := ""
var appearance: Array = []
var portrait := SubViewport.new()
var figure: Figure
var shadow := Sprite2D.new()
var last_frame := -2
var heading_drawn := -1

func stage() -> void:
	portrait.size = Vector2i(136, 154)
	portrait.transparent_bg = true
	portrait.world_3d = World3D.new()
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(portrait)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f2eaff")
	env.ambient_light_energy = 0.44
	portrait.world_3d.environment = env
	var camera := Camera3D.new()
	portrait.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.57
	camera.look_at_from_position(Vector3(0, 4.5, 8), Vector3(0, 1.07, 0), Vector3.UP)
	camera.current = true
	for info in [[Vector3(-42, -36, 0), 1.02, Color("#fff1d8")], [Vector3(-32, 150, 0), 0.32, Color("#ffe7bc")]]:
		var light := DirectionalLight3D.new()
		portrait.add_child(light)
		light.rotation_degrees = info[0]
		light.light_energy = info[1]
		light.light_color = info[2]
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment(){ COLOR=vec4(0.095,0.053,0.067,texture(TEXTURE,UV).a*0.74); }"
	var ink := ShaderMaterial.new()
	ink.shader = shader
	shadow.material = ink
	for sprite in [shadow, art]:
		sprite.centered = false
		sprite.offset = Vector2(-68, -136)
		sprite.texture = portrait.get_texture()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)

func setup(key: String, height: float, dye: int = -1, p = null) -> void:
	if not portrait.get_parent():
		stage()
	var suit: Color = SUITS[clampi(dye, 0, 2)]
	var hair: Color = HAIR.get(key, Color.BROWN)
	var skin := Color("#efbd95")
	if p != null:
		if p.suit_color.a > 0:
			suit = p.suit_color
		if p.hair_color.a > 0:
			hair = p.hair_color
		skin = p.skin_color
	var look: int = p.look if p != null else 0
	var feminine: bool = p.feminine if p != null else false
	var signature := [key, height, suit, hair, skin, look, feminine]
	if signature == appearance:
		return
	appearance = signature
	if figure:
		portrait.remove_child(figure)
		figure.queue_free()
	model = key
	figure = Figure.new()
	portrait.add_child(figure)
	figure.build(key, suit, hair, skin, look, feminine)
	var native: float = {"dwarf": 107, "slime": 62, "fox": 98, "hare": 113}.get(key, 120)
	var k := height / native
	art.scale = Vector2.ONE * k
	shadow.transform = Transform2D(Vector2(k, 0), Vector2(-0.42 * k, -0.19 * k), Vector2(0, 1))
	last_frame = -2
	draw_pose(-1)

func step_direction(motion: Vector2) -> void:
	if motion.length_squared() > 0.001:
		facing = posmod(roundi(atan2(motion.x, motion.y / 0.64) / (PI / 4)), 8)

func face(delta_x: float) -> void:
	step_direction(Vector2(delta_x, absf(delta_x) * 0.35))

func _process(delta: float) -> void:
	if not figure or not is_visible_in_tree():
		return
	if walk:
		clock += delta * 10
	var frame := posmod(floori((clock + phase) * 12 / TAU), 12) if walk else - 1
	if frame != last_frame or facing != heading_drawn:
		draw_pose(frame)

func draw_pose(frame: int) -> void:
	last_frame = frame
	heading_drawn = facing
	figure.rotation.y = facing * PI / 4
	figure.pose(TAU * frame / 12, walk)
	portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
