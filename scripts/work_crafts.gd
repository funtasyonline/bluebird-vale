extends RefCounted
## Portable workshop props. The bench top is at .87 in body space.
const Figure = preload("res://scripts/figure.gd")
const Gathering = preload("res://scripts/work_gathering.gd")
const HONEY := Color("#efac55")
const WOOD := Color("#ad5426")
const BARK := Color("#653026")
const BRASS := Color("#ed922b")
const GOLD := Color("#ffdf6e")
const NAVY := Color("#293354")
const STEEL := Color("#748da5")
const EDGE := Color("#c4f4ff")
const CREAM := Color("#ffedc6")
const TEAL := Color("#12968e")
const RUBY := Color("#e1354c")
const VIOLET := Color("#8549d0")
static var cube := BoxMesh.new()
var f: Figure
var grip: Node3D
var site: Node3D
var thread: MeshInstance3D
var beads: Node3D

func _init(figure: Figure, id: String, hand: Node3D, stand: Node3D) -> void:
	f = figure
	grip = hand
	site = stand
	if id in ["axe","blade","swordmaking","armors","helmetmaking"]:
		_anvil(id)
	else:
		_bench()
		match id:
			"abacus": _abacus()
			"magebook": _writing()
			"fightinggloves","glovemaking","shoemaking": _leather(id)
			"macemaking","carpentry": _wood(id)
			"whipmaking","robemaking","leathermaking": _fabric(id)
			"jewelmakin": _jewelry()
			"hatmaking","shieldmaking": _brush(id)

func _box(p: Node3D, at: Vector3, dims: Vector3, color: Color) -> MeshInstance3D:
	return f._piece(p,cube,at,dims,color)

func _bench() -> void:
	for side in [-1,1]:
		var x: float = side*.42
		_box(site,Vector3(x,.38,0),Vector3(.15,.76,.44),WOOD)
		_box(site,Vector3(x,.08,0),Vector3(.23,.16,.6),BARK)
		_box(site,Vector3(x,.18,0),Vector3(.17,.066,.46),BRASS)
	_box(site,Vector3(0,.4,0),Vector3(.8,.12,.12),BARK)
	_box(site,Vector3(0,.725,0),Vector3(1.13,.13,.67),BARK)
	_box(site,Vector3(0,.81,0),Vector3(1.22,.12,.76),HONEY)

func _handle(length: float, color: Color, radius := .115) -> void:
	f.stripe(grip,Vector3(0,-.19,0),Vector3(0,length,0),radius,color)
	for y in [-.18,.14]:
		f.oval(grip,0,y,0,radius*1.28,.073,radius*1.28,GOLD)

func _anvil(id: String) -> void:
	f.taper(site,Vector3.UP*.29,Vector3(.78,.58,.68),.42,.55,WOOD,9)
	for y in [.1,.49]:
		f.taper(site,Vector3.UP*y,Vector3(.88-.36*y,.086,.81-.3*y),.5,.5,NAVY,9)
	_box(site,Vector3(0,.6,0),Vector3(.59,.19,.48),NAVY)
	_box(site,Vector3(0,.754,0),Vector3(1.06,.21,.54),STEEL)
	_box(site,Vector3(0,.856,0),Vector3(1.1,.048,.57),EDGE)
	f.taper(site,Vector3(-.666,.782,0),Vector3(.22,.37,.53),.05,.5,STEEL,8).rotation.z = PI*.5
	if id in ["armors","helmetmaking"]:
		var helm := id == "helmetmaking"
		f.oval(site,0,.9,0,.7 if helm else .97,.67 if helm else .43,.53,TEAL if helm else STEEL)
		f.oval(site,0,.925,0,.78 if helm else .99,.13,.59,GOLD)
		if helm: f.oval(site,0,.9,0,.105,.694,.55,BRASS)
		else:
			for side in [-1,1]: f.oval(site,side*.265,.932,.243,.085,.089,.086,GOLD)
	elif id == "blade":
		_box(site,Vector3(0,.93,0),Vector3(.84,.1,.45),GOLD)
		_handle(.18,TEAL)
		f.taper(grip,Vector3.DOWN*.193,Vector3(.41,.13,.4),.35,.51,BARK)
		f.oval(grip,0,-.26,0,.45,.14,.438,CREAM)
		return
	else:
		var width := .62 if id=="axe" else .99
		_box(site,Vector3(0,.952,0),Vector3(width,.15,.36),Color("#ff6015"))
		_box(site,Vector3(0,1.032,0),Vector3(width*.89,.02,.3),GOLD)
	var length := .61 if id=="axe" else .49
	_handle(length,BARK if id=="armors" else WOOD)
	if id=="helmetmaking":
		f.taper(grip,Vector3.UP*length,Vector3(.32,.48,.32),.54,.54,HONEY,10).rotation.x = PI*.5
		for side in [-1,1]:
			f.oval(grip,0,length,side*.171,.363,.36,.076,BARK)
	elif id=="armors":
		f.oval(grip,0,length,-.076,.22,.222,.33,STEEL)
		f.taper(grip,Vector3(0,length,.115),Vector3(.26,.134,.27),.53,.25,EDGE).rotation.x = PI*.5
	else:
		var w := .29 if id=="axe" else .215
		_box(grip,Vector3.UP*length,Vector3(w,w,.45),NAVY)
		for side in [-1,1]:
			_box(grip,Vector3(0,length,side*.211),Vector3(w+.026,w+.026,.092),EDGE)
	f.stripe(grip,Vector3(-.16,length,0),Vector3(.16,length,0),.115,BRASS)

func _abacus() -> void:
	_handle(.48,RUBY,.092)
	f.oval(grip,0,.52,0,.14,.159,.14,EDGE)
	var frame := f.joint(site,Vector3(0,.956,.232))
	frame.rotation.x = -.94
	for side in [-1,1]:
		_box(site,Vector3(.506*side,1.03,-.216),Vector3(.086,.33,.096),BARK)
		_box(frame,Vector3(.508*side,.255,0),Vector3(.094,.62,.145),BARK)
		_box(frame,Vector3(0,.269+.269*side,0),Vector3(1.06,.103,.145),WOOD)
	beads = f.joint(frame,Vector3.ZERO)
	for row in 3:
		var y := .124+.145*row
		f.stripe(frame,Vector3(-.5,y,0),Vector3(.5,y,0),.036,BRASS)
		for i in 4:
			var x := (-.392+.13*i) if row!=1 else (-.19+.13*i)
			f.oval(beads if row==1 else frame,x,y,0,.123,.14,.158,RUBY if row==1 else GOLD)

func _writing() -> void:
	_box(site,Vector3(0,.914,0),Vector3(.94,.086,.61),TEAL)
	for side in [-1,1]:
		var page := _box(site,Vector3(.221*side,.992,0),Vector3(.43,.085,.56),CREAM)
		page.rotation.z = .12*side
		for j in 4:
			_box(site,Vector3(.21*side,1.038,-.17+j*.109),Vector3(.28,.012,.029),BARK).rotation.z = .12*side
	f.taper(site,Vector3(-.486,1.006,.227),Vector3(.216,.275,.204),.34,.58,NAVY,8)
	f.oval(site,-.486,1.13,.227,.2,.068,.195,BRASS)
	# Curved two-tone plume with a gilded nib.
	f.taper(grip,Vector3.DOWN*.15,Vector3(.082,.33,.082),.61,.035,GOLD,7)
	f.oval(grip,0,.386,0,.16,.665,.253,Color("#269fe9"))
	f.oval(grip,0,.554,-.051,.128,.369,.204,EDGE).rotation.x = -.32
	f.stripe(grip,Vector3(0,-.084,0),Vector3(.066,.639,-.064),.042,CREAM)

func _leather(id: String) -> void:
	if id=="shoemaking":
		f.oval(site,0,.965,0,.92,.175,.505,BARK)
		f.oval(site,.017,1.04,0,.85,.291,.445,WOOD)
		f.taper(site,Vector3(-.165,1.16,0),Vector3(.44,.348,.443),.55,.45,WOOD)
		f.oval(site,-.165,1.306,0,.537,.155,.53,CREAM)
		f.oval(site,-.165,1.19,.203,.156,.124,.082,GOLD)
		f.oval(grip,0,.16,0,.215,.485,.215,RUBY)
		f.taper(grip,Vector3(0,-.211,0),Vector3(.099,.373,.099),.57,0,EDGE)
		f.oval(grip,0,-.079,0,.214,.098,.216,GOLD)
		return
	var rivets := id == "fightinggloves"
	var hide := BARK if rivets else TEAL
	f.oval(site,0,.981,0,.727,.232,.454,hide)
	_box(site,Vector3(-.32,.986,0),Vector3(.137,.255,.476),BRASS)
	for i in 4:
		f.oval(site,.258,.986,-.175+.117*i,.421,.205,.118,hide)
		if rivets: f.oval(site,.183,1.09,-.175+.117*i,.11,.111,.109,GOLD)
	if rivets:
		f.taper(grip,Vector3.DOWN*.066,Vector3(.165,.618,.165),.67,.28,STEEL,8)
		f.oval(grip,0,.261,0,.282,.139,.282,GOLD)
		f.oval(grip,0,-.231,0,.202,.133,.202,RUBY)
	else:
		f.taper(grip,Vector3.ZERO,Vector3(.08,.809,.08),.6,.027,EDGE,7)
		f.oval(grip,0,.393,0,.106,.166,.106,GOLD)
		_thread()

func _thread() -> void:
	thread = f.taper(site,Vector3.ZERO,Vector3.ONE,.5,.5,GOLD,6)

func pull(from: Vector3, to: Vector3) -> void:
	var span := to-from
	thread.position = from.lerp(to,.5)-site.position
	thread.scale = Vector3(.049,span.length(),.049)
	thread.quaternion = Quaternion(Vector3.UP,span.normalized())

func _wood(id: String) -> void:
	if id == "carpentry":
		f.oval(site,-.17,.975,0,.82,.233,.653,WOOD)
		f.oval(site,-.17,1.026,0,.786,.15,.613,HONEY)
		f.oval(site,-.13,1.096,0,.215,.032,.22,BARK)
		_box(site,Vector3(.242,1.004,0),Vector3(.691,.124,.21),BARK)
		for i in 3:
			f.stripe(site,Vector3(-.438,1.106,.045*i-.045),Vector3(.55,1.092,.045*i-.045),.022,GOLD)
		_box(grip,Vector3(0,-.138,0),Vector3(.397,.214,.246),TEAL)
		_box(grip,Vector3(0,-.249,0),Vector3(.511,.066,.266),EDGE)
		f.oval(grip,-.138,.007,0,.179,.209,.186,WOOD)
		_box(grip,Vector3(.05,.005,0),Vector3(.065,.393,.194),NAVY).rotation.z = -.46
	else:
		f.taper(site,Vector3(0,1.02,0),Vector3(.315,1.12,.315),.48,.49,WOOD,10).rotation.z = PI*.5
		for x in [-.424,-.255,.363]:
			f.taper(site,Vector3(x,1.02,0),Vector3(.353,.066,.353),.5,.5,HONEY).rotation.z = PI*.5
		f.oval(grip,0,.107,0,.172,.487,.174,TEAL)
		_box(grip,Vector3(0,-.248,0),Vector3(.156,.371,.074),EDGE)
		f.oval(grip,0,-.099,0,.21,.096,.21,GOLD)

func _fabric(id: String) -> void:
	if id=="whipmaking":
		for side in [-1,1]:
			f.stripe(site,Vector3(side*.47,.875,0),Vector3(side*.47,1.247,0),.098,BRASS)
			f.oval(site,side*.47,1.247,0,.164,.152,.161,GOLD)
		for i in 3:
			f.stripe(site,Vector3(-.47,1.19-.08*i,0),Vector3(.47,1.03+.08*i,0),.063,[WOOD,TEAL,RUBY][i])
		_handle(.153,BARK)
		f.stripe(grip,Vector3(0,-.19,0),Vector3(0,-.38,0),.056,EDGE)
		f.stripe(grip,Vector3(0,-.38,0),Vector3(.098,-.301,0),.063,EDGE)
		_thread()
		return
	var cloth := VIOLET if id=="robemaking" else WOOD
	_box(site,Vector3(0,.915,.097),Vector3(.955,.089,.673),cloth)
	_box(site,Vector3(0,.613,.395),Vector3(.955,.644,.08),cloth)
	_box(site,Vector3(0,.364,.435),Vector3(.97,.084,.041),GOLD)
	if id=="robemaking":
		Gathering.shears(f,grip)
		for x in [-.31,0.,.31]:
			_box(site,Vector3(x,.612,.438),Vector3(.13,.13,.032),GOLD).rotation.z = PI*.25
	else:
		_handle(.295,BARK)
		f.taper(grip,Vector3.UP*.34,Vector3(.26,.541,.26),.5,.5,TEAL,10).rotation.z = PI*.5
		f.stripe(grip,Vector3(-.311,.34,0),Vector3(.311,.34,0),.106,GOLD)

func _jewelry() -> void:
	var hoop := TorusMesh.new()
	hoop.inner_radius = .38
	hoop.outer_radius = .5
	f._piece(site,hoop,Vector3(0,1.119,0),Vector3(.69,.69,.69),GOLD).rotation.x = 1.26
	f.taper(site,Vector3(0,1.369,.068),Vector3(.249,.244,.235),.32,.6,RUBY,6)
	for side in [-1,1]:
		f.stripe(grip,Vector3(.071*side,.23,0),Vector3(0,-.168,0),.091,TEAL)
		f.stripe(grip,Vector3(.067*side,-.179,0),Vector3(.043*side,-.36,0),.065,EDGE)
	f.oval(grip,0,-.159,0,.184,.17,.14,BRASS)

func _brush(id: String) -> void:
	if id == "hatmaking":
		f.oval(site,0,1.018,0,.476,.357,.476,BARK)
		f.oval(site,0,1.166,0,1.143,.112,.81,VIOLET)
		f.taper(site,Vector3(0,1.289,0),Vector3(.684,.27,.616),.416,.5,VIOLET)
		f.taper(site,Vector3(0,1.243,0),Vector3(.688,.119,.639),.48,.5,BRASS)
		f.oval(site,.18,1.237,.248,.18,.181,.182,RUBY)
		_box(grip,Vector3.DOWN*.16,Vector3(.387,.15,.177),WOOD)
		_box(grip,Vector3.DOWN*.272,Vector3(.348,.124,.158),CREAM)
	else:
		var disk := f.joint(site,Vector3(0,1.025,0))
		disk.rotation.x = .207
		for radius_color in [[1.,BARK],[.953,GOLD],[.81,TEAL],[.32,BRASS]]:
			var size: float = radius_color[0]
			f.taper(disk,Vector3.UP*(1.-size)*.161,Vector3(size,.097,size),.5,.5,radius_color[1],12)
		for i in 4:
			var angle := i*PI/2
			_box(disk,Vector3(.208*cos(angle),.09,.208*sin(angle)),Vector3(.197,.061,.197),RUBY).rotation.y = PI/4
		f.oval(disk,0,.168,0,.255,.113,.255,GOLD)
		_handle(.3,HONEY)
		f.taper(grip,Vector3.DOWN*.31,Vector3(.217,.254,.138),.31,.56,CREAM,8)
		_box(grip,Vector3.DOWN*.417,Vector3(.23,.067,.136),RUBY)
