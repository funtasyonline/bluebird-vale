extends Node2D
const Plan = preload("res://scripts/gion.gd")
const Prop = preload("res://scripts/props.gd")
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
		mask = ImageTexture.create_from_image(im)
	mat.set_shader_parameter("routes",mask)
	mat.set_shader_parameter("wilds",Plan.wild_overlay)
	mat.set_shader_parameter("unit",Plan.UNIT)
	mat.set_shader_parameter("field",Vector4(Plan.ORCHARD.position.x,Plan.ORCHARD.position.y,Plan.ORCHARD.size.x,Plan.ORCHARD.size.y))
	land.material=mat
	add_child(land)
	for y in range(int(Plan.ORCHARD.position.y)+3,int(Plan.ORCHARD.end.y),4):
		for x in range(int(Plan.ORCHARD.position.x)+1,int(Plan.ORCHARD.end.x),3):
			var plant := Prop.new("bush",Vector2(x,y)*Plan.UNIT,36)
			plant.modulate=Color(1.2,1.07,.75)
			add_child(plant)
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
