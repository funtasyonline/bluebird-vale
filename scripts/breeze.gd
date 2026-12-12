extends Node2D
## Loose blossoms drift over the lane. Coordinates follow the camera so the
## density over the world stays low on wide monitors.
var age := 0.0

func _ready() -> void:
	z_index = 2

func _process(dt: float) -> void:
	age += dt
	queue_redraw()

func _draw() -> void:
	var view := get_viewport_rect().size
	var top_left := get_global_transform_with_canvas().affine_inverse()*Vector2.ZERO
	for i in 21:
		var seed_angle := i * 17.07
		var t := age * (0.86+0.21*sin(seed_angle))
		var x := 1327*i+32*t+39*sin(t*0.83+seed_angle)
		var y := 827*i+15*t+8*cos(t*1.56+seed_angle)
		var spot := top_left+Vector2(fposmod(x,view.x+20)-10,fposmod(y,view.y+20)-10)
		var angle := sin(t*3.7+seed_angle)
		draw_set_transform(spot,angle,Vector2(1.0,0.24+0.45*absf(angle)))
		draw_circle(Vector2.ZERO,2.8,Color(1,0.79+0.09*cos(seed_angle),0.8,0.74),true,-1,true)
