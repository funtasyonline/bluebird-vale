extends Node2D
## Gion spring. Stonework is retained. Only the moving sheet of water and
## glints are redrawn, and only while this block of town is in view.
const FORESHORTEN := Vector2(1,.51)
const LIME := [Color("e9d5b3"),Color("f1e1c7"),Color("e7d3be"),Color("fae8c8"),Color("eddbc5")]
const CUT := [Color("968298"),Color("b69aaa"),Color("cdb7be"),Color("c0aabb")]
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
	var marble := Sprite2D.new()
	marble.texture = preload("res://assets/gion/fountain.png")
	marble.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	marble.scale = Vector2.ONE * .155
	marble.position = Vector2(0,-80.7)
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/gion/spring.gdshader")
	marble.material = water
	add_child(marble)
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

func _draw() -> void:
	draw_set_transform(CENTER,0,FORESHORTEN)
	for i in 6: draw_circle(Vector2(4,2),112-i*3,Color("38281c16"))

func _jets() -> void:
	# Five jets fan out from the lotus. The stream, moving highlights and
	# falling beads share a ballistic path, with spray above the crest.
	var source := Vector2(0,-142)
	for i in range(-2,3):
		var end := Vector2(i*15.+(4. if i==0 else 0.),-135.+(2-absi(i))*2.5)
		var rise := 53.-absf(i)*10.+sin(seconds*3.+i)*2.8
		var path := PackedVector2Array()
		for j in 25:
			var t := j/24.
			path.append(source.lerp(end,t)-Vector2(0,rise*4.*t*(1.-t)))
		spray.draw_polyline(path,Color("42c9e09a"),4.7,true)
		spray.draw_polyline(path,Color("a5f7ffce"),2.6,true)
		for j in 9:
			var t := fposmod(seconds*(1.25+.08*absi(i))+i*.34+j*.19,1.)
			var arc := 4.*t*(1.-t)
			var spread := Vector2(sin(j*3.7+i)*4.5,-(j%3)*4.)
			var point := source.lerp(end,t)+(spread-Vector2(0,rise))*arc
			spray.draw_circle(point,.93+.35*cos(float(j)),Color(1,1,1,.91),true,-1,true)
			# Light catches short sections of the stream as the jet turns.
			var idx := floori(t*24.)
			spray.draw_line(path[idx],path[idx+1],Color(1.,1.,1.,.93),1.35,true)
			var foam := Vector2(cos(j*4.5)*t*6.,-sin(PI*t)*(3.+j*.5))
			spray.draw_circle(end+foam,1.1,Color(.85,1.,1.,1.-t),true,-1,true)
		var phase := fposmod(seconds*1.8+i*.26,1.)
		spray.draw_set_transform(end,0.,FORESHORTEN)
		spray.draw_arc(Vector2.ZERO,2.+phase*7.,0.,TAU,24,Color(.88,1,1,1.-phase),1.4,true)
		spray.draw_set_transform(Vector2.ZERO)

func _water() -> void:
	_jets()
	# The three visible spillways are painted at different depths.
	for side: int in [-1,0,1]:
		var lip := Vector2(37*side,-124 if side==0 else -131)
		var end := Vector2(41*side,-62 if side==0 else -75)
		for j in 12:
			var seed := float(j)*5.3+side*3.1
			var t := fposmod(seconds*(1.62+.12*cos(seed))+seed,1.)
			var at := lip.lerp(end,t*t)+Vector2(sin(seed)*3.5,0)
			var opacity := sin(t*PI)*(.45+.22*cos(seed))
			spray.draw_line(at,at+Vector2(0,2.+6.*t),Color(.82,1,1,opacity),.75,true)
			var splash := end + Vector2(cos(seed)*t*9.,-sin(t*PI)*(.5+5.*absf(sin(seed)))+t*2.)
			spray.draw_circle(splash,.5+opacity,Color(.9,1.,1.,1.-t),true,-1,true)
		spray.draw_set_transform(end,0,Vector2(1,.42))
		for j in 2:
			var t := fposmod(seconds*1.22+side*.27+j*.5,1.)
			spray.draw_arc(Vector2.ZERO,7+t*12,0,TAU,40,Color(.78,1,1,.87*(1-t)),1.1,true)
		spray.draw_set_transform(Vector2.ZERO)
	for i in 10:
		var theta := .21+i*.30
		var at := Vector2(-62*cos(theta),-81.+27.*sin(theta))
		var power := pow(maxf(0.,sin(seconds*2.5+i*4.26)),8.)
		for axis in [Vector2.UP,Vector2.RIGHT]:
			var ray: Vector2 = axis*power*(3. if axis==Vector2.UP else 1.9)
			spray.draw_line(at-ray,at+ray,Color(1,1,.84,power),1.1,true)
