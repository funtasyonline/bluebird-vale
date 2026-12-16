extends RefCounted
## Target-space choreography. The caller owns timing and emits the hit
## at t = 0. Negative time is anticipation, positive time is the release.
const IVORY := Color("#fffadf")
const GOLD := Color("#ffbb38")
const PLUM := Color("#210f37")
const PINK := Color("#ff477e")
const SKY := Color("#78e6ff")
const Glow = preload("res://assets/cast/spell_light.gdshader")
var emitters: Array[ShaderMaterial] = []
var fx
var school: String
var id: String
var tint: Color
var tier: int
var scale: float
var at: Vector2
var t: float
var alpha: float
var charge: float

func _init(canvas, row: Dictionary) -> void:
	fx = canvas
	school = row.element
	id = row.effect
	tier = canvas.tier
	tint = canvas.color
	scale = (.63 + .78*clampf(row.rank/68.,0.,1.)) * (1. if fx.marks.size()<3 else .83)

	# One small additive pass per affected actor, never a full-screen flash.
	if tier == 0: return
	var school_id: int = {"Fire":1,"Light":2,"Dark":3}.get(school,0)
	for point in fx.marks:
		var mat := ShaderMaterial.new()
		mat.shader = Glow
		mat.set_shader_parameter("school",school_id)
		mat.set_shader_parameter("phase",-1.)
		mat.set_shader_parameter("turn",fx.seed_angle)
		mat.set_shader_parameter("strength",.92 if tier==2 else .57)
		mat.set_shader_parameter("hue",tint)
		var light := ColorRect.new()
		light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		light.material = mat
		light.size = Vector2.ONE*155.*scale
		light.position = point-light.size*.5-Vector2.DOWN*scale*19.
		fx.add_child(light)
		emitters.append(mat)

func advance(seconds: float) -> void:
	for i in emitters.size():
		emitters[i].set_shader_parameter("phase",(seconds-fx.CHARGE-i*fx.spacing-fx.FLIGHT)/fx.DECAY)

func paint(index: int, seconds: float) -> void:
	at = fx.marks[index]
	t = clampf(seconds/fx.DECAY,0.,1.)
	charge = smoothstep(-fx.FLIGHT,0.,seconds)
	alpha = smoothstep(-fx.FLIGHT,-.08,seconds)*(1.-smoothstep(.39,1.,t))
	if alpha<.01: return
	match school:
		"Light": _light()
		"Dark": _dark()
		"Wood": _wood()
		"Fire": _fire()
		"Earth": _earth()
		"Water": _water()
		"Metal": _metal()
	if t>0.:
		var rays := 6+5*tier
		for j in rays:
			var v := Vector2.from_angle(j*2.4+fx.seed_angle)
			var radius := (19.+sqrt(t)*(28.+j%4*11.))*scale
			var p := at+v*radius+Vector2.DOWN*(t*t*18.)
			if school in ["Light","Water","Metal"]: _star(p,scale*(2.+j%4),IVORY)
			else: fx._gem(p,v*scale*(4.-2.*t),1.8,Color(tint,alpha))

func _star(p: Vector2, r: float, c: Color) -> void:
	fx._gem(p,Vector2.UP*r,r*.24,Color(c,alpha))
	fx._gem(p,Vector2.RIGHT*r*.72,r*.24,Color(c,alpha))

func _leaf(a: Vector2, b: Vector2, w: float, c: Color, light: Color) -> void:
	var n := a.direction_to(b).orthogonal()*w
	var middle := a.lerp(b,.44)
	fx.draw_colored_polygon(PackedVector2Array([a,middle+n,b,middle-n*.74]),Color(c,alpha))
	fx.draw_colored_polygon(PackedVector2Array([a,middle+n,b]),Color(light,alpha*.89))
	fx.draw_line(a,b,Color(IVORY,.56*alpha),1.,true)

func _cross(p: Vector2, radius: float, c: Color) -> void:
	for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var length := radius*(1.25 if dir==Vector2.DOWN else .72)
		fx._gem(p+dir*length*.5,dir*length*.6,radius*.21,Color(c,alpha))
		fx.draw_line(p,p+dir*length,Color(IVORY,alpha),maxf(1.3,radius*.108),true)
	fx.draw_circle(p,radius*.18,Color(IVORY,alpha))
	fx.draw_circle(p,radius*.105,Color("#ff8984",alpha))

func _wings(p: Vector2, s: float, bat := false) -> void:
	var span := .42+charge*.53+.18*sin(t*TAU)
	var raise := .47*(1.-charge)+.24*cos(t*TAU)
	for side in [-1.,1.]:
		var start := p+Vector2(side*8.,4.)*s
		for j in range(6,-1,-1):
			var base := start+Vector2(side*(14.-j*1.4),j*2.-13.)*s
			var tip := start+Vector2(side*(61.-5.*j)*span,-30.+9.*j).rotated(-side*raise)*s
			if bat:
				tip.y += 14.*s*(j%2)
				fx.draw_colored_polygon(PackedVector2Array([start,tip,tip+Vector2(-side*15.,11.)*s]),Color(PLUM,alpha))
				fx.draw_line(start,tip,Color("#a144a8",alpha),2.,true)
			else:
				_leaf(base,tip,7.*s,Color("#a092e6"),Color("#dbccfe"))
				_leaf(start,tip,6.9*s,Color("#ffedbf"),Color.WHITE)

func _shield(p: Vector2, r: float, color: Color) -> void:
	var line := PackedVector2Array()
	for v in [Vector2(-.85,-.65),Vector2(0,-.98),Vector2(.85,-.65),Vector2(.76,.25),Vector2(0,1.14),Vector2(-.76,.25),Vector2(-.85,-.65)]:
		line.append(p+v*r)
	fx.draw_colored_polygon(line,Color(color,alpha*.24))
	fx.draw_polyline(line,Color(color,alpha),4.*scale,true)
	fx.draw_polyline(line,Color(IVORY,alpha),1.35,true)

func _light() -> void:
	var s := scale*(.76+.24*charge)
	var rise := id in ["revive","angels_call","holy_star","holy_ghost"]
	var strike := id in ["holy_blast","rain_of_grace","holy_word"]
	var p := at+Vector2.UP*s*((28.+37.*t if rise else 26.)+ (90. if strike else 26.)*(1.-charge))
	var c := Color("#ffa1ba") if id in ["bless","cherubic_chorus","holy_glow"] else GOLD
	fx._aura(p,69.*s,c,.84*alpha)
	if strike or rise or tier==2:
		var width := s*(5.+20.*sin(PI*t))
		for j in 3:
			var w := width*(j+1)
			var beam := PackedVector2Array([p+Vector2(-w,-195),p+Vector2(w,-195),at+Vector2(w*.63,22),at+Vector2(-w*.63,22)])
			var shade := Color(IVORY,alpha*.25)
			fx.draw_polygon(beam,PackedColorArray([Color(IVORY,0.),Color(IVORY,0.),shade,shade]))
		fx._ring(at+Vector2(0,21),s*(17.+t*52.),.28,Color(IVORY,alpha),2.)
	if id in ["guardianship","praying_shield"]:
		_shield(p,35.*s,c)
	if id in ["holy_star","holy_blast","miracle","rain_of_grace","holy_light"]:
		for j in 8:
			var v := Vector2.from_angle(j*PI/4.+t*.42)
			fx._gem(p+v*19.*s,v*(19.+charge*14.)*s,3.*s,Color(IVORY,alpha*.8))
	if id in ["miracle","angels_call","holy_ghost","holy_star"]:
		for j in 9:
			var f := fposmod(j*.3468+t*.76,1.)
			var q := p+Vector2(sin(j*5.+f)*69.,-75.+f*132.)*s
			_leaf(q,q+Vector2(cos(j*2.+t)*8.,13.)*s,4.*s,Color("#f0cbff"),IVORY)
	if id in ["party_regeneration","regeneration","holy_glow","recovery","cherubic_chorus"]:
		for j in 2+tier*2:
			var v := Vector2.from_angle(j*2.4+fx.clock*5.)
			_cross(at+Vector2(33.*v.x,17.*v.y+10.-66.*t)*s,6.*s,c)
	if id in ["rain_of_grace","blade_in_faith","bridge_of_light","rainbow_bridge"]:
		for j in 5:
			var beam := p+Vector2((j-2)*17.,-64.+fposmod(t*120.+j*29.,100.))*s
			var hue := Color.from_hsv(j*.17,.53,1.) if id=="rainbow_bridge" else c
			_cross(beam,s*11.,hue)
	if id not in ["recovery","holy_word","regeneration"]:
		_wings(p,s*(1.12 if rise else .87))
	fx._ring(p+Vector2.UP*31.*s,s*(17.+6.*t),.28,Color(c,alpha),4.*s)
	fx._ring(p+Vector2.UP*32.*s,s*(17.+6.*t),.28,Color(IVORY,alpha),1.6)
	if id in ["angels_call","holy_ghost","cherubic_chorus"]:
		# A little robed guardian between the opening hands of the wings.
		fx.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*11.*s,p+Vector2(15,20)*s,p+Vector2(0,25)*s,p+Vector2(-15,20)*s]),Color(IVORY,alpha))
		fx.draw_circle(p+Vector2.UP*13.*s,11.*s,Color(c,alpha))
		fx.draw_circle(p+Vector2.UP*11.*s,8.*s,Color(IVORY,alpha))
		for side in [-1.,1.]:
			fx.draw_arc(p+Vector2(side*3.,-11.)*s,1.92*s,.12,3.,8,Color("#663732",alpha),1.4,true)
		_cross(p+Vector2.DOWN*6.*s,10.*s,Color("#ef7941"))
	else: _cross(p,s*(18.+charge*6.),c)

func _dark() -> void:
	var s := scale
	var p := at+Vector2.UP*23.*s
	var radius := s*(16.+charge*14.+t*17.)
	var toxic := id in ["poison","poison_cloud"]
	var blood := id in ["life_altar","life_draw","vampirism"]
	var c := Color("#b1ff4c") if toxic else PINK if blood else Color("#cb70ff")
	fx._aura(p,98.*s,PLUM,alpha)
	if blood or id=="nightmare": _wings(p,s,true)
	if toxic:
		for j in (14 if tier==2 else 4):
			var bubble := at+Vector2(sin(j*4.+t*2.)*radius,20.-fposmod(j*17.+t*98.,94.)*s)
			fx.draw_circle(bubble,(4.+j%5*3.)*s,Color("#531970",alpha*.73))
			fx.draw_arc(bubble,(4.+j%5*3.)*s,PI,4.4,12,Color(c,alpha),2.,true)
	if blood:
		for j in 4+tier:
			var f := clampf(t*1.44-j*.087,0.,1.)
			var q := at.lerp(fx.source,f)+Vector2.UP*sin(PI*f)*(j-1)*23.
			fx._aura(q,17.,PINK,.85*alpha)
			_leaf(q,q+Vector2(8.,12.),5.,PINK,IVORY)
	if id in ["dimension_distortion","dark_ritual","chaos_gate","super_burst","life_altar"]:
		p = at
		for j in 4:
			var a := j*PI*.5+t*5.
			fx.draw_arc(p,radius*(.8+j*.15),a,a+3.5,32,Color(c,alpha*.72),s*(7.-j),true)
		fx.draw_circle(p,radius*.72,Color("#10091e",alpha))
		if id=="super_burst":
			for j in 9:
				var v := Vector2.from_angle(j*2.4)
				_leaf(p+v*radius*.7,p+v*radius*(.76+t*1.4),6.,PLUM,PINK)
		return
	if id in ["weakness","paralyzing","death_toll"]:
		for side in [-1.,1.]:
			for j in 11:
				var q := at+Vector2(side*(j-5)*9.,(j-5)*10.+40.*(1.-charge))
				fx.draw_arc(q,(4.+j%2*2.)*s,0.,TAU,12,Color(PLUM,alpha),5.,true)
				fx.draw_arc(q,(4.+j%2*2.)*s,0.,TAU,12,Color(c,alpha),1.3,true)
	if id in ["death_toll","fear","poison_cloud","life_draw"]:
		for side in [-1.,1.]:
			var horn := p+Vector2(side*11,-6)*s
			_leaf(horn,horn+Vector2(side*13,-26)*s,8.*s,PLUM,c)
		fx.draw_circle(p,19.*s,Color("#dcc2fa",alpha))
		for side in [-1.,1.]:
			fx.draw_circle(p+Vector2(side*7,1)*s,6.*s,Color(PLUM,alpha))
			fx.draw_circle(p+Vector2(side*7,2)*s,2.*s,Color(PINK,alpha))
		for j in 3:
			fx.draw_line(p+Vector2(j*6-6,12)*s,p+Vector2(j*6-6,23)*s,Color("#dcc2fa",alpha),4.*s,true)
	else:
		# A blinking eye, with different lid and pupil motions for each hex.
		var lid := s*(.16+.84*sin(PI*(.45*charge+.55*t)))
		_leaf(p-Vector2.RIGHT*29.*s,p+Vector2.RIGHT*29.*s,18.*lid,PLUM,c)
		fx.draw_circle(p,10.*lid,Color(PINK if not toxic else c,alpha))
		fx._gem(p,Vector2.UP*14.*lid,3.5,Color(PLUM,alpha))
		for j in 3+tier:
			var a: float = j*TAU/(3+tier)+fx.seed_angle+t*2.
			fx.draw_arc(p,30.*s,a,a+1.,12,Color(c,alpha),2.,true)

func _pillar(base: Vector2, top: Vector2, width: float, c: Color, face: Color) -> void:
	var across := base.direction_to(top).orthogonal()*width
	var corner := base.lerp(top,.68)
	var a := base+across
	var b := base-across
	fx.draw_colored_polygon(PackedVector2Array([a,b,corner-across*.67,top,corner+across*.9]),Color(c.darkened(.44),alpha))
	fx.draw_colored_polygon(PackedVector2Array([a,base,top,corner+across*.9]),Color(c,alpha))
	fx.draw_colored_polygon(PackedVector2Array([corner-across*.67,top,corner+across*.9,corner.lerp(base,.29)]),Color(face,alpha))
	fx.draw_line(base,top,Color(face,alpha),1.5,true)

func _wood() -> void:
	var s := scale
	var ground := at+Vector2.DOWN*24.
	var tree := id in ["pine_forest","pine_grove","forest_strike"]
	var bloom := id in ["dryads_blessing","force_of_nature"]
	var height := (charge*.84+.16*sin(t*PI)+.03)*s
	if id in ["giant_mallet","pontifex_giant_mallet"]:
		var angle := -1.35*(1.-charge)+.32*t
		var hinge := at+Vector2(58,-26)*s
		var head := hinge+Vector2(-66,0).rotated(angle)*s
		fx.draw_line(hinge,head,Color("#6f3727",alpha),9.,true)
		fx.draw_line(head-Vector2.DOWN.rotated(angle)*24.*s,head+Vector2.DOWN.rotated(angle)*24.*s,Color("#83422c",alpha),36.*s,true)
		for side in [-1.,1.]:
			var rim: Vector2 = head+Vector2.DOWN.rotated(angle)*side*18.*s
			fx.draw_line(rim-Vector2.RIGHT.rotated(angle)*20.*s,rim+Vector2.RIGHT.rotated(angle)*20.*s,Color(GOLD,alpha),6.,true)
	elif bloom:
		var center := at-Vector2.DOWN*(15.+t*46.)*s
		fx._aura(center,65.*s,Color("#a8ff6f"),alpha)
		for j in 10:
			var dir := Vector2.from_angle(j*TAU/10.+t)
			_leaf(center,center+dir*height*(29.+j%2*16.),11.*s,Color("#ff7894"),IVORY)
		fx.draw_circle(center,9.*s,Color(GOLD,alpha))
	elif id=="silence":
		var p := at+Vector2.UP*24.
		fx.draw_circle(p,25.*s,Color("#194c45",alpha))
		fx.draw_arc(p,25.*s,0.,TAU,32,Color(tint,alpha),3.,true)
		for j in 5:
			var q := p+Vector2.RIGHT*(j-2)*7.*s
			var v := Vector2.UP*(1.+(1.-charge)*15.)*s
			fx.draw_line(q-v,q+v,Color(IVORY,alpha),3.,true)
	else:
		var n := (5 if id=="pine_forest" else 3) if tree else 6 if id=="wooden_skin" else 1
		for j in n:
			var offset := (j-(n-1)*.5)*22.
			var root := ground + Vector2(offset,6.*cos(j*3.))*s
			var tip := root + Vector2(offset*.36,-(82.+j%2*21.))*height
			if id=="timber_strike": tip += Vector2(48,-2)*height
			if id=="wooden_skin":
				root = ground+Vector2.from_angle(j*PI/3.+t)*Vector2(33,13)*s
				tip = root+Vector2.UP*height*52.
			_pillar(root,tip,(7. if tree else 14.)*s,Color("#985135"),Color("#ffcf82"))
			if tree:
				for k in 3:
					var apex := tip+Vector2.DOWN*k*18.*height
					var w := (12.+k*3.)*s
					fx.draw_colored_polygon(PackedVector2Array([apex,apex+Vector2(-w,31.*height),apex+Vector2(w,31.*height)]),Color("#4dca79" if not k else "#22866a",alpha))
	for j in 6+4*tier:
		var dir := Vector2.from_angle(j*2.4+t*2.6)
		var p := at+Vector2(dir.x*48.,dir.y*19.+22.-77.*t)*s
		_leaf(p,p+dir*15.*s,5.*s,Color("#217046"),Color("#c8ff62"))

func _flame(p: Vector2, size: float, angle: float, phase: float) -> void:
	for band in 3:
		var w := size*(1.-.24*band)
		var length := w*(2.65+.41*sin(phase))
		var tip := Vector2(w*.72*sin(phase),-length)
		var col: Color = [Color("#ed3720"),Color("#ff9519"),Color("#fffab3")][band]
		var path := PackedVector2Array()
		for v in [Vector2(0,.35*w),Vector2(-w,-w*.5),Vector2(-w*.52,-length*.65),tip,Vector2(w*.64,-length*.56),Vector2(w,-w*.49)]:
			path.append(p+v.rotated(angle))
		fx.draw_colored_polygon(path,Color(col,alpha))

func _fire() -> void:
	var s := scale
	var ground := at+Vector2.DOWN*23.
	var meteor := id in ["meteor_blast","flame_hail","hephaestus"]
	var blaze := id in ["inferno","flame_blast","meteor_blast"]
	if meteor and t < .32:
		var n := 3 if id=="flame_hail" else 1
		for j in n:
			var p := at+Vector2(68,-176)*(1.-charge)+Vector2((j-(n-1)*.5)*26.,j*-7.)
			var r := s*(24. if id=="meteor_blast" else 16. if id=="hephaestus" else 10.)*(1.-t*2.)
			_flame(p,r*1.37,.37,fx.clock*21.+j)
			fx.draw_circle(p,r,Color("#781d35",alpha))
			for k in 5:
				var v := Vector2.from_angle(k*TAU/5.+fx.clock*4.)
				fx.draw_line(p+v*r*.85,p+v.rotated(.6)*r*.3,Color(GOLD,alpha),r*.14,true)
	if meteor and t<=0.: return
	fx._aura(at,s*72.,Color("#ff4826"),.93*alpha)
	if id in ["burning_blade","pontifex_burning_blade"]:
		_leaf(at+Vector2(16,23)*s,at+Vector2(-28,-59)*s,11.*s,Color("#ff5822"),GOLD)
	if id=="flame_shield": _shield(at,38.*s,Color("#ff7231"))
	var n := 9 if blaze else 7 if tier==2 else 3
	for j in n:
		var a: float = j*TAU/n+fx.clock*4.
		var p := ground+Vector2((j-(n-1)*.5)*10.,5.*sin(a))*s
		var angle := .20*cos(a)
		if id in ["blood_boil","flame_shield","flame_blast"]:
			var dir := Vector2.from_angle(a)
			p = at+dir*Vector2(31.,38.)*s*(1.+t if id=="flame_blast" else 1.)
			angle = a+PI*.5 if id=="flame_blast" else 0.
		var height := (11.+6.*sin(a*3.+fx.clock*18.)) if not blaze else (21.+9.*cos(a*2.))
		_flame(p,s*height*(.26+.74*charge)*(1.-.48*t),angle,a+t*14.)
	if t>0.: fx._ring(ground,(20.+t*62.)*s,.31,Color(GOLD,alpha),3.)

func _water() -> void:
	var s := scale
	var base := at+Vector2.DOWN*22.
	fx._aura(at,s*68.,Color("#2787f2"),.7*alpha)
	if id in ["ice_worm","ice_spike"]:
		var worm := id=="ice_worm"
		for j in (7 if worm else 5):
			var k := j-(3 if worm else 2)
			var p := base + Vector2(k*13,7.*sin(k))*s
			var height := (65.+27.*cos(j*1.6-t*6.) if worm else 96.-absf(k)*23.)*s
			var tip := p+Vector2(k*10.-14. if worm else k*13.,-height)*maxf(.03,charge)
			_pillar(p,tip,11.*s,Color("#43bcf5"),Color("#d1ffff"))
			_star(tip,6.*s,IVORY)
		return
	if id in ["wave_armor","spellsbane"]: _shield(at,39.*s,SKY)
	if id=="healing_spring":
		for j in 9:
			var progress := fposmod(fx.clock*2.+j*.17,1.)
			var p := base+Vector2((j-4)*12.*progress,-76.*sin(progress*PI))*s
			fx.draw_circle(p,5.*s,Color(SKY,alpha))
			_star(p,4.,Color.WHITE)
	for j in (7 if id=="whirlpool" else 3+tier):
		var path := PackedVector2Array()
		var r := (13.+j*6.)*s*(.48+.52*charge)
		for k in 27:
			var a: float = k*.16+fx.clock*(6.+tier*2.)+j*1.6
			var y := (j*10.+t*17.) if id!="dancing_ripple" else t*12.
			path.append(base+Vector2(cos(a)*r,sin(a)*r*.37-y*s))
		fx.draw_polyline(path,Color("#2255de",alpha),7.*s,true)
		fx.draw_polyline(path,Color(SKY,alpha),4.*s,true)
		fx.draw_polyline(path,Color(Color.WHITE,alpha*.9),1.4,true)
		_star(path[-1],7.*s,Color.WHITE)

func _earth() -> void:
	var s := scale
	var base := at+Vector2.DOWN*21.
	var ground := Color("#bc7141")
	var heal := id in ["priest_regeneration","regeneratex","regen_party"]
	if heal or id in ["home_portal","town_portal","tunneling"]:
		for j in 3+tier:
			var r := (13.+j*7.)*s
			var p := base+Vector2.UP*(j*8.+45.*t)*s
			fx._ring(p,r,.36,Color(GOLD,alpha),2.5)
			var v := Vector2.from_angle(j*2.+fx.clock*5.)
			_star(p+v*Vector2(r,r*.36),7.*s,IVORY)
		if heal: _cross(at+Vector2.UP*37.*t,20.*s,Color("#77e89b"))
		else: fx._mark(fx.motif,at,27.*s,t,Color(IVORY,alpha))
		return
	var wall := id=="atlas"
	var n := 5 if wall else 1 if id=="rock_spike" else 7
	for j in n:
		var k := j-(n-1)*.5
		var p := base+Vector2(k*14.,cos(j*4.)*6.)*s
		var h := (96.-absf(k)*11. if wall else 115. if n==1 else 52.+17.*sin(j*4.))*s
		if id=="avalanche" or wall: p.y -= (1.-charge)*(135.+j*12.)
		else: h *= .05+charge
		_pillar(p,p+Vector2(k*(2. if wall else 7.),-h),s*(26. if n==1 else 12.),ground,Color("#ffcd7a"))
	for j in 9:
		var dir := Vector2.from_angle(j*2.4)
		var q := base+dir*Vector2(63,22)*s
		fx.draw_polyline(PackedVector2Array([base,base.lerp(q,.6)+dir.orthogonal()*8.,q]),Color(GOLD,alpha),2.,true)
		fx.draw_circle(q-Vector2.DOWN*47.*sin(t*PI),s*(3.+j%5),Color(ground,alpha))

func _metal() -> void:
	var s := scale
	var glint := id in ["golden_flash","deadly_glimmer","metallic_flash"]
	var shield := id=="spiritual_shield"
	var crush := id=="metal_crush"
	var n := (8+3*tier) if glint else 5 if id=="ares" else 4 if crush else 1
	if shield: _shield(at,42.*s,SKY)
	for j in n:
		var v := Vector2.from_angle(j*TAU/n+t*.84)
		if n==1: v = Vector2(.49,-.872)
		var p := at+v*s*(65.*(1.-charge)+8.)
		if glint:
			p += v*(t*47.+16.)*s
			_star(p,12.*s,IVORY)
			_leaf(p,p+v*(42.+j%3*14.)*s,3.*s,GOLD,IVORY)
		elif crush:
			_pillar(p+v*27.*s,p-v*8.*s,27.*s,Color("#5789c3"),IVORY)
		else:
			var h := 91. if id=="spiritual_lance" else 42.
			_leaf(p-v*19.*s,p+v*h*s,8.*s,Color("#6095d6"),IVORY)
			var guard := p+v*h*.86*s
			fx.draw_line(guard-v.orthogonal()*14.*s,guard+v.orthogonal()*14.*s,Color(GOLD,alpha),4.,true)
			_star(guard,8.*s,IVORY)
	fx._aura(at,57.*s,GOLD if glint else SKY,.76*alpha)
