extends Node2D
## One timeline for a technique, including its follow-up hits and heals.
## Draw in formation coordinates. Never use gameplay RNG to paint particles.
signal released
signal hit(index: int)
const SpellArt = preload("res://scripts/spell_art.gd")
var spell_art: SpellArt
const Icons = preload("res://scripts/skill_icons.gd")
const Colors = preload("res://scripts/spell.gd").TINTS
const GOLD := Color("#ffca46")
const MINT := Color("#76ffc6")
const ICE := Color("#6adeff")
const VIOLET := Color("#c284ff")
const CHARGE := .18
const FLIGHT := .21
const DECAY := .38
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
	"metal_rat":["slash","steel"],
	"earth_hedgehog":["shock","stone"],
	"metal_spider":["web","steel"],
	"earth_butterfly":["slash","stone"],
	"metal_wolf":["slash","steel"],
	"earth_lion":["shock","stone"],
	"fire_bull":["shock","ember"],
	"earth_poli":["slash","stone"],
	"fire_crab":["slash","ember"],
	"mud_eagle":["slash","stone"],
	"dark_beetle":["slash","hex"],
	"angel_butterfly":["slash","sun"],
	"light_mouse":["slash","sun"],
	"black_bull":["shock","hex"],
	"night_monkey":["slash","drain"],
	"wisp":["shock","sun"],
	"evil_vulture":["slash","hex"],
	"light_beetle":["slash","sun"],
	"light_sheep":["shock","sun"],
	"night_eagle":["slash","hex"],
	"wood_rat":["slash","bloom"], "metal_slug":["shock","steel"],
	"water_spider":["web","tide"], "fire_beetle":["slash","ember"],
	"earth_slime":["shock","stone"], "light_bull":["shock","sun"],
	"dark_sheep":["shock","hex"]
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
var tier := 0
var motif := ""
var accent := ""
var turn := 1.
var rays := 5
static var silhouettes := {}
const PET_MARKS := {
	"metal_rat":["dash","blade"],
	"earth_hedgehog":["ring","rock"],
	"metal_spider":["trap","spark"],
	"earth_butterfly":["wing","vortex"],
	"metal_wolf":["claw","moon"],
	"earth_lion":["paw","peak"],
	"fire_bull":["impact","flame"],
	"earth_poli":["cut","rock"],
	"fire_crab":["claw","wisp"],
	"mud_eagle":["wing","spiral"],
	"dark_beetle":["cut","wisp"],
	"angel_butterfly":["wing","vortex"],
	"light_mouse":["dash","leaf"],
	"black_bull":["impact","moon"],
	"night_monkey":["claw","spiral"],
	"wisp":["ring","spark"],
	"evil_vulture":["wing","vortex"],
	"light_beetle":["wing","bolt"],
	"light_sheep":["impact","spark"],
	"night_eagle":["claw","moon"],
	"wood_rat":["claw","leaf"],"metal_slug":["shield","blade"],
	"water_spider":["trap","spiral"],"fire_beetle":["cut","flame"],
	"earth_slime":["dash","peak"],"light_bull":["fist","bolt"],
	"dark_sheep":["impact","moon"]
}

# The icon's primary silhouette becomes a moving spell shape. Draw just
# the translucent contour and core, leaving the painted button trim in the HUD.
static func _silhouette(key: String) -> Texture2D:
	if not silhouettes.has(key):
		var path: String = Icons.Art.SHAPES[key][0]
		var body := '<path d="%s" fill="white" fill-opacity=".46" stroke="white" stroke-width="2.1"/>' % path
		silhouettes[key] = Icons.Art.raster("",body)
	return silhouettes[key]

func _mark(key: String, p: Vector2, radius: float, rotation_angle: float, tint: Color) -> void:
	if key.is_empty() or radius < 1. or tint.a < .02: return
	draw_set_transform(p,rotation_angle)
	draw_texture_rect(_silhouette(key),Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)
	draw_set_transform(Vector2.ZERO)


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
	var id: String = row.get("id",effect_id)
	var rank: int = row.get("rank",10)
	tier = 2 if rank >= 50 or row.get("quest",false) else 1 if rank >= 25 else 0
	power = .71 + clampf(rank/75.,0.,1.)*.61
	var recipe: PackedStringArray = Icons.RECIPES.get(id,"").split(" ",false)
	if recipe.size() >= 2:
		motif = recipe[1]
		if recipe.size() == 3: accent = recipe[2]
	elif id in PET_MARKS:
		motif = PET_MARKS[id][int(family == PET_STYLES[id][1])]
	var signature := hash(id+":"+family)
	seed_angle = (signature % 360)*PI/180.
	turn = 1. if signature % 2 else -1.
	rays = 4 + (signature % 3) + 2*tier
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
	# Resolve a whole formation on one timeline, independent of its size.
	var gap := .105 if row.effect.ends_with("_combo") else .067
	spacing = minf(gap,.30/maxi(1,marks.size()-1))
	duration=CHARGE+FLIGHT+spacing*maxi(0,marks.size()-1)+DECAY
	if row.get("kind","") == "spell":
		spell_art = SpellArt.new(self,row)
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
	if spell_art: spell_art.advance(clock)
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
		_aura(source,48*power,color,.72*alpha)
		var radius := (12.+k*16.)*power
		_ring(source,radius,.67,Color(color.lightened(.4),alpha))
		_mark(motif,source,radius*.92,(1.-k)*turn*.48,Color(Color.WHITE,alpha))
		if tier == 2:
			_ring(source,radius*1.42,.67,Color(color,alpha*.8),1.3)
		for i in rays:
			var v:=Vector2.from_angle(i*TAU/rays+k*turn*1.6+seed_angle)
			_gem(source+v*((43.-k*21.)*power),v*4.*power,1.8,Color(Color.WHITE,alpha))
	for i in marks.size():
		var dt:=clock-CHARGE-i*spacing
		if dt<0. or dt>=FLIGHT+DECAY: continue
		var at:=marks[i]
		var heal:=i<heals.size() and heals[i]
		if spell_art: spell_art.paint(i,dt-FLIGHT)
		elif dt<FLIGHT: _flight(at,dt/FLIGHT,i)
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
			_aura(at,51.*t*power,color,t*.7)
			var pos := at + Vector2.UP*(t*40.-15.)
			_mark(motif,pos,22.*power*t,turn*(t-1.)*.6,Color(color.lightened(.63),t))
			if accent != "":
				_mark(accent,pos+Vector2.from_angle(t*PI*turn)*23.,12.,0.,Color(Color.WHITE,t))
			return
		"slash","shock","beast","web": arc=0.
		"coin": arc=-68.
	match motif:
		"axe","hammer","rock","mallet","timber","icicle":
			a = at + Vector2(70.*turn,-130.*power)
			arc = -33.*power
		"spires","pine","peak","vine":
			a = at + Vector2(0,39)
			arc = -27.
		"wing","dragon","leaf","wisp","gust":
			a = source
			arc = -54.*power
		"claw","blade","sword","cut","slash":
			a = at + Vector2(turn*77.,-43.)*power
			arc = 21.*turn
	var prev:=a
	var tip:=a
	for n in 11:
		var f:=n*.1
		var u:=maxf(0.,t-(1.-f)*.54)
		tip=a.lerp(b,u)+Vector2(0,sin(u*PI)*arc)
		if motif in ["dragon","wisp","gust","leaf","wing"]:
			tip.y += turn*sin(u*TAU*2.)*13.
		if tier == 2 and n > 0:
			var edge := (b-a).normalized().orthogonal()
			var spread := edge*(sin(u*TAU+seed_angle)*17.*sin(u*PI))
			_gem(tip+spread,edge*4.,2.,Color(color.lightened(.5),f))
		if n>0 and prev!=tip:
			draw_line(prev,tip,Color(color,.75*f),9.*f*power,true)
			draw_line(prev,tip,Color(Color.WHITE,f),3.*f,true)
		prev=tip
	_aura(tip,22.*power,color,.84)
	var spin := TAU*t if motif in ["axe","rock","spiral","claw"] else (t-.5)*1.4
	_mark(motif,tip,(17.+t*9.)*power,turn*spin,Color(color.lightened(.65),.92))
	if accent != "":
		_mark(accent,tip+Vector2.from_angle(seed_angle+turn*t*TAU)*17.,12.,0.,Color.WHITE)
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
	_aura(p,r*1.46,ink,a*.63)
	_aura(p,25.*power*(1.-t),Color.WHITE,a*.7)
	if tier >= 1:
		_ring(p+Vector2.DOWN*23,r*(.54+u*.55),.32,Color(color,a*.9),2.)
	if tier == 2:
		for j in 3:
			var theta := angle+turn*t*2.2+j*TAU/3.
			draw_arc(p,r,theta,theta+1.15,16,Color(color,a*.84),2.,true)
			_mark(accent if accent != "" else motif,p+Vector2.from_angle(theta)*r,13.*a,theta,core)
	if effect_id == "wrath_of_the_land" or effect_id == "quaker":
		_faults(p+Vector2.DOWN*25,r*1.27,u,angle,core)
	elif effect_id == "inferno" or effect_id == "meteor_blast":
		_plumes(p,r,t,angle,ink)
	elif effect_id == "phoenix":
		for side in [-1,1]:
			for j in 7:
				var v := Vector2(side*cos(.15*j),-sin(.15*j+u*.5))
				_gem(p+v*r*.8,v*r*.6,7.*a,Color("#ffab35",a))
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
	for j in rays+2*tier:
		var v:=Vector2.from_angle(j*2.399+angle)
		var point:=p+v*power*(10.+u*(24.+(j*11)%34))+Vector2.DOWN*17.*t*t
		draw_circle(point,1.1+(j%3)*.74,core if j%2 else ink,true,-1,true)

func _faults(p: Vector2,r: float,u: float,angle: float,core: Color) -> void:
	for j in 6:
		var v := Vector2.from_angle(angle+j*TAU/6.)
		var fissure := PackedVector2Array([p])
		for n in range(1,6):
			var point := v*n*.2 + v.orthogonal()*sin(j+n*4.)*.1
			fissure.append(p+point*Vector2(1.,.42)*r*u)
		draw_polyline(fissure,Color("#683011",core.a),4.,true)
		draw_polyline(fissure,core,1.4,true)

func _plumes(p: Vector2,r: float,t: float,angle: float,ink: Color) -> void:
	for j in 3:
		var flame := PackedVector2Array()
		for n in 13:
			var h := n/12.
			var x := (j-1)*.48 + .17*h*sin(t*8.+h*6.+angle)
			flame.append(p+Vector2(x,.42-h*(1.8-absf(j-1.)*.45))*r)
		draw_polyline(flame,Color("#ff6921",ink.a*.76),8.,true)
		draw_polyline(flame,Color(GOLD,ink.a),2.,true)
