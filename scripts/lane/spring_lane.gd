extends Node3D
## Spring Lane is independent of the traveler's save and the production world.
const Land = preload("res://scripts/lane/land.gd")
const Plants = preload("res://scripts/lane/plants.gd")
const Dressing = preload("res://scripts/lane/dressing.gd")
const Actor = preload("res://scripts/actor.gd")
const Figure = preload("res://scripts/figure.gd")
const Route = preload("res://scripts/lane/route.gd")
const KINDS := ["human","wood_rat","fire_beetle","water_spider"]
const PET_SPACING := 1.04
const STEP_CYCLE := 5.1
const START := [Vector2(-.48,0),Vector2(-1.47,.39),Vector2(.71,.02),Vector2(1.43,.80)]
const FIELD := 13.1
const DETAIL := 3.10
var land := Land.new()
var camera := Camera3D.new()
var cast: Array[Node3D] = []
var figures: Array[Figure] = []
var elevation := 35.
var frame_height := FIELD
var anchor := Vector2.ZERO
var route := Route.new()
var gathering := false
var time := 0.
var stride := 0.
var walk_progress := 0.
var facing := 1
var frozen := false
var help: Label
var bodies := PackedVector4Array()
var soles := PackedVector4Array()

func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8a984a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffeeda")
	env.ambient_light_energy = .56
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53,-52,0)
	sun.light_color = Color("ffebcd")
	sun.light_energy = .79
	add_child(sun)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	add_child(camera)
	land.plant_ground(self)
	Plants.new().grow(self,land)
	Dressing.new().dress(self,land)
	land.bake()
	for index in KINDS.size(): _spawn(index)
	var layer := CanvasLayer.new()
	add_child(layer)
	help = Label.new()
	layer.add_child(help)
	help.position = Vector2(22,18)
	help.add_theme_constant_override("outline_size",5)
	help.add_theme_color_override("font_outline_color",Color("352716"))
	help.add_theme_font_size_override("font_size",15)
	help.visible = false
	get_viewport().size_changed.connect(_resize)
	reset()

func _resize() -> void:
	frame(elevation,frame_height)

func _spawn(index: int) -> void:
	var id: String = KINDS[index]
	var base := Node3D.new()
	base.name = id.capitalize()
	add_child(base)
	cast.append(base)
	var figure := Figure.new()
	figure.scale = Vector3.ONE*Actor.METRES_PER_UNIT[id]
	base.add_child(figure)
	figure.build(id,Actor.SUITS[1],Actor.HAIR.human,Color("efbd95"),0,false,"","Diviner",{"weapon":"weapon"} if index==0 else {})
	figures.append(figure)

func _place(i: int, p: Vector2) -> void:
	cast[i].position = Vector3(p.x,Land.path_height(p),p.y)

func reset() -> void:
	route.stops.clear()
	route.footprints.clear()
	gathering = false
	time = 0.
	stride = 0.
	walk_progress = 0.
	anchor = Vector2.ZERO
	for i in cast.size(): _place(i,START[i])
	orient(1)
	frame(elevation,frame_height)

func orient(direction: int) -> void:
	facing = posmod(direction,8)
	for i in cast.size():
		cast[i].rotation.y = facing * PI/4
		_animate(i,false)
	_update_contacts()

func _animate(i: int, walking: bool) -> void:
	var figure := figures[i]
	figure.pose(stride,walking,time+(1.62 if i in [1,2] else 0.),0.,walk_progress)
	# Keep the original resting gaze relative to the viewer as the camera rises.
	if figure.head:
		figure.head.rotation.x -= deg_to_rad(elevation-24.)*.82

func _update_contacts() -> void:
	bodies.clear()
	soles.clear()
	for i in figures.size():
		var figure := figures[i]
		var pos := cast[i].position
		var softness := 1.-smoothstep(.01,.28,figure.body.position.y)*.7
		bodies.append(Vector4(pos.x,pos.z,1.0 if i==0 else .85,softness))
		var rig:=figure.local_pet
		for j in (rig.soles.size() if rig else figure.feet.size()):
			var point: Vector3 = rig.legs[j].to_global(rig.soles[j]) if rig else figure.feet[j].to_global(Figure.BOOT_SOLE)
			var weight := 1.-smoothstep(.015,.157,point.y-Land.path_height(Vector2(point.x,point.z)))
			soles.append(Vector4(point.x,point.z,.225 if i==0 else .144,weight))
	var prints:=soles.duplicate()
	prints.resize(26)
	for material in land.finishes:
		material.set_shader_parameter("bodies",bodies)
		material.set_shader_parameter("print_count",soles.size())
		material.set_shader_parameter("prints",prints)

func frame(angle: float, height: float) -> void:
	var tilted := angle!=elevation
	elevation = clampf(angle,35.,45.)
	frame_height = clampf(height,DETAIL,FIELD)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	camera.size = clampf(frame_height,4.46/aspect,26./aspect)
	if tilted:
		for i in cast.size(): _animate(i,false)
		_update_contacts()
	var tilt := deg_to_rad(elevation)
	var range_x := 16.50-camera.size*aspect*.5
	var aim := Vector3(clampf(anchor.x,-range_x,range_x),.49+Land.path_height(anchor),anchor.y)
	camera.look_at_from_position(aim+Vector3(0,sin(tilt),cos(tilt))*28.,aim,Vector3.UP)
	if tilted or help.text.is_empty():
		help.text = "Spring Lane     %d°    ·    Click or WASD to walk    ·    Q / E turn    ·    1 / 2 / 3 angle\nWheel to zoom    ·    Z close-up    ·    R reset    ·    F1 help" % int(elevation)

func _unhandled_input(event: InputEvent) -> void:
	if frozen: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1: help.visible = not help.visible
			KEY_1: frame(35.,frame_height)
			KEY_2: frame(40.,frame_height)
			KEY_3: frame(45.,frame_height)
			KEY_Q,KEY_E:
				route.stops.clear()
				orient(facing+(1 if event.keycode==KEY_Q else -1))
			KEY_Z: frame(elevation,DETAIL if frame_height==FIELD else FIELD)
			KEY_R:
				frame(35.,FIELD)
				reset()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: frame(elevation,frame_height*.84)
			MOUSE_BUTTON_WHEEL_DOWN: frame(elevation,frame_height/.84)
			MOUSE_BUTTON_LEFT:
				var origin := camera.project_ray_origin(event.position)
				var ray := camera.project_ray_normal(event.position)
				var p := origin
				for i in 4:
					p = origin+ray*(Land.path_height(Vector2(p.x,p.z))-origin.y)/ray.y
				route.click(_position(0),Vector2(p.x,p.z))

func _position(i: int) -> Vector2:
	var p := cast[i].position
	return Vector2(p.x,p.z)

func _process(delta: float) -> void:
	if frozen: return
	time += delta
	var p := _position(0)
	var input := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	input += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var next := route.step(p,input,2.85*minf(delta,.05))
	var shift := next-p
	var moving := shift.length()>.0001
	walk_progress = move_toward(walk_progress, float(moving), delta / Actor.WALK_BLEND_SECONDS)
	if moving:
		route.record(p)
		stride += shift.length()*STEP_CYCLE
		facing = posmod(roundi(atan2(shift.x,shift.y)*4/PI),8)
		gathering = true
		anchor = next-START[0]*maxf(0.,1.-stride*.1)
		frame(elevation,frame_height)
	var arriving := false
	for i in cast.size():
		var here := _position(i)
		var to := here
		if i==0: to = next
		elif gathering:
			var spacing := PET_SPACING*i
			var goal := route.follow(next,spacing)
			if stride<spacing*STEP_CYCLE:
				goal = START[i].lerp(goal,stride/(spacing*STEP_CYCLE))
			to = here.move_toward(goal,3.68*delta)
			arriving = arriving or not to.is_equal_approx(goal)
		var direction := to-here
		var walking := direction.length()>.0001
		if walking:
			_place(i,to)
			var angle := atan2(direction.x,direction.y)
			cast[i].rotation.y = lerp_angle(cast[i].rotation.y,angle,1.-exp(-16*delta))
		_animate(i,walking)
	gathering = arriving
	_update_contacts()
