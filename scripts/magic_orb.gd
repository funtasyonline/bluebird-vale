extends Sprite2D
## The actual companion animates inside a small orthographic portrait. Glass
## and highlights stay in screen space as the traveler changes direction.
const Figure = preload("res://scripts/figure.gd")
const Glass = preload("res://assets/cast/magic_orb.gdshader")
const DIAMETER := .70
var species := ""
var radius := 0.
var _center_y := 0.
var _elapsed := 0.
var _frame := -1
var _stage := SubViewport.new()
var _pet := Figure.new()

func setup(id: String, tint: Color, pet_height: float, traveler_height: float) -> void:
	species = id
	radius = traveler_height * .18
	anchor(traveler_height)
	var pixels := 256 if traveler_height > 125. else 128
	scale = Vector2.ONE * (radius * 2. / (pixels * DIAMETER))
	_stage.size = Vector2i(pixels,pixels)
	_stage.transparent_bg = true
	_stage.world_3d = World3D.new()
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	_stage.msaa_3d = Viewport.MSAA_2X
	add_child(_stage)
	var camera := Camera3D.new()
	_stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Wider silhouettes need room for a tail, shell or spread legs.
	var fit: float = {"slime":.52,"water_spider":.51,"metal_slug":.55,"earth_slime":.57,
		"fox":.64,"wood_rat":.65,"dark_sheep":.64,"fire_beetle":.59}.get(id,.73)
	camera.size = pet_height / (DIAMETER * fit)
	var aim := Vector3.UP * pet_height * .49
	camera.look_at_from_position(aim + Vector3(0,1.8,8), aim, Vector3.UP)
	_stage.add_child(_pet)
	_pet.build(id,Color.WHITE,Color.WHITE,Color.WHITE,0,false,"","",{})
	texture = _stage.get_texture()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var glass := ShaderMaterial.new()
	glass.shader = Glass
	glass.set_shader_parameter("tint",tint)
	material = glass
	_process(0.)

func anchor(top: float) -> void:
	_center_y = -top - radius * 1.25 - 2.
	_hover()

func overhead_height() -> float:
	return -_center_y + radius * 1.12

func _hover() -> void:
	position.y = _center_y + sin(_elapsed * 2.55) * radius * .12

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_elapsed += delta
	_hover()
	var next_frame := floori(_elapsed * 12.)
	if next_frame == _frame: return
	_frame = next_frame
	_pet.rotation.y = .42 + sin(_elapsed * 1.35) * .27
	_pet.pose(0.,false,_elapsed,0.)
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
