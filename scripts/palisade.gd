extends Node2D
## Fence bays share their ground contact line with the navigation blocks.
const IRON = preload("res://assets/gion/whorls.png")
var span: Vector2

func _init(at: Vector2, run: Vector2) -> void:
	position=at
	span=run

func _draw() -> void:
	var top:=Vector2.UP
	var post:=Vector2.ZERO
	draw_line(post,span,Color("492e2355"),12,true)
	draw_line(post+Vector2(3,0),span+Vector2(3,0),Color("44231e36"),17,true)
	if span.y==0:
		# Center the two outer posts on the ends of the bay, so adjoining
		# curls share a post and stop at the actual gate edge.
		var w := absf(span.x)/302.
		draw_texture_rect_region(IRON,Rect2(minf(span.x,0.)-23*w,-168*w,346*w,180*w),Rect2(34,530,346,180))
		return
	for side in [-1,1]:
		var off:=Vector2(side*4,0)
		draw_line(off,span+off,Color("382d45"),6)
		draw_line(off+Vector2.LEFT,span+off+Vector2.LEFT,Color("afaab8"),3)
	draw_line(post,Vector2(0,-32),Color("413847"),10)
	draw_line(Vector2(-1,0),Vector2(-1,-32),Color("aaa4b7"),4)
	draw_circle(Vector2(0,-32),6,Color("774523"),true,-1,true)
	draw_circle(Vector2(0,-33),4.8,Color("e8ac38"),true,-1,true)
	draw_circle(Vector2(-1,-34),2.4,Color("fff4bd"),true,-1,true)
