extends Node2D
## The same enamel emblems identify work sites in the field and on the map.
var skill: String

func _init(key: String) -> void:
	skill = key

func _draw() -> void:
	draw_set_transform(Vector2(3,-2),0,Vector2(1,.3))
	for radius in [27,21,16]:
		draw_circle(Vector2.ZERO,radius,Color("#20122435"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for strip in [[-7,14,"482832"],[-6,11,"85412a"],[-5,5,"b36837"],[-4,2,"e69850"]]:
		draw_rect(Rect2(strip[0],-43,strip[1],42),Color(strip[2]))
	for y in [-25,-8]:
		draw_rect(Rect2(-9,y,18,6),Color("#552f24"))
		draw_rect(Rect2(-8,y,16,4),Color("#c88330"))
		draw_rect(Rect2(-7,y,10,2),Color("#ffdf81"))
	draw_circle(Vector2(1,-45),27,Color("#532a21"),true,-1,true)
	draw_circle(Vector2(0,-47),26,Color("#bf6926"),true,-1,true)
	badge(self,Vector2(0,-49),skill,1.0)
	draw_arc(Vector2(0,-49),22.5,PI+.3,TAU-1.1,22,Color("#fffac7"),2,true)

static func badge(canvas: CanvasItem, at: Vector2, key: String, factor: float) -> void:
	canvas.draw_set_transform(at,0,Vector2.ONE*factor)
	for ring in [[25,"532b24"],[23.5,"ffdb7b"],[20,"935831"],[18.5,"12314a"],[17,"186164"]]:
		canvas.draw_circle(Vector2.ZERO,ring[0],Color(ring[1]),true,-1,true)
	match key.trim_suffix("_2"):
		"wool":
			canvas.draw_texture_rect(preload("res://scripts/painted.gd").icon("wool"),Rect2(-17,-17,34,34),false)
		"farming","rice":
			canvas.draw_line(Vector2(0,-4),Vector2(-3,-12),Color("#ebbb72"),3,true)
			_shape(canvas,[0,-7,4,-13,11,-13,7,-8],"abe452")
			for x in [-4,4]:
				canvas.draw_circle(Vector2(x,3),8.5,Color("#e5413a"),true,-1,true)
				canvas.draw_circle(Vector2(x,1),7,Color("#ff7650"),true,-1,true)
			canvas.draw_circle(Vector2(-6,-2),2.5,Color("#ffdf97"),true,-1,true)
		"fishing":
			_shape(canvas,[-14,0,-8,-6,-1,-8,9,-2,13,-7,13,7,9,2,-1,8,-8,6],"78d9f7")
			_shape(canvas,[-14,0,-1,3,9,0,-1,8,-8,6],"e2ffff")
			canvas.draw_circle(Vector2(-7,-2),2.2,Color("#102c48"),true,-1,true)
		"harvesting":
			for i in 5:
				canvas.draw_circle(Vector2.UP.rotated(i*TAU/5)*7,6,Color("#fdb7d3"),true,-1,true)
			canvas.draw_circle(Vector2.ZERO,5,Color("#e06c3a"),true,-1,true)
			canvas.draw_circle(Vector2.ZERO,4,Color("#fff27c"),true,-1,true)
		"hunting":
			for toe in [Vector2(-10,-3),Vector2(-4,-9),Vector2(4,-9),Vector2(10,-3)]:
				canvas.draw_circle(toe,3.5,Color("#ffdd92"),true,-1,true)
			for pad in [Vector2(-4,7),Vector2(4,7),Vector2(0,3)]:
				canvas.draw_circle(pad,5.5,Color("#ffd081"),true,-1,true)
		"mining":
			_shape(canvas,[-14,-3,-8,-9,8,-9,14,-3,0,13],"b08cff")
			_shape(canvas,[-14,-3,-8,-9,8,-9,14,-3],"f3baff")
			_shape(canvas,[-6,-3,6,-3,0,13],"8966e1")
			_shape(canvas,[-6,-3,0,-9,6,-3],"ffebff")
		"woodcutting":
			canvas.draw_rect(Rect2(-3,6,6,8),Color("#ffc982"))
			_shape(canvas,[0,-8,12,8,-12,8],"77c565")
			_shape(canvas,[0,-13,10,1,-10,1],"cced7b")
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func _shape(canvas: CanvasItem, coords: Array, color: String) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2): points.append(Vector2(coords[i],coords[i+1]))
	canvas.draw_colored_polygon(points,Color(color))
