extends Node2D
## Fence bays share their ground contact line with the navigation blocks.
var span: Vector2

func _init(at: Vector2, run: Vector2) -> void:
	position=at
	span=run

func _draw() -> void:
	var top:=Vector2.UP
	var post:=Vector2.ZERO
	draw_line(post,span,Color("492e2355"),12,true)
	draw_line(post+Vector2(3,0),span+Vector2(3,0),Color("44231e36"),17,true)
	if span.y!=0:
		for side in [-1,1]:
			var off:=Vector2(side*3,0)
			draw_line(off,span+off,Color("513127"),7)
			draw_line(off+Vector2(-1,0),span+off+Vector2(-1,0),Color("b77b43"),3)
		draw_line(post,span,Color("e7aa60"),3)
	else:
		for u in [10,26]:
			var v:=Vector2(0,-u)
			draw_line(v,span+v,Color("543122"),10)
			draw_line(v,span+v,Color("ac6f39"),7)
			draw_line(v+top*3,span+v+top*3,Color("e9b775"),2)
			draw_line(v+span*.3,v+span*.63+Vector2.DOWN,Color("895126"),1.3,true)
	draw_rect(Rect2(-7,-37,14,39),Color("4b3026"))
	draw_rect(Rect2(-5,-35,10,35),Color("92512b"))
	draw_rect(Rect2(-5,-35,6,34),Color("bf7c44"))
	draw_rect(Rect2(-5,-35,2,31),Color("e0a563"))
	for y in [-26,-10]:
		draw_circle(Vector2(-1,y),2.6,Color("523322"))
		draw_circle(Vector2(-1,y-1),1.5,Color("ffce79"))
	draw_rect(Rect2(-9,-40,18,8),Color("603820"))
	draw_rect(Rect2(-8,-40,16,5),Color("ebb364"))
	draw_rect(Rect2(-6,-39,11,2),Color("fdd58c"))
