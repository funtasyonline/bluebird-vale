extends Node2D
## One timeline per cast. The stage applies each saved combat result on the
## frame its projectile arrives, even when several land in one rendered frame.
signal released
signal hit(index: int)

const CHARGE := .21
const FLIGHT := .31
const STAGGER := .046
const DECAY := .41
const GOLD := Color("#ffdf54")
const EMBER := Color("#ff4c13")
const SKY := Color("#5feaff")
const BLUE := Color("#1573ff")
const SNOW := Color("#e8ffff")
const FALL := Vector2(-.46, .888)

static var halo: GradientTexture2D
var skill_id := ""
var source := Vector2.ZERO
var marks: Array[Vector2] = []
var _time := 0.
var _duration := 0.
var _launched := false
var _hits := 0

static func supports(id: String) -> bool:
	return id in ["fireball", "blizzard"]

func setup(id: String, origin: Vector2, targets: Array[Vector2]) -> void:
	skill_id = id
	source = origin
	marks = targets.duplicate()
	_duration = CHARGE + FLIGHT + maxi(0, marks.size() - 1) * STAGGER + DECAY
	if halo == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0., .2, .5, .8, 1.])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.8), Color(1,1,1,.32), Color(1,1,1,.05), Color(1,1,1,0)])
		halo = GradientTexture2D.new()
		halo.width = 128
		halo.height = 128
		halo.fill = GradientTexture2D.FILL_RADIAL
		halo.fill_from = Vector2(.5,.5)
		halo.fill_to = Vector2(1.,.5)
		halo.gradient = ramp

func play(pace: float) -> void:
	var tween := create_tween()
	tween.tween_method(_seek, 0., _duration, _duration * pace)
	await tween.finished

func _seek(seconds: float) -> void:
	_time = seconds
	if not _launched and _time >= CHARGE:
		_launched = true
		released.emit()
	while _hits < marks.size() and _time >= CHARGE + FLIGHT + _hits * STAGGER:
		hit.emit(_hits)
		_hits += 1
	queue_redraw()

func _draw() -> void:
	if _time <= 0. or _time >= _duration: return
	var ice := skill_id == "blizzard"
	var strength := smoothstep(0., CHARGE, _time) * smoothstep(0., DECAY, _duration - _time)
	var shade := Color("#06164b") if ice else Color("#290e28")
	var field := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	draw_rect(field, Color(shade, strength * (.16 if ice else .08)))
	# The focus sits just ahead of the mage's hands, in formation coordinates.
	var focus := source + Vector2(-36, -16)
	_conjure(focus, ice)
	for i in marks.size():
		var age := _time - CHARGE - i * STAGGER
		var center := marks[i] - Vector2(0, 27)
		if ice:
			_squall(center, i, strength)
			if age >= 0. and age < FLIGHT: _icicles(center, age / FLIGHT)
		elif age >= 0. and age < FLIGHT:
			_comet(focus, center, age / FLIGHT)
		if age >= FLIGHT and age < FLIGHT + DECAY:
			_impact(center, (age - FLIGHT) / DECAY, ice)

func _glow(p: Vector2, radius: float, tint: Color, alpha: float) -> void:
	var size := Vector2.ONE * radius
	draw_texture_rect(halo, Rect2(p - size, size * 2.), false, Color(tint, alpha))

func _star(p: Vector2, radius: float, tint: Color) -> void:
	if radius < .35: return
	var x := Vector2.RIGHT * radius
	var y := Vector2.DOWN * radius
	draw_colored_polygon(PackedVector2Array([p-x, p-y*.17, p+x, p+y*.17]), tint)
	draw_colored_polygon(PackedVector2Array([p-y*1.34, p-x*.17, p+y*1.34, p+x*.17]), tint)

func _conjure(p: Vector2, ice: bool) -> void:
	var growth := smoothstep(0., CHARGE, _time)
	var fade := 1. - smoothstep(CHARGE, CHARGE + .18, _time)
	if fade <= 0.: return
	var color := SKY if ice else GOLD
	var light := BLUE if ice else EMBER
	var r := 8. + growth * 24. + (1. - fade) * 23.
	_glow(p, 2.4*r, light, growth * fade)
	for i in 6:
		var phase := i * PI / 3. + _time * 3.
		var ray := Vector2.from_angle(phase)
		draw_arc(p, r, phase+.08, phase+.93, 12, Color(color, fade * growth), 1.6, true)
		_star(p + ray * r, 3.6 * fade, Color(Color.WHITE, growth))
		if ice:
			_crystal(p, ray * r * .88, r * .125, fade * growth)
			for sign_x: float in [-1., 1.]:
				_crystal(p+ray*r*.38, ray.rotated(.77*sign_x)*r*.34, r*.065, fade * growth)
		else:
			var ring := (1.-growth) * 35. + r * .56
			_glow(p + ray * ring, 9., GOLD, fade)
			draw_circle(p + ray * ring, 2.3 * fade, Color.WHITE)
	_glow(p, r*.9, color, fade)
	_star(p, (11. + 12.*growth) * fade, Color.WHITE)

# Each flame follows its own arc. Sample the same arc backwards to keep
# the tail attached at the apex and on the dive into the target.
func _path(start: Vector2, end: Vector2, u: float, height: float) -> Vector2:
	return start.lerp(end, u) + Vector2.UP * (4. * u * (1. - u) * height)

func _comet(start: Vector2, end: Vector2, u: float) -> void:
	var height := clampf(110. - (end.y - 140.) * .46, 30., 113.)
	var p := _path(start, end, u, height)
	var forward := (end - start + Vector2.UP * (4.*(1.-2.*u)*height)).normalized()
	var normal := forward.orthogonal()
	var radius := 13. + 5.*smoothstep(0., .18, u) + sin(u*14.)
	_glow(p, 80., EMBER, .7)
	for j in range(-1, 2):
		var trail := PackedVector2Array()
		var reach := .36 if j == 0 else .22 + sin(14.*u + j*1.8)*.04
		for k in 23:
			var f := k / 22.
			var past := u - f * minf(u, reach)
			var mid := _path(start, end, past, height)
			var tangent := end - start + Vector2.UP * (4.*(1.-2.*past)*height)
			var wave := sin(f*9.-u*21.+j*2.) * 6.*f
			trail.append(mid + tangent.normalized().orthogonal() * (wave + j*(11.+5.*f)))
		if u > .025:
			_flame(trail, radius*(.95 if j==0 else .4), 1.)
	for i in 16:
		var age := fposmod(3.*u + i*.618, 1.)
		if u < age*.35: continue
		var spark := _path(start, end, u - age*.35, height)
		spark += normal * sin(i*41.) * (18.+age*26.)
		_glow(spark, 6., EMBER, 1.-age)
		draw_line(spark, spark - forward * (3.+i%6), Color(GOLD, 1.-age), 1.9, true)
	draw_circle(p, radius*1.1, Color("#ff680e"), true, -1, true)
	draw_circle(p + forward*2., radius*.94, Color("#ffb511"), true, -1, true)
	draw_circle(p + forward*3., radius*.76, GOLD, true, -1, true)
	_glow(p, radius * 1.35, Color.WHITE, .92)
	draw_arc(p, radius*.84, forward.angle()-1.2, forward.angle()+1.32, 20, Color("#fffba2"), 2.2, true)
	_star(p + forward * 4., radius*.5, Color.WHITE)

# Draw tapered ribbons with a hot central seam. Segment quads allow a tongue
# of fire to curl back across itself without triangulating a crossed polygon.
func _flame(path: PackedVector2Array, width: float, alpha: float) -> void:
	var edge := Color("#ff2b05")
	var left := Vector2.ZERO
	var right := Vector2.ZERO
	var last_hot := Color.WHITE
	var last_edge := Color.WHITE
	var end := path.size()-1
	for i in path.size():
		var u := float(i)/end
		var ray := path[mini(end,i+1)] - path[maxi(0,i-1)]
		var side := ray.normalized().orthogonal() * (width * pow(1.-u, .75))
		var p := path[i]
		var heat := Color(Color("#fffdd2").lerp(GOLD, u).lerp(EMBER, u*u), alpha)
		var rim := Color(edge, (.94 - .6*u) * alpha)
		if i > 0:
			draw_primitive(PackedVector2Array([left,path[i-1],p,p-side]), PackedColorArray([last_edge,last_hot,heat,rim]), PackedVector2Array())
			draw_primitive(PackedVector2Array([path[i-1],right,p+side,p]), PackedColorArray([last_hot,last_edge,rim,heat]), PackedVector2Array())
		left = p-side
		right = p+side
		last_edge = rim
		last_hot = heat

func _eruption(base: Vector2, direction: Vector2, length: float, t: float, fade: float) -> void:
	var trail := PackedVector2Array()
	var phase := _time*18. + base.x
	for k in 17:
		var u := k / 16.
		var p := base + direction * (length * u) + Vector2.UP * (t*t*40.)
		p.x += sin(phase - u*8.)*9.*u
		trail.append(p)
	var width := 17.*fade
	_glow(trail[0], 32., EMBER, fade)
	draw_circle(trail[0], width*.98, Color(EMBER, .72*fade), true, -1, true)
	_flame(trail, width, fade)
	_glow(trail[3], 19., GOLD, fade*.88)

# The storm is anchored to occupied positions, including separated survivors.
func _squall(center: Vector2, index: int, strength: float) -> void:
	var storm := smoothstep(.1, CHARGE + FLIGHT, _time) * strength
	if storm <= 0.: return
	_glow(center, 137., BLUE, storm*.47)
	var clock := _time + index*.23
	for i in 20:
		var speed := .65 + (i%5)*.11
		var t := fposmod(clock * speed + i*.618, 1.)
		var p := center + Vector2(sin(i*12.7)*66., -83.) + FALL * (t-.32) * 65.
		p += Vector2(sin(t*6.7+i)*16., t*108.)
		var alpha := sin(t*PI) * storm
		if i%8 == 0:
			_star(p, 5.*alpha, Color(SNOW, alpha))
		else:
			draw_line(p, p - FALL*(3.+i%6), Color(SNOW, alpha), 1. + (i%3)*.45, true)
	for j in 3:
		var spiral := PackedVector2Array()
		var colors := PackedColorArray()
		var angle := clock * 6.5 + j * TAU / 3.
		for k in 25:
			var t := k / 24.
			var a := angle - t*3.45
			var y := sin(a)*14. + t*34. - j*19.
			spiral.append(center + Vector2(cos(a)*64., y))
			colors.append(Color(SNOW.lerp(SKY,t), (.48+.24*sin(a))*sin(t*PI)*storm))
		draw_polyline_colors(spiral, colors, 2.6, true)

func _icicles(center: Vector2, u: float) -> void:
	# Condense above the target before accelerating down through the gust.
	var growth := smoothstep(0., .45, u)
	var drop := maxf(0., (u - .38) / .62)
	# Leave space for the HUD above the furthest rank.
	var room := clampf((center.y - 56.) / (171. * FALL.y), .4, 1.)
	var point := center - FALL * (93. * room * (1.-drop*drop))
	for j in range(-1, 2):
		var tip := point + Vector2(j*24., -abs(j)*16.*room)
		var size := (78. if j == 0 else 47.) * growth * lerpf(room, 1., drop*drop)
		var axis := FALL.rotated(-j*.12)
		_glow(tip - axis*size*.45, size*.75, SKY, .62)
		_crystal(tip - axis*size, axis*size, size*.17, growth)
		_star(tip - axis*size*.78, 8.*growth, Color.WHITE)

func _crystal(base: Vector2, delta: Vector2, width: float, alpha: float) -> void:
	if width < .15 or alpha <= 0. or delta.length_squared() < .01: return
	var tip := base + delta
	var side := delta.normalized().orthogonal() * width
	var rim := base + delta*.29
	var cut := rim + delta*.12 + side*.18
	draw_colored_polygon(PackedVector2Array([base, rim-side, tip, rim+side]), Color(BLUE, alpha))
	draw_colored_polygon(PackedVector2Array([base, rim-side, cut]), Color(SKY, alpha))
	draw_colored_polygon(PackedVector2Array([rim-side, tip, cut]), Color(Color("#329bff"), alpha))
	draw_colored_polygon(PackedVector2Array([base, cut, rim+side]), Color(SNOW, alpha))
	draw_colored_polygon(PackedVector2Array([rim+side, cut, tip]), Color(SKY, alpha))
	draw_line(base, tip, Color(Color.WHITE, alpha*.91), minf(1.6, width*.27), true)

func _impact(center: Vector2, t: float, ice: bool) -> void:
	var glow := SKY if ice else EMBER
	var light := SNOW if ice else GOLD
	var foot := center + Vector2(0, 26)
	var burst := 1. - pow(1. - t, 4)
	var fade := 1. - smoothstep(.41, 1., t)
	_glow(center, 61. + burst*17., glow, fade*.76)
	draw_set_transform(foot, 0., Vector2(1., .31))
	draw_arc(Vector2.ZERO, 15. + 39.*burst, 0., TAU, 60, Color(light, 1.-t), 4.-3.*t, true)
	draw_set_transform(Vector2.ZERO)
	var rise := smoothstep(0., .18, t)
	for i in range(-2, 3):
		var base := foot + Vector2(i * 8., -abs(i)*2.)
		var direction := Vector2.UP.rotated(i * .38)
		var length := (53. - absf(i)*11. + sin(i*14.)*10.) * rise
		if ice:
			_crystal(base, direction * length * (.7 + .3*fade), 11., fade)
		elif rise > .01:
			length *= .82 + sin(_time*25.+i*1.4)*.19
			_eruption(base + Vector2.UP*11., direction, length, t, fade)
	# Fragments separate with different velocities and fall under gravity.
	for i in 22:
		var ray := Vector2.from_angle(i * 2.4)
		var velocity := ray * (46.+i%6*9.) + Vector2.UP*47.
		var p := center + velocity * (1. - pow(1.-t, 2.)) + Vector2.DOWN*t*t*65.
		if i%3 == 0:
			_star(p, (5.+i%5)*fade, Color(Color.WHITE, fade))
		elif ice:
			_crystal(p, ray.rotated(5.*t) * (8.+i%8), 2.7, fade)
		else:
			_glow(p, 10., EMBER, fade)
			draw_line(p, p + ray * (13.-t*11.), Color(GOLD, fade), 2., true)
	var flash := 1. - smoothstep(.04, .37, t)
	_glow(center, 62., Color.WHITE, flash)
	_star(center, 44. * flash, Color(Color.WHITE, flash))
