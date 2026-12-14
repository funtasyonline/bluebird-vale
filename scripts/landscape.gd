extends Node2D
const Areas = preload("res://scripts/areas.gd")
const Prop = preload("res://scripts/props.gd")
const WALL = preload("res://assets/vale/stonework.webp")
var area: Areas

func _init(data: Areas):
	area = data
	z_index = -4
	var terrain := Polygon2D.new()
	var b := area.bounds
	terrain.polygon = area.floor_outline if area.style!="meadow" else PackedVector2Array([Vector2.ZERO,Vector2(b.x,0),b,Vector2(0,b.y)])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/vale/ground.gdshader")
	mat.set_shader_parameter("samples",preload("res://assets/vale/surfaces.png"))
	mat.set_shader_parameter("area",["hall","dungeon","meadow"].find(area.style))
	if area.id.begins_with("map_"):
		mat.set_shader_parameter("custom_bounds",b)
		mat.set_shader_parameter("inset",float(Areas.CustomMaps.INSET))
	if area.id in Areas.Rooms.ROOMS:
		mat.set_shader_parameter("rug_tint",Color(Areas.Rooms.ROOMS[area.id][4]))
	if area.style!="meadow":
		var lamps := PackedVector2Array()
		for prop in area.scenery:
			if prop.kind == "lamp" and lamps.size() < 6:
				lamps.append(prop.pos)
		mat.set_shader_parameter("lamp_count",lamps.size())
		lamps.resize(6)
		mat.set_shader_parameter("lanterns",lamps)
		mat.set_shader_parameter("masonry",WALL)
	terrain.material = mat
	terrain.z_index = -1
	add_child(terrain)
	if area.id == "village":
		var bridge := Prop.new("bridge",Vector2(2568,1008),395)
		bridge.sprite.scale.y *= 1.09
		add_child(bridge)

func _draw() -> void:
	if area.style=="meadow":
		if area.id=="village": _meadow()
		return
	var outline := area.floor_outline
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		if b.x > a.x:
			_wall(a, b)
		else:
			_cutaway(a, b)

# The tile atlas has two wall elevations below the corresponding paving.
# Map each section separately so diagonal walls follow the walkable floor.
func _wall(a: Vector2, b: Vector2) -> void:
	var hall := area.style!="dungeon"
	var left := 0.005 if hall else 0.505
	var height := Vector2.UP * (151 if hall else 121)
	var uv := PackedVector2Array([Vector2(left,.505),Vector2(left+.49,.505),Vector2(left+.49,.995),Vector2(left,.995)])
	var sections := maxi(1, roundi(a.distance_to(b) / (204 if hall else 163)))
	for j in sections:
		var p := a.lerp(b,float(j)/sections)
		var q := a.lerp(b,float(j+1)/sections)
		draw_polygon(PackedVector2Array([p+height,q+height,q,p]),PackedColorArray([Color.WHITE]),uv,WALL)
	for j in 12:
		var off := Vector2.DOWN * j*2
		draw_line(a+off,b+off,Color(.09,.03,.12,.30*(1.-j/12.)),2.3)

func _cutaway(a: Vector2, b: Vector2) -> void:
	# A shallow stone lip and a receding foundation instead of floating rails.
	var hall := area.style!="dungeon"
	var outward := (b-a).normalized().orthogonal()
	var drop := Vector2.DOWN * 67
	var left := .006 if hall else .506
	var top := .585 if hall else .512
	var sections := maxi(1, roundi(a.distance_to(b)/116.0))
	var uv := PackedVector2Array([Vector2(left,top),Vector2(left+.488,top),Vector2(left+.488,.987),Vector2(left,.987)])
	var dark := Color("#978075") if hall else Color("#85879d")
	var fade := PackedColorArray([dark,dark,Color("#100b19"),Color("#100b19")])
	if a.x > b.x:
		for j in sections:
			var p := a.lerp(b,float(j)/sections)
			var q := a.lerp(b,float(j+1)/sections)
			draw_polygon(PackedVector2Array([p,q,q+drop,p+drop]),fade,uv,WALL)
	var count := ceili(a.distance_to(b)/39)
	for i in count:
		var p := a.lerp(b,float(i)/count)
		var q := a.lerp(b,float(i+1)/count)
		var color := Color("#c19764") if hall else Color("#535167")
		color = color.lightened(0.048 * ((i*17)%4))
		draw_line(p,q,Color("#211924"),17,true)
		draw_line(p,q,color.darkened(.43),15,true)
		var bevel := outward*2
		draw_line(p-bevel,q-bevel,color,11,true)
		draw_line(p-bevel*3,q-bevel*3,color.lightened(.36),2,true)
		draw_line(p-outward*7,p+outward*7,color.darkened(.58),1.8,true)

func _meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=591
	for i in 950:
		var pos := Areas.MEADOW.position+Vector2(rng.randf(),rng.randf())*Areas.MEADOW.size
		for j in 3:
			draw_line(pos, pos+Vector2(rng.randf_range(-6,6),-rng.randf_range(4,11)),Color(0.24,0.38,0.14,0.58),1.45,true)
		if i%4==0:
			draw_circle(pos-Vector2(0,7),2,Color("#f8cf53"))
	for i in 23:
		var p := Areas.POND.get_center()+Vector2(rng.randf_range(-118,118),rng.randf_range(-55,55))
		draw_set_transform(p,0,Vector2(1,0.5))
		draw_circle(Vector2.ZERO,9,Color("#639443"))
		if i%3==0: draw_circle(Vector2(3,-2),5,Color("#ffc7d9"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
