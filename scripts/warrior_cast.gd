extends Node2D
## A single clock drives the model, the contact art and the combat ledger.
## All spatial coordinates are battlefield pixels, including on scaled stages.
signal contact(index: int)
const Actor = preload("res://scripts/actor.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const Skills = preload("res://scripts/class_skills.gd")
const CREAM := Color("#fff6c3")
const DASH := .205
const RECOVER := .27
var fighter: Actor
var home := Vector2.ZERO
var guards := false
var move := ""
var marks: Array[Vector2] = []
var feet: Array[Vector2] = []
var beats: Array[float] = []
var clock := 0.
var next := 0
var color := Color("#ffb045")
var heavy := false
var strength := 1.
var leap := 0.

static func supports(row: Dictionary) -> bool:
	var jobs: Dictionary = Skills.PATHS.Soldier
	return row.job == "Soldier" or row.job in jobs or row.job in jobs.values()

func setup(unit: Actor, row: Dictionary, targets: Array[Actor]) -> void:
	fighter = unit
	home = unit.position
	move = row.effect
	guards = row.target in ["self","ally"]
	heavy = "axe" in move or move in ["impact","haymaker","charge","quaker"]
	strength = .85 + row.rank*.009
	match move:
		"rush","windy_axe","windy_sword","air_blade","air_sword": color = Color("#67f8ce")
		"thunder_axe","lightning_blade","axe_flash": color = Color("#99bbff")
		"slashing_blade","blade_wave","flying_sword","protection","counter": color = Color("#68dfff")
		"phoenix","haymaker","crit_hit": color = Color("#ff5938")
		"draco": color = Color("#51e784")
	if move in ["flying_sword","axe_rain","quaker","phoenix","haymaker","thunder_axe"]: leap = 35.*strength
	var combo: int = Physical.COMBOS.get(move,0)
	var interval := .155 if combo else minf(.135,.54/maxi(1,targets.size()-1))
	for i in maxi(combo,targets.size()):
		var target := targets[mini(i,targets.size()-1)]
		feet.append(target.position)
		marks.append(target.position+Vector2.UP*target._height*.49)
		beats.append(DASH + i * interval)

func play(pace: float) -> void:
	var facing := fighter.facing
	var duration := beats[-1]+RECOVER
	var timeline := create_tween()
	timeline.tween_method(seek,0.,duration,duration*pace)
	await timeline.finished
	seek(duration)
	fighter.position = home
	fighter.walk = false
	fighter.facing = facing
	fighter.swing = 0.
	fighter.windup = 0.
	fighter._pose()

func _stance(i: int) -> Vector2:
	if feet[i] == home: return home
	if guards: return feet[i] + Vector2(-38,12)
	return feet[i] + Vector2(40,14)

func seek(seconds: float) -> void:
	clock = seconds
	var i := mini(next,beats.size()-1)
	var a := home if i==0 else _stance(i-1)
	var b := _stance(i)
	var start := 0. if i==0 else beats[i-1]
	var t := smoothstep(start,beats[i],clock)
	var back := smoothstep(beats[-1]+.07,beats[-1]+RECOVER,clock)
	var stride := a.lerp(b,t).lerp(home,back)
	var draw_back := sin(PI*t) * (1.-back)
	var lean := 0. if guards else draw_back
	fighter.position = stride + Vector2(17.,-leap)*lean
	fighter.walk = (t<.77 and a!=b) or back>0.
	fighter.step_direction(Vector2(-1,.2) if guards else Vector2(-1.,-.16))
	fighter.windup = maxf(0.,draw_back)
	fighter.swing_side = 1. if heavy or i%2==0 else -1.
	fighter.overhand = heavy
	var beat := i
	if i > 0 and clock-beats[i-1]<.054:
		beat = i-1
		fighter.swing_side = 1. if heavy or beat%2==0 else -1.
	fighter.swing = 1.-smoothstep(.014,.084,absf(clock-beats[beat]))
	# A slow frame or accelerated playback can cross several contacts.
	while next < beats.size() and clock >= beats[next]:
		fighter.position = _stance(next)
		fighter.strike()
		contact.emit(next)
		next += 1
	fighter._pose()
	queue_redraw()

func _slash(at: Vector2, angle: float, size: float, alpha: float, bend: float) -> void:
	# Two tapered ribbons, with a thin hot edge on the leading side.
	for layer in 2:
		var points := PackedVector2Array()
		for j in 19:
			var x := j / 9. - 1.
			var arc := (1.-x*x) * bend
			points.append(at+Vector2(x,arc).rotated(angle)*size)
		for j in range(17,0,-1):
			var x := j / 9. - 1.
			var arc := (1.-x*x) * (bend - (.23 if not layer else .09))
			points.append(at+Vector2(x,arc).rotated(angle)*size)
		draw_colored_polygon(points,Color(color if not layer else CREAM,alpha))

func _draw() -> void:
	for i in next:
		var t := (clock-beats[i])/.255
		if t<0. or t>=1.: continue
		var at := marks[i]
		var a := 1.-smoothstep(.08,1.,t)
		var r := (28.+28.*sqrt(t))*strength
		if guards:
			var sign_angle := clock*3. if move=="counter" else 0.
			for k in 3:
				draw_arc(at,r*.84,sign_angle+TAU*k/3.,sign_angle+TAU*(k+.78)/3.,18,Color(color,a),3.,true)
			if move == "protection":
				draw_polyline(PackedVector2Array([at+Vector2(-20,-16),at+Vector2(20,-16),at+Vector2(16,7),at+Vector2(0,22),at+Vector2(-16,7),at+Vector2(-20,-16)]),Color(CREAM,a),3.,true)
			else:
				_slash(at+Vector2.UP*r*.28,PI*.5 if move=="sure_hit" else -.9,r*.65,a,.1)
			continue
		var angle := -1.24 if heavy else (.48 if i%2 else -.58)
		if move in ["rush","charge","flying_sword","air_sword"]: angle = .23
		_slash(at+Vector2.UP*r*.28,angle,r,a,.32)
		if strength>1.1 or move in ["impact","charge"]:
			_slash(at+Vector2.DOWN*6,-angle*.65,r*.83,a*.84,-.27)
		if heavy:
			# A concussive ground ring, radial fissures and lofted clods.
			var ground := feet[i]
			draw_set_transform(ground,0.,Vector2(1,.35))
			draw_arc(Vector2.ZERO,r*1.23,0.,TAU,48,Color(color,a),4.*a+.3,true)
			for j in 7:
				var v := Vector2.from_angle(j*2.69)
				draw_polyline(PackedVector2Array([v*r*.28,v.rotated(.25)*r*.52,v*r]),Color("#512634",a),2.,true)
			draw_set_transform(Vector2.ZERO)
			for j in 9:
				var v := Vector2.from_angle(j*2.41)
				var p := ground+v*Vector2(r,.33*r)-Vector2.DOWN*sin(t*PI)*(18.+j*2.)
				draw_circle(p,(j%3+2)*a,Color("#70443a",a))
				draw_circle(p+Vector2.UP,1.7*a,Color("#ffe2a4",a))
		if move in ["phoenix","draco","axe_rain","blade_wave","windy_sword"]:
			for k in 5:
				var dir := Vector2.from_angle(PI+.32*(k-2)+t*1.25)
				_slash(at+dir*r*.55,dir.angle(),r*(.75-k*.074),a*.87,.54)
		if move in ["lightning_blade","thunder_axe","axe_flash"]:
			for k in 5:
				var v := Vector2.from_angle(k*TAU/5.+t)
				draw_polyline(PackedVector2Array([at,at+v.rotated(.34)*r*.6,at+v*r*.47,at+v*r]),Color(color,a),2.,true)
		for j in (14 if heavy else 7):
			var dir := Vector2.from_angle(j*2.4+i)
			var tip := at+dir*(r*(.55+t*.78)*(1.+j%3*.15))
			draw_line(at.lerp(tip,.35+t*.6),tip,Color(color,a),3.,true)
			draw_line(at.lerp(tip,.54+t*.41),tip,Color(CREAM,a),1.6,true)
		draw_circle(at,12.*strength*a,Color(CREAM,.88*a))
