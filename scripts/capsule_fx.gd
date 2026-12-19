extends Node2D
## An orthographic crystal cage. Draw each half of the rotating shell on
## the appropriate side of the target so the pet stays legible throughout.
const Paint=preload("res://scripts/painted.gd")
const PALETTE={
	"stone":[Color("e1f8ff"),Color("90c2ff")],
	"capsule_2":[Color("b4ff94"),Color("28ed91")],
	"capsule_3":[Color("fff787"),Color("ffac27")]
}
const IMPACT := .765
var progress := 0.:
	set(value):
		progress=value
		queue_redraw()
		if rear: rear.queue_redraw()
var rear: Node2D
var start: Vector2
var radius: float
var success: bool
var tint: Color
var edge: Color
var pearl: Texture2D
var glow: GradientTexture2D
var points: Array[Vector3]=[]
var edges: Array[Vector2i]=[]

func setup(units: Node2D, source: Vector2, target: Vector2, size: float, item: String, sealed: bool) -> void:
	name="CapsuleFX"
	position=target
	start=source-target
	radius=clampf(size*.66,46.,76.)
	success=sealed
	pearl=Paint.icon(item)
	tint=PALETTE[item][0]
	edge=PALETTE[item][1]
	glow=GradientTexture2D.new()
	glow.width=128
	glow.height=128
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	glow.gradient=Gradient.new()
	glow.gradient.offsets=PackedFloat32Array([0.,.22,.53,1.])
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.65),Color(1,1,1,.18),Color.TRANSPARENT])
	points=[Vector3.UP,Vector3.DOWN]
	for i in 10:
		var phase:=i*PI/5.
		points.append(Vector3(2.*cos(phase),1. if i%2==0 else -1.,2.*sin(phase)).normalized())
	for i in points.size():
		for j in i:
			if points[i].distance_squared_to(points[j])<1.2: edges.append(Vector2i(i,j))
	rear=Node2D.new()
	rear.position=position
	get_parent().add_child(rear)
	get_parent().move_child(rear,units.get_index())
	rear.draw.connect(_shell.bind(rear,false))
	tree_exiting.connect(rear.queue_free)

func _light(layer: Node2D, at: Vector2, extent: Vector2, color: Color) -> void:
	layer.draw_texture_rect(glow,Rect2(at-extent,extent*2),false,color)

func _glint(layer: Node2D, at: Vector2, size: float, alpha: float) -> void:
	_light(layer,at,Vector2.ONE*size*1.7,Color(tint,.68*alpha))
	for i in 2:
		var axis:=Vector2.UP if i==0 else Vector2.RIGHT*.75
		var span:=axis*size
		var width:=axis.orthogonal()*size*.18
		layer.draw_colored_polygon(PackedVector2Array([at-span,at-width,at+span,at+width]),Color(Color.WHITE,alpha))

func _shell(layer: Node2D, front: bool) -> void:
	if progress<.18: return
	var reveal:=smoothstep(.18,.35,progress)
	var resolve:=smoothstep(IMPACT,.94,progress)
	var power:=reveal*(1.-resolve)
	if power<=0.: return
	var r:=radius*(.16+.84*reveal)*lerpf(1.,.04 if success else 1.62,resolve)
	var phase:=TAU*(progress-.18)
	if not front:
		_light(layer,Vector2.ZERO,Vector2.ONE*r*1.65,Color(edge,.92*power))
		layer.draw_circle(Vector2.ZERO,r,Color(tint,.16*power))
	var rotation:=Basis(Vector3.BACK,.33*sin(phase))*Basis(Vector3.RIGHT,.37+.25*sin(phase*1.9))*Basis(Vector3.UP,phase*1.6)
	var vertices:=PackedVector3Array()
	for p in points: vertices.append(rotation*p*r)
	for pair in edges:
		var a:=vertices[pair.x]
		var b:=vertices[pair.y]
		if (a.z+b.z>=0.)!=front: continue
		var v:=Vector2(a.x,a.y)
		var w:=Vector2(b.x,b.y)
		layer.draw_line(v,w,Color(edge,power*.32),3.8,true)
		layer.draw_line(v,w,Color(tint,power*(.74 if front else .96)),1.2,true)
	for p in vertices:
		if (p.z>=0.)==front: _glint(layer,Vector2(p.x,p.y),4.6+2.3*sin(phase*5.+p.y*.09),power)
	# Two inclined orbital planes carry the pearl and its reflected light.
	for ring in 2:
		var angle:=phase*(2. if ring==0 else -2.3)+PI*ring
		var tilt:=.54 if ring==0 else -.68
		var rad:=r*(1.13 if ring==0 else 1.23)
		var last:=Vector2.ZERO
		for i in 57:
			var t:=angle-TAU*i/56.
			var pt:=Vector2(cos(t),.41*sin(t)).rotated(tilt)*rad
			if (sin(t)>=0.)==front:
				if i==0:
					_glint(layer,pt,12.,power)
					if ring==0: layer.draw_texture_rect(pearl,Rect2(pt-Vector2.ONE*14,Vector2.ONE*28),false,Color(Color.WHITE,power))
				else:
					var trail:=pow(1.-i/56.,5.)
					layer.draw_line(last,pt,Color(tint,power*(.5+.5*trail)),1.1+trail*2.6,true)
			last=pt

func _draw() -> void:
	if progress<.31:
		var a:=1.-smoothstep(.2,.31,progress)
		for j in range(10,-1,-1):
			var t:=clampf((progress-j*.007)/.22,0.,1.)
			var spot:=start*(1.-t)+Vector2.UP*78.*sin(PI*t)
			_light(self,spot,Vector2.ONE*(22.-j),Color(tint,a*(1.-j*.094)))
			if j==0:
				draw_texture_rect(pearl,Rect2(spot-Vector2.ONE*19,Vector2.ONE*38),false,Color(Color.WHITE,a))
				_glint(self,spot+Vector2(-7,-7),8.,a)
	_shell(self,true)
	var flash:=pow(maxf(0.,1.-absf(progress-.81)*6.),2.)
	if flash>0.:
		_light(self,Vector2.ZERO,Vector2.ONE*radius*1.55,Color(tint,flash))
		_light(self,Vector2.ZERO,Vector2(139,7)*flash,Color(Color.WHITE,flash))
		_glint(self,Vector2.ZERO,42.*flash,flash)
	if progress>IMPACT:
		var t:=inverse_lerp(IMPACT,1.,progress)
		for i in 17:
			var dir:=Vector2.RIGHT.rotated(i*TAU/17.+t*.3)
			_glint(self,dir*(.15+t*(.78+.24*(i%3)))*radius,7.*(1.-t),1.-t)
		if success:
			var span:=29.*smoothstep(0.,.56,t)
			draw_texture_rect(pearl,Rect2(-Vector2.ONE*span,Vector2.ONE*span*2),false,Color(Color.WHITE,1.-smoothstep(.72,1.,t)))
