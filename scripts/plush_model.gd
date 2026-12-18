extends Node3D
## Desk-sized, sewn versions of the cast. Every part has depth, including
## the limbs, ears and tails that silhouette the toy when viewed from behind.
const FELT = preload("res://assets/keepsakes/plush.gdshader")
const INDEX := ["slime","fox","hare","wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep",
	"metal_rat","earth_hedgehog","metal_spider","earth_butterfly","metal_wolf","earth_lion","fire_bull","earth_poli","fire_crab","mud_eagle"]
const SPAN := [2.02,2.39,2.65,2.3,2.,2.03,2.24,2.,2.29,2.12,2.31,2.27,2.03,2.41,2.39,2.39,2.38,2.49,2.48,2.22]
const INK = "29192a"
const VANILLA = "fff0cd"
const HONEY = "ffb733"
const BRONZE = "a2511b"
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
	doll.rotation.y=-.32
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

func _petal(color: String,x: float,y: float,z: float,w: float,h: float,d: float,tilt:=0.,lean:=0.) -> void:
	var piece:=_part(cone,color,"",Vector3(x,y,z),2.*Vector3(w,h,d))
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

func build(id: String) -> void:
	_prepare()
	_base()
	match id:
		"slime","earth_slime": _slime(id=="earth_slime")
		"fox","hare","metal_wolf","earth_lion": _cub(id)
		"wood_rat","metal_rat","earth_hedgehog": _mouse(id)
		"dark_sheep": _sheep()
		"light_bull","fire_bull": _bull(id=="fire_bull")
		"metal_slug": _slug()
		"metal_spider","water_spider","fire_beetle","fire_crab": _bug(id)
		"earth_butterfly": _butterfly()
		"earth_poli": _poli()
		"mud_eagle": _eagle()

func _slime(earth: bool) -> void:
	var color:="c16931" if earth else "46decd"
	_puff(color,0,.64,0,.72,.653,.655,"seam")
	for s: float in SIDES:
		_puff("f79043" if earth else "7aeee0",s*.34,.157,.42,.181,.16,.211)
		if earth:
			_puff("a1472a",s*.65,.56,.06,.236,.253,.245)
			_puff("6f3125",s*.248,.906,.575,.211,.069,.082,"",s*.36)
			_petal("ec9850",s*.48,.931,.22,.15,.18,.129,-s*.54)
	_eyes(.265,.724,.599,.142,"8c3815" if earth else "0b7586")
	if earth:
		for s: float in SIDES: _puff(INK,s*.06,.497,.647,.081,.025,.023,"",-s*.23)
	else:
		_smile(.53,.644)
		_petal(color,.072,1.288,-.013,.24,.273,.212,-.62)
		_puff("f4fff7",-.21,1.109,.399,.118,.055,.061,"",.43)

func _cub(id: String) -> void:
	var hare:=id=="hare"
	var wolf:=id=="metal_wolf"
	var lion:=id=="earth_lion"
	var coat: String={"fox":"ef7327","hare":"ffebca","metal_wolf":"ffbd2f","earth_lion":"dd9042"}[id]
	_puff(coat,0,.545,-.19,.512,.466,.516,"seam")
	_paws(coat,VANILLA if hare or lion else "513039" if wolf else "783433")
	if hare:
		_puff("fffbe4",.15,.5,-.716,.242,.243,.226,"seam")
	elif lion:
		_stitch(coat,Vector3(.16,.477,-.55),Vector3(.627,.764,-.758),.08)
		_petal("6d3531",.643,.84,-.743,.185,.209,.156,-.6)
		for i in 16:
			var a:=i*TAU/16.
			_petal("773a29" if i%2 else "a74f21",sin(a)*.582,1.01+cos(a)*.574,.209,.232,.294,.25,-a)
	else:
		_puff(coat,.383,.732,-.548,.317,.484,.28,"seam",-.46)
		_petal("fff0c8" if not wolf else "f9da62",.562,1.043,-.568,.294,.373,.238,-.458)
	_puff(coat,0,.998,.234,.605,.515,.49,"seam")
	for s: float in SIDES:
		if hare:
			_puff(coat,s*.35,1.572,.105,.187,.544,.156,"",-s*.37)
			_puff("fc91a0",s*.351,1.58,.178,.131,.438,.107,"",-s*.37)
		elif lion:
			_puff(coat,s*.459,1.396,.382,.162,.165,.108)
			_puff("632428",s*.459,1.401,.463,.1,.108,.044)
		else:
			_petal(coat,s*.417,1.454,.172,.257,.403,.183,-s*.376)
			_petal("4d2f3c" if wolf else "a83d27",s*.431,1.473,.271,.168,.279,.093,-s*.376)
			_petal("ffde63" if wolf else VANILLA,s*.445,.852,.412,.191,.285,.17,-s*1.25)
		if wolf:
			_puff("492d39",s*.255,1.057,.601,.222,.187,.082,"",s*.136)
			_puff("50e4eb",s*.509,.594,-.088,.086,.116,.116,"glass")
		if lion or wolf: _puff("772d23" if lion else BRONZE,s*.253,1.234,.613,.154,.038,.042,"",s*.317)
	_eyes(.235,1.039,.67,.124,"2de4ef" if wolf else "a95332",not wolf)
	_nose(.909,.71)
	if hare:
		for i in 4:
			var a:=i*TAU/4.
			_puff("77c322",.428+.094*sin(a),1.381+.09*cos(a),.531,.09,.105,.065,"",-a)
		_puff(HONEY,.428,1.381,.597,.059,.057,.046,"brass")

func _mouse(id: String) -> void:
	var thorn:=id=="earth_hedgehog"
	var metal:=id=="metal_rat"
	var color:="ffbd39" if metal else "905031" if thorn else "8dc92b"
	var trim:="f68554" if metal else "ffb778" if thorn else "509225"
	_puff(color,0,.65,-.177,.599,.589,.562,"seam")
	if thorn:
		_paws(color,"62372e")
	else:
		for s: float in SIDES:
			_puff(color,s*.309,.259,.09,.182,.217,.182)
			_puff(trim,s*.309,.119,.16,.189,.129,.221,"seam")
	if not thorn:
		_stitch(color,Vector3(.269,.503,-.511),Vector3(.665,.978,-.52),.069)
		for n in 6:
			var a:=n*TAU/6.
			_petal(HONEY if metal else "76a722",.67+sin(a)*.126,1.182,-.52+cos(a)*.126,.119,.221,.123,-sin(a)*.545,cos(a)*.545)
		_petal("ffe36d" if metal else "bce141",.671,1.249,-.52,.126,.232,.13)
	else:
		for row in 4:
			var angle:=.442+row*.65
			for i in range(-3,4):
				var lat:=.466*i
				var x:=sin(lat)*.575
				var y:=.025+cos(lat)*cos(angle)
				var z:=cos(lat)*-sin(angle)
				_petal("c2783c" if (row+i)%2 else "713227",x,.692+y*.546,-.167+z*.577,.19,.336,.205,-lat,-angle)
	_puff("ffd2a2" if thorn else color,0,.793,.262,.596,.505,.478,"seam")
	for s: float in SIDES:
		if metal or thorn:
			var r:=.155 if thorn else .243
			_puff(color,s*.448,1.188,.173,r,r,.128)
			_puff("8f4822",s*.448,1.188,.245,r*.75,r*.75,.077)
			_puff("ff8d75" if thorn else HONEY,s*.448,1.188,.304,r*.52,r*.52,.056)
		else:
			_petal(trim,s*.386,1.169,.191,.171,.349,.15,-s*.56)
		if metal:
			_hoop(s*.371,.653,.624,.103)
			_puff("ff4860",s*.371,.653,.626,.091,.089,.059,"glass")
	if not thorn: _petal("ffde5b" if metal else "b7e034",0,1.263,.169,.201,.237,.19,-.193)
	_eyes(.228,.829,.687,.122,"22c7e6" if metal else "733a27",not metal)
	_nose(.679,.714)

func _sheep() -> void:
	_puff("432551",0,.59,-.202,.576,.505,.551,"seam")
	for i in 10:
		var a:=i*TAU/10.
		_puff("60348b" if i%2 else "4a286f",sin(a)*.409,.609,-.232+cos(a)*.431,.241,.328,.221)
		_puff("8351aa" if i%2 else "573182",sin(a)*.291,.906,-.21+cos(a)*.317,.183,.194,.18)
	_paws("7c549d","442449")
	_puff("f1d4b1",0,.89,.381,.465,.464,.421,"seam")
	for s: float in SIDES:
		_puff("56337f",s*.467,.743,.443,.194,.143,.117,"",s*.41)
		_puff("402358",s*.481,1.176,.236,.299,.307,.234)
		_hoop(s*.495,1.158,.415,.286,"9253be")
		_puff("6c3e8e",s*.488,1.137,.438,.153,.154,.114)
		_petal("9455c6",s*.207,1.325,.215,.24,.313,.231,-s*.634)
	_eyes(.198,.952,.752,.129,"ed3667")
	_nose(.797,.778)

func _bull(fire: bool) -> void:
	var fur:="dc322d" if fire else "ffe8d4"
	var dark:="49232b" if fire else "704751"
	_puff(fur,0,.609,-.193,.52,.527,.53,"seam")
	_stitch(fur,Vector3(0,.74,-.64),Vector3(.207,.533,-.789),.046)
	_petal(dark,.229,.501,-.788,.075,.126,.079,-2.49)
	_paws(fur,dark)
	_puff(dark if fire else HONEY,0,.709,.211,.478,.177,.414,"brass")
	_puff(fur,0,1.015,.24,.562,.48,.453,"seam")
	for s: float in SIDES:
		_puff(fur,s*.508,1.043,.139,.293,.121,.117,"",s*.169)
		_puff("f47468",s*.594,1.038,.197,.171,.078,.064,"",s*.155)
		_puff(dark,s*.461,1.37,.159,.153,.212,.14,"",-s*1.01)
		_petal("ff8726" if fire else "b69288",s*.597,1.498,.147,.137,.221,.104,s*.108)
		if fire:
			_petal(HONEY,s*.625,1.619,.154,.081,.169,.09,-s*.14)
			_petal(HONEY,s*.425,.315,.366,.104,.191,.091,-s*.21)
			_puff("8a1f2c",s*.22,1.304,.602,.159,.046,.041,"",s*.303)
	_eyes(.22,1.123,.655,.115,"ff9722" if fire else "743e34",false)
	_puff(dark if fire else "fbaf9d",0,.842,.708,.423,.242,.209,"seam")
	for s: float in SIDES: _puff(INK,s*.173,.885,.897,.057,.042,.025,"",s*.297)
	_hoop(0,.729,.93,.146)

func _slug() -> void:
	_puff("fdaf3d",0,.258,0,.571,.257,.738,"seam")
	_puff("b45825",0,.749,-.22,.642,.652,.572,"seam")
	_puff("ffbe2c",0,.787,-.22,.544,.659,.596)
	for s: float in SIDES:
		var loop:=_part(band,HONEY,"brass",Vector3(.58*s,.767,-.22),Vector3.ONE*.31)
		loop.rotation.z=PI/2.
		_puff("2cb7ca",.61*s,.767,-.22,.083,.211,.211,"glass")
		_stitch(BRONZE,Vector3(s*.275,.511,.446),Vector3(s*.343,.963,.456),.084)
		_puff(BRONZE,s*.334,.989,.482,.21,.215,.203)
		_puff("ffcf3b",s*.334,1.055,.48,.221,.171,.216)
	_puff("eb952a",0,.518,.4,.544,.285,.391,"seam")
	_eyes(.333,.967,.659,.132,"ef3d50",false)
	_smile(.507,.782)

func _bug(id: String) -> void:
	var ice:=id=="water_spider"
	var fire:=id=="fire_beetle"
	var crab:=id=="fire_crab"
	var brass:=id=="metal_spider"
	var shell:="6ccffe" if ice else "f9b231" if brass else "503043"
	var leg:="3ebff7" if ice else BRONZE if brass else "8e3939"
	var spot:="d8fcff" if ice else "ffe98a" if brass else "ff572a"
	_puff(shell,0,.731,-.222,.593,.556,.586,"seam")
	for s: float in SIDES:
		if fire:
			_petal("ff5b23",s*.288,1.152,-.144,.297,.529,.327,-s*.364,-.31)
			_petal("fdb923",s*.328,1.175,.012,.188,.393,.174,-s*.364,-.31)
		elif crab:
			_puff("ce3128",s*.764,.742,.359,.316,.274,.22,"",s*.131)
			_petal("ff6d22",s*.916,.942,.317,.187,.313,.137,s*.156)
			_petal("ef4722",s*.579,.939,.323,.128,.248,.096,s*.293)
			_puff("ffb229",s*.767,.746,.534,.107,.121,.066)
		for i in (3 if crab or fire else 4):
			var t: float=(i-1.5)*.257
			var elbow:=Vector3((.746-absf(t)*.285)*s,.588,.041+t)
			_stitch(leg,Vector3(.348*s,.379,t*.59),elbow,.1)
			_stitch(shell,elbow,Vector3(.638*s,.231,t*1.135),.106)
			_puff(spot,elbow.x,elbow.y,elbow.z,.112,.108,.115)
			_petal(INK,s*.59,.148,t*1.05,.1,.189,.108,PI-s*.45)
		for n in 3:
			_puff(spot,s*(.214+.076*n),1.153-.16*n,-.478-.078*n,.123,.105,.124)
	_puff(shell,0,.646,.342,.504,.436,.401,"seam")
	_eyes(.212,.71,.693,.149,"df1e43" if brass else "0b4668" if ice else "ff992b",ice or brass)
	_smile(.518,.719)
	if fire or crab:
		for s: float in SIDES: _puff(spot,s*.21,.893,.642,.157,.04,.044,"",s*.3)

func _butterfly() -> void:
	for s: float in SIDES:
		for top in [true,false]:
			var x: float=s*(.664 if top else .619)
			var y:=1.22 if top else .656
			var h:=.607 if top else .436
			var rot: float=s*(-.539 if top else .78)
			_puff("7e3730",x,y,-.102,.397,h,.135,"seam",rot)
			for depth: float in SIDES:
				_puff("ee7531",x,y,-.102+.061*depth,.311,h*.801,.091,"",rot)
				_petal("ffdd4d",x,y,-.102+.108*depth,.224,h*.621,.076,rot)
				_puff(VANILLA,s*.942,1.555 if top else .468,-.102+.095*depth,.075,.079,.043)
		_stitch("75432a",Vector3(s*.181,1.221,.213),Vector3(s*.332,1.758,.178),.04)
		_puff(HONEY,s*.332,1.767,.174,.088,.088,.087)
		_puff("ae5d31",s*.152,.204,.164,.159,.204,.148)
	_puff("87432a",0,.537,.06,.298,.424,.257,"seam")
	_puff("ffdf98",0,.747,.146,.379,.146,.341)
	_puff("c36928",0,1.093,.203,.476,.467,.423,"seam")
	_eyes(.197,1.12,.572,.136,"913821")
	_smile(.937,.609)

func _poli() -> void:
	_puff("a6643f",0,.625,0,.576,.531,.502,"seam")
	for i in 11:
		var a:=i*TAU/11.
		_puff("cb8951" if i%2 else "8d5134",sin(a)*.461,.56,cos(a)*.402,.165,.159,.149)
	for s: float in SIDES:
		_puff("68372c",s*.234,.177,.264,.209,.172,.22)
		_stitch("a96a46",Vector3(s*.195,.923,.041),Vector3(s*.271,1.362,.038),.082)
		_puff("874e32",s*.293,1.352,.063,.287,.281,.268)
		_puff(VANILLA,s*.293,1.352,.167,.238,.228,.198)
		_stitch("ad7548",Vector3(s*.373,.588,0),Vector3(s*.637,.752,.188),.091)
		_puff("68372c",s*.639,.734,.187,.121,.125,.128)
		_stitch("794234",Vector3(s*.559,.515,.191),Vector3(s*.826,1.297,.152),.05)
		_petal("938b91",s*.932,1.106,.144,.162,.224,.101,s*2.122)
	_eyes(.291,1.37,.331,.149,INK,false)
	_puff("4e2322",0,.887,.434,.202,.141,.045)
	for s: float in SIDES: _puff(VANILLA,s*.067,.945,.468,.054,.059,.023)
	_puff(BLUSH,0,.807,.458,.113,.05,.021)

func _eagle() -> void:
	_puff("764434",0,.546,-.097,.441,.443,.519,"seam")
	for i in 11:
		var a:=i*TAU/11.
		_petal("422437",.333*sin(a),.857,.03+.302*cos(a),.149,.194,.144,-.656*sin(a),.664*cos(a))
	for s: float in SIDES:
		_puff("e18739",s*.219,.142,.221,.188,.144,.198)
		_puff("7b4532",s*.493,.648,-.1,.171,.343,.358,"",s*.297)
		for i in 3:
			_petal("4b2a34" if i%2==0 else "9c5742",s*(.59-.031*i),.743-.13*i,-.322,.114,.33,.116,-s*.051,-1.379)
		_petal("533139",s*.188,.667,-.562,.142,.358,.163,-s*.433,-1.171)
	_puff("cc8a51",0,1.201,.172,.48,.435,.444,"seam")
	_petal("b97540",.137,1.561,.118,.15,.194,.138,-.682)
	_eyes(.215,1.272,.552,.147,"4f253f")
	_puff("744141",0,1.086,.619,.185,.129,.215)
	_petal("442939",0,1.009,.766,.108,.177,.104,PI,.235)
