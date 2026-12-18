extends Node2D
## Repeat the blessing until the saved recovery clock expires.
signal finished
const Actor = preload("res://scripts/actor.gd")
const Angel = preload("res://scripts/prayer_angel.gd")
const DURATION := 2.8
const SUN := Color("#ffca54")
const LIGHT := Color("#fff7b8")
const ROSE := Color("#ff8cad")

var hero: Actor
var angels: Array[Angel] = []
var portraits: Array[Sprite2D] = []
var looping := false
var time := 0.
var blessing := 0.

func _ready() -> void:
	hero = get_parent() as Actor
	hero.prayer_pose = .001
	z_index = 2
	for i in 2:
		var viewport := SubViewport.new()
		# Leave vertical room for the tips of the wings at full extension.
		viewport.size = Vector2i(256,256)
		viewport.transparent_bg = true
		viewport.world_3d = World3D.new()
		viewport.msaa_3d = Viewport.MSAA_2X
		add_child(viewport)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 4.2
		viewport.add_child(camera)
		camera.look_at_from_position(Vector3(0,1.55,7),Vector3.ZERO,Vector3.UP)
		var angel := Angel.new()
		viewport.add_child(angel)
		angels.append(angel)
		var portrait := Sprite2D.new()
		portrait.texture = viewport.get_texture()
		portrait.material = hero.art.material
		portrait.scale = Vector2.ONE * .39
		portrait.modulate.a = 0.
		add_child(portrait)
		portraits.append(portrait)

func finish() -> void:
	set_process(false)
	hero.prayer_pose = 0.
	finished.emit()
	queue_free()

func _process(delta: float) -> void:
	time += delta
	if looping: time = fmod(time,DURATION)
	elif time >= DURATION:
		finish()
		return
	var depart := smoothstep(2.,DURATION,time)
	blessing = smoothstep(.5,1.2,time) * (1. - depart)
	hero.prayer_pose = maxf(.001,smoothstep(.05,.69,time) * (1.-smoothstep(2.08,2.73,time)))
	for i in 2:
		var side := float(i*2-1)
		portraits[i].position = _angel_position(i,time)
		portraits[i].modulate.a = smoothstep(.03,.37,time-i*.09) * (1.-depart)
		angels[i].fly(time,side,blessing)
	queue_redraw()

func _angel_position(i: int, at: float) -> Vector2:
	var side := float(i*2-1)
	var land := 1. - pow(1. - clampf((at-i*.09)/1.22,0.,1.),2.5)
	var depart := smoothstep(2.,DURATION,at)
	var offset := Vector2(side * (91. - 34.*land + 14.*depart),-172.+101.*land-62.*depart)
	return offset + Vector2(side*3.*sin(at*3.),sin(at*5.+i)*3.)

func _draw() -> void:
	var fade := smoothstep(0.,.38,time) * smoothstep(0.,.62,DURATION-time)
	_circle(fade)
	# Narrow shafts of light lead the two attendants down to the traveler.
	for i in range(-3,4):
		var x := i*13. + sin(time*2.+i)*6.
		var top := Vector2(x*1.8,-216.)
		var base := Vector2(x*.6,-7.)
		var width := Vector2(3.+i%2,0.)
		var lit := Color(LIGHT,.11*fade)
		var clear := Color(LIGHT,0.)
		draw_primitive(PackedVector2Array([top-width,top+width,base+width*2.,base-width*2.]),
			PackedColorArray([clear,clear,lit,lit]),PackedVector2Array())
	for i in 2:
		var p := portraits[i].position
		var opacity := portraits[i].modulate.a
		_glow(p,55.,SUN,.55*opacity)
		_glow(p+Vector2.UP*27.,22.,LIGHT,.87*opacity)
		_dust(i)
	var pulse := sin(PI*clampf((time-1.)/1.3,0.,1.))
	_glow(Vector2(0,-31),39.,LIGHT,pulse*.36)
	_star(Vector2(0,-31),pulse*8.,Color(Color.WHITE,pulse))

func _circle(fade: float) -> void:
	var r := 28. + 20.*smoothstep(0.,.8,time) + 15.*smoothstep(2.,DURATION,time)
	draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.36))
	_glow(Vector2.ZERO,r*1.33,SUN,fade*.51)
	draw_arc(Vector2.ZERO,r,0.,TAU,72,Color(SUN,fade),2.,true)
	draw_arc(Vector2.ZERO,r*.83,0.,TAU,72,Color(LIGHT,fade),1.3,true)
	for i in 12:
		var angle := TAU*i/12. + time*.8
		draw_arc(Vector2.ZERO,r*.93,angle+.05,angle+.45,9,Color(LIGHT,fade*.85),2.,true)
	draw_set_transform(Vector2.ZERO)
	for i in 12:
		var direction := Vector2.from_angle(TAU*i/12.+time*.8)
		_star(direction*Vector2(r,r*.36),3.+i%2,Color(LIGHT,fade))

func _dust(i: int) -> void:
	# Two showers of stardust curve inward and settle at the player's feet.
	var side := float(i*2-1)
	for j in 80:
		var age := time - .28 - j*.021 - i*.08
		var t := age / (.55 + .08*(j%5))
		if t <= 0. or t >= 1.: continue
		var spread := sin(j*41.32+i)*23.
		var start := _angel_position(i,time-age) + Vector2(spread,3.)
		var end := Vector2(spread*.83,-(j%4)*11.)
		var p := start.lerp(end,t)
		p.x += side * sin(t*PI) * (sin(j*4.)*13.-14.)
		p.y -= sin(PI*t)*(12.+j%13)
		var fade := sin(PI*t)*smoothstep(0.,.37,DURATION-time)
		var tint := ROSE if j%6 == 0 else SUN
		_glow(p,7.,tint,fade*.68)
		if j%5 == 0:
			_star(p,4.6*fade,Color(Color.WHITE,fade))
		else:
			draw_circle(p,.75+.42*(j%3),Color(LIGHT,fade),true,-1,true)

func _glow(p: Vector2, r: float, tint: Color, alpha: float) -> void:
	draw_texture_rect(Actor._contact,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tint,alpha))

func _star(p: Vector2, r: float, tint: Color) -> void:
	if r < .2: return
	var x := Vector2.RIGHT*r
	var y := Vector2.DOWN*r
	draw_colored_polygon(PackedVector2Array([p-x,p-y*.21,p+x,p+y*.21]),tint)
	draw_colored_polygon(PackedVector2Array([p-y*1.45,p-x*.21,p+y*1.45,p+x*.21]),tint)
