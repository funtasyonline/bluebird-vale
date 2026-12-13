extends RefCounted
## Four playable characters per race. The old look/sex keys still select the same slot.
const LOOKS = {
	"human":[["Tobi","74381f"],["Kale","242233"],["Rose","201d2b"],["Faith","744335"]],
	"elf":[["Tarano","c4aa66"],["Elias","e6e1cf"],["Lucee","f3d493"],["Hazel","e9b861"]],
	"dwarf":[["Kilroy","231f28"],["Teddy","513427"],["Faye","efc356"],["Ariel","ae693e"]]
}

static func variant(kind: String, female: bool, look: int) -> Array:
	return LOOKS[kind][int(female)*2 + clampi(look,0,1)]

static func default_hair(kind: String, female: bool, look: int) -> Color:
	return Color(variant(kind,female,look)[1])

var f
var head: Node3D
var hair: Color

func _lock(start: Vector3, end: Vector3, width: float, color: Color, tip := .03) -> void:
	var v := end - start
	var mesh: Node3D = f.taper(head,start.lerp(end,.5),Vector3(width,v.length(),width*.84),tip,.52,color,10)
	mesh.quaternion = Quaternion(Vector3.UP,v.normalized())

func _curl(x: float,y: float,z: float,w: float,h: float,d: float,tilt: float,shade := 0.) -> void:
	f.oval(head,x,y,z,w,h,d,hair.darkened(shade)).rotation.z=tilt

func _braids() -> void:
	for side in [-1,1]:
		for i in 7:
			var x: float = side*(.228+.063*i)
			var y := .34-.105*i+.007*i*i
			_curl(x,y,-.126,.196-i*.009,.166,.18,side*.58,.055*(i%3))
		f.oval(head,side*.644,-.067,-.126,.115,.128,.13,Color("#c85542"))
		_lock(Vector3(side*.659,-.078,-.126),Vector3(side*.876,-.154,-.12),.184,hair,.28)

func _tails() -> void:
	for side in [-1,1]:
		f.oval(head,side*.27,.511,-.075,.138,.13,.16,Color("#7d4632"))
		_curl(side*.431,.49,-.086,.35,.38,.32,side*.45)
		_curl(side*.532,.301,-.06,.232,.461,.22,-side*.28,.06)
		_lock(Vector3(side*.54,.168,-.053),Vector3(side*.384,.037,-.028),.15,hair.darkened(.08))

func _haircut(id: String) -> void:
	_curl(0,.313,-.123,.649,.665,.497,0,.13)
	_curl(0,.45,-.038,.677,.437,.656,0)
	for i in range(-2,3):
		var part := signi(i) if id in ["Elias","Ariel","Kilroy"] else 1
		var x := i*.102
		var lift := absf(x)*.32
		var tip := .32-lift if part>0 else .338-lift
		if id=="Faith": tip+=.049
		_lock(Vector3(x-.076*part,.535,.186),Vector3(x+.035*part,tip,.307-absf(x)*.279),.17,hair.lightened(.023*(i+2)),.27 if id=="Faith" else .014)
	for side in [-1,1]:
		_curl(side*.255,.366,.106,.15,.36,.207,side*.26,.08)
	match id:
		"Kale","Teddy":
			var shag := id=="Teddy"
			for i in 14:
				var a := TAU*i/14
				var n := Vector3(sin(a),0,cos(a))
				var root := n*.208 + Vector3(0,.451,-.045)
				var peak := n*(.494 if shag else .375) + Vector3(.066,.28+.086*(i%3) if shag else .51+.089*(i%3),-.064)
				_lock(root,peak,.229,hair.lightened(.043*(i%3)))
			for j in range(-2,3):
				_lock(Vector3(j*.079,.526,-.054),Vector3(j*.152-.114,.754-.032*abs(j),-.074),.23,hair)
		"Rose":
			_curl(0,.387,-.31,.35,.25,.284,.1,.08)
			f.oval(head,0,.348,-.358,.32,.104,.305,Color("#883638"))
			_curl(.143,.013,-.375,.366,.781,.355,.35,.04)
			_lock(Vector3(.235,-.18,-.391),Vector3(.477,-.314,-.369),.223,hair)
		"Faith": _braids()
		"Faye": _tails()
		"Ariel":
			for side in [-1,1]:
				_curl(side*.271,.267,.03,.203,.574,.406,side*.12)
				_lock(Vector3(side*.291,.131,.104),Vector3(side*.154,-.01,.16),.16,hair)
		"Tarano":
			_curl(0,.2,-.282,.538,.626,.38,0,.13)
			_lock(Vector3(-.045,.61,.142),Vector3(-.174,-.189,.337),.211,hair.lightened(.07))
			for j in 4:
				_lock(Vector3(.16,.333-j*.052,-.127),Vector3(.407,.177-j*.065,-.382),.21,hair)
		"Elias":
			_curl(0,.124,-.26,.568,.921,.38,0,.14)
			for side in [-1,1]:
				_lock(Vector3(side*.113,.554,.157),Vector3(side*.228,-.105,.251),.185,hair)
		"Lucee":
			for side in [-1,1]:
				for j in 5:
					_curl(side*(.212+.069*sin(j*1.8)),.392-j*.113,-.235,.333,.292,.33,side*.42,.04*(j%2))
				_curl(side*.196,.452,.15,.241,.288,.242,side*.52)
			_curl(-.063,.418,.298,.158,.143,.092,.31,.05)
		"Hazel":
			_curl(0,.322,-.151,.57,.614,.51,0)
			for side in [-1,1]:
				_lock(Vector3(side*.218,.398,.169),Vector3(side*.224,.008,.217),.146,hair)
		"Kilroy":
			_lock(Vector3(.239,.411,.132),Vector3(.248,.036,.187),.116,hair)
			_lock(Vector3(-.219,.429,.151),Vector3(-.24,.003,.165),.116,hair)

func build(figure, id: String, tint: Color, skin: Color, suit: Color, equipment: Dictionary) -> void:
	f=figure
	head=f.head
	hair=tint
	if id=="Tobi": return
	var female := id in ["Rose","Faith","Lucee","Hazel","Ariel","Faye"]
	var slim: bool = female or f.kind=="elf"
	# Keep all gear sockets on the common skeleton, varying the silhouette around them.
	var width_scale := .79 if female else .90 if slim else 1.
	f.body.scale.x *= width_scale
	f.body.scale.z *= .89 if slim else .98
	var ratio := 1.21 if f.kind=="dwarf" else 1.11
	head.scale=Vector3(ratio/width_scale,ratio*1.05,ratio/(.89 if slim else .98))
	_haircut(id)
	if equipment.has("chest"): return
	var dark := Color("#694531")
	var cream := Color("#fff1d4")
	var linen: Color = {"Kale":Color("#a28b69"),"Teddy":Color("#94613e"),"Kilroy":Color("#b08252"),"Elias":Color("#423129")}.get(id,cream)
	var skirt := id in ["Faith","Lucee","Faye"]
	if id=="Faye": linen=dark
	var gloss := linen.lerp(suit,.09)
	var shirt: MeshInstance3D = f.chest.get_node("Shirt/Shirt_Art")
	for i in shirt.mesh.get_surface_count():
		var swatch: String = shirt.mesh.surface_get_material(i).resource_name
		if swatch in ["Linen","Cream"]: shirt.set_surface_override_material(i,f._brush(gloss))
	if id in ["Tarano","Elias","Kilroy","Lucee","Faye","Faith"]:
		f.taper(f.chest,Vector3(0,.039,0),Vector3(.718,.076,.547),.49,.5,Color("#ac813b") if id=="Lucee" else dark)
	if skirt or id in ["Tarano","Elias"]:
		var fabric := dark if id in ["Faith","Faye"] else gloss
		var width := .86 if skirt else .725
		f.taper(f.chest,Vector3(0,-.165,0),Vector3(width,.38,.66),.403,.54,fabric,24)
		f.taper(f.chest,Vector3(0,-.339,0),Vector3(width,.031,.66),.54,.546,Color("#d3a856") if id=="Lucee" else fabric.lightened(.12),24)
	for side in ["L","R"]:
		var leg: Node3D=f.body.get_node("Leg"+side)
		var arm: Node3D=f.chest.get_node("Arm"+side)
		if female:
			arm.scale.x=.84
			arm.scale.z=.88
			leg.position.x *= .87
		for j in arm.get_node("Arm"+side+"_Art").mesh.get_surface_count():
			var sleeve: MeshInstance3D = arm.get_node("Arm"+side+"_Art")
			if sleeve.mesh.surface_get_material(j).resource_name=="Trim": continue
			var shade := skin if id in ["Teddy","Rose"] else cream if id in ["Faye","Elias"] else gloss
			sleeve.set_surface_override_material(j,f._brush(shade))
		if skirt or id in ["Hazel","Rose"]:
			var trouser: MeshInstance3D=leg.get_node("Leg"+side+"_Art")
			if skirt:
				# Keep the authored pose pivot for equipment. The shorter starter
				# skirt exposes a narrow lower leg instead of the trouser cuff.
				trouser.scale.x=.12
				trouser.scale.z=.12
				var tone := cream if id=="Faye" else skin
				f.taper(leg,Vector3(0,-.19,0),Vector3(.198,.413,.205),.55,.47,tone)
			else: f.taper(leg,Vector3(0,-.157,0),Vector3(.337,.065,.369),.51,.52,dark.lightened(.22))
		if id in ["Elias","Faith","Ariel","Lucee","Kale"] and not equipment.has("gloves"):
			var elbow: Node3D=f.chest.get_node("Arm"+side+"/Elbow"+side)
			f.taper(elbow,Vector3(0,-.143,0),Vector3(.215,.354,.229),.44,.627,cream if id!="Kale" else gloss)
		if equipment.has("feet"): continue
		var knee: Node3D=leg.get_node("Knee"+side)
		var foot: Node3D=knee.get_node("Foot"+side)
		var high := id in ["Rose","Lucee","Elias","Kilroy","Kale"]
		var shoe := Color("#37262a") if id in ["Faith","Ariel","Teddy","Kilroy"] else dark
		var large := 1.27 if id=="Teddy" else 1.
		knee.get_node("Calf"+side+"/Calf"+side+"_Art").hide()
		foot.get_node("Sandal"+side+"/Sandal"+side+"_Art").hide()
		var lower := skin if female and id!="Faye" else cream if id=="Faye" else Color("#382e2a")
		f.oval(knee,0,-.033,0,.194,.243,.197,lower)
		f.taper(knee,Vector3(0,-.241,0),Vector3(.188,.431,.20),.53,.394,lower)
		if high or id=="Faye":
			var h := .408 if high else .211
			f.taper(knee,Vector3(0,-.482+h*.5,0),Vector3(.254,h,.272),.552,.429,shoe)
			f.taper(knee,Vector3(0,-.49+h,0),Vector3(.297,.082,.31),.54,.50,shoe.lightened(.12))
		f.oval(foot,0,-.081,.091,.255*large,.172,.404*large,shoe)
		f.oval(foot,0,-.129,.088,.27*large,.084,.405*large,shoe.darkened(.48))
		f.oval(foot,0,-.034,.012,.213,.176,.253,shoe)
		if id=="Faith" or id=="Ariel":
			f.oval(foot,0,.014,.063,.193,.118,.16,skin)
