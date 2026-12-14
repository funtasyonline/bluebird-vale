extends Node2D
## Gion spring. Stonework is retained. Only the moving sheet of water and
## glints are redrawn, and only while this block of town is in view.
const FORESHORTEN := Vector2(1,.51)
const LIME := [Color("e9d5b3"),Color("f1e1c7"),Color("e7d3be"),Color("fae8c8"),Color("eddbc5")]
const CUT := [Color("968298"),Color("b69aaa"),Color("cdb7be"),Color("c0aabb")]
const INK:=Color("563f58")
const GOLD:=Color("edb858")
const LIGHT:=Color("fff1ad")
const FOAM:=Color("d1fffc")
const CENTER:=Vector2(0,-49)
var kind:="spring"
var width:=206.
var height:=202.
var seconds:=0.
var spray:=Node2D.new()

static func ring(node:Node2D,inner:float,outer:float,count:int,pattern:Array,start:=0.) -> void:
	var unit:=TAU/count
	for i in count:
		var p:=PackedVector2Array()
		var a:=i*unit+start
		var b:=a+unit
		for j in 5: p.append(Vector2.from_angle(lerpf(a+.65/outer,b-.65/outer,j*.25))*outer)
		for j in range(4,-1,-1): p.append(Vector2.from_angle(lerpf(a+.65/inner,b-.65/inner,j*.25))*inner)
		node.draw_colored_polygon(p,pattern[(i*19+floori(i/7.0))%pattern.size()])
		node.draw_polyline(p.slice(0,5),Color("fff8dc99") if sin(a)<0 else Color("88664444"),1.7,true)

static func plaza(node:Node2D) -> void:
	node.draw_set_transform(CENTER,0,FORESHORTEN)
	node.draw_circle(Vector2(0,6),301,Color("7e593c6b"))
	node.draw_circle(Vector2.ZERO,300,Color("b08d71"))
	ring(node,278,298,64,LIME)
	ring(node,265,277,64,CUT,.049)
	node.draw_arc(Vector2.ZERO,263,0,TAU,128,Color("eec575"),4,true)
	for i in 8: ring(node,77+i*23,98+i*23,24+6*i,LIME,.115*i)
	for i in 8:
		var d:=Vector2.from_angle(i*PI/4)
		var s:=d.orthogonal()
		var tip:=d*(274 if i%2==0 else 224)
		node.draw_colored_polygon(PackedVector2Array([d*104,190*d+s*19,tip,190*d-s*19]),Color("aa7880"))
		node.draw_colored_polygon(PackedVector2Array([d*116,190*d+s*15,tip-d*10,190*d]),Color("f6c478"))
		node.draw_colored_polygon(PackedVector2Array([d*116,190*d-s*15,tip-d*10,190*d]),Color("ffe5a4"))
		node.draw_circle(d*190,12,Color("fff1cd"))
		node.draw_circle(d*190,8,Color("568a8f"))
	node.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func glaze(item:CanvasItem,amount:float) -> void:
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://assets/gion/glaze.gdshader")
	surface.set_shader_parameter("patina",amount)
	item.material=surface

func _ready() -> void:
	glaze(self,.115)
	add_child(spray)
	spray.draw.connect(_water)
	var onscreen:=VisibleOnScreenNotifier2D.new()
	onscreen.rect=Rect2(-119,-220,238,231)
	add_child(onscreen)
	set_process(false)
	onscreen.screen_entered.connect(set_process.bind(true))
	onscreen.screen_exited.connect(set_process.bind(false))

func _process(dt:float) -> void:
	seconds+=dt
	spray.queue_redraw()

func _oval(at:Vector2,r:float,c:Color) -> void:
	draw_set_transform(at,0,FORESHORTEN)
	draw_circle(Vector2.ZERO,r,c,true,-1,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _draw() -> void:
	for i in 6: _oval(CENTER+Vector2(7,1),119-i*3,Color("51363319"))
	for band in [[0,104,INK],[-4,103,CUT[1]],[-8,101,CUT[3]],[-10,99,INK],[-12,97,GOLD],[-15,96,INK],[-19,95,CUT[0]],[-24,95,CUT[1]],[-26,99,INK],[-29,99,GOLD],[-31,99,LIGHT],[-33,101,INK]]:
		_oval(CENTER+Vector2(0,band[0]),band[1],band[2])
	for i in 13:
		var a:float=(i+.5)*PI/13.
		var stud:=CENTER+Vector2(96*cos(a),48*sin(a)-21)
		draw_circle(stud,4,INK)
		draw_circle(stud,3,GOLD)
		draw_circle(stud-Vector2.ONE,1.5,LIGHT)
	# The front of the lower bowl receives a soft afternoon shadow.
	draw_set_transform(CENTER+Vector2(0,-22),0,FORESHORTEN)
	for i in 11:
		draw_arc(Vector2.ZERO,94.+i*.27,.12,1.42,48,Color("35233819"),2.,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var pool:=CENTER+Vector2(0,-34)
	draw_set_transform(pool,0,FORESHORTEN)
	ring(self,82,100,24,[Color("ead4d1"),Color("d2bdcb"),Color("fff0dc")])
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	_oval(pool,82,Color("28516a"))
	_oval(pool+Vector2(0,3),79,Color("2087a5"))
	_oval(pool+Vector2(0,5),74,Color("34bacc"))
	for i in 16:
		_oval(pool+Vector2(-.36*i,6),72-i*2.4,Color("34bacc").lerp(Color("8be6d0"),i/15.))
	draw_set_transform(pool,0,FORESHORTEN)
	for i in 9:
		draw_arc(Vector2.ZERO,42+i*4,(i*7)%9*.58,(i*7)%9*.58+.44,32,Color("ecfffe8a"),1.9,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for band in [[2,33,Color("367984")],[0,30,INK],[-3,29,GOLD],[-6,27,LIGHT],[-8,24,CUT[0]],[-11,22,CUT[2]],[-14,18,GOLD]]:
		_oval(pool+Vector2(0,band[0]),band[1],band[2])
	draw_colored_polygon(PackedVector2Array([Vector2(-18,-97),Vector2(-12,-112),Vector2(-18,-136),Vector2(18,-136),Vector2(12,-112),Vector2(18,-97)]),INK)
	for i in range(-2,3):
		draw_line(Vector2(i*6,-97),Vector2(i*4,-123),[CUT[0],CUT[2],Color("f7ddd8"),CUT[2],CUT[0]][i+2],5,true)
	for band in [[116,17,INK],[120,20,GOLD],[124,26,INK],[128,32,CUT[1]],[133,36,INK],[136,36,GOLD],[138,36,LIGHT],[138,30,Color("19819d")],[136,28,Color("57dadd")]]:
		_oval(Vector2(0,-band[0]),band[1],band[2])
	for side in [-1,1]:
		for i in 7:
			var angle:float=.35+i*.14
			var p:=Vector2(side*cos(angle)*102,-60+sin(angle)*49)
			for j in 2:
				draw_set_transform(p,side*(i+.75*j),Vector2(1,.52))
				draw_circle(Vector2(6,0),9,Color("466347") if j==0 else Color("7f9f48"))
				draw_line(Vector2.ZERO,Vector2(11,0),Color("afce69"),1.6)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			if i%3==1:
				for j in 5: draw_circle(p+Vector2.from_angle(j*TAU/5)*4,3.4,Color("fff4ef"))
				draw_circle(p,3,GOLD)

func _water() -> void:
	for i in 6:
		var a:=TAU*(i+.5)/6.0
		var d:=Vector2.from_angle(a)*FORESHORTEN
		var lip:=d*27-Vector2(0,136)
		var end:=d*58-Vector2(0,80)
		var arc:=PackedVector2Array()
		for j in 17:
			var t:=j/16.
			arc.append(lip.lerp(end,t)-Vector2(0,123*t*(1-t)))
		spray.draw_polyline(arc,Color("179abac6"),4.8,true)
		spray.draw_polyline(arc,Color("affefaec"),2.5,true)
		var phase:=fposmod(seconds*1.85+i*.29,1.)
		spray.draw_circle(arc[int(phase*16)],2.,Color.WHITE)
		spray.draw_set_transform(end,0,FORESHORTEN)
		spray.draw_arc(Vector2.ZERO,5+phase*10,0,TAU,26,Color(1,1,1,1-phase),2,true)
		spray.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for i in range(-2,3):
		var jet:=PackedVector2Array()
		for j in 19:
			var t:=j/18.
			jet.append(Vector2(i*11*t,-137-(54-abs(i)*10+sin(seconds*3+i)*3)*4*t*(1-t)))
		spray.draw_polyline(jet,Color("4bc7db"),5,true)
		spray.draw_polyline(jet,FOAM,2.6,true)
		var drop:=fposmod(seconds*1.26+i*.31,1.)
		spray.draw_circle(Vector2(i*14*drop,-140-(65-abs(i)*9)*4*drop*(1-drop)),2,Color.WHITE)
