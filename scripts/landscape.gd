extends Node2D
const Areas = preload("res://scripts/areas.gd")
const Prop = preload("res://scripts/props.gd")
const WALL = preload("res://assets/vale/walls.png")
var area: Areas

func _init(data: Areas):
	area = data
	z_index = -4
	var terrain := Polygon2D.new()
	var b := area.bounds
	terrain.polygon = area.floor_outline if area.id != "village" else PackedVector2Array([Vector2.ZERO,Vector2(b.x,0),b,Vector2(0,b.y)])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/vale/ground.gdshader")
	mat.set_shader_parameter("samples",preload("res://assets/vale/surfaces.png"))
	mat.set_shader_parameter("area",["town","dungeon","village"].find(area.id))
	terrain.material = mat
	terrain.z_index = -1
	add_child(terrain)
	if area.id == "village":
		var bridge := Prop.new("bridge",Vector2(2568,1008),395)
		bridge.sprite.scale.y *= 1.09
		add_child(bridge)

func _draw() -> void:
	if area.id == "village":
		_meadow()
		return
	var outline := area.floor_outline
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		if b.x > a.x:
			var offset := Vector2.UP*115
			var r := maxf(0.24, a.distance_to(b)/367)
			draw_polygon(PackedVector2Array([a+offset,b+offset,b,a]), PackedColorArray([Color("#eadce4")]),PackedVector2Array([Vector2.ZERO,Vector2(r,0),Vector2(r,1),Vector2(0,1)]),WALL)
			for j in 6: draw_line(a+Vector2.DOWN*j*2,b+Vector2.DOWN*j*2,Color(0.1,0.03,0.12,0.16-j*0.025),4)
		else:
			var sections := ceili(a.distance_to(b)/85)
			for j in sections:
				var p := a.lerp(b,float(j)/sections)
				draw_texture_rect_region(WALL,Rect2(p-Vector2(7,0),Vector2(14,91)),Rect2(25,6,80,693),Color("#675467"))
				draw_circle(p,11,Color("#392435"))
				draw_circle(p,8,Color("#b88a68"))
				draw_circle(p,5,Color("#694051"))
			for line in [[6,19,"24182b"],[2,17,"482937"],[0,14,"885355"],[-2,9,"ae7764"],[-4,2,"ecc59a"]]:
				var off := Vector2(0,line[0])
				draw_line(a+off,b+off,Color(line[2]),line[1],true)
	if area.id == "town":
		for x in [692,844]:
			draw_line(Vector2(x,714),Vector2(x,789),Color("#d1ad76"),2)
			for y in range(720,785,10): draw_circle(Vector2(x,y),2,Color("#ffdd94"))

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
