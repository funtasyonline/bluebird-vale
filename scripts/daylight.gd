extends Node2D
## Runs before HUD and nameplates on the outdoor canvas. Screen sampling
## and lamps are in world space so they track the camera at every zoom.
const Grade = preload("res://assets/cast/daylight.gdshader")
var shader := ShaderMaterial.new()
var lamps := PackedVector2Array()
var view := Rect2()
var night := 0.
var last_minute := -1
var fraction := 0.

func _init(area) -> void:
	z_index = 2
	shader.shader = Grade
	material = shader
	for prop in area.scenery:
		if prop.kind == "cedar_lantern":
			lamps.append(prop.pos+Vector2.UP*prop.width*1.34)
	for key in area.points:
		var point: Dictionary = area.points[key]
		if point.kind=="door" or point.has("front"):
			lamps.append(point.get("front",point.pos) + Vector2(0,-42))

func update_time(minutes: int, delta: float, focus: Vector2) -> void:
	if minutes != last_minute:
		last_minute = minutes
		fraction = 0.
	fraction = minf(1.,fraction+delta)
	var hour := (minutes%1440 + fraction)/60.
	var distance := absf(hour-12.)
	night = smoothstep(5.65,7.25,distance)
	var sunset := smoothstep(3.9,5.85,distance)
	shader.set_shader_parameter("night",night)
	shader.set_shader_parameter("twilight",sunset)
	shader.set_shader_parameter("sun_side",signf(hour-12.))
	shader.set_shader_parameter("focus",focus+Vector2(0,-30))
	var viewport := get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	if view.encloses(viewport) and view.size.x < viewport.size.x + 500.: return
	view = viewport.grow(96.)
	var passing := PackedVector2Array()
	for point in lamps:
		if view.grow(165.).has_point(point): passing.append(point)
	shader.set_shader_parameter("light_count",mini(8,passing.size()))
	passing.resize(8)
	shader.set_shader_parameter("lights",passing)
	queue_redraw()

func _draw() -> void:
	draw_rect(view,Color.WHITE)
