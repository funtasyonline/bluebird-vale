extends Node2D
## A ring of standing stones surrounds the crystal. The light stays inside
## the rim so it never obscures the adjacent trail or the traveler.
const STONES=preload("res://assets/gion/sanctuaries.png")
var phase:=0.

func _ready() -> void:
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
	var camera:=get_viewport().get_camera_2d()
	if camera and position.distance_to(camera.get_screen_center_position())>1200: return
	phase+=delta
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0,-3),0,Vector2(1,.32))
	for i in 8: draw_circle(Vector2.ZERO,78+i*3,Color("2313370e"))
	draw_set_transform(Vector2(-104,-136),0,Vector2.ONE*.32)
	draw_texture_rect_region(STONES,Rect2(0,0,650,432),Rect2(657,610,650,432))
	draw_texture_rect_region(STONES,Rect2(32,432,618,101),Rect2(689,1042,618,101))
	draw_set_transform(Vector2.ZERO)
	var glow:=.5+.5*sin(phase*2.2)
	for i in 9:
		draw_circle(Vector2(0,-89),12.+i*2,Color(.38,1,.94,.014+.025*glow))
	for i in 11:
		var t:=fmod(phase*.34+i/11.,1.)
		var p:=Vector2(24.*sin(i*4.1+phase*1.3),-48-t*89.)
		draw_circle(p,1.35,Color(.84,1,.96,sin(t*PI)),true,-1,true)
