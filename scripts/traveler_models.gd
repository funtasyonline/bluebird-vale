extends RefCounted
## The original Human 1 (Tobi) is built into Rowan. Preserve the saved
## race/sex/look order while sharing his animated body and equipment sockets.
## Each row stores the display name, natural hair, portrait scene and linen.
const LOOKS = {
	"human": [
		["Tobi", "523420", null, "f1e7d3"],
		["Kale", "252222", preload("res://assets/cast/travelers/kale.glb"), "b39a72"],
		["Rose", "211f20", preload("res://assets/cast/travelers/rose.glb"), "fff4de"],
		["Faith", "67432e", preload("res://assets/cast/travelers/faith.glb"), "f7efd9"],
	],
	"elf": [
		["Tarano", "ac9666", preload("res://assets/cast/travelers/tarano.glb"), "e9dfc6"],
		["Elias", "e1dcd2", preload("res://assets/cast/travelers/elias.glb"), "412f27"],
		["Lucee", "d8c5a0", preload("res://assets/cast/travelers/lucee.glb"), "fcf5e6"],
		["Hazel", "d3ad68", preload("res://assets/cast/travelers/hazel.glb"), "eee3c7"],
	],
	"dwarf": [
		["Kilroy", "262220", preload("res://assets/cast/travelers/kilroy.glb"), "b79663"],
		["Teddy", "473323", preload("res://assets/cast/travelers/teddy.glb"), "916332"],
		["Faye", "e2bd62", preload("res://assets/cast/travelers/faye.glb"), "804626"],
		["Ariel", "a2714b", preload("res://assets/cast/travelers/ariel.glb"), "f3ead6"],
	]
}
const ROWAN := ["Rowan", "823c20", preload("res://assets/cast/travelers/rowan_wayfarer.glb"), "f5dfc4"]

static func variant(kind: String, female: bool, look: int) -> Array:
	if kind == "human" and not female and look == 2:
		return ROWAN
	return LOOKS[kind][int(female)*2 + clampi(look,0,1)]

static func default_hair(kind: String, female: bool, look: int) -> Color:
	return Color(variant(kind,female,look)[1])

# Keep equipment sockets on the body, but cancel its nonuniform scale at
# the neck so a taller or shorter torso doesn't stretch the face and hat.
static func fit(body: Node3D, head: Node3D, kind: String, feminine: bool, id: String) -> void:
	match kind:
		"human":
			body.scale = Vector3(.865 * (.87 if feminine else 1.),1.02,.92)
			head.scale = Vector3(.983,1.037,.975) / body.scale
			_fit_human_head(head,id)
			return
		"elf":
			body.scale = Vector3(.715 if feminine else .768,1.155,.806)
		"dwarf":
			body.scale = Vector3(1.056,.746,1.025) if feminine else Vector3(1.18,.762,1.08)
			if id == "Teddy": body.scale = Vector3(1.236,.734,1.12)
	head.set_disable_scale(true)
	_species_head(head,kind,id)

# Work in the local coordinates of the sculpt. Keep one derived mesh per
# look, sharing its original UVs and material slots across instances.
static func _species_head(head: Node3D, kind: String, id: String) -> void:
	var part := head.get_node("Head_Art") as MeshInstance3D
	var elf := kind == "elf"
	part.scale = Vector3(.986,1.,1.) if elf else Vector3(1.035,1.,1.)
	var eyes := head.get_node("Eyes/Eyes_Art") as MeshInstance3D
	eyes.scale = Vector3(1.055,.984,1.04) if elf else Vector3(1.025,1.,1.035)
	if not clean_heads.has(id):
		var mesh := ArrayMesh.new()
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i)
			var tag := source.resource_name
			if tag.begins_with("Pigment_") and tag not in FACE_PIGMENTS: continue
			var arrays := part.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in points.size():
				var p := points[v]
				var side := signf(p.x)
				if tag in ["Skin","SkinBlush"]:
					# Sweep the ear tips above the hair and taper the elven jaw.
					var reach := smoothstep(.335,.58 if elf else .445,absf(p.x))
					if elf:
						p.x += side*.172*reach
						p.y += .147*reach
						p.z -= .082*reach
						p.x *= 1. - .12*(1.-smoothstep(-.05,.15,p.y))
					else:
						p.x += side*.046*reach
						p.y -= .038*reach
						p.x *= 1. + .065*(1.-smoothstep(.02,.155,p.y))
				elif tag == "HairDeep":
					p.y += (.042 if elf else .019)*smoothstep(.05,.2,absf(p.x))
				elif tag.begins_with("Hair"):
					var high := smoothstep(.36,.78,p.y)
					if elf:
						p.z -= high*(.148 if id in ["Elias","Hazel"] else .092)
						p.y += high*.053
						p.y -= smoothstep(.26,.46,-p.z)*(.32 if id=="Elias" else .12)
					else:
						p.x *= 1. + high*.10
						p.y -= high*(.018 if id=="Kilroy" else .044)
				points[v] = p
			arrays[Mesh.ARRAY_VERTEX] = points
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(mesh.get_surface_count()-1,source)
		clean_heads[id] = mesh
	part.mesh = clean_heads[id]

static func _features(f, hair: Color, skin: Color, id: String) -> void:
	var dwarf: bool = f.kind == "dwarf"
	var masculine := id in ["Kilroy","Teddy"]
	if dwarf:
		var size := .116 if masculine else .078
		f.oval(f.head,0,.105,.375,size,size*.78,size*.92,skin.lerp(Color("#b45033"),.17))
		for s in [-1.,1.]:
			f.stripe(f.head,Vector3(s*.047,.26,.365),Vector3(s*.206,.293,.31),.054 if masculine else .031,hair.darkened(.45))
			if masculine:
				_lock(f,f.head,Vector3(s*.249,.105,.235),Vector3(s*.225,-.128,.296),.104,hair)
		if masculine:
			for j in 7:
				var x := (j-3)*.066
				var depth := .29-absf(x)*.32
				var length := (.32 if id=="Kilroy" else .21) - absf(x)*.76
				_lock(f,f.head,Vector3(x,.015,depth),Vector3(x*.79,-length,.392),.102,hair.darkened(.06 if j%2 else .16))
	else:
		for s in [-1.,1.]:
			f.stripe(f.head,Vector3(s*.171,.22,.337),Vector3(s*.244,.267,.289),.021,hair.darkened(.63))
		f.oval(f.head,0,.113,.369,.054,.084,.079,skin)
	for i in 2:
		f.arms[i].scale = Vector3(1.13,.936,1.14) if dwarf else Vector3(.93,1.042,.93)


# Ribbons, flowers, braid ties and hairpins belong to their specific
# sculpt, alongside the modeled lips. Keep them across hair dye changes.
const FACE_PIGMENTS := [
	"Pigment_713029","Pigment_c1324e","Pigment_c53530","Pigment_fff2c5",
	"Pigment_77aa9a","Pigment_b8393d","Pigment_992f35","Pigment_bb3936"
]
static var clean_heads:Dictionary={}
static func _fit_human_head(head: Node3D, id: String) -> void:
	var part:=head.get_node("Head_Art") as MeshInstance3D
	if not clean_heads.has(id):
		var mesh:=ArrayMesh.new()
		for i in part.mesh.get_surface_count():
			var source:=part.mesh.surface_get_material(i)
			var tag:=source.resource_name
			if tag.begins_with("Pigment_") and tag not in FACE_PIGMENTS: continue
			var arrays:=part.mesh.surface_get_arrays(i)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for v in points.size():
				var point:=points[v]
				if tag in ["Pigment_713029","SkinLip"]:
					var curve:=clampf(absf(point.x)/.065,0.,1.)
					var stern:=id in ["Kale","Tobi","Rose"]
					point.y+=(.004 if stern else .012)*curve
					point.z+=.006*curve
				elif tag.begins_with("Hair"):
					# Character-specific fall, volume and parting in head space.
					var fall:=1.-smoothstep(.02,.51,point.y)
					var fringe:=smoothstep(.18,.36,point.z)
					match id:
						"Faith":
							point.x*=1.+.21*fall
							point.y-=.13*fall
						"Rose":
							point.y-=.19*fall*(1.-fringe)
						"Kale","Tobi":
							point.x*=.94 if id=="Kale" else 1.
							point.y+=.065*fall*fringe
				points[v]=point
			arrays[Mesh.ARRAY_VERTEX]=points
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(mesh.get_surface_count()-1,source)
		clean_heads[id]=mesh
	part.mesh=clean_heads[id]

# Fitted elliptical sections. Each course is height, half-width, half-depth.
# The mesh is reusable between independent saved characters.
static var forms:Dictionary={}
static func _cloth(f, pivot: Node3D, rows: Array, tint: Color, pleat:=0., swatch:="Linen") -> MeshInstance3D:
	var signature:=str(rows)+"/"+str(pleat)
	if not forms.has(signature):
		var vertices:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var index:=PackedInt32Array()
		var sides:=40 if pleat>0. else 20
		for i in rows.size():
			var row:Vector3=rows[i]
			var slope:Vector3=rows[mini(i+1,rows.size()-1)]-rows[maxi(0,i-1)]
			for j in sides:
				var a:=TAU*j/sides
				var wave:=pleat*float(rows.size()-1-i)/(rows.size()-1)
				var r:=1.+wave*cos(10.*a)
				vertices.append(Vector3(sin(a)*row.y*r,row.x,cos(a)*row.z*r))
				var vertical:=Vector3(sin(a)*slope.y*r,slope.x,cos(a)*slope.z*r)
				var ds:=-10.*wave*sin(10.*a)
				var tangent:=Vector3(row.y*(cos(a)*r+sin(a)*ds),0.,row.z*(cos(a)*ds-sin(a)*r))
				normals.append(tangent.cross(vertical).normalized())
				if i==0: continue
				var b:=sides*i+j
				var n:=sides*i+(j+1)%sides
				index.append_array(PackedInt32Array([b-sides,b,n,b-sides,n,n-sides]))
		var surface:=[]
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX]=vertices
		surface[Mesh.ARRAY_NORMAL]=normals
		surface[Mesh.ARRAY_INDEX]=index
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
		var mat:=StandardMaterial3D.new()
		mat.resource_name="TailoredCloth"
		mesh.surface_set_material(0,mat)
		forms[signature]=mesh
	var art:=MeshInstance3D.new()
	art.mesh=forms[signature]
	art.set_surface_override_material(0,f._brush(tint,.85,swatch))
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(art)
	return art

static func _lock(f, root:Node3D, start:Vector3, tip:Vector3, width:float, color:Color) -> void:
	var length:=start.distance_to(tip)
	var tuft:=_cloth(f,root,[
		Vector3(-length,.006,.006),Vector3(-length*.68,width*.5,width*.43),
		Vector3(-length*.22,width,width*.81),Vector3(0,width*.8,width*.68)
	],color,0.,"Hair")
	tuft.position=start
	tuft.quaternion=Quaternion(Vector3.DOWN,start.direction_to(tip))

static func _hairline(f, id:String, hair:Color) -> void:
	var root:Node3D=f.head
	var reach:=.60 if id=="Tobi" else .529
	for j in 9:
		var a:float=TAU*(j+.18)/9
		var fringe:=maxf(0.,cos(a))
		var origin:=Vector3(.245*sin(a),.557,.243*cos(a))
		var y:=.43+.209*sin(j*4.3)-.15*fringe
		if id=="Kale": y+=.14
		var end:=Vector3(reach*sin(a)-.127*fringe,y,.534*cos(a))
		_lock(f,root,origin,end,.138,hair.lightened(.035) if j%2 else hair)
	for j in 5:
		var x:=float(j-2)*.139
		var tip:=Vector3(x+.09*cos(j*4.3),.29+.086*cos(j*2.8),.448-.12*absf(x))
		if id=="Kale": tip.y+=.122
		_lock(f,root,Vector3(x,.638,.277),tip,.116,hair)
	for j in 4:
		var x:=float(j)*.15-.23
		var tip:=Vector3(x-.21,.81+.105*sin(j*1.9),.107)
		if id=="Kale": tip.x+=.32
		_lock(f,root,Vector3(x,.562,.043),tip,.13,hair)

static func tailor(f,look:Array,dye:Color,skin:Color,gear:Dictionary,hair:Color) -> void:
	var id:String=look[0]
	var linen:=Color(look[3])
	if dye!=Color("31549d"): linen=linen.lerp(dye,.32)
	var white:=Color("f6eddb")
	var cocoa:=Color("674631")
	var fabric:=Color("4a3529")
	var boots:=Color("4b3327")
	var bare_arms:=id in ["Rose","Teddy"]
	var short_legs:=id in ["Rose","Faith","Hazel","Ariel","Lucee"]
	var plain:=not gear.has("chest")
	var skirt:=id in ["Lucee","Faith","Faye","Elias","Tarano"]
	var sleeves:=white if id in ["Faye","Elias"] else linen
	var binding := Color("42645a") if f.kind=="elf" else Color("713f2b")
	if dye!=Color("31549d"): binding=binding.lerp(dye,.55)
	if id in ["Kale","Kilroy","Tarano"]: fabric=Color("332d2b")
	if id in ["Teddy","Faye","Faith","Ariel"]: boots=Color("322727")
	if id=="Faye": fabric=white
	if id=="Faith": fabric=cocoa
	if f.kind in ["elf","dwarf"]: _features(f,hair,skin,id)
	if f.kind == "human" and id!="Rowan":
		var iris:=f.eyes.get_node("Eyes_Art") as MeshInstance3D
		var hazel: Color = {"Tobi":Color("c1732c"),"Kale":Color("407688"),"Rose":Color("9d547c"),"Faith":Color("578b69")}[id]
		iris.scale = Vector3(1.03,1.035,1.04)
		if id in ["Tobi","Kale","Rose"]:
			for side in [-1.,1.]:
				var brow:=hair.darkened(.47)
				var arch:=.309 if id=="Rose" else .332
				f.stripe(f.head,Vector3(side*.058,.276,.361),Vector3(side*.202,arch,.314),.024,brow)
		if iris.mesh.get_surface_count()>=4:
			iris.set_surface_override_material(2,f._brush(hazel.darkened(.56),.32,"Iris"))
			iris.set_surface_override_material(3,f._brush(hazel,.27,"Iris"))
		if id in ["Tobi","Kale"] and not gear.has("head"): _hairline(f,id,hair)
	# The split collar and woven trim sit on the base layer only. Armor
	# replaces this entire surface without changing the equipment sockets.
	var accent: Color = {
		"Tobi":Color("227871"),"Kale":Color("405985"),"Rose":Color("a33852"),"Faith":Color("87558a"),
		"Tarano":Color("317557"),"Elias":Color("32688b"),"Lucee":Color("478886"),"Hazel":Color("ab542d"),
		"Kilroy":Color("872f33"),"Teddy":Color("365d68"),"Faye":Color("a64662"),"Ariel":Color("565389")
	}.get(id,Color("38698c"))
	if dye!=Color("31549d"): accent=accent.lerp(dye,.56)
	var piping := Color("e7af4b")
	binding = accent
	if plain:
		f.chest.get_node("Shirt/Shirt_Art").hide()
		var length:=.112 if id in ["Ariel","Faith","Lucee","Hazel","Teddy"] else .208
		var hip:=.411 if id in ["Rose","Teddy"] else .381
		if skirt:
			length=.043
			hip=.323
		_cloth(f,f.chest,[Vector3(-length,hip,.308 if id=="Rose" else .271),Vector3(.027,.326,.245),
			Vector3(.142,.281 if short_legs else .315,.225),
			Vector3(.317,.351,.259),Vector3(.419,.337,.228),
			Vector3(.484,.183,.162),Vector3(.49,.133,.128)],linen)
		_cloth(f,f.chest,[Vector3(.373,.374,.257),Vector3(.411,.362,.248),
			Vector3(.467,.272,.212),Vector3(.495,.176,.166)],accent,.017)
		_cloth(f,f.chest,[Vector3(.363,.371,.261),Vector3(.382,.376,.262)],piping,0.,"Gold")
		for side in [-1.,1.]:
			var under := Vector3(side*.17,.414,.225)
			var tip := Vector3(side*.036,.298,.281)
			f.stripe(f.chest,under,tip,.062,accent)
			f.stripe(f.chest,under+Vector3(0,.014,.024),tip+Vector3(0,0,.02),.012,piping)
		f.oval(f.chest,0,.348,.285,.147,.147,.056,piping)
		f.oval(f.chest,0,.353,.312,.088,.098,.045,accent.lightened(.16))
		f.oval(f.chest,-.014,.373,.334,.024,.025,.012,white)
		if f.kind=="human" and id!="Faith":
			_cloth(f,f.chest,[Vector3(-.058,.382,.284),Vector3(.023,.362,.269)],cocoa,0.,"Hide")
		if not skirt:
			_cloth(f,f.chest,[Vector3(-length-.002,hip+.008,.313 if id=="Rose" else .28),
				Vector3(-length+.039,hip,.303 if id=="Rose" else .271)],accent)
		f.oval(f.chest,0,-.009,.302,.164,.114,.058,piping)
		f.oval(f.chest,0,-.009,.324,.105,.062,.027,boots)
		if id=="Tobi" or f.kind=="dwarf":
			var lace:=white if id in ["Teddy","Faye"] else cocoa
			for y in [.245,.194]:
				for x in [-1.,1.]:
					f.stripe(f.chest,Vector3(-x*.046,y-.032,.258),Vector3(x*.046,y+.023,.241),.013,lace)
		if f.kind=="human":
			_cloth(f,f.chest,[Vector3(.458,.255,.206),Vector3(.469,.230,.196)],linen.lerp(dye,.23))
		else:
			_cloth(f,f.chest,[Vector3(.421,.334,.232),Vector3(.471,.247,.19),
				Vector3(.5,.179,.159),Vector3(.516,.154,.144)],binding)
			if f.kind=="elf":
				for side in [-1.,1.]:
					f.stripe(f.chest,Vector3(side*.146,.436,.21),Vector3(0,.308,.263),.029,binding)
		if skirt:
			f.skirt=f.joint(f.chest,Vector3.ZERO)
			var k:=.352 if id=="Faith" else (.39 if id=="Lucee" else .465)
			var r:=.524 if id in ["Faith","Lucee","Faye"] else .461
			var shade:=cocoa if id=="Faith" else linen
			var folds:=.064 if id=="Faith" else (.048 if id=="Lucee" else .023)
			_cloth(f,f.skirt,[Vector3(-k,r,.385),Vector3(-k+.04,r-.006,.38),
				Vector3(-k*.33,.408,.296),Vector3(.028,.359,.262)],shade,folds)
			_cloth(f,f.skirt,[Vector3(-k,r+.006,.392),Vector3(-k+.038,r+.004,.389)],binding,folds)
			# A narrow inlaid border runs around the lower skirt.
			_cloth(f,f.skirt,[Vector3(-k+.038,r+.004,.388),Vector3(-k+.054,r+.002,.388)],piping,folds,"Gold")
		else:
			var depth := .315 if id=="Rose" else .284
			_cloth(f,f.chest,[Vector3(-length+.039,hip+.001,depth),Vector3(-length+.054,hip-.004,depth-.005)],piping,0.,"Gold")
		if id=="Faith":
			_cloth(f,f.chest,[Vector3(-.043,.38,.282),Vector3(.027,.36,.266)],fabric)
		elif f.kind!="human":
			# Tuck the belt back into the tunic above the flared skirt.
			_cloth(f,f.chest,[Vector3(-.045,.371,.269),Vector3(-.037,.397,.296),
				Vector3(.023,.372,.277),Vector3(.041,.321,.238)],binding if f.kind=="elf" else boots)
		_trim_tunic(f,id,accent,piping,linen)
	for i in 2:
		var suffix:="L" if i==0 else "R"
		var upper:Node3D=f.arms[i]
		var lower:Node3D=f.elbows[i]
		var shin:Node3D=f.knees[i]
		var leg:Node3D=f.legs[i]
		var foot:Node3D=f.feet[i]
		if plain:
			upper.get_node("Arm"+suffix+"_Art").hide()
			lower.get_node("Elbow"+suffix+"_Art").hide()
			f.oval(upper,0,-.14,0,.216,.459 if bare_arms else .375,.213,skin)
			f.oval(lower,0,-.157,.003,.177,.451,.181,skin)
			if bare_arms:
				_cloth(f,upper,[Vector3(-.209,.119,.119),Vector3(-.166,.122,.122)],accent)
				_cloth(f,upper,[Vector3(-.166,.122,.122),Vector3(-.147,.118,.118)],piping,0.,"Gold")
			else:
				var short_sleeve:=id in ["Hazel","Lucee"]
				var stop:=.194 if short_sleeve else .335
				_cloth(f,upper,[Vector3(-stop,.127,.135),Vector3(-stop*.61,.153,.15),
					Vector3(-.007,.144,.155),Vector3(.066,.12,.125),Vector3(.102,.081,.087),Vector3(.119,.002,.002)],sleeves)
				if short_sleeve:
					_cloth(f,upper,[Vector3(-.218,.107,.11),Vector3(-.21,.136,.144),
						Vector3(-.168,.144,.148)],binding)
				elif not gear.has("hands"):
					var rolled:=id in ["Kilroy","Tarano"]
					var end:=.073 if rolled else .32
					var cuff:=.199 if id in ["Faith","Elias"] else .127
					if id in ["Ariel","Faye"]:
						_cloth(f,lower,[Vector3(-.312,.105,.109),Vector3(-.227,.139,.145),
							Vector3(-.11,.152,.153),Vector3(.055,.125,.137)],sleeves)
						cuff=.111
					else:
						_cloth(f,lower,[Vector3(-end,cuff,.97*cuff),Vector3(-end*.7,cuff*.97,cuff),Vector3(-.038,.127,.132),Vector3(.024,.109,.109),Vector3(.058,.017,.017)],sleeves)
					_cloth(f,lower,[Vector3(-end,cuff+.009,cuff+.008),Vector3(-end+.046,cuff+.014,cuff+.012)],binding)
					_cloth(f,lower,[Vector3(-end+.043,cuff+.015,cuff+.013),Vector3(-end+.058,cuff+.014,cuff+.012)],piping,0.,"Gold")
		if short_legs and plain:
			leg.get_node("Leg"+suffix+"_Art").hide()
			shin.get_node("Knee"+suffix+"_Art").hide()
			f.oval(leg,0,-.2,0,.235,.522,.239,skin)
		if plain and id in ["Rose","Hazel","Ariel","Teddy"]:
			var len_y:=.455 if id in ["Ariel","Teddy"] else .208
			_cloth(f,leg,[Vector3(-len_y,.15,.165),Vector3(-len_y*.76,.187,.207),Vector3(.055,.18,.198)],fabric)
			if id in ["Rose","Hazel"]:
				_cloth(f,leg,[Vector3(-len_y,.162,.175),Vector3(-len_y+.033,.18,.198)],fabric.lightened(.14))
		if not gear.has("feet"):
			shin.get_node("Calf"+suffix+"/Calf"+suffix+"_Art").hide()
			foot.get_node("Sandal"+suffix+"/Sandal"+suffix+"_Art").hide()
			var tall:=id in ["Kilroy","Kale","Lucee","Elias","Rose"]
			var high:=.332 if tall else (.071 if short_legs else .17)
			if id=="Faye": high=.23
			var width:=.169 if id in ["Kilroy","Teddy"] else .132
			var ankle:=foot.position.y
			var rim:=ankle+high
			# The shaft bends with the shin. Only the shoe follows foot roll.
			var hosiery:=skin if short_legs else fabric
			if not plain: hosiery=fabric
			_cloth(f,shin,[Vector3(ankle+.01,.079,.083),Vector3(-.24,.102,.104),Vector3(-.12,.114,.116),Vector3(.063,.094,.097)],hosiery)
			_cloth(f,shin,[Vector3(ankle-.049,width,.148),Vector3(ankle+.02,width*.96,.144),
				Vector3(ankle+high*.64,width*.95,.139),Vector3(rim,width+.021,.163),
				Vector3(rim+.006,.092,.096)],boots)
			var size:=.345 if id in ["Kilroy","Teddy"] else (.269 if short_legs else .31)
			f.oval(foot,0,-.035,.093,size,.204,.468,boots)
			f.oval(foot,0,-.109,.093,size+.006,.064,.476,boots.darkened(.4))
			if tall or id=="Faye":
				_cloth(f,shin,[Vector3(rim-.063,width+.017,.16),Vector3(rim,width+.03,.172)],boots.lightened(.14),0.,"Hide")
			var cuff := rim-.025 if tall else ankle+.02
			var out := width+.038 if tall else width+.011
			_cloth(f,shin,[Vector3(cuff-.038,out,.173),Vector3(cuff+.005,out,.173)],Color("935933"),0.,"Hide")
			_cloth(f,shin,[Vector3(cuff+.005,out,.174),Vector3(cuff+.018,out,.173)],Color("d9a660"),0.,"Gold")
			var side := -1. if i==0 else 1.
			f.oval(shin,side*out*.61,cuff-.02,.146,.059,.063,.038,piping)
			f.oval(foot,0,-.078,.091,size+.012,.041,.47,Color("93603e"))

# The collar, shoulder mantle and pouch are mounted on the chest
# socket, so they follow the breathing, combat and carrying poses together.
static func _trim_tunic(f, id: String, accent: Color, piping: Color, linen: Color) -> void:
	var deep:=accent.darkened(.38)
	var bright:=accent.lightened(.18)
	var back: Node3D=f.joint(f.chest,Vector3(0,.26,-.212))
	f.mantle=back
	var height:=.453 if f.kind=="elf" else .298 if f.kind=="dwarf" else .36
	back.rotation.x=.38
	# Layered hood, with a turned-over seam and a gold clasp at its tip.
	_cloth(f,back,[Vector3(-height,.042,.039),Vector3(-height*.72,.221,.074),
		Vector3(-.057,.339,.109),Vector3(.101,.369,.15),
		Vector3(.199,.308,.109),Vector3(.225,.172,.076)],accent,.045)
	_cloth(f,back,[Vector3(.082,.362,.154),Vector3(.133,.369,.152),
		Vector3(.192,.311,.121),Vector3(.229,.191,.082)],bright)
	_cloth(f,back,[Vector3(.067,.363,.155),Vector3(.085,.367,.157)],piping,0.,"Gold")
	f.oval(back,0,-height,-.027,.092,.122,.09,piping)
	# A small enamel clasp catches the light when turning away.
	f.oval(back,0,-.047,-.109,.096,.135,.029,piping)
	f.oval(back,0,-.047,-.127,.058,.088,.028,deep)
	f.oval(back,-.006,-.032,-.142,.025,.029,.016,Color("fff8ce"))
	# Keep the neckline clear of the face on the shorter models.
	for side in [-1.,1.]:
		var seam:=Vector3(side*.232,.352,.211)
		var end:=Vector3(side*.10,.282,.277)
		f.stripe(f.chest,seam,end,.029,deep)
		f.stripe(f.chest,seam+Vector3(0,.012,.012),end+Vector3(0,.012,.012),.014,piping)
	# A shaped inset down the tunic front with an edge of piping.
	if id not in ["Tobi","Kilroy","Teddy","Faye","Ariel"]:
		for side in [-1.,1.]:
			var top:=Vector3(side*.089,.305,.248)
			var waist:=Vector3(side*.046,.041,.255)
			f.stripe(f.chest,top,waist,.022,deep)
			f.stripe(f.chest,top+Vector3(0,0,.009),waist+Vector3(0,0,.009),.012,piping)
		for y in [.194,.115]:
			f.oval(f.chest,0,y,.247,.043,.043,.03,piping)
	# Flapped belt pouch with the opening angled out around the left hip.
	var pouch: Node3D=f.joint(f.chest,Vector3(-.245,-.036,.237))
	f.pouch=pouch
	pouch.rotation=Vector3(-.13,-.70,-.09)
	var hide:=Color("895334").lerp(linen,.046)
	_cloth(f,pouch,[Vector3(-.131,.059,.036),Vector3(-.105,.113,.068),Vector3(-.036,.12,.077),Vector3(.042,.11,.064),Vector3(.061,.078,.047)],hide,0.,"Hide")
	_cloth(f,pouch,[Vector3(-.047,.115,.077),Vector3(-.028,.123,.087),Vector3(.034,.121,.082),Vector3(.067,.091,.06),Vector3(.074,.018,.018)],hide.lightened(.18),0.,"Hide")
	f.oval(pouch,0,-.034,.085,.058,.06,.029,piping)
