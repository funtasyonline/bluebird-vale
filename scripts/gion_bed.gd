extends Node2D
## Ash frame, striped wool cover and brass end caps.
var clinic:=false
var kind:="bed"
var width:=148.
var height:=98.

func _init(at:Vector2,w:float) -> void:
	position=at+Vector2(-23,-15)
	preload("res://scripts/gion_square.gd").glaze(self,.18)
	width=w
	scale=Vector2.ONE*w/148.

func _pad(rect:Rect2,tint:Color,edge:Color,r:int) -> void:
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(r)
	style.set_border_width_all(2)
	style.bg_color=tint
	style.border_color=edge
	draw_style_box(style,rect)

func _post(at:Vector2,h:float) -> void:
	var top:=at-Vector2(0,h)
	draw_line(at,top,Color("472637"),12)
	for i in 10:
		var shift:=Vector2(i-5,0)
		draw_line(at+shift,top+shift,Color("63321d").lerp(Color("d3964d"),sin((i+1)*PI/12.)*.94),1.4)
	for offset in [4.,h*.6,h-3.]:
		var p:=at-Vector2(0,offset)
		draw_line(p-Vector2(6,0),p+Vector2(6,0),Color("764426"),5)
		draw_line(p-Vector2(5,1),p+Vector2(5,-1),Color("ffc45d"),2)
	for i in 7: draw_circle(top-Vector2(i*.41,i*.54),7.-i*.83,Color("7c4025").lerp(Color("fff2b8"),i/6.))

func _draw() -> void:
	var walnut:=Color("633f35")
	draw_set_transform(Vector2(2,-8),.23,Vector2(1,.3))
	for i in 8: draw_circle(Vector2.ZERO,87-i*3,Color("42223a19"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var side:=Vector2(.88,.26)
	var back:=Vector2(.66,-.55)
	var start:=-side*70
	_post(start+back*74,51)
	_post(start+side*140+back*74,36)
	draw_set_transform_matrix(Transform2D(back,Vector2.UP,start))
	_pad(Rect2(0,9,74,42),Color("a45f2c"),walnut,8)
	_pad(Rect2(4,18,66,31),Color("cca05b"),Color("6b3821"),9)
	draw_set_transform_matrix(Transform2D(side,Vector2.UP,start))
	_pad(Rect2(0,5,140,19),Color("884620"),walnut,4)
	draw_line(Vector2(1,14),Vector2(138,14),Color("d69a4e"),2)
	for x in range(11,140,13): draw_circle(Vector2(x,10),1.7,Color("ffce6e"))
	_pad(Rect2(0,17,140,16),Color("e1c19c"),walnut,3)
	for i in 16:
		draw_line(Vector2(46,14+i),Vector2(140,14+i),Color("21464a").lerp(Color("51ab9a"),i/16.),1.7)
	for x in [53,58,125,130]: draw_line(Vector2(x,14),Vector2(x,30),Color("efbf75"),2)
	draw_set_transform_matrix(Transform2D(side,back,start-Vector2(0,29)))
	_pad(Rect2(0,0,140,74),Color("ffe9c1"),Color("996433"),4)
	_pad(Rect2(5,7,34,57),Color("c79e6f"),Color("b38762"),7)
	_pad(Rect2(5,11,34,56),Color("fff1cc"),Color("ead3a2"),8)
	_pad(Rect2(9,15,26,49),Color("fff8e7"),Color("f3e2b7"),7)
	_pad(Rect2(45,0,95,74),Color("48a08d"),Color("377e73"),4)
	for i in 5:
		for j in 5:
			var p:=Vector2(65+i*13,8+j*14)
			draw_polyline(PackedVector2Array([p+Vector2(-6,0),p+Vector2(0,7),p+Vector2(6,0),p-Vector2(0,7),p+Vector2(-6,0)]),Color("aee4b585"),1.2,true)
			draw_circle(p,1.5,Color("f9cd78"))
	for x in [53,58,125,130]: draw_line(Vector2(x,0),Vector2(x,74),Color("ffe099"),2)
	if clinic:
		_pad(Rect2(47,2,91,70),Color("d6f1e9"),Color("76bcb7"),3)
		draw_rect(Rect2(83,16,15,41),Color("c94159"))
		draw_rect(Rect2(70,29,41,15),Color("c94159"))
	draw_set_transform_matrix(Transform2D(back,Vector2.UP,start+side*140))
	_pad(Rect2(0,8,74,26),Color("915026"),walnut,3)
	_pad(Rect2(4,11,66,18),Color("b5783b"),Color("eab956"),4)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	_post(start,55)
	_post(start+side*140,38)
