extends Node2D
const Plan = preload("res://scripts/grasslands.gd")
const Shrub = preload("res://scripts/gion_prop.gd")
static var terrain := {}
var region: String

func _init(area) -> void:
	region=area.id
	z_index=-4
	var land:=Polygon2D.new()
	var b:Vector2=area.bounds
	land.polygon=PackedVector2Array([Vector2.ZERO,Vector2(b.x,0),b,Vector2(0,b.y)])
	land.material=surface(region)
	add_child(land)
	var accents:=Node2D.new()
	accents.draw.connect(_accents.bind(accents))
	add_child(accents)
	var rng:=RandomNumberGenerator.new()
	rng.seed=80123
	if region in ["south","west"]:
		for rect in (Plan.FARMS if region=="south" else Plan.WEST_FARMS):
			for x in range(2,int(rect.size.x)-2,5):
				for y in range(5,int(rect.size.y)-3,6):
					var at:Vector2=rect.position+Vector2(x,y)
					if at.x>535 and at.x<575: continue
					if at.x<68 and at.y<93 or absf(at.x-83)<8: continue
					if region=="west" and (absf(at.x-105)<9 or absf(at.x-372)<9): continue
					at.y+=fposmod(-x*.17,4.)-2.
					at*=Plan.UNIT
					if Plan.mask(region).get_pixelv(Vector2i(at*2./Plan.UNIT))!=Color.BLUE: continue
					var flowers:bool=region=="west" and rect.position.x<200
					var plant:=Shrub.new("daisy" if flowers else "hedge",at,rng.randi_range(34,45),rng.randf()>.5)
					plant.modulate=Color(1.33,1.09,.67) if region=="west" and not flowers else Color(1.01,1.04,.96)
					add_child(plant)

static func surface(id: String) -> ShaderMaterial:
	if id not in terrain:
		var texture:=Plan.mask(id).duplicate() as Image
		texture.generate_mipmaps()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://assets/gion/grasslands.gdshader")
		mat.set_shader_parameter("terrain",ImageTexture.create_from_image(texture))
		mat.set_shader_parameter("tiles",preload("res://assets/vale/surfaces.png"))
		mat.set_shader_parameter("north",id=="north")
		mat.set_shader_parameter("valley",id=="valley")
		mat.set_shader_parameter("west",id=="west")
		mat.set_shader_parameter("bounds",Plan.SIZE[id]*Plan.UNIT)
		terrain[id]=mat
	return terrain[id]

func _accents(n: Node2D) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=3436
	for polygon in Plan.ponds(region):
		var water:=Plan.vertices(polygon)
		var limit:=Rect2(water[0],Vector2.ZERO)
		for v in water: limit=limit.expand(v)
		for i in (342 if region=="north" else 56):
			var p:=limit.position+Vector2(rng.randf(),rng.randf())*limit.size
			if not Geometry2D.is_point_in_polygon(p,water): continue
			n.draw_set_transform(p,0,Vector2(1,.57))
			var r:=rng.randf_range(6.,17.)
			n.draw_circle(Vector2(1,4),r,Color("195265ae"))
			n.draw_circle(Vector2.ZERO,r,Color("59a565"))
			n.draw_arc(Vector2.ZERO,r,-2.8,-.46,14,Color("d7e67a"),1.5,true)
			if i%3==0:
				for j in 7:
					n.draw_circle(Vector2.from_angle(j*TAU/7.)*6,4.3,Color("ffe0e1"),true,-1,true)
				n.draw_circle(Vector2.ZERO,4,Color("fff191"))
	for road in Plan.ROADS[region]:
		var line:=Plan.vertices(road,1)
		for i in range(1,line.size()):
			var segment:=line[i]-line[i-1]
			var side:=segment.normalized().orthogonal()
			for j in floori(segment.length()/89.):
				var off:=side*rng.randf_range(road[0]-.7,road[0]+2)*Plan.UNIT
				var p:=line[i-1]+segment*rng.randf()+(off if rng.randf()<.5 else -off)
				n.draw_set_transform(p,rng.randf_range(-.35,.35),Vector2(1,.58))
				var r:=rng.randf_range(2.5,7.)
				n.draw_circle(Vector2(0,1),r,Color("583a2350"))
				n.draw_circle(Vector2(0,-1),r*.9,Color("e7d58f8d"))
				n.draw_arc(Vector2(0,-1),r*.86,-2.76,-.92,7,Color("fff0bca3"),1.3,true)
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
