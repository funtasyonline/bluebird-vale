extends Node3D
## Desk-sized, sewn versions of the cast. Every part has depth, including
## the limbs, ears and tails that silhouette the toy when viewed from behind.
const FELT = preload("res://assets/keepsakes/plush.gdshader")
const INDEX := ["wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep",
	"metal_rat","earth_hedgehog","metal_spider","earth_butterfly","metal_wolf","earth_lion","fire_bull","earth_poli","fire_crab","mud_eagle",
	"dark_beetle","angel_butterfly","light_mouse","black_bull","night_monkey","wisp","evil_vulture","light_beetle","light_sheep","night_eagle"]
const SPAN := [2.35,2.,2.08,2.36,2.,2.56,2.34,2.35,2.32,2.09,2.46,2.66,2.47,2.69,2.55,2.38,2.34,
	2.32,2.48,2.36,2.6,2.54,2.22,2.51,2.61,2.18,2.41]
const TURN := {"earth_hedgehog":-.654, "mud_eagle":-.59, "metal_slug":-.563, "dark_sheep":-.455, "fire_bull":-.44, "light_bull":-.44,
	"black_bull":-.46, "evil_vulture":-.615, "night_monkey":-.215, "light_sheep":-.44, "light_beetle":-.18, "angel_butterfly":-.49}
const GOLD = "ecae32"
const STEEL = "302739"
const AQUA = "35e6ed"
const COAL = "412333"
const INK = "29192a"
const VANILLA = "fff0cd"
const HONEY = "ffb733"
const BLUSH = "ff7385"
const SIDES := [-1.,1.]
static var sphere: SphereMesh
static var cone: ArrayMesh
static var band: TorusMesh
static var disk: CylinderMesh
static var palette := {}

static func stage(id: String, pixels: int) -> SubViewport:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i.ONE*pixels
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.disable_3d=false
	viewport.msaa_3d=Viewport.MSAA_4X
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	viewport.gui_disable_input=true
	var doll:=new()
	doll.name="Plush"
	doll.build(id)
	doll.rotation.y=TURN.get(id,-.32)
	viewport.add_child(doll)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var span: float=SPAN[INDEX.find(id)]
	camera.size=span
	camera.position=Vector3(0,span*.5-.39,0)+Vector3(0,sin(.2),cos(.2))*6.
	camera.rotation.x=-.2
	viewport.add_child(camera)
	return viewport

static func _prepare() -> void:
	if sphere: return
	sphere=SphereMesh.new()
	sphere.rings=20
	sphere.radial_segments=32
	# Pinched fabric tips for ears, feathers, and soft spines.
	var arrays:=sphere.get_mesh_arrays()
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	for i in vertices.size():
		var p:=vertices[i]
		var pinch:=.84-p.y*1.13
		vertices[i]=Vector3(p.x*pinch,p.y,p.z*pinch)
		normals[i]=Vector3(p.x,p.y*pinch+1.13*(p.x*p.x+p.z*p.z),p.z).normalized()
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	cone=ArrayMesh.new()
	cone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	band=TorusMesh.new()
	band.inner_radius=.68
	band.outer_radius=1.
	band.rings=48
	band.ring_segments=14
	disk=CylinderMesh.new()
	disk.height=1.
	disk.top_radius=1.
	disk.bottom_radius=1.
	disk.radial_segments=64

func _part(mesh: Mesh, color: String, finish: String, pos: Vector3, dimensions: Vector3) -> MeshInstance3D:
	var key:=color+finish
	if not palette.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=FELT
		mat.set_shader_parameter("thread",Color(color))
		if finish!="": mat.set_shader_parameter(finish,true)
		palette[key]=mat
	var piece:=MeshInstance3D.new()
	piece.mesh=mesh
	piece.material_override=palette[key]
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position=pos
	piece.scale=dimensions
	add_child(piece)
	return piece

func _puff(color: String,x: float,y: float,z: float,w: float,h: float,d: float,finish:="",tilt:=0.) -> MeshInstance3D:
	var piece:=_part(sphere,color,finish,Vector3(x,y,z),2.*Vector3(w,h,d))
	piece.rotation.z=tilt
	return piece

func _petal(color: String,x: float,y: float,z: float,w: float,h: float,d: float,tilt:=0.,lean:=0.,finish:="") -> void:
	var piece:=_part(cone,color,finish,Vector3(x,y,z),2.*Vector3(w,h,d))
	piece.rotation=Vector3(lean,0,tilt)

func _stitch(color: String,a: Vector3,b: Vector3,r: float) -> void:
	var piece:=_part(sphere,color,"",a.lerp(b,.5),Vector3(2.*r,a.distance_to(b)+r,2.*r))
	piece.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _hoop(x: float,y: float,z: float,r: float,color:=HONEY) -> void:
	var loop:=_part(band,color,"brass",Vector3(x,y,z),Vector3.ONE*r)
	loop.rotation_degrees.x=90

func _eyes(x: float,y: float,z: float,r: float,iris:=INK,cheeks:=true) -> void:
	for s: float in SIDES:
		_puff(INK,x*s,y,z,r*1.09,r*1.17,r*.73,"glass")
		if iris!=INK: _puff(iris,x*s,y-r*.2,z+r*.37,r*.89,r*.88,r*.43,"glass")
		_puff("ffffff",x*s-r*.23,y+r*.38,z+r*.69,r*.29,r*.29,r*.14,"glass")
		_puff("ffe8cd",x*s+r*.37,y-r*.36,z+r*.72,r*.13,r*.13,r*.09,"glass")
		if cheeks: _puff(BLUSH,(x+r*.61)*s,y-r*1.4,z-r*.08,r*.63,r*.3,r*.28)

func _smile(y: float,z: float) -> void:
	_puff(INK,0,y,z,.102,.085,.04)
	_puff("ff6677",0,y-.031,z+.028,.074,.042,.019)

func _nose(y: float,z: float) -> void:
	for s: float in SIDES:
		_puff(VANILLA,s*.085,y-.05,z,.14,.114,.095)
		_stitch(INK,Vector3(0,y,z+.099),Vector3(s*.053,y-.06,z+.096),.011)
	_puff(INK,0,y+.005,z+.097,.072,.05,.042,"glass")

func _paws(color: String,hooves: String) -> void:
	for s: float in SIDES:
		for t: float in SIDES:
			_puff(color,s*.32,.29,t*.31,.172,.24,.17)
			_puff(hooves,s*.32,.12,t*.31+.039,.17,.13,.187)

func _base() -> void:
	_part(disk,"773f24","brass",Vector3(0,-.094,0),Vector3(.747,.163,.747))
	for y: float in [-.146,-.038]:
		_part(disk,HONEY,"brass",Vector3(0,y,0),Vector3(.78,.044,.78))
	_part(disk,"fed272","brass",Vector3(0,-.014,0),Vector3(.714,.025,.714))
	_part(disk,"984137","suede",Vector3.ZERO,Vector3(.676,.01,.676))
	for i in 16:
		var angle:=i*TAU/16.
		_puff("ffe694",sin(angle)*.749,-.092,cos(angle)*.749,.023,.027,.023,"brass",.73)

# Short, slightly pinched tufts give horns, claws and fabric spikes a
# rounded root and a softer silhouette than the full-sized companions.
func _tip(color: String, a: Vector3, b: Vector3, r: float, finish:="") -> void:
	var piece:=_part(cone,color,finish,a.lerp(b,.5),Vector3(2.*r,a.distance_to(b),2.*r))
	piece.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _claws(color: String,x: float,y: float,z: float,finish:="") -> void:
	for i in range(-1,2):
		_tip(color,Vector3(x+.081*i,y,z),Vector3(x+.114*i,.029,z+.192-.031*abs(i)),.054,finish)

func _star(x: float,y: float,z: float,r: float,color: String) -> void:
	for i in 5:
		var a:=TAU*i/5.
		_petal(color,x+sin(a)*r*.43,y+cos(a)*r*.43,z,r*.38,r*.63,r*.24,-a,0.,"alloy")

func build(id: String) -> void:
	_prepare()
	_base()
	match id:
		"earth_slime": _mud()
		"metal_wolf": _wolf()
		"earth_lion": _lion()
		"earth_hedgehog": _hedgehog()
		"wood_rat","metal_rat": _mouse(id=="metal_rat")
		"dark_sheep": _sheep()
		"light_bull","fire_bull","black_bull": _bull(id)
		"dark_beetle","light_beetle": _sky_beetle(id=="light_beetle")
		"angel_butterfly": _angel()
		"light_mouse": _lotus_mouse()
		"night_monkey": _monkey()
		"wisp": _wisp()
		"light_sheep": _lamb()
		"night_eagle": _owl()
		"metal_slug": _slug()
		"metal_spider","water_spider": _spider(id=="metal_spider")
		"fire_beetle": _beetle()
		"fire_crab": _crab()
		"earth_butterfly": _butterfly()
		"earth_poli": _poli()
		"mud_eagle","evil_vulture": _vulture(id=="evil_vulture")

func _mud() -> void:
	_puff("9a4821",0,.161,0,.787,.165,.657,"clay")
	_puff("ac5724",0,.508,0,.7,.391,.587,"clay")
	_puff("b35e28",0,.823,0,.528,.574,.488,"clay")
	for s: float in SIDES:
		_puff("934827",s*.655,.522,.042,.197,.311,.211,"clay",s*.5)
		_puff("ba6028",s*.58,.208,.241,.202,.148,.25,"clay")
		_puff("6e3220",s*.212,.815,.439,.21,.178,.113,"",s*.34)
		_puff("ffe5ab",s*.212,.815,.482,.165,.147,.106)
		_puff("71311f",s*.208,.972,.496,.219,.075,.091,"",s*.32)
		_puff("38182b",s*.123,.574,.573,.136,.04,.042,"",-s*.36)
		_tip("38182b",Vector3(.213*s,.55,.56),Vector3(.297*s,.451,.543),.045)
	_eyes(.194,.808,.549,.098,"954721",false)
	_puff("7c3920",0,.474,.59,.137,.031,.029)

func _mouse(metal: bool) -> void:
	var color:=GOLD if metal else "539c32"
	var trim:="ffda6b" if metal else "266538"
	var finish:="alloy" if metal else "seam"
	_puff(color,0,.814,0,.638,.579,.599,finish)
	# Both rats balance on a single pair of hind feet.
	for s: float in SIDES:
		_puff(STEEL if metal else trim,s*.285,.284,0,.127,.207,.153)
		_puff(color,s*.285,.132,.103,.174,.134,.218,finish)
		_claws(trim,s*.285,.14,.194,finish)
		if metal:
			_puff(GOLD,s*.437,1.241,.005,.259,.252,.146,"alloy")
			_puff(STEEL,s*.437,1.241,.1,.209,.208,.089)
			for i in 8:
				var a:=i*TAU/8.
				_petal("d78a21",s*.437+sin(a)*.118,1.241+cos(a)*.118,.178,.041,.064,.026,-a)
			_puff(GOLD,s*.437,1.241,.174,.086,.088,.053,"alloy")
			_puff(STEEL,s*.439,.724,.392,.161,.163,.101)
			_hoop(s*.442,.724,.472,.146,AQUA)
			_puff("fc3747",s*.442,.724,.473,.111,.113,.07,"glass")
			_puff(STEEL,s*.242,.91,.517,.174,.16,.084,"",s*.353)
			_puff(AQUA,s*.562,.626,-.076,.041,.024,.246).rotation.x=-.35
		else:
			for j in 2:
				_petal(trim if j==0 else "43762c",s*(.404+.081*j),1.292-.068*j,.047,.184-.047*j,.346-.051*j,.14,-s*(.41+.42*j))
			_petal("8cbc36",s*.401,1.32,.116,.104,.255,.081,-s*.429)
			_petal(trim,s*.477,.691,.362,.078,.145,.06,-s*1.174)
			_petal("7dbe30",s*.072,1.371,.097,.079,.15,.077,-s*.456)
		_puff(trim,s*.241,1.037,.579,.195,.049,.062,"",s*.358)
		_stitch(INK,Vector3(0,.782,.597),Vector3(s*.071,.73,.604),.014)
		_stitch(INK,Vector3(s*.071,.73,.604),Vector3(s*.15,.762,.584),.014)
	_eyes(.228,.902,.573,.11,AQUA if metal else "78921e",false)
	if metal:
		_star(0,1.218,.44,.139,"ffdb64")
		_puff(STEEL,0,.791,.599,.066,.045,.038,"glass")
	else:
		_petal(VANILLA,.089,.699,.592,.033,.059,.025,PI)
	# A curved stem supports either a leaf bud or a brass lotus counterweight.
	_stitch(color,Vector3(.205,.614,-.421),Vector3(.557,.778,-.6),.075)
	_stitch(trim,Vector3(.528,.703,-.594),Vector3(.649,1.174,-.62),.057)
	for i in 6:
		var a:=i*TAU/6.
		_petal(color if i%2 else trim,.65+sin(a)*.113,1.267,-.62+cos(a)*.113,.115,.202,.117,-sin(a)*.791,cos(a)*.791,finish)
	_petal(trim if metal else "78c041",.65,1.398,-.62,.163,.223,.167,0.,0.,finish)

func _sheep() -> void:
	_puff("242042",0,.638,-.169,.576,.465,.551,"seam")
	for i in 9:
		var a:=i*TAU/9.
		var x:=sin(a)*.404
		var y:=.675+cos(a)*.301
		_puff("272044" if i%2 else "393064",x,y,-.231,.235,.24,.376)
		_petal("302856",x,y+.115,-.61,.201,.461,.208,-.22,-1.085)
		_petal("645898",x+.06,y+.276,-.82,.101,.18,.101,-.35,-.923)
	_paws("d0bc93","211c42")
	_puff("292340",0,.856,.273,.519,.502,.424,"seam")
	_puff("ecd6b7",0,.834,.471,.408,.432,.36,"stone")
	for s: float in SIDES:
		_petal("231d48",s*.465,.718,.433,.133,.234,.119,-s*1.889)
		_puff("211737",s*.481,1.176,.236,.304,.307,.234,"shadow_wool")
		_hoop(s*.495,1.158,.415,.285,"493774")
		_puff("35275c",s*.488,1.137,.413,.155,.154,.11,"shadow_wool")
		_petal("504079",s*.384,1.456,.03,.11,.315,.123,s*.394,-.585,"shadow_wool")
		_puff("601332",s*.219,.866,.774,.133,.166,.081)
		_puff("f33928",s*.219,.867,.805,.097,.143,.068,"glass")
		_puff(HONEY,s*.219,.871,.876,.027,.11,.018,"glass")
		_puff("ffffff",s*.219-.028,.918,.878,.023,.024,.016,"glass")
		_stitch(INK,Vector3(0,.724,.825),Vector3(s*.061,.688,.811),.012)
	_puff(INK,0,.724,.817,.046,.028,.027)

func _bull(id: String) -> void:
	var fire:=id=="fire_bull"
	var night:=id=="black_bull"
	var fur:="433f62" if night else ("c82d2b" if fire else "fff5df")
	var dark:="1d1b31" if night else ("281827" if fire else "806974")
	var edge:="shadow_wool" if night else ("lava" if fire else "")
	_puff(fur,0,.641,-.093,.493,.527,.469,"seam")
	_stitch(fur,Vector3(0,.74,-.467),Vector3(.246,.533,-.697),.046)
	_petal(dark,.256,.454,-.699,.075,.126,.079,-2.49)
	_puff(dark if fire or night else HONEY,0,.909,-.009,.559,.195,.474,"alloy")
	_puff(dark if fire or night else "ffeeb4",0,.909,-.009,.566,.145,.481)
	_puff(fur,0,1.325,.038,.563,.493,.444,"seam")
	for s: float in SIDES:
		_puff(fur,s*.261,.261,-.045,.154,.208,.17)
		_puff(dark if fire or night else "e0bfb6",s*.261,.119,.003,.161,.113,.18,edge)
		_puff(fur,s*.496,.614,.03,.147,.346,.148,"",-s*.228)
		_puff(dark if fire or night else "edcec1",s*.557,.36,.048,.139,.134,.137,edge)
		_puff(fur,s*.527,1.257,.045,.277,.107,.115,"",s*-.25)
		_puff("ad6183" if night else "f68c82",s*.602,1.232,.109,.159,.066,.066,"",-s*.21)
		_puff(dark,s*.508,1.579,.03,.121,.228,.12,edge,-s*1.059)
		_petal(dark,s*.655,1.764,.044,.144,.267,.116,s*.135,0.,edge)
		_puff(dark if night else ("90142a" if fire else "eccebc"),s*.298,1.576,.403,.155,.054,.072,"",s*.322)
		if night:
			_petal("2b2644",s*.112,1.786,.03,.17,.248,.19,-s*.275,-.43)
			_petal("71648e",s*.346,1.718,.002,.123,.181,.156,-s*.541,-.39)
			_petal("71648e",s*.456,.591,-.137,.167,.315,.182,-s*.498,-.544)
			for j in 3:
				var a:=.22+.4*j
				_hoop(s*.528*sin(a),.915,.47*cos(a),.084,"9896b7")
			_puff("dadfff",s*.297,1.45,.401,.134,.092,.071,"glass",s*.387)
		elif fire:
			_flame(.628*s,1.954,.04,.134)
			_flame(.522*s,.405,.133,.123)
			_petal("ff9623",s*.176,.337,.327,.127,.162,.057,-s*.357)
			_petal("fd6031",s*.432,.893,.303,.088,.127,.095,-s*1.872,0.,"lava")
		else:
			_petal("cdbfc2",s*.642,1.886,.044,.086,.157,.09,s*.29)
	if not night: _eyes(.299,1.454,.427,.107,"ff8c1d" if fire else "584047",false)
	_puff("1e1522" if fire or night else "ffe7d4",0,1.226,.494,.309,.249,.262,"seam")
	for s: float in SIDES: _puff(INK,s*.12,1.167,.727,.044,.037,.024,"",s*.297)
	_hoop(0,1.005,.753,.15,"9195ae" if night else ("c14725" if fire else "ceced9"))
	if fire or night:
		_puff(dark if night else COAL,0,.694,.479,.137,.179,.11,edge)
		_puff(dark if night else COAL,0,.583,.488,.171,.062,.123,edge)
		_puff("b8c6ed" if night else HONEY,0,.539,.494,.048,.053,.046,"alloy")
	else:
		_stitch(HONEY,Vector3(0,.856,.503),Vector3(0,.563,.466),.054)
		_stitch(HONEY,Vector3(-.113,.755,.501),Vector3(.113,.755,.501),.05)

func _slug() -> void:
	_puff("f8ab40",0,.13,0,.564,.138,.781,"seam")
	_puff(STEEL,0,.293,-.003,.534,.152,.704)
	_puff(GOLD,0,.752,-.148,.634,.638,.578,"alloy")
	for s: float in SIDES:
		var loop:=_part(band,STEEL,"",Vector3(.589*s,.751,-.144),Vector3.ONE*.311)
		loop.rotation.z=PI/2.
		_puff(GOLD,.616*s,.754,-.144,.083,.224,.225,"alloy")
		_puff(STEEL,.685*s,.757,-.144,.034,.111,.112)
		_puff(AQUA,.719*s,.757,-.144,.029,.065,.063,"glass")
		_puff(STEEL,.268*s,.752,-.144,.061,.598,.553)
		for j in range(-2,3):
			var a:=j*.575
			_puff("8be4fb",.268*s,.752+cos(a)*.602,-.144+sin(a)*.55,.026,.027,.027,"glass")
		_stitch(STEEL,Vector3(s*.258,.521,.433),Vector3(s*.337,.916,.467),.074)
		_puff(STEEL,s*.334,.941,.484,.205,.186,.197)
		_puff(HONEY,s*.334,1.029,.49,.215,.158,.213,"alloy",s*.137)
	_puff("682033",0,.304,.534,.412,.099,.248)
	for i in range(-3,4):
		_petal(VANILLA,.06*i,.298,.777-.01*abs(i),.036,.057,.024,PI)
	_puff(GOLD,0,.453,.456,.498,.141,.355,"alloy")
	_puff(GOLD,0,.204,.519,.489,.071,.294,"alloy")
	_eyes(.333,.882,.64,.096,"f43632",false)

func _flame(x: float,y: float,z: float,r: float) -> void:
	_petal("ff5021",x,y,z,r*.71,r,r*.668,-.2)
	_petal("ffd039",x,y-.146*r,z+r*.246,r*.5,r*.779,r*.512,.184)

func _legs(pairs: int,lower: String,upper: String,finish: String) -> void:
	for s: float in SIDES:
		for i in pairs:
			var t: float=(float(i)/float(pairs-1)-.5)*.829
			var knee:=Vector3((.755-absf(t)*.375)*s,.556,t)
			var ankle:=Vector3((.737-absf(t)*.442)*s,.217,t*1.153)
			_stitch(lower,Vector3(.292*s,.443,t*.604),knee,.069)
			_stitch(upper,knee,ankle,.086)
			_puff(upper,knee.x,knee.y,knee.z,.091,.087,.087,finish)
			_tip(lower,ankle+Vector3.UP*.051,Vector3((.667-absf(t)*.457)*s,.002,t*1.129),.081,"lava" if finish=="lava" else "")

func _spider(metal: bool) -> void:
	var color:=GOLD if metal else "9ecdf0"
	var finish:="alloy" if metal else "frost"
	_puff(color,0,.752,-.249,.576,.563,.566,finish)
	_legs(4,STEEL,color,finish)
	if metal:
		for n in 6:
			var a:=PI*n/6.
			var piping:=_puff(STEEL,0,.752,-.249,.068,.574,.588)
			piping.rotation.y=a
			var welt:=_puff("ed313d",0,.752,-.249,.028,.58,.594)
			welt.rotation.y=a
		_puff("ffdc5b",0,1.286,-.249,.232,.073,.232,"alloy")
		_puff("ed313d",0,1.349,-.249,.097,.023,.097)
	_puff(color,0,.574,.385,.426,.385,.381,finish)
	for s: float in SIDES:
		_petal(STEEL,s*.21,.345,.641,.078,.167,.078,PI+s*.255,-.263)
		if metal:
			_petal("ffce47",s*.081,.312,.659,.047,.121,.063,PI)
			_puff(STEEL,s*.175,.622,.71,.157,.154,.084)
	_eyes(.171,.618,.712,.121,"f7293d" if metal else "162e4f",false)

func _beetle() -> void:
	_legs(3,"382130",COAL,"lava")
	_puff(COAL,0,.637,-.21,.491,.425,.519,"lava")
	for s: float in SIDES:
		_puff(COAL,s*.387,1.131,-.246,.288,.543,.245,"lava",-s*.486)
		for j in 3:
			_flame(s*(.395+j*.162),1.619-.098*absf(j-1),-.27,.166)
		_petal("ff6136",s*.105,1.281,.011,.078,.311,.071,-s*.321)
	_puff("31202f",0,.565,.375,.494,.408,.398,"stone")
	for s: float in SIDES:
		_puff("e33719",s*.182,.612,.728,.163,.088,.047,"",s*.477)
		_puff("ffe23a",s*.182,.612,.759,.136,.056,.034,"glass",s*.477)
		_petal(COAL,s*.074,.347,.696,.061,.106,.053,PI+s*.249)

func _crab() -> void:
	_legs(3,COAL,"573341","lava")
	_puff("db4123",0,.545,0,.676,.372,.526,"lava")
	_puff("41303d",0,.801,-.074,.727,.443,.567,"lava")
	for s: float in SIDES:
		_puff(COAL,s*.197,.584,.478,.17,.168,.076)
		_puff("ffa727",s*.197,.584,.53,.105,.137,.051,"glass")
		_puff("fff5a0",s*.197,.584,.583,.029,.124,.022,"glass")
		_puff(COAL,s*.193,.753,.489,.231,.082,.09,"stone",s*.245)
		_puff("503343",s*.253,1.165,-.027,.205,.096,.235,"lava")
		_stitch(COAL,Vector3(.403*s,.435,.174),Vector3(s*.73,.319,.429),.109)
		var r:=.29 if s<0 else .223
		_puff(COAL,s*.647,.32,.481,r,r*.779,r*.93,"lava",-s*.23)
		_tip("762c32",Vector3(s*.686,.365,.584),Vector3(s*.346,.527,.789),r*.508,"lava")
		_tip("b33c23",Vector3(s*.68,.247,.565),Vector3(s*.287,.21,.795),r*.493,"lava")

func _hedgehog() -> void:
	_puff("975633",0,.579,-.19,.507,.433,.659,"stone")
	_tip("8c4a2c",Vector3(0,.545,-.53),Vector3(.192,.733,-1.112),.196,"stone")
	for row in range(-1,2):
		for i in 4:
			var h:=.596-.082*absf(row)-.065*absf(i-1.)
			_petal("b77841" if (row+i)%2==0 else "854629",.299*row,.939-.054*absf(row)-.056*i,.048-i*.246,.164,h,.169,-row*.517,-.34-.167*i,"stone")
	_puff("ae6a3c",0,.71,.393,.459,.39,.419,"stone")
	for s: float in SIDES:
		for f: float in SIDES:
			_puff("9e5833",s*.385,.344,f*.341-.132,.162,.264,.167,"stone",s*.247)
			_puff("7b4736",s*.402,.131,f*.341-.079,.184,.132,.198,"stone")
			_claws(STEEL,s*.402,.117,f*.341+.014)
		_petal(STEEL,s*.313,1.044,.279,.106,.227,.116,-s*.253,-.453)
		_puff("613529",s*.234,.939,.666,.169,.053,.06,"",s*.288)
	_eyes(.237,.824,.715,.098,"a36735",false)
	_puff("492133",0,.524,.764,.261,.103,.228)
	_puff("aa6536",0,.598,.764,.275,.169,.284,"stone")
	for s: float in SIDES:
		_puff("3b2027",.123*s,.675,1.004,.039,.031,.029)
		_petal(VANILLA,.18*s,.493,.931,.042,.073,.035,PI)

func _wolf() -> void:
	_puff(STEEL,0,.661,0,.306,.312,.25,"seam")
	_puff(AQUA,0,.545,0,.324,.047,.245)
	_puff(GOLD,0,.803,0,.372,.259,.302,"alloy")
	for i in 4:
		_puff(GOLD,.151*i,.483+.066*i,-.324-.135*i,.147+i*.028,.141+.025*i,.176,"alloy",-.489)
	_petal("ffd85b",.585,.913,-.811,.261,.405,.236,-.451,-.493,"alloy")
	for s: float in SIDES:
		_puff(STEEL,s*.226,.293,0,.137,.239,.142)
		_puff(GOLD,s*.235,.176,.052,.153,.168,.181,"alloy")
		_puff(GOLD,s*.241,.117,.158,.176,.114,.226,"alloy")
		_claws("ffce50",s*.241,.134,.255,"alloy")
		_puff(STEEL,s*.409,.665,0,.127,.221,.142,"",-s*.312)
		_puff(GOLD,s*.377,.843,.011,.151,.134,.136,"alloy")
		_puff(AQUA,s*.45,.712,.109,.066,.054,.043,"glass")
		_puff(GOLD,s*.489,.494,.108,.173,.214,.186,"alloy",-s*.164)
		for j in range(-1,2): _puff("ffcb5a",s*.487+j*.085,.391,.224,.055,.088,.067,"alloy")
	_puff(GOLD,0,1.355,.082,.561,.487,.451,"alloy")
	for s: float in SIDES:
		_petal(GOLD,s*.374,1.738,.067,.223,.392,.163,-s*.384,0.,"alloy")
		_petal(STEEL,s*.389,1.789,.152,.141,.268,.103,-s*.384)
		for i in 3: _petal(GOLD,s*.494,1.305-i*.109,.108,.131,.202,.109,-s*(1.004+.44*i),0.,"alloy")
		_puff(STEEL,s*.216,1.361,.474,.222,.15,.092,"",s*.244)
		_puff("ffcc55",s*.218,1.491,.501,.247,.053,.083,"alloy",s*.381)
	_eyes(.21,1.334,.5,.117,AQUA,false)
	_puff("ffcc5c",0,1.177,.464,.245,.121,.181,"alloy")
	_puff(STEEL,0,1.209,.628,.079,.057,.056,"glass")
	_petal("ffcf4b",0,1.656,.42,.109,.176,.055,PI,-.638,"alloy")

func _lion() -> void:
	_puff("ab6235",0,.593,-.19,.512,.452,.516,"stone")
	_paws("a66034","884834")
	_stitch("bb6530",Vector3(.151,.455,-.493),Vector3(.589,.986,-.677),.07)
	for s: float in SIDES:
		_petal("6d342c",.627+s*.055,1.071,-.68,.088,.212,.112,-.289-s*.311)
		for f: float in SIDES: _claws("4b2631",s*.319,.109,f*.31+.117)
	for i in 17:
		var a:=i*TAU/17.
		var k:=.488+.066*cos(a)
		_petal("522132" if i%2 else "743129",sin(a)*k,.967+cos(a)*k,.138,.202,.359+.087*cos(a),.215,-a,-.3)
	_puff("bc6c34",0,.957,.299,.545,.503,.457,"stone")
	for s: float in SIDES:
		_puff("c27840",s*.452,1.301,.407,.168,.16,.11)
		_puff("632428",s*.452,1.301,.493,.111,.105,.064)
		_hoop(s*.491,1.226,.572,.109)
		_puff("632323",s*.216,1.177,.696,.178,.064,.071,"",s*.351)
		_petal(VANILLA,s*.161,.68,.839,.047,.105,.044,PI)
	_eyes(.214,1.032,.724,.117,"ffb914",false)
	_puff("45212a",0,.718,.725,.218,.128,.116)
	_puff("bc7441",0,.859,.716,.287,.169,.171,"seam")
	_puff("421e2a",0,.894,.852,.149,.084,.071,"glass")

func _butterfly() -> void:
	_puff("783622",0,.747,-.242,.321,.421,.433,"stone")
	for s: float in SIDES:
		for i in 3:
			var x:=s*(.779-.197*i)
			var y:=1.24-.032*i
			var z:=.042-.211*i
			var tilt: float=-s*(.587+.356*i)
			_petal("662828",x,y,z,.236,.625-.113*i,.117,tilt,-.183,"stone")
			_petal("ad592c",x,y,z,.177,.492-.113*i,.144,tilt,-.183,"stone")
		_petal("672726",s*.532,.684,-.115,.199,.348,.107,-s*2.223,-.42,"stone")
		_stitch("662424",Vector3(s*.169,1.094,.366),Vector3(s*.266,1.381,.257),.041)
		_petal("7a3325",s*.337,1.398,.268,.072,.138,.094,-s*1.267)
		for j in 3:
			_petal("642831",s*(.139+.075*j),.462-.043*j,.314-j*.128,.047,.169,.061,PI-s*.553,-.584)
	_puff("a9592a",0,.822,.25,.452,.399,.413,"stone")
	for s: float in SIDES:
		_puff("4c2032",s*.197,.863,.604,.174,.128,.076,"",s*.392)
		_puff("ffbc28",s*.197,.861,.643,.125,.083,.051,"glass",s*.392)
		_puff("844127",s*.206,.984,.6,.198,.071,.063,"",s*.383)
		_puff(VANILLA,s*.19-.029,.878,.697,.031,.028,.013)
	# A tapered belly rests against the plinth between the six legs.
	_petal("743125",0,.376,-.29,.265,.417,.24,PI,.264,"stone")

func _poli() -> void:
	_puff("8a4c31",0,.419,0,.498,.413,.473,"stone")
	for row in 2:
		for i in 10:
			var a:=i*TAU/10.+.279*row
			var r:=.337+.077*row
			_puff("b16a3d" if i%2 else "80432b",sin(a)*r,.196+row*.245,cos(a)*r,.154,.163,.148,"stone")
	_puff("a65c34",0,.79,.023,.454,.423,.391,"stone")
	for s: float in SIDES:
		_stitch("a96a46",Vector3(s*.168,.96,.041),Vector3(s*.282,1.346,.038),.084)
		_puff("874e32",s*.296,1.409,.063,.287,.292,.269,"stone")
		_puff(VANILLA,s*.296,1.411,.166,.238,.231,.198)
		_stitch("ad7548",Vector3(s*.352,.858,0),Vector3(s*.64,.79,.164),.082)
		_puff("68372c",s*.641,.794,.166,.112,.109,.116,"stone")
		_stitch("753924",Vector3(s*.545,.62,.191),Vector3(s*.821,1.202,.146),.048)
		_petal("504153",s*.926,.879,.145,.173,.309,.072,-s*2.347,0.,"stone")
		_tip("685c60",Vector3(s*.858,.929,.144),Vector3(s*1.18,.639,.139),.132,"stone")
	_eyes(.276,1.39,.337,.149,INK,false)
	_puff("471622",0,.778,.392,.319,.164,.083)
	for j in range(-3,4):
		var x:=.078*j
		_petal(VANILLA,x,.871-.004*j*j,.45-.003*j*j,.039,.087,.026,PI)
		if abs(j)<3: _petal("ffc17c",x,.68+.004*j*j,.448-.003*j*j,.04,.072,.025)

func _vulture(evil: bool) -> void:
	var grain:="seam" if evil else "stone"
	_puff("313147" if evil else "7e4733",0,.587,-.169,.445,.421,.538,grain)
	_puff("29273d" if evil else "88432b",0,1.065,.113,.201,.384,.18,"seam")
	for i in 11:
		var a:=i*TAU/11.
		_petal("201827" if i%2 else "3c303b",.318*sin(a),.899,.045+.319*cos(a),.141,.293,.136,-1.079*sin(a),1.051*cos(a))
	for s: float in SIDES:
		_puff("3a2b45" if evil else "ac7344",s*.221,.221,.03,.093,.177,.111)
		_puff("342f4b" if evil else "75402c",s*.221,.117,.14,.163,.114,.162,grain)
		_claws(INK,s*.221,.111,.214)
		if evil:
			_puff("393350",s*.454,.596,-.105,.168,.331,.34,"shadow_wool",-s*.232)
			for n in 4:
				_petal("27273c" if n%2 else "574675",s*(.54-.022*n),.714-.114*n,-.272,.125,.401,.124,-s*.051,-1.563-.129*n)
			_petal("34334c",s*.174,.712,-.604,.121,.407,.128,-s*.322,-1.08)
			_petal("514465",s*.147,1.754,.015,.151,.262,.144,-s*.504,-.562)
			_puff("f5344a",s*.164,1.432,.449,.126,.096,.097,"glass",s*.295)
			_puff("ffd7b6",s*.16,1.465,.54,.038,.037,.014,"glass")
			_puff("251d37",s*.187,1.538,.439,.175,.05,.074,"",s*.371)
			continue
		_puff("80462f",s*.454,.596,-.105,.168,.331,.34,"stone",-s*.232)
		for i in 3:
			_petal("543135" if i%2==0 else "995332",s*(.555-.031*i),.593-.113*i,-.243,.104,.351,.121,-s*.051,-1.857,"stone")
		_petal("653731",s*.164,.764,-.621,.116,.381,.121,-s*.313,-.961,"stone")
	if evil:
		_puff("363449",0,1.413,.153,.367,.332,.342,"seam")
		_petal("756590",0,1.813,-.008,.123,.191,.164,.224,-.413)
		_puff("aba2a1",0,1.291,.56,.173,.154,.292,"stone").rotation.x=.258
		_petal("847985",0,1.143,.755,.14,.217,.126,PI,.131,"stone")
		return
	_puff("905339",0,1.413,.153,.367,.332,.342,"stone")
	for s: float in SIDES:
		_petal("60332c",s*.144,1.714,.049,.095,.133,.109,-s*.48,-.373)
		_puff("632f25",s*.169,1.529,.437,.167,.049,.069,"",s*.33)
		_puff("ffeece",s*.165,1.423,.43,.134,.119,.084)
	_eyes(.169,1.421,.484,.081,INK,false)
	_puff("6f3729",0,1.291,.547,.162,.153,.258,"stone").rotation.x=.293
	_petal("593033",0,1.179,.706,.139,.207,.127,PI,.139,"stone")

# Embroidered spirals on the twilight owl and the light companions.
func _coil(x: float,y: float,z: float,r: float,color: String,side: float) -> void:
	var start:=Vector3(x,y,z)
	for i in range(1,21):
		var a:=i*.438
		var size:=r*i/20.
		var p:=Vector3(x+side*size*sin(a),y+size*cos(a),z-.25*size)
		_stitch(color,start,p,r*.107)
		start=p

const PEARL="fff8eb"
const MIST="c9daec"
const SILVER="adb9d3"
const DUSK="302845"
const PLUM="4e4369"

func _sky_beetle(light: bool) -> void:
	var color:=PEARL if light else "282437"
	var shade:=SILVER if light else "171525"
	_legs(3,shade,color,"")
	_puff(color,0,.63,-.19,.467,.417,.52,"seam")
	_puff(color,0,.59,.345,.477,.422,.38)
	for s: float in SIDES:
		if light:
			for i in 6:
				var a:=.69+.187*i
				var root:=Vector3(s*.28,.862,-.28)
				var tip:=Vector3(s*(.441+.764*sin(a)),.83+1.223*cos(a),-.362)
				_tip(PEARL if i%2==0 else MIST,root,tip,.154)
			_puff(PEARL,s*.455,1.147,-.143,.283,.532,.207,"seam",-s*.544)
			for p: Vector3 in [Vector3(.321,.946,.047),Vector3(.557,1.241,.057),Vector3(.662,1.464,-.021)]:
				_puff("30293f",s*p.x,p.y,p.z,.09,.082,.045,"",-s*.576)
			_stitch(SILVER,Vector3(s*.136,.873,.419),Vector3(s*.229,1.25,.369),.022)
			_puff(MIST,s*.237,1.271,.369,.036,.053,.036,"alloy")
		else:
			_puff("353146",s*.399,1.145,-.23,.32,.541,.235,"frost",-s*.564)
			for j in 3:
				_petal("554b70" if j%2 else "342d4b",s*(.39+.133*j),1.563-.051*j,-.334,.118,.209,.146,-s*.332,-.364)
		_petal("73d5fc" if light else "433e66",s*.131,1.239,.02,.091,.365,.084,-s*.341)
		_puff(shade,s*.187,.639,.659,.155,.187,.101,"alloy")
		_puff("43e0f5" if light else "e3deff",s*.187,.645,.692,.121,.15,.091,"glass")
		_puff("ffffff",s*.187-.022,.691,.781,.045,.05,.019,"glass")

func _angel() -> void:
	_puff("f1f0f4",0,.733,-.11,.313,.322,.55,"seam")
	_puff(PEARL,0,.912,-.592,.16,.174,.451,"seam").rotation.x=.39
	_puff(PEARL,0,.781,.327,.462,.416,.392)
	for s: float in SIDES:
		for j in 2:
			var x:=s*(.572-.147*j)
			var y:=1.339-.278*j
			var z:=.035-.282*j
			var h:=.619-.201*j
			var angle:=-s*(.583+.532*j)
			_puff("fadc8a",x,y,z,.236,h,.1,"brass",angle)
			_puff(PEARL,x,y,z,.199,h-.05,.11,"seam",angle)
			for t: float in SIDES:
				_stitch(SILVER,Vector3(x-s*.049,y-.071,z+t*.112),Vector3(x+s*.066,y+.046,z+t*.109),.016)
				_stitch(SILVER,Vector3(x-s*.049,y-.071,z+t*.112),Vector3(x-s*.041,y+.057,z+t*.109),.016)
		_petal(MIST,s*.14,1.181,.411,.066,.225,.075,-s*.422,.216,"alloy")
		_puff("5d627e",s*.198,.824,.657,.144,.132,.066,"",s*.344)
		_puff("77ddff",s*.197,.815,.682,.104,.101,.067,"glass",s*.355)
		_puff("ffffff",s*.198-.013,.852,.743,.035,.033,.017)
		_puff(SILVER,s*.205,.939,.665,.167,.028,.049,"alloy",s*.346)
		for j in 3:
			_petal(MIST,s*(.137+.074*j),.42-.043*j,.321-j*.128,.048,.164,.065,PI-s*.531,-.584)
	_petal(HONEY,0,1.068,.587,.067,.113,.054,0.,-.681,"brass")
	_petal("a5fcff",0,1.068,.605,.041,.068,.055,0.,-.681,"glass")
	_puff("f8eedc",0,.325,-.195,.222,.331,.207,"seam")

func _lotus_mouse() -> void:
	_puff(PEARL,0,.796,0,.628,.554,.587)
	for s: float in SIDES:
		_puff(PEARL,s*.28,.276,0,.131,.196,.139)
		_puff(HONEY,s*.28,.22,.027,.139,.063,.141,"alloy")
		_puff(PEARL,s*.28,.121,.081,.177,.126,.203,"seam")
		_puff(PEARL,s*.437,1.191,-.016,.264,.263,.141,"seam")
		_puff("efb951",s*.437,1.191,.061,.21,.211,.097,"alloy")
		_puff("7d552b",s*.192,.869,.539,.119,.151,.077,"alloy")
		_puff("ffca39",s*.192,.869,.56,.109,.143,.076,"glass")
		_puff("573524",s*.19,.854,.627,.051,.083,.021,"glass")
		_puff(PEARL,s*.19-.025,.914,.643,.025,.029,.014,"glass")
		_puff(PEARL,s*.378,.706,.423,.141,.11,.08)
		_coil(s*.378,.706,.512,.094,"c2872b",s)
	_petal(HONEY,0,.769,.603,.071,.06,.042,PI,0.,"brass")
	_star(0,1.259,.337,.164,HONEY)
	_star(0,1.267,.362,.141,PEARL)
	_stitch(PEARL,Vector3(.226,.595,-.431),Vector3(.579,.812,-.61),.052)
	_stitch("ecc381",Vector3(.561,.779,-.607),Vector3(.659,1.184,-.619),.041)
	for j in 7:
		var a:=TAU*j/7.
		_petal(PEARL,.659+.118*sin(a),1.274,-.619+.118*cos(a),.103,.199,.092,-.78*sin(a),.78*cos(a),"alloy")
	_petal("ffe4ac",.659,1.346,-.619,.14,.216,.148)

func _monkey() -> void:
	_puff(DUSK,0,.707,-.039,.312,.405,.265,"seam")
	_puff(PLUM,0,.658,.12,.21,.273,.136,"seam")
	for s: float in SIDES:
		_puff(DUSK,s*.179,.317,0,.117,.253,.114)
		_puff(DUSK,s*.182,.127,.054,.158,.127,.212)
		for j in 3:
			_puff(PLUM,s*(.109+.071*j),.087,.227,.045,.056,.073)
		_stitch(DUSK,Vector3(s*.199,.964,0),Vector3(s*.467,.515,.112),.127)
		_puff("9692b2",s*.44,.563,.111,.139,.062,.122,"alloy",-s*.355)
		_hoop(s*.538,.528,.196,.057,"aba4c4")
		_hoop(s*.584,.46,.196,.052,"716385")
		_puff(PLUM,s*.504,.448,.144,.131,.144,.124)
		for j in range(-1,2):
			_petal("231c37",s*(.512+.071*j),.342,.212,.047,.122,.047,PI+s*.202)
		_puff(DUSK,s*.554,1.368,-.015,.271,.276,.175,"shadow_wool")
		_puff("221b36",s*.561,1.358,.085,.181,.185,.117)
		_puff("715585",s*.566,1.357,.12,.132,.128,.097)
		_petal(PLUM,s*.69,1.548,.001,.13,.224,.114,-s*.372,-.184)
	_puff(DUSK,0,1.333,.068,.505,.442,.431,"seam")
	_puff("71637d",0,1.22,.32,.299,.236,.186,"seam")
	for s: float in SIDES:
		_puff("786c82",s*.174,1.348,.346,.229,.216,.155)
		_puff("24162d",s*.186,1.332,.442,.165,.141,.102,"",s*.259)
		_puff("ff1936",s*.186,1.337,.475,.125,.107,.102,"glass",s*.24)
		_puff("ffe5d6",s*.186-.026,1.365,.57,.033,.035,.013,"glass")
		_puff(DUSK,s*.19,1.475,.427,.185,.056,.064,"",s*.346)
		_puff("361f43",s*.041,1.182,.501,.021,.027,.019,"",s*.44)
		_petal(PLUM,s*.157,1.725,.054,.131,.21,.147,-s*.549,-.491)
	_petal(DUSK,0,1.764,-.008,.199,.278,.162,-.196,-.355)
	# A soft, hooked tail peeks out beyond the right paw.
	var last:=Vector3(.073,.641,-.208)
	for i in 14:
		var a:=i*.301-2.341
		var p:=Vector3(.51+.328*sin(a),.641-.318*cos(a),-.439)
		_stitch(PLUM,last,p,.089)
		last=p
	_petal(DUSK,.548,.963,-.431,.096,.183,.101,1.774)

func _wisp() -> void:
	_puff(PEARL,0,.721,0,.486,.655,.442)
	for i in 10:
		var a:=i*TAU/10.
		_puff(PEARL,sin(a)*.336,.297+.051*sin(3.*a),cos(a)*.286,.173,.209,.171)
	_puff("fdf5da",0,.151,0,.261,.16,.29,"seam")
	_petal(PEARL,-.25,1.277,-.07,.142,.232,.138,.735)
	_puff(PEARL,-.372,1.39,-.079,.099,.131,.104)
	for s: float in SIDES:
		_puff(PEARL,s*.507,.669,.078,.218,.117,.141,"",-.476*s)
		_petal("ffe3a9",s*.656,.519,.167,.077,.137,.082,PI+s*.488)
		_puff("23628b",s*.182,.891,.402,.113,.153,.089,"glass")
		_puff("5ceaff",s*.182,.827,.437,.084,.077,.056,"glass")
		_puff("ffffff",s*.182-.031,.951,.477,.036,.039,.021,"glass")
		_puff("ffe8cc",s*.277,.711,.34,.09,.085,.049)
		_coil(s*.277,.711,.39,.068,"d89433",s)
	_puff("53303e",0,.684,.445,.109,.05,.027)
	_puff(HONEY,0,.586,.529,.073,.134,.042,"alloy").rotation.x=-.35
	_stitch("c4842d",Vector3(0,.685,.528),Vector3(0,.592,.571),.008)
	var halo:=_part(band,"ffd257","brass",Vector3(.026,1.543,0),Vector3(.314,.212,.314))
	halo.rotation.z=.175
	halo.rotation.x=.085

func _lamb() -> void:
	_paws("f9f0e8","b8bbd6")
	_puff(PEARL,0,.696,-.167,.568,.462,.534,"seam")
	for row in 3:
		for j in 9:
			var a:=j*TAU/9.+.282*row
			_puff(PEARL if (j+row)%2 else "f1edf4",sin(a)*.408,.719+cos(a)*.328,.086-.252*row,.224,.22,.216)
	_puff("f9f2e6",0,.724,-.822,.146,.14,.132)
	_puff("edb53a",0,.823,.444,.416,.404,.352,"brass")
	for s: float in SIDES:
		_petal("ffddaa",s*.471,.788,.405,.123,.229,.106,-s*1.942)
		_puff("91552c",s*.185,.812,.738,.113,.141,.062)
		_puff(PEARL,s*.185,.813,.759,.097,.123,.067,"glass")
		_coil(s*.185,.811,.827,.072,"e59626",s)
		_stitch("693124",Vector3(0,.668,.763),Vector3(.047*s,.628,.756),.011)
		_puff(PEARL,s*.146,1.181,.428,.183,.16,.157)
		# Segmented silver horns taper into a curl at either cheek.
		for j in 15:
			var a:=j*.354-1.011
			var r:=.312-j*.011
			var w:=.128-.006*j
			_puff("b7bed1" if j%2 else "dce0ea",s*(.463+sin(a)*r),1.023+cos(a)*r,.332+.012*j,w,w,w*1.257,"alloy")
	_puff("693124",0,.667,.769,.037,.026,.025)
	_puff(PEARL,0,1.224,.491,.161,.144,.165)

func _owl() -> void:
	_puff("261a37",0,.895,0,.56,.764,.508,"seam")
	_puff("573379",0,.62,.221,.403,.374,.304,"seam")
	for s: float in SIDES:
		_puff("2d2243",s*.221,.108,.094,.187,.105,.164)
		_claws("1a132a",s*.217,.13,.154)
		_puff("3b2c57",s*.511,.722,-.016,.182,.386,.311,"seam",s*.26)
		for j in 3:
			_petal("362552" if j%2==0 else "564171",s*(.628-.039*j),.683-.076*j,-.188,.102,.32,.124,-s*.195,-1.947)
			_petal("453356",s*(.486-.056*j),1.294-.135*j,.164,.131,.246,.114,-s*(.602+j*.499),-.165)
		_petal("2f1b43",s*.388,1.492,.026,.167,.316,.145,-s*.486,-.233)
		_petal("191523",s*.479,1.669,.066,.099,.172,.087,-s*.265)
		_puff("1c112a",s*.22,1.124,.406,.215,.181,.092,"",s*.216)
		_puff("f12e54",s*.22,1.117,.433,.169,.131,.086,"glass",s*.284)
		_puff("ffefdb",s*.22,1.118,.517,.029,.09,.019,"glass")
		_puff("352344",s*.219,1.248,.443,.277,.073,.09,"",s*.348)
	_petal("685384",0,1.622,-.067,.176,.256,.167,-.311,-.351)
	_petal("2b1e43",0,1.569,.148,.183,.206,.133,.171,-.073)
	_coil(0,1.424,.403,.108,"be5afa",1.)
	_coil(0,.633,.551,.223,"c448fb",1.)
	_petal("201427",0,.944,.557,.11,.138,.091,PI,-.273,"glass")
