extends RefCounted
## The grip's Y axis follows the handle. Z points toward the work surface.
## All scenery is local to the ground pivot, independent of the hand.
const OAK := Color("#a0562b")
const BARK := Color("#602f26")
const CUT := Color("#f0b66b")
const GOLD := Color("#ffb43f")
const WRAP := Color("#148980")
const IRON := Color("#40546b")
const STEEL := Color("#89aec3")
const EDGE := Color("#e3faff")
const LEAF := Color("#359e53")
const BUD := Color("#a6e743")
static var _cube: BoxMesh
static var _loop: TorusMesh

static func build(f, skill: String, tool: String, grip: Node3D, site: Node3D) -> void:
	match skill:
		"farming":
			if tool == "Scissors":
				shears(f,grip)
				_berries(f,site)
			else:
				_hoe(f,grip)
				_sprout(f,site)
		"mining":
			_pick(f,grip)
			_ore(f,site)
		"woodcutting":
			_axe(f,grip)
			_log(f,site)
		"harvesting":
			_trowel(f,grip)
			_herbs(f,site)
		"hunting":
			_scraper(f,grip)
			_hides(f,site)

static func _box(f, parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not _cube: _cube = BoxMesh.new()
	return f._piece(parent,_cube,at,size,color)

static func _handle(f, grip: Node3D, end: float) -> void:
	f.taper(grip,Vector3(0,(end-.17)*.5,0),Vector3(.11,end+.17,.11),.43,.54,OAK,8)
	f.stripe(grip,Vector3(0,-.17,0),Vector3(0,.14,0),.14,WRAP)
	for y in [-.17,.14]:
		f.taper(grip,Vector3(0,y,0),Vector3(.15,.046,.15),.5,.5,GOLD,8)
	if end>.5:
		f.taper(grip,Vector3(0,end-.125,0),Vector3(.14,.09,.14),.56,.45,GOLD,8)
		f.oval(grip,0,end,0,.2,.21,.24,IRON)
		f.stripe(grip,Vector3(-.11,end,0),Vector3(.11,end,0),.094,GOLD)

static func shears(f, grip: Node3D) -> void:
	if not _loop:
		_loop = TorusMesh.new()
		_loop.inner_radius = .46
		_loop.outer_radius = 1
		_loop.rings = 12
		_loop.ring_segments = 6
	# The first two children turn about the same pin, opening by ±0.35 radians.
	for side in [1,-1]:
		var half: Node3D = f.joint(grip,Vector3(side*.026,.17,0))
		f._piece(half,_loop,Vector3(0,-.21,-side*.085),Vector3(.143,.12,.09),Color("#f14932")).rotation.z = PI*.5
		f.stripe(half,Vector3(0,-.12,-side*.064),Vector3.ZERO,.068,GOLD)
		f.taper(half,Vector3(0,.255,side*.026),Vector3(.064,.59,.125),.08,.56,EDGE if side==1 else STEEL,6)
		f.oval(half,side*.031,0,0,.068,.121,.121,GOLD)

static func _hoe(f, grip: Node3D) -> void:
	_handle(f,grip,1.06)
	f.stripe(grip,Vector3(0,1.06,0),Vector3(0,1.1,.15),.13,IRON)
	f.taper(grip,Vector3(0,1.08,.204),Vector3(.4,.165,.105),.49,.23,STEEL,8).rotation.x = 1.8
	_box(f,grip,Vector3(0,1.06,.277),Vector3(.4,.06,.06),EDGE).rotation.x = .18

static func _pick(f, grip: Node3D) -> void:
	_handle(f,grip,1.03)
	for side in [-1,1]:
		f.taper(grip,Vector3(0,1.014,.138*side),Vector3(.16,.226,.168),.38,.53,STEEL,8).rotation.x = 1.76*side
		f.taper(grip,Vector3(0,.949,.321*side),Vector3(.124,.222,.131),.025,.5,EDGE,8).rotation.x = 1.99*side

static func _axe(f, grip: Node3D) -> void:
	_handle(f,grip,.96)
	_box(f,grip,Vector3(0,.96,-.115),Vector3(.165,.185,.14),STEEL)
	f.taper(grip,Vector3(0,.96,.16),Vector3(.165,.262,.43),.5,.18,STEEL,8).rotation.x = PI*.5
	f.taper(grip,Vector3(0,.96,.317),Vector3(.15,.09,.44),.53,.49,EDGE,8).rotation.x = PI*.5
	f.oval(grip,.073,.96,.208,.044,.085,.085,GOLD)

static func _trowel(f, grip: Node3D) -> void:
	_handle(f,grip,.25)
	f.oval(grip,0,.409,0,.286,.393,.146,STEEL)
	f.taper(grip,Vector3(0,.557,0),Vector3(.29,.228,.139),.04,.49,EDGE,8)
	f.oval(grip,0,.417,.043,.205,.327,.085,IRON)
	f.oval(grip,0,.367,.085,.047,.222,.04,STEEL)

static func _scraper(f, grip: Node3D) -> void:
	_handle(f,grip,.22)
	f.oval(grip,0,.335,.029,.09,.425,.2,EDGE)
	f.oval(grip,0,.315,-.014,.107,.39,.138,STEEL)
	f.oval(grip,0,.166,0,.145,.078,.237,GOLD)

static func _sprout(f, site: Node3D) -> void:
	f.oval(site,0,.072,0,.96,.25,.62,BARK)
	for x in [-.28,0,.28]:
		f.oval(site,x,.111,0,.32,.19,.589,OAK)
	f.stripe(site,Vector3(-.16,.168,0),Vector3(-.16,.352,0),.044,LEAF)
	for side in [-1,1]:
		f.oval(site,-.16+.089*side,.365,0,.235,.09,.155,BUD).rotation.z = side*.57

static func _berries(f, site: Node3D) -> void:
	f.taper(site,Vector3(0,.15,0),Vector3(.59,.29,.53),.53,.37,OAK,9)
	f.taper(site,Vector3(0,.265,0),Vector3(.635,.086,.59),.52,.5,CUT,9)
	f.oval(site,0,.525,0,.96,.622,.78,Color("#237348"))
	for i in 5:
		var a := i*TAU/5
		var x := cos(a)*.276
		var z := sin(a)*.241
		f.oval(site,x,.592,z,.47,.415,.418,LEAF)
		f.oval(site,x*1.37,.681,z*1.37,.181,.192,.18,Color("#ff293c"))
		f.oval(site,x*1.2,.786,z*1.2,.166,.085,.122,BUD).rotation.z = cos(a)*.57
	f.oval(site,0,.763,0,.55,.32,.476,LEAF)
	f.oval(site,.062,.85,.1,.19,.2,.19,Color("#ff4149"))

static func _ore(f, site: Node3D) -> void:
	f.taper(site,Vector3(0,.137,0),Vector3(.985,.31,.71),.34,.52,Color("#4d556e"),7)
	for i in 4:
		var a := i*PI*.5
		f.taper(site,Vector3(.39*cos(a),.082,.306*sin(a)),Vector3(.316,.217,.287),.23,.53,Color("#768398"),5)
	for i in [-1,0,1]:
		var crystal: Node3D = f.joint(site,Vector3(i*.155,.217,.048*i))
		crystal.rotation.z = -i*.53
		f.taper(crystal,Vector3(0,.087,0),Vector3(.22,.232,.206),.49,.55,Color("#2382ec"),6)
		f.taper(crystal,Vector3(0,.263,0),Vector3(.22,.12,.206),0,.49,Color("#72efff"),6)

static func _log(f, site: Node3D) -> void:
	f.taper(site,Vector3(0,.14,0),Vector3(.756,.28,.72),.435,.55,BARK,9)
	f.taper(site,Vector3(0,.27,0),Vector3(.665,.055,.63),.5,.49,CUT,9)
	var log_piece: Node3D = f.joint(site,Vector3(0,.502,0))
	log_piece.rotation = Vector3(PI*.5,.23,0)
	f.taper(log_piece,Vector3.ZERO,Vector3(.448,.811,.448),.49,.51,OAK,10)
	for i in 5:
		var r := Vector3(cos(i*TAU/5),0,sin(i*TAU/5))*.208
		f.stripe(log_piece,r-Vector3.UP*.39,r+Vector3.UP*.39,.046,BARK)
	for side in [-1,1]:
		f.taper(log_piece,Vector3(0,.408*side,0),Vector3(.38,.027,.38),.5,.5,CUT,10)
		f.taper(log_piece,Vector3(0,.421*side,0),Vector3(.16,.02,.16),.5,.5,OAK,9)

static func _herbs(f, site: Node3D) -> void:
	f.oval(site,0,.057,0,.819,.204,.612,BARK)
	for i in 7:
		var stalk: Node3D = f.joint(site,Vector3(0,.081,0))
		stalk.rotation.y = TAU*i/7
		f.oval(stalk,.178,.143,0,.426,.128,.156,BUD if i%2 else LEAF).rotation.z = .65
	for i in 3:
		var at := Vector3(cos(i*TAU/3)*.179,.419-.042*i,sin(i*TAU/3)*.171)
		f.stripe(site,Vector3(0,.124,0),at,.036,LEAF)
		f.oval(site,at.x,at.y,at.z,.21,.109,.211,Color("#ff5996") if i!=1 else EDGE)
		f.oval(site,at.x,at.y+.04,at.z,.104,.067,.104,GOLD)

static func _hides(f, site: Node3D) -> void:
	_box(f,site,Vector3(0,.268,0),Vector3(.861,.535,.545),OAK)
	for side in [-1,1]:
		_box(f,site,Vector3(0,.265+side*.213,0),Vector3(.919,.095,.615),CUT)
		for j in [-1,1]:
			_box(f,site,Vector3(side*.396,.265,j*.26),Vector3(.091,.535,.096),CUT)
	_box(f,site,Vector3(0,.267,.281),Vector3(.749,.079,.043),CUT).rotation.z = .42
	for i in 2:
		f.oval(site,0,.592+i*.118,0,.932,.222,.617,Color("#c57332") if i else BARK)
	f.oval(site,0,.797,.041,.859,.214,.556,Color("#ef9847"))
	for side in [-1,1]:
		f.oval(site,.19*side,.716,.017,.098,.416,.63,BARK)
		_box(f,site,Vector3(.19*side,.739,.329),Vector3(.123,.109,.046),GOLD)
