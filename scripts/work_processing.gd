extends RefCounted
## Hand tools point along the fist's local Y axis. The matching workshop
## stands on the ground with its working surface centered over the origin.
const WALNUT := Color("#6b3529")
const OAK := Color("#b96833")
const HONEY := Color("#f2ae54")
const BRASS := Color("#efac39")
const GOLD := Color("#ffe68a")
const IRON := Color("#343354")
const STEEL := Color("#7589a7")
const SILVER := Color("#c9e6e8")
const CREAM := Color("#fff1cc")
const TEAL := Color("#1f9895")
const SEA := Color("#225574")
const CORAL := Color("#f35853")
const COAL := Color("#392738")
const EMBER := Color("#ff5821")
static var _cube := BoxMesh.new()

static func build(f, skill: String, grip: Node3D, site: Node3D) -> void:
	match skill:
		"apothecary": _apothecary(f,grip,site)
		"brewing": _brewing(f,grip,site)
		"cooking": _cooking(f,grip,site)
		"metalworking": _metalworking(f,grip,site)
		"gemcutting": _gemcutting(f,grip,site)
		"weaving": _weaving(f,grip,site)

static func _box(f, parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return f._piece(parent,_cube,at,size,color)

static func _band(f, parent: Node3D, y: float, width: float, height: float, color: Color) -> void:
	f.taper(parent,Vector3.UP*y,Vector3(width,height,width),.5,.5,color,12)

static func _pedestal(f, site: Node3D, color: Color) -> void:
	f.taper(site,Vector3.UP*.075,Vector3(.64,.15,.64),.37,.55,WALNUT,8)
	_band(f,site,.155,.51,.065,BRASS)
	f.taper(site,Vector3.UP*.34,Vector3(.44,.32,.44),.41,.52,color,8)
	_band(f,site,.48,.45,.08,BRASS)
	f.taper(site,Vector3.UP*.56,Vector3(.64,.12,.64),.55,.33,WALNUT,8)
	_band(f,site,.62,.72,.065,HONEY)

static func _apothecary(f, grip: Node3D, site: Node3D) -> void:
	# Stone pestle with a jade wrap and a broad grinding end.
	f.taper(grip,Vector3.UP*.03,Vector3(.14,.52,.14),.58,.44,CREAM)
	_band(f,grip,.025,.151,.28,TEAL)
	_band(f,grip,.17,.17,.055,BRASS)
	f.oval(grip,0,.258,0,.18,.124,.18,CREAM)
	f.oval(grip,0,-.22,0,.245,.26,.245,SILVER)

	_pedestal(f,site,TEAL)
	f.taper(site,Vector3.UP*.775,Vector3(.78,.26,.78),.52,.31,SILVER,10)
	_band(f,site,.785,.69,.064,TEAL)
	_band(f,site,.905,.86,.095,CREAM)
	_band(f,site,.95,.68,.015,Color("#356f31"))
	for side in [-1,1]:
		f.oval(site,side*.195,.991,.085,.28,.105,.14,Color("#a5e539")).rotation.z = side*.39
		f.oval(site,side*.16,.984,-.14,.21,.105,.16,Color("#58bf52")).rotation.y = side*.63

static func _brewing(f, grip: Node3D, site: Node3D) -> void:
	f.stripe(grip,Vector3.DOWN*.37,Vector3.UP*.49,.095,HONEY)
	f.taper(grip,Vector3.DOWN*.405,Vector3(.255,.31,.095),.26,.54,OAK,8)
	_band(f,grip,-.26,.13,.067,BRASS)
	_band(f,grip,.375,.117,.175,SEA)
	f.oval(grip,0,.48,0,.22,.12,.125,HONEY)

	# Staves widen at the belly. The bright hoops separate the two halves.
	f.taper(site,Vector3.UP*.235,Vector3(.91,.47,.91),.53,.45,OAK,12)
	f.taper(site,Vector3.UP*.68,Vector3(.91,.42,.91),.45,.53,OAK,12)
	for i in 12:
		var side := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)
		var mid := side*.48 + Vector3.UP*.47
		f.stripe(site,side*.41,mid,.026,WALNUT)
		f.stripe(site,mid,side*.41+Vector3.UP*.89,.026,WALNUT)
	for y in [.13,.76]:
		_band(f,site,y,.93,.105,IRON)
		_band(f,site,y+.045,.939,.029,BRASS)
	_band(f,site,.895,.905,.078,HONEY)
	_band(f,site,.94,.795,.025,Color("#f08b1b"))
	f.oval(site,0,.959,0,.73,.085,.72,CREAM)
	for p in [Vector3(.3,.96,.12),Vector3(.16,.972,.295),Vector3(-.23,.97,.21),Vector3(-.19,.972,-.21)]:
		f.oval(site,p.x,p.y,p.z,.215,.168,.21,CREAM)

static func _cooking(f, grip: Node3D, site: Node3D) -> void:
	f.stripe(grip,Vector3.DOWN*.42,Vector3.UP*.235,.075,SILVER)
	_band(f,grip,.13,.108,.44,CORAL)
	_band(f,grip,.345,.14,.09,BRASS)
	f.taper(grip,Vector3(0,-.417,.065),Vector3(.272,.15,.25),.53,.27,STEEL)
	f.oval(grip,0,-.34,.065,.29,.055,.26,SILVER)

	# Three stacked logs leave gaps for the fire to show through.
	for i in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI/3)
		var c := Vector3.UP*(.084+.054*i)
		f.stripe(site,c-d*.48,c+d*.48,.161,WALNUT)
		for side in [-1,1]:
			f.stripe(site,c+d*side*.46,c+d*side*.5,.14,HONEY)
	f.oval(site,0,.22,0,.82,.3,.82,EMBER)
	for i in 6:
		var flame := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/6)*.35
		f.taper(site,flame+Vector3.UP*.295,Vector3(.17,.3,.17),0,.56,GOLD,6)
	f.oval(site,0,.58,0,1.03,.627,1.03,IRON)
	_band(f,site,.807,.846,.14,IRON)
	for side in [-1,1]:
		f.oval(site,side*.51,.736,0,.32,.125,.175,BRASS)
	_band(f,site,.866,.925,.112,BRASS)
	_band(f,site,.927,.807,.027,Color("#ff8430"))
	f.oval(site,.2,.944,.115,.185,.072,.135,Color("#a3df45"))
	f.oval(site,-.185,.944,.15,.165,.085,.145,CREAM)
	f.oval(site,.05,.948,-.22,.13,.074,.14,CORAL)

static func _metalworking(f, grip: Node3D, site: Node3D) -> void:
	# Crossed reins with a raised brass rivet and jaws around the hot bar.
	for side in [-1,1]:
		var jaw := Vector3(.148*side,.472,0)
		f.stripe(grip,Vector3(-.069*side,-.14,0),Vector3.UP*.26,.058,IRON)
		f.stripe(grip,Vector3.UP*.26,jaw,.073,STEEL)
		f.stripe(grip,jaw,Vector3(.105*side,.633,0),.074,IRON)
	f.oval(grip,0,.26,0,.132,.132,.128,BRASS)
	_box(f,grip,Vector3.UP*.62,Vector3(.202,.157,.405),EMBER)
	_box(f,grip,Vector3.UP*.62,Vector3(.214,.162,.245),GOLD)

	_band(f,site,.061,.78,.122,IRON)
	f.taper(site,Vector3.UP*.275,Vector3(.59,.34,.59),.385,.572,STEEL,8)
	_band(f,site,.43,.586,.085,BRASS)
	f.taper(site,Vector3.UP*.59,Vector3(.885,.28,.885),.57,.307,IRON,10)
	_band(f,site,.727,1.046,.094,STEEL)
	_band(f,site,.778,.935,.03,EMBER)
	for i in 9:
		var p := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/9)*.347
		_box(f,site,p+Vector3.UP*.801,Vector3(.163,.134,.166),GOLD if i%3==0 else COAL).rotation.y = i*.92
	f.oval(site,0,.79,0,.465,.06,.465,GOLD)

static func _gemcutting(f, grip: Node3D, site: Node3D) -> void:
	_band(f,grip,.015,.118,.344,SEA)
	_band(f,grip,.185,.155,.079,BRASS)
	_box(f,grip,Vector3.UP*.435,Vector3(.129,.43,.063),SILVER)
	for y in [.31,.404,.498,.592]:
		_box(f,grip,Vector3.UP*y,Vector3(.14,.032,.075),STEEL).rotation.z = -.27

	_pedestal(f,site,SEA)
	_band(f,site,.668,.59,.082,IRON)
	_band(f,site,.717,.504,.065,BRASS)
	f.taper(site,Vector3.UP*.837,Vector3(.65,.208,.65),.53,.19,Color("#7640d7"),6)
	f.taper(site,Vector3.UP*.962,Vector3(.65,.048,.65),.53,.53,Color("#ffc2fa"),6)
	f.taper(site,Vector3.UP*1.053,Vector3(.65,.134,.65),.29,.53,Color("#e170fb"),6)
	f.oval(site,.074,1.064,.219,.077,.124,.075,Color.WHITE).rotation.z = -.45

static func _weaving(f, grip: Node3D, site: Node3D) -> void:
	site.scale.y = .87
	# The shuttle carries a bobbin between its two wooden rails.
	f.taper(grip,Vector3.DOWN*.048,Vector3(.18,.184,.15),.565,0,HONEY,6)
	f.taper(grip,Vector3.UP*.418,Vector3(.18,.164,.15),0,.565,HONEY,6)
	for side in [-1,1]:
		_box(f,grip,Vector3(side*.081,.19,0),Vector3(.046,.33,.077),OAK)
	_band(f,grip,.19,.153,.292,CORAL)
	_band(f,grip,.19,.16,.055,GOLD)

	for side in [-1,1]:
		var x: float = side*.625
		_box(f,site,Vector3(x,.068,0),Vector3(.19,.136,.571),WALNUT)
		_box(f,site,Vector3(x,.819,0),Vector3(.115,1.586,.115),OAK)
		_box(f,site,Vector3(x,1.49,0),Vector3(.142,.165,.146),BRASS)
		f.oval(site,x,1.627,0,.166,.126,.166,HONEY)
	for y in [.545,1.491]:
		f.stripe(site,Vector3(-.629,y,0),Vector3(.629,y,0),.131,WALNUT)
	# The warp sits behind the shuttle path at hand height.
	for i in range(-4,5):
		f.stripe(site,Vector3(i*.111,.917,.056),Vector3(i*.111,1.507,.056),.027,CREAM)
	_box(f,site,Vector3(0,.72,.058),Vector3(.986,.553,.06),TEAL)
	_box(f,site,Vector3(0,.512,.095),Vector3(.991,.11,.042),SEA)
	_box(f,site,Vector3(0,.604,.095),Vector3(.991,.053,.042),GOLD)
	_box(f,site,Vector3(0,.947,.095),Vector3(.991,.095,.042),CORAL)
	for x in [-.32,0,.32]:
		_box(f,site,Vector3(x,.765,.1),Vector3(.164,.164,.043),CREAM).rotation.z = PI/4
		f.stripe(site,Vector3(x,.46,.057),Vector3(x,.33,.115),.067,CORAL)
