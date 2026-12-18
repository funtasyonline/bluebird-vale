extends Node2D
# Broken stone platform with a floating shard and four fallen columns.
var phase := 0.
func _process(delta: float) -> void:
	if position.distance_to(get_viewport().get_camera_2d().get_screen_center_position())>1200: return
	phase+=delta
	queue_redraw()

func _block(points: Array,c: String) -> void:
	var shape := PackedVector2Array(points)
	draw_colored_polygon(shape,Color(c))
	shape.append(shape[0])
	draw_polyline(shape,Color("48435b"),1.8,true)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,.39))
	draw_circle(Vector2.ZERO,97,Color("2a273754"))
	for i in 16:
		var a:=TAU*i/16.
		var p:=Vector2.from_angle(a)
		var q:=Vector2.from_angle(a+.36)
		var r := 96. if i%5 else 87.
		_block([p*64,p*r,q*r,q*64],["b5b9ae","9daea9","d0c9b8"][i%3])
		draw_line(p*66,q*66,Color("fff0bc"),3,true)
	draw_arc(Vector2.ZERO,57,0,TAU,80,Color("78fff1"),4,true)
	for i in 9:
		var v := Vector2.from_angle(i*TAU/9+phase*.33)*48
		draw_circle(v,3,Color("baffe9"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for pair in [[-72,-17,58],[67,-18,39],[89,10,21],[-81,13,16],[0,4,30]]:
		var h: int=pair[2]
		draw_set_transform(Vector2(pair[0],pair[1]),0,Vector2(2.5 if pair[0]==0 else 1.,1.))
		_block([Vector2(-12,1),Vector2(-11,-h),Vector2(6,-h+4),Vector2(6,6)],"a8a7a5")
		_block([Vector2(6,6),Vector2(6,-h+4),Vector2(13,-h),Vector2(14,0)],"666779")
		_block([Vector2(-11,-h),Vector2(-2,-h-5),Vector2(13,-h),Vector2(6,-h+4)],"e4d7bb")
		draw_line(Vector2(-9,-h+4),Vector2(4,-h+8),Color("dbb270"),3,true)
	draw_set_transform(Vector2(0,-38+sin(phase*2)*3),0,Vector2.ONE)
	var tip := Vector2(0,-141)
	_block([tip,Vector2(-20,-105),Vector2(-27,-5),Vector2(1,6)],"818699")
	_block([tip,Vector2(18,-105),Vector2(25,-6),Vector2(1,6)],"454967")
	_block([tip,Vector2(-20,-105),Vector2(0,-96),Vector2(18,-105)],"bec7c9")
	for y in [-92,-24]:
		draw_polyline(PackedVector2Array([Vector2(-21,y),Vector2(0,y+8),Vector2(21,y)]),Color("ffc967"),5,true)
	for w in [13.,4.]:
		draw_polyline(PackedVector2Array([Vector2(0,-78),Vector2(-11,-55),Vector2(0,-34),Vector2(11,-55),Vector2(0,-78)]),Color("76e4ff55") if w>5 else Color("a4fff7"),w,true)
