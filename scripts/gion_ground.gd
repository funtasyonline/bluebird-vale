extends Node2D
const Plan = preload("res://scripts/gion.gd")
const Prop = preload("res://scripts/gion_prop.gd")
const RATIO := 2.0
static var mask: ImageTexture

func _init(area):
	z_index = -4
	var land := Polygon2D.new()
	var b: Vector2 = area.bounds
	land.polygon=PackedVector2Array([Vector2.ZERO,Vector2(b.x,0),b,Vector2(0,b.y)])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/gion/grass.gdshader")
	mat.set_shader_parameter("tiles",preload("res://assets/vale/surfaces.png"))
	if mask==null:
		var size := int(Plan.MAP_SIZE * RATIO)
		var im := Image.create(size,size,false,Image.FORMAT_RGB8)
		Plan.paint_roads(im,RATIO,Color.RED)
		var shore := Plan.vertices(Plan.SHORE)
		for x in range(590,760):
			for y in range(660,770):
				if Geometry2D.is_point_in_polygon(Vector2(x,y)*Plan.UNIT/RATIO,shore):
					im.set_pixel(x,y,Color.GREEN)
		# Narrow northern stream. Its banks meet the same sill as the steppe bridge.
		for x in range(776,size):
			var y0:=roundi(22.+.38*(x-864))
			for y in range(maxi(0,y0-13),maxi(0,y0+14)):
				im.set_pixel(x,y,Color.GREEN)
		mask = ImageTexture.create_from_image(im)
	mat.set_shader_parameter("routes",mask)
	mat.set_shader_parameter("wilds",Plan.wild_overlay)
	mat.set_shader_parameter("unit",Plan.UNIT)
	mat.set_shader_parameter("field",Vector4(Plan.ORCHARD.position.x,Plan.ORCHARD.position.y,Plan.ORCHARD.size.x,Plan.ORCHARD.size.y))
	land.material=mat
	add_child(land)
	for y in range(int(Plan.ORCHARD.position.y)+3,int(Plan.ORCHARD.end.y),4):
		for x in range(int(Plan.ORCHARD.position.x)+2,int(Plan.ORCHARD.end.x)-1,3):
			if Plan.on_road(Vector2(x,y),1.6): continue
			var plant := Prop.new("hedge",Vector2(x,y)*Plan.UNIT,30 + (x * 7 + y) % 8, x % 2 == 0)
			plant.modulate=Color(1.03,1.02,.8)
			add_child(plant)
	var approach:=Node2D.new()
	approach.position=Vector2(432,16)*Plan.UNIT
	add_child(approach)
	approach.draw.connect(_crossing.bind(approach))
	var square:=Node2D.new()
	square.position=Plan.FOUNTAIN*Plan.UNIT
	add_child(square)
	preload("res://scripts/gion_square.gd").glaze(square,.153)
	preload("res://scripts/gion_square.gd").glaze(approach,.18)
	square.draw.connect(preload("res://scripts/gion_square.gd").plaza.bind(square))
	var detail := Node2D.new()
	add_child(detail)
	detail.draw.connect(_lilies.bind(detail))

func _lilies(node: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=3286
	var shore := Plan.vertices(Plan.SHORE)
	for i in 125:
		var p := Vector2(rng.randf_range(300,374),rng.randf_range(336,379))*Plan.UNIT
		if not Geometry2D.is_point_in_polygon(p,shore) or p.distance_to(Vector2(340,360)*Plan.UNIT)<229: continue
		node.draw_set_transform(p,0,Vector2(1,.58))
		var r := rng.randf_range(7,18)
		node.draw_circle(Vector2(1,4),r,Color("#154d62a9"))
		node.draw_circle(Vector2.ZERO,r,Color("#519858"))
		node.draw_arc(Vector2.ZERO,r,-2.8,-.46,14,Color("#c7da69"),2,true)
		if i%3==0:
			for side in 6:
				node.draw_circle(Vector2.from_angle(side*PI/3)*6,5,Color("#fdb9d1"))
			node.draw_circle(Vector2.ZERO,4,Color("#fff49a"))
	node.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _crossing(n:Node2D) -> void:
	# The deck extends into the next region. The bright star marks its threshold.
	n.draw_set_transform(Vector2(0,12),.18,Vector2.ONE)
	for side in [-1,1]:
		n.draw_line(Vector2(side*67,-264),Vector2(side*67,33),Color("3025308c"),18)
	for i in 18:
		var y:=25.-i*17
		n.draw_rect(Rect2(-68,y,136,17),Color("583935"))
		n.draw_rect(Rect2(-67,y,134,15),[Color("bd7e47"),Color("b77440"),Color("c88a53")][i%3])
		n.draw_line(Vector2(-64,y+2),Vector2(64,y+2),Color("efba70"),1.8,true)
		for side in [-1,1]:
			n.draw_line(Vector2(9*side,y+9),Vector2(45*side,y+8),Color("9a50396e"),1.2,true)
			n.draw_circle(Vector2(53*side,y+7),2.7,Color("693f32"))
	for side in [-1,1]:
		n.draw_line(Vector2(side*67,-15),Vector2(side*67,-265),Color("6e402e"),6)
		for j in 4:
			var at:=Vector2(side*67,25-j*76)
			n.draw_line(at,at-Vector2(0,47),Color("543841"),15)
			n.draw_line(at,at-Vector2(0,47),Color("a5673c"),10)
			n.draw_line(at-Vector2(3,0),at-Vector2(3,47),Color("e6ac64"),2)
			for r in [11,8,5]:
				n.draw_circle(at-Vector2(0,48),r,[Color("523441"),Color("d88f36"),Color("ffec9c")][(11-r)/3])
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for r in [30.,25.,17.]:
		var points:=PackedVector2Array()
		for j in 10:
			points.append(Vector2(0,-42)+Vector2.from_angle((j*2-5)*PI/10.)*r*(1. if j%2==0 else .49))
		n.draw_colored_polygon(points,Color("874721") if r==30. else Color("ffc327") if r==25. else Color("fff8a5"))
