extends Node2D
const Interface = preload("res://scripts/skin.gd")
var art := Sprite2D.new()
var walk := false
var clock := 0.0
var tall := 75.0
var width_ratio := 0.40
var phase := 0.0
var front: Texture2D
var back: Texture2D

func setup(key: String, height: float, dye: int = -1) -> void:
	if not art.get_parent():
		add_child(art)
	tall = height
	front = Interface.texture(key)
	back = Interface.texture(key + "_back")
	set_pose(front)
	art.material = Interface.dye_material(maxi(0,dye))
	queue_redraw()

func set_pose(texture: Texture2D) -> void:
	var looking_right := art.scale.x < 0
	art.texture = texture
	art.centered = false
	var dims := art.texture.get_size()
	art.offset = Vector2(-dims.x / 2.0, -dims.y)
	art.scale = Vector2(-1 if looking_right else 1,1) * (tall / dims.y)
	width_ratio = clampf(dims.x/dims.y*0.43,0.18,0.54)

func step_direction(motion: Vector2) -> void:
	face(motion.x)
	var texture := back if motion.y < -0.2 else front
	if absf(motion.y) > 0.2 and texture != art.texture:
		set_pose(texture)

func face(delta_x: float) -> void:
	if absf(delta_x) > 0.5:
		art.scale.x = absf(art.scale.x) * (-1.0 if delta_x > 0 else 1.0)

func _process(delta: float) -> void:
	clock += delta * (10.0 if walk else 2.0)
	art.position.y = -absf(sin(clock + phase)) * (4.1 if walk else 1.1)
	art.rotation = sin(clock + phase) * (0.035 if walk else 0.006)
	if art.material:
		art.material.set_shader_parameter("stride",sin(clock + phase) if walk else 0.0)

func _draw() -> void:
	draw_set_transform(Vector2(1,-1),0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO, tall*width_ratio, Color(0.12,0.13,0.10,0.27),true,-1,true)

