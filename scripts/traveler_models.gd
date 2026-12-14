extends RefCounted
## The original Human 1 (Tobi) is built into Rowan. Preserve the saved
## race/sex/look order while sharing his animated body and equipment sockets.
## Each row stores the display name, natural hair, portrait scene and linen.
const LOOKS = {
	"human": [
		["Tobi", "74381f", null, "ead8b1"],
		["Kale", "242233", preload("res://assets/cast/travelers/kale.glb"), "c8af89"],
		["Rose", "201d2b", preload("res://assets/cast/travelers/rose.glb"), "f6ddc0"],
		["Faith", "744335", preload("res://assets/cast/travelers/faith.glb"), "f8e7c7"],
	],
	"elf": [
		["Tarano", "c4aa66", preload("res://assets/cast/travelers/tarano.glb"), "eddfb9"],
		["Elias", "e6e1cf", preload("res://assets/cast/travelers/elias.glb"), "78645d"],
		["Lucee", "f3d493", preload("res://assets/cast/travelers/lucee.glb"), "f8ebcf"],
		["Hazel", "e9b861", preload("res://assets/cast/travelers/hazel.glb"), "e7d9b5"],
	],
	"dwarf": [
		["Kilroy", "231f28", preload("res://assets/cast/travelers/kilroy.glb"), "d2a671"],
		["Teddy", "513427", preload("res://assets/cast/travelers/teddy.glb"), "be8b5a"],
		["Faye", "efc356", preload("res://assets/cast/travelers/faye.glb"), "b17955"],
		["Ariel", "ae693e", preload("res://assets/cast/travelers/ariel.glb"), "f5e2bb"],
	]
}
const ROWAN := ["Rowan", "823c20", preload("res://assets/cast/travelers/rowan_wayfarer.glb"), "f5dfc4"]

static func variant(kind: String, female: bool, look: int) -> Array:
	if kind == "human" and not female and look == 2:
		return ROWAN
	return LOOKS[kind][int(female)*2 + clampi(look,0,1)]

static func default_hair(kind: String, female: bool, look: int) -> Color:
	return Color(variant(kind,female,look)[1])

static func fit(body: Node3D, head: Node3D, kind: String, feminine: bool) -> void:
	# Scale the complete rig so the wrists, sandals and equipped gear follow
	# the same proportions. Compensate at the neck for a consistent face.
	var width := 1.17 if kind == "dwarf" else .84 if kind == "elf" else 1.
	var depth := 1.08 if kind == "dwarf" else .92 if kind=="elf" else 1.
	if feminine:
		width *= .89
		depth *= .95
	body.scale = Vector3(width, .80 if kind == "dwarf" else 1.065 if kind=="elf" else 1., depth)
	var breadth := 1.12 if kind == "dwarf" else .95 if kind == "elf" else 1.
	head.scale = Vector3(breadth/width, 1.23 if kind == "dwarf" else .96 if kind=="elf" else 1., 1./depth)

const BRASS := Color("#edb452")
const HIDE := Color("#643837")
const PARCHMENT := Color("#fff1ca")

# Bind every piece to the animated joint that carries it. A real equipment
# item owns its entire slot, including any silhouette beyond the base mesh.
static func tailor(f,look: Array,dye: Color,skin: Color,gear: Dictionary) -> void:
	var id:String=look[0]
	if id=="Rowan": return
	var linen:=Color(look[3])
	var elf:bool=f.kind=="elf"
	var dwarf:bool=f.kind=="dwarf"
	var accent:Color={"Tarano":Color("22775f"),"Elias":Color("433447"),"Hazel":Color("914023"),
		"Lucee":Color("6fb2bd"),"Faye":Color("924035"),"Teddy":Color("975225"),
		"Kilroy":Color("333748"),"Ariel":Color("825063"),"Rose":Color("903e4a"),
		"Faith":Color("79442a"),"Kale":Color("375778")}.get(id,dye)
	var c:Node3D=f.chest
	if elf:
		# The wide, swept tips remain visible beyond the long side locks.
		for side in [-1,1]:
			var ear:Node3D=f.taper(f.head,Vector3(.468*side,.265,0),Vector3(.145,.43,.164),.03,.70,skin,10)
			ear.rotation.z=-side*.942
			f.oval(f.head,.466*side,.25,.06,.075,.226,.055,skin.darkened(.22)).rotation.z=-side*.94
			f.oval(f.head,.462*side,.174,.085,.052,.073,.055,BRASS)
	if not gear.has("chest"):
		var trim:=BRASS if elf or dwarf else linen
		var hem:Color=linen
		if id in ["Faye","Faith","Elias","Ariel","Teddy"]: hem=accent
		if id in ["Lucee","Faye","Faith","Tarano","Elias","Ariel"]:
			var width:=1.03 if id in ["Lucee","Faith"] else .92
			var length:=.47 if id in ["Elias","Tarano","Faye"] else .39
			f.taper(c,Vector3(0,.045-length*.5,.009),Vector3(width,length,.692),.371,.5,hem,20)
			f.taper(c,Vector3(0,.067-length,.009),Vector3(width+.012,.041,.71),.485,.5,trim,20)
			if id=="Faye":
				f.taper(c,Vector3(0,.217,.018),Vector3(.752,.437,.556),.467,.51,hem)
				for side in [-1,1]:
					f.oval(c,side*.164,.325,.27,.048,.048,.027,BRASS)
		if dwarf:
			for i in 2:
				f.oval(f.arms[i],0,-.053,0,.365,.34,.365,linen if id!="Faye" else PARCHMENT)
			f.oval(c,.297,-.07,.199,.27,.246,.136,HIDE)
			f.oval(c,.297,-.018,.226,.284,.146,.163,accent)
			f.oval(c,.297,-.058,.312,.061,.061,.038,BRASS)
		if elf:
			for side in [-1,1]:
				f.oval(c,.20*side,.412,.182,.426,.157,.189,accent).rotation.z=side*.34
				f.stripe(c,Vector3(side*.226,.425,.23),Vector3(0,.281,.301),.026,BRASS)
			f.oval(c,0,.288,.31,.124,.161,.055,BRASS)
			f.oval(c,0,.286,.336,.082,.122,.047,accent)
		elif id in ["Kale","Rose","Tobi"]:
			for side in [-1,1]:
				f.stripe(c,Vector3(side*.151,.455,.205),Vector3(0,.231,.285),.032,accent)
			f.oval(c,0,.235,.289,.062,.083,.04,BRASS)
		var sash:Color=accent if elf or id in ["Rose","Kale"] else HIDE
		f.taper(c,Vector3(0,.015,.009),Vector3(.785,.122 if dwarf else .089,.573),.49,.502,sash)
		f.oval(c,0,.016,.301,.146 if dwarf else .109,.10,.03,BRASS)
		f.oval(c,0,.016,.316,.066,.054,.017,sash)
	if not gear.has("hands"):
		for elbow in f.elbows:
			if id in ["Lucee","Elias","Faith"]:
				f.taper(elbow,Vector3(0,-.088,0),Vector3(.361,.366,.378),.412,.58,PARCHMENT)
			f.taper(elbow,Vector3(0,-.24,0),Vector3(.433 if id in ["Lucee","Elias","Faith"] else .301,.079,.437 if id in ["Lucee","Elias","Faith"] else .32),.487,.505,BRASS if elf else accent)
	if not gear.has("feet") and id not in ["Tobi","Ariel","Hazel","Faith"]:
		for i in 2:
			var toe:Node3D=f.feet[i]
			var sole:Node3D=toe.get_node("Sandal"+("L" if i==0 else "R"))
			sole.scale=Vector3(.8,.75,.72)
			var leather:=Color("352737") if id in ["Elias","Kilroy","Teddy"] else HIDE
			f.oval(toe,0,-.003,.084,.384 if dwarf else .349,.276,.573,leather)
			var high:=id in ["Rose","Lucee","Kilroy"]
			f.taper(f.knees[i],Vector3(0,-.292,0),Vector3(.349,.365,.375),.497,.462,leather)
			f.taper(f.knees[i],Vector3(0,-.104 if high else -.171,0),Vector3(.388,.098,.405),.519,.477,accent if dwarf or elf else Color("a56841"))
