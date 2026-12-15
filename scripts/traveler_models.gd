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

# Preserve the shared equipment sockets. Scale shoulders and head separately.
static func fit(body: Node3D, head: Node3D, kind: String, feminine: bool, id: String) -> void:
	var width:=1. if kind=="dwarf" else (.79 if kind=="elf" else .865)
	var depth:=1.01 if kind=="dwarf" else .92
	if feminine: width*=.87
	if id=="Teddy": width=1.13
	if id=="Kilroy": width=.96
	if id=="Ariel": width=.77
	if id=="Faye": width=.76
	var height:=.885 if kind=="dwarf" else (1.12 if kind=="elf" else 1.02)
	if id=="Teddy": height=.77
	body.scale=Vector3(width,height,depth)
	var breadth:=.967 if kind=="dwarf" else (.86 if kind=="elf" else .897)
	var length:=1.20 if kind=="dwarf" else 1.
	if id=="Kilroy": breadth=.896
	if id=="Teddy":
		length=1.34
		breadth=1.18
	if id=="Tarano":
		breadth=.84
		length=1.04
	head.scale=Vector3(breadth/width,length,breadth/depth)

# Remove ornamental surfaces on a copy, keeping the original sculpt and
# every other actor's materials independent. Hair shading uses its own dyes.
static var clean_heads:Dictionary={}
static func bare_head(head: Node3D, id: String) -> void:
	if id=="Rowan": return
	var part:=head.get_node("Head_Art") as MeshInstance3D
	if not clean_heads.has(id):
		var mesh:=ArrayMesh.new()
		for i in part.mesh.get_surface_count():
			var source:=part.mesh.surface_get_material(i)
			var tag:=source.resource_name
			if tag in ["Gold","Gilt","Antique","Jade","Brass","Trim","Honey"]: continue
			if tag.begins_with("Pigment_") and tag!="Pigment_713029": continue
			var arrays:=part.mesh.surface_get_arrays(i)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			for v in points.size():
				var point:=points[v]
				if tag in ["Pigment_713029","SkinLip"]:
					var curve:=clampf(absf(point.x)/.065,0.,1.)
					var stern:=id in ["Kilroy","Kale","Tobi","Teddy","Elias","Rose","Ariel"]
					point.y-=(.024 if stern else .014)*curve
					point.z+=.006*curve
				elif tag.begins_with("Hair"):
					# Character-specific fall, volume and parting in head space.
					var fall:=1.-smoothstep(.02,.51,point.y)
					var fringe:=smoothstep(.18,.36,point.z)
					match id:
						"Faith":
							point.x*=1.+.21*fall
							point.y-=.13*fall
						"Rose","Elias":
							point.y-=.19*fall*(1.-fringe)
						"Faye":
							point.y+=.115*smoothstep(.44,.67,absf(point.x))
						"Lucee":
							point.x*=1.+.13*fall
							point.y-=.10*fall
						"Tarano":
							point.y-=.14*fall
						"Kilroy":
							point.y+=.105*fringe*fall
							point.x*=.88
						"Ariel":
							point.y-=.17*fall
						"Kale","Teddy","Tobi":
							point.x*=.94 if id=="Kale" else 1.
							point.y+=.065*fall*fringe
							if id=="Teddy": point.y-=.075*smoothstep(.52,.79,point.y)
				else:
					# A tapered chin on the elves and a fuller cheek on Teddy.
					var jaw:=1.-smoothstep(.015,.19,point.y)
					if id in ["Elias","Tarano","Lucee","Hazel"]:
						point.x*=1.-jaw*.19
						point.y-=.042*jaw
					elif id=="Teddy": point.x*=1.+jaw*.065
				points[v]=point
			arrays[Mesh.ARRAY_VERTEX]=points
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(mesh.get_surface_count()-1,source)
		clean_heads[id]=mesh
	part.mesh=clean_heads[id]

# Fitted elliptical sections. Each course is height, half-width, half-depth.
# The mesh is reusable between independent saved characters.
static var forms:Dictionary={}
static func _cloth(f, pivot: Node3D, rows: Array, tint: Color, pleat:=0.) -> MeshInstance3D:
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
	art.set_surface_override_material(0,f._brush(tint,.85,"Linen"))
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(art)
	return art

static func _lock(f, root:Node3D, start:Vector3, tip:Vector3, width:float, color:Color) -> void:
	var length:=start.distance_to(tip)
	var tuft:=_cloth(f,root,[
		Vector3(-length,.006,.006),Vector3(-length*.68,width*.5,width*.43),
		Vector3(-length*.22,width,width*.81),Vector3(0,width*.8,width*.68)
	],color)
	tuft.position=start
	tuft.quaternion=Quaternion(Vector3.DOWN,start.direction_to(tip))
	tuft.set_surface_override_material(0,f._brush(color,.8,"Hair"))

static func _hairline(f, id:String, hair:Color) -> void:
	var root:Node3D=f.head
	match id:
		"Tobi","Teddy","Kale":
			var wild:=id=="Teddy"
			var count:=14 if wild else 9
			for j in count:
				var a:float=TAU*(j+.18)/count
				var fringe:=maxf(0.,cos(a))
				var origin:=Vector3(.245*sin(a),.557,.243*cos(a))
				var reach:=.594 if wild else (.60 if id=="Tobi" else .529)
				var y:=.43+.209*sin(j*4.3)-.15*fringe
				if id=="Kale": y+=.14
				var end:=Vector3(reach*sin(a)-.127*fringe,y,.534*cos(a))
				_lock(f,root,origin,end,.138,hair.lightened(.035) if j%2 else hair)
			for j in 5:
				var x:=float(j-2)*.139
				var tip:=Vector3(x+.09*cos(j*4.3),.29+.086*cos(j*2.8),.448-.12*absf(x))
				if id=="Kale": tip.y+=.122
				if wild: tip.y-=.077
				_lock(f,root,Vector3(x,.638,.277),tip,.116,hair)
			if not wild:
				for j in 4:
					var x:=float(j)*.15-.23
					var tip:=Vector3(x-.21,.81+.105*sin(j*1.9),.107)
					if id=="Kale": tip.x+=.32
					_lock(f,root,Vector3(x,.562,.043),tip,.13,hair)
		"Tarano":
			_lock(f,root,Vector3(-.12,.59,.31),Vector3(-.259,-.188,.399),.124,hair)
			_lock(f,root,Vector3(-.245,.586,.231),Vector3(-.32,.077,.308),.111,hair.darkened(.11))
		"Elias","Ariel","Kilroy":
			for sign_x in [-1.,1.]:
				var low:=.019 if id=="Kilroy" else (-.039 if id=="Ariel" else -.077)
				_lock(f,root,Vector3(sign_x*.284,.495,.18),Vector3(sign_x*.312,low,.289),.097,hair)
		"Lucee":
			for sign_x in [-1.,1.]:
				for j in 3:
					var x:float=sign_x*(.376+.05*sin(j*1.72))
					f.oval(root,x,.36-.155*j,-.157,.34,.36,.38,hair)
					_lock(f,root,Vector3(x,.298-.136*j,-.052),Vector3(x*.86,.099-.15*j,.068),.116,hair)
		"Hazel":
			for j in 4:
				_lock(f,root,Vector3(-.258+j*.15,.58,.295),Vector3(-.196+j*.137,.297+.047*cos(j*3.),.398),.087,hair)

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
	if id in ["Kale","Kilroy","Tarano"]: fabric=Color("332d2b")
	if id in ["Teddy","Faye","Faith","Ariel"]: boots=Color("322727")
	if id=="Faye": fabric=white
	if id=="Faith": fabric=cocoa
	if id!="Rowan":
		var iris:=f.eyes.get_node("Eyes_Art") as MeshInstance3D
		var hazel:=Color("936236") if id in ["Kilroy","Tobi","Faye","Ariel"] else Color("69493b")
		if id in ["Tobi","Kilroy","Elias","Kale","Teddy","Hazel","Rose","Tarano"]:
			iris.scale.y=.76 if id in ["Kilroy","Elias","Hazel"] else .875
			for side in [-1.,1.]:
				var brow:=hair.darkened(.47)
				var arch:=.332 if id in ["Kilroy","Kale","Tobi"] else .309
				f.stripe(f.head,Vector3(side*.058,.276,.361),Vector3(side*.202,arch,.314),.024,brow)
		if iris.mesh.get_surface_count()>=4:
			iris.set_surface_override_material(2,f._brush(hazel.darkened(.46),.4))
			iris.set_surface_override_material(3,f._brush(hazel,.33))
		if not gear.has("head"): _hairline(f,id,hair)
	if f.kind=="elf":
		for side in [-1.,1.]:
			var ear:MeshInstance3D=f.taper(f.head,Vector3(side*.466,.31,.006),Vector3(.16,.49,.157),.016,.65,skin,14)
			ear.rotation.z=-side*.75
			f.oval(f.head,.462*side,.29,.065,.079,.289,.048,skin.darkened(.19)).rotation.z=-side*.75
	# The new base clothes have no plated trims, pouches or accessories.
	if plain:
		f.chest.get_node("Shirt/Shirt_Art").hide()
		var length:=.112 if id in ["Ariel","Faith","Lucee","Hazel","Teddy"] else .208
		var hip:=.411 if id in ["Rose","Teddy"] else .381
		if id=="Ariel": length=.014
		_cloth(f,f.chest,[Vector3(-length,hip,.308 if id=="Rose" else .271),Vector3(.027,.326,.245),
			Vector3(.142,.281 if short_legs else .315,.225),
			Vector3(.317,.351,.259),Vector3(.419,.337,.228),
			Vector3(.484,.183,.162),Vector3(.49,.133,.128)],linen)
		if id in ["Tobi","Teddy","Ariel"]:
			for y in [.387,.331]:
				for x in [-1.,1.]:
					f.stripe(f.chest,Vector3(-x*.046,y-.032,.258),Vector3(x*.046,y+.023,.241),.013,cocoa)
		if id in ["Kilroy","Kale","Rose","Faye"]:
			for side in [-1.,1.]:
				f.stripe(f.chest,Vector3(side*.081,.449,.214),Vector3(0,.343,.26),.036,skin)
		if skirt:
			var k:=.352 if id=="Faith" else (.39 if id=="Lucee" else .465)
			var r:=.524 if id in ["Faith","Lucee","Faye"] else .461
			var shade:=cocoa if id=="Faith" else linen
			_cloth(f,f.chest,[Vector3(-k,r,.385),Vector3(-k+.04,r-.006,.38),
				Vector3(-k*.33,.408,.296),Vector3(.028,.359,.262)],shade,.064 if id=="Faith" else (.029 if id=="Lucee" else .008))
		if id in ["Tarano","Faith","Ariel"]:
			_cloth(f,f.chest,[Vector3(-.043,.38,.282),Vector3(.027,.36,.266)],fabric)
		# Dyed thread stays narrow enough to read as a fabric seam.
		_cloth(f,f.chest,[Vector3(.458,.255,.206),Vector3(.469,.230,.196)],linen.lerp(dye,.23))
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
			if not bare_arms:
				var short_sleeve:=id in ["Hazel","Lucee"]
				var stop:=.194 if short_sleeve else .335
				_cloth(f,upper,[Vector3(-stop,.127,.135),Vector3(-stop*.61,.153,.15),
					Vector3(-.007,.144,.155),Vector3(.066,.12,.125),Vector3(.102,.081,.087),Vector3(.119,.002,.002)],sleeves)
				if short_sleeve: f.oval(upper,0,-.061,0,.322,.335,.334,sleeves)
				elif not gear.has("hands"):
					var rolled:=id in ["Kilroy","Tarano","Hazel"]
					var end:=.073 if rolled else .32
					var cuff:=.199 if id in ["Faith","Elias","Lucee"] else .127
					if id in ["Ariel","Faye"]: f.oval(lower,0,-.128,0,.342,.41,.342,sleeves)
					_cloth(f,lower,[Vector3(-end,cuff,.97*cuff),Vector3(-end*.7,cuff*.97,cuff),Vector3(.055,.125,.137)],sleeves)
					if rolled: f.taper(lower,Vector3(0,-.057,0),Vector3(.292,.077,.29),.49,.51,sleeves.lightened(.18))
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
			var size:=.38 if id=="Teddy" else (.269 if short_legs else .31)
			f.oval(foot,0,-.035,.093,size,.204,.468,boots)
			f.oval(foot,0,-.109,.093,size+.006,.064,.476,boots.darkened(.4))
			if tall or id=="Faye":
				_cloth(f,shin,[Vector3(rim-.063,width+.017,.16),Vector3(rim,width+.03,.172)],boots.lightened(.14))
