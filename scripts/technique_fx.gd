extends Node2D
## One timeline for a technique, including its follow-up hits and heals.
## Draw in formation coordinates. Never use gameplay RNG to paint particles.
signal released
signal hit(index: int)
const Colors = preload("res://scripts/spell.gd").TINTS
const GOLD := Color("#ffca46")
const MINT := Color("#76ffc6")
const ICE := Color("#6adeff")
const VIOLET := Color("#c284ff")
const CHARGE := .22
const FLIGHT := .23
const DECAY := .44
# Shared class rows retain the original effect key. Changing a school or a
# localized display name cannot detach the animation from its combat action.
const FAMILIES := {
	"slash":"double_combo triple_combo quadruple_combo slashing_blade flying_sword air_blade air_sword blade_wave windy_sword windy_axe axe_rain",
	"shock":"impact rush charge haymaker breaking_fist smashing_fist fist_bust fist_wave qi_fist",
	"thunder":"thunder_axe lightning_blade axe_flash paralyzing",
	"ward":"protection counter spiritual_shield guardianship praying_shield spellsbane wave_armor wooden_skin flame_shield",
	"focus":"sure_hit crit_hit observe fool concentration entrap",
	"wind":"acceleration illusion mirage hide invisibility play_dead",
	"beast":"whip strengthen companion tame spur merge synchron primal unleash god_of_beast_impact",
	"coin":"bribe treachery cash cash_flow cash_rain",
	"heart":"innocent magnet bless morale qi_flow rage fury holy_light enchant_blade blade_in_faith burning_blade pontifex_burning_blade",
	"heal":"lesser_healing_force healing_force greater_healing_force qi_heal recovery regeneration holy_glow miracle cherubic_chorus party_regeneration healing_spring priest_regeneration regeneratex regen_party dryads_blessing",
	"wings":"phoenix revive holy_ghost holy_star angels_call prayer",
	"gate":"bridge_of_light rainbow_bridge chaos_gate dark_ritual home_portal town_portal tunneling dimension_distortion",
	"sun":"holy_word holy_blast rain_of_grace",
	"hex":"curse fear nightmare death_toll weakness silence",
	"venom":"poison poison_cloud",
	"drain":"vampirism life_altar life_draw blood_boil",
	"nova":"super_burst flame_blast",
	"steel":"spiritual_blade golden_flash spiritual_lance metal_crush ares deadly_glimmer metallic_flash",
	"bloom":"timber_strike forest_strike giant_mallet pine_grove pine_forest force_of_nature",
	"tide":"dancing_ripple whirlpool draco",
	"frost":"ice_spike ice_worm blizzard",
	"ember":"combustion fireball flame_hail inferno hephaestus meteor_blast",
	"stone":"quaker avalanche wrath_of_the_land rock_spike atlas"
}
const PET_STYLES := {
	"wood_rat":["slash","bloom"], "metal_slug":["shock","steel"],
	"water_spider":["web","tide"], "fire_beetle":["slash","ember"],
	"earth_slime":["shock","stone"], "light_bull":["shock","sun"],
	"dark_sheep":["shock","hex"], "slime":["shock","tide"],
	"fox":["slash","ember"], "hare":["shock","bloom"]
}
static var lookup := {}
static var glow: GradientTexture2D
var effect_id := ""
var family := ""
var color := GOLD
var source := Vector2.ZERO
var marks: Array[Vector2] = []
var heals: Array[bool] = []
var clock := 0.
var spacing := .094
var duration := 0.
var launched := false
var landed := 0
var seed_angle := 0.
var power := 1.

static func style(row: Dictionary) -> String:
	if row.get("kind","")=="passive": return "passive"
	if lookup.is_empty():
		for key in FAMILIES:
			for id in FAMILIES[key].split(" "): lookup[id]=key
	return lookup.get(row.effect,"")

func setup(row: Dictionary, origin: Vector2, targets: Array[Vector2]) -> void:
	effect_id=row.effect
	family=row.get("visual","")
	if family.is_empty(): family=style(row)
	assert(not family.is_empty(),"No visual for "+row.effect)
	source=origin
	marks=targets.duplicate()
	seed_angle=(hash(row.effect)%31)*.17
	power=.90+minf(.42,row.get("rank",15)*.005)
	var fallback: Color={
		"thunder":ICE,"coin":GOLD,"beast":Color("#ffaa57"),"wind":ICE,
		"focus":Color("#ff9051"),"heal":MINT,"ward":Color("#65caff"),
		"heart":Color("#ff668e"),"web":ICE,"tide":ICE,"wings":Color("#ffb144")
	}.get(family,GOLD)
	color=Colors.get(row.get("element",""),fallback)
	if family=="venom": color=Color("#a4f055")
	if family=="heal": color=color.lerp(MINT,.63)
	if family=="drain": color=Color("#ec477f")
	if family=="gate" and row.effect=="rainbow_bridge": color=Color("#ff9fe3")
	if row.effect=="phoenix": color=Color("#ff6c2e")
	if row.effect.ends_with("_combo"): spacing=.144
	duration=CHARGE+FLIGHT+spacing*maxi(0,marks.size()-1)+DECAY
	if glow==null:
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.2,.53,1.])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.73),Color(1,1,1,.22),Color(1,1,1,0)])
		glow=GradientTexture2D.new()
		glow.fill=GradientTexture2D.FILL_RADIAL
		glow.fill_from=Vector2(.5,.5)
		glow.fill_to=Vector2(1.,.5)
		glow.width=96
		glow.height=96
		glow.gradient=ramp

func play(pace := 1.) -> void:
	var t:=create_tween()
	t.tween_method(seek,0.,duration,duration*pace)
	await t.finished
	seek(duration)

func seek(seconds: float) -> void:
	clock=seconds
	if not launched and seconds>=CHARGE:
		launched=true
		released.emit()
	while landed<marks.size() and seconds>=CHARGE+FLIGHT+landed*spacing:
		hit.emit(landed)
		landed+=1
	queue_redraw()

func _aura(at: Vector2,r: float,c: Color,a: float) -> void:
	draw_texture_rect(glow,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,a))

func _gem(p: Vector2,axis: Vector2,w: float,c: Color) -> void:
	var n:=axis.orthogonal().normalized()*w
	draw_colored_polygon(PackedVector2Array([p-axis,p+n,p+axis,p-n]),c)
	draw_line(p-axis*.77,p+n*.4,Color(Color.WHITE,c.a*.83),1.3,true)

func _ring(at: Vector2,r: float,squash: float,c: Color,width := 2.) -> void:
	var line:=PackedVector2Array()
	for j in 41:
		line.append(at+Vector2.from_angle(j*TAU/40.)*Vector2(r,r*squash))
	draw_polyline(line,c,width,true)

func _draw() -> void:
	if clock<=0 or clock>=duration: return
	var k:=clampf(clock/CHARGE,0.,1.)
	var alpha:=k*(1.-smoothstep(CHARGE,CHARGE+.28,clock))
	if alpha>.001:
		_aura(source,57*power,color,.9*alpha)
		_ring(source,6.+k*20.,.57,Color(color.lightened(.4),alpha))
		for i in 7:
			var v:=Vector2.from_angle(i*TAU/7.+k*1.6+seed_angle)
			_gem(source+v*(48.-k*33.),v*5.,2.,Color(Color.WHITE,alpha))
	for i in marks.size():
		var dt:=clock-CHARGE-i*spacing
		if dt<0. or dt>=FLIGHT+DECAY: continue
		var at:=marks[i]
		var heal:=i<heals.size() and heals[i]
		if dt<FLIGHT: _flight(at,dt/FLIGHT,i)
		else: _impact(at,(dt-FLIGHT)/DECAY,i,"heal" if heal and family!="wings" else family)

func _flight(at: Vector2,t: float,i: int) -> void:
	var a:=source
	var b:=at
	var arc:=27.*sin(seed_angle+i*2.)
	match family:
		"ember","frost","steel","thunder","sun","stone":
			a=at+Vector2(38.-i%3*37.,-147)
			arc=0.
		"ward","heal","heart","wings","wind","gate","passive":
			_ring(at+Vector2(0,30),10.+27.*t,.33,Color(color,t))
			_aura(at,64.*t,color,t*.7)
			return
		"slash","shock","beast","web": arc=0.
		"coin": arc=-68.
	var prev:=a
	var tip:=a
	for n in 11:
		var f:=n*.1
		var u:=maxf(0.,t-(1.-f)*.54)
		tip=a.lerp(b,u)+Vector2(0,sin(u*PI)*arc)
		if n>0 and prev!=tip:
			draw_line(prev,tip,Color(color,.75*f),10.*f,true)
			draw_line(prev,tip,Color(Color.WHITE,f),3.*f,true)
		prev=tip
	_aura(tip,23.,color,.93)
	if family=="coin":
		draw_circle(tip,8,Color("#a6511e"))
		draw_circle(tip,6,GOLD)
		_gem(tip,Vector2.DOWN*4,2,Color.WHITE)
	else:
		_gem(tip,Vector2.from_angle(t*4.)*10.,3.5,Color.WHITE)

func _impact(p: Vector2,t: float,i: int,style_id: String) -> void:
	var a:=1.-smoothstep(.36,1.,t)
	var u:=1.-pow(1.-t,3.)
	var r: float=(20.+u*26.)*power
	var ink:=Color(color,a)
	var core:=Color(color.lightened(.74),a)
	var angle:=seed_angle+i*PI*.59
	_aura(p,r*1.6,ink,a*.75)
	_aura(p,38.*(1.-t),Color.WHITE,a*.94)
	match style_id:
		"slash","shock","beast":
			var axis:=Vector2.from_angle(angle*.33-.83)
			if style_id=="shock":
				_ring(p,r,.7,core,3.)
				_ring(p,r*.75,.7,ink,2.)
			for j in (3 if style_id=="beast" else 2):
				var v:=axis if j==0 or style_id=="beast" else axis.orthogonal()
				var offset:=axis.orthogonal()*(j-1)*11. if style_id=="beast" else Vector2.ZERO
				_gem(p+offset,v*r*1.39,7.*(1.-t),ink)
				_gem(p+offset,v*r*1.24,3.*(1.-t),core)
		"web","focus","passive":
			for j in 8:
				var v:=Vector2.from_angle(j*PI/4.+angle+t*.6)
				if style_id=="web": draw_line(p,p+v*r,core,1.5,true)
				else: _gem(p+v*r*.77,v*9,2.,core)
			for j in 3: _ring(p,r*(.36+j*.25),1.,ink,1.5)
		"thunder":
			for j in 3:
				var line:=PackedVector2Array([p])
				for n in range(1,7):
					line.append(p+Vector2(14*sin(n*7.3+floorf(t*9)+j*4.)+(j-1)*n*5.,-18*n))
				draw_polyline(line,ink,6.,true)
				draw_polyline(line,core,2.,true)
		"gate","wind","tide","hex":
			var wide:=style_id in ["wind","tide"]
			for j in 3:
				var center:=p+Vector2(0,(26.-j*20.-u*28.) if wide else 0.)
				var ring:=PackedVector2Array()
				for n in 33:
					var v:=Vector2.from_angle(t*6.+n*.16+2.09*j)
					ring.append(center+v*Vector2(1.,.38 if wide else 1.)*r*(.55+.18*j))
				if effect_id=="rainbow_bridge": ink=Color.from_hsv(fposmod(t+j*.22,1.),.72,1.,a)
				draw_polyline(ring,ink,5.,true)
				draw_polyline(ring,core,1.4,true)
				_gem(ring[-1],Vector2.UP*10.,4.,core)
			if style_id=="hex":
				_gem(p,Vector2.RIGHT*r*.67,10.,ink)
				draw_circle(p,7,Color("#301248",a))
				_gem(p,Vector2.UP*6,2.4,core)
		"ward":
			var outline:=PackedVector2Array()
			for v in [Vector2(0,-1),Vector2(.76,-.64),Vector2(.62,.37),Vector2(0,.97),Vector2(-.62,.37),Vector2(-.76,-.64),Vector2(0,-1)]:
				outline.append(p+v*r)
			draw_colored_polygon(outline,Color(color,.31*a))
			draw_polyline(outline,core,2.6,true)
			_gem(p,Vector2.UP*r*.59,6.,core)
			_gem(p-Vector2(0,6),Vector2.RIGHT*r*.4,3.,core)
		"wings","heal","heart":
			if style_id=="wings":
				for s in [-1,1]:
					for j in 5:
						var feather:=Vector2(s*(24.-j*2.),-19.+j*5.-12.*u)
						_gem(p+Vector2(s*18.,j*5.)+feather,feather,6.,core)
			for j in 4:
				var pt:=p+Vector2(30*cos(angle+j*1.64+t),21.-u*(44.+j*10.))
				if style_id=="heart":
					draw_circle(pt+Vector2(-3,-2),4,ink)
					draw_circle(pt+Vector2(3,-2),4,ink)
					draw_colored_polygon(PackedVector2Array([pt+Vector2(-7,-1),pt+Vector2(7,-1),pt+Vector2(0,8)]),ink)
				else:
					draw_line(pt+Vector2.UP*7,pt+Vector2.DOWN*7,core,3.,true)
					draw_line(pt+Vector2.LEFT*6,pt+Vector2.RIGHT*6,core,3.,true)
			_ring(p+Vector2.DOWN*29,r,.32,ink)
		"coin","venom","drain":
			for j in 8:
				var v:=Vector2.from_angle(j*TAU/8+angle+u)
				var pt:=p+v*r+Vector2(0,25*t*t-30.*t)
				if style_id=="drain": pt=pt.lerp(source,t*t)
				if style_id=="venom": pt.y-=40.*t
				draw_circle(pt,7.,ink)
				draw_arc(pt,5.,-PI,-.3,10,core,1.8,true)
				if style_id=="coin": _gem(pt,Vector2.UP*4.,2.,core)
		"steel","frost","stone","bloom","ember":
			for j in 7:
				var v:=Vector2.from_angle(-PI*.91+j*.43+.11*sin(angle))
				var h:=r*(.43+.27*sin(j*2.1+angle))
				var at:=p+Vector2(0,25)+v*(r*.32+h)
				if style_id=="bloom":
					draw_line(p+Vector2.DOWN*25,at,ink,2.,true)
					_gem(at,v.rotated(t)*15.,7.,ink)
				elif style_id=="ember":
					_aura(at,24.,Color("#ff4921"),a)
					_gem(at+Vector2.UP*18*t,Vector2(v.x*.35,-1.)*h,8.,ink)
					_gem(at,Vector2.UP*h*.64,4.,Color(GOLD,a))
				else:
					_gem(at,v*h,13. if style_id=="stone" else 6.,ink)
					if style_id=="steel": draw_line(at-v.orthogonal()*8,at+v.orthogonal()*8,core,2.,true)
					if style_id=="frost": _gem(at,v.orthogonal()*9,2.,core)
		"sun","nova":
			for j in 10:
				var v:=Vector2.from_angle(j*PI*.2+t*.55+angle)
				_gem(p+v*r*.81,v*r*.74,5.,core)
			_ring(p,r*.74,1.,ink,3.)
	for j in 13:
		var v:=Vector2.from_angle(j*2.399+angle)
		var point:=p+v*(10.+u*(24.+(j*11)%34))+Vector2.DOWN*17.*t*t
		draw_circle(point,1.1+(j%3)*.74,core if j%2 else ink,true,-1,true)
