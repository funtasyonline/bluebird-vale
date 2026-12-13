extends RefCounted
## Orchard, stream crossing and human-scale landmarks. +Z is down the screen.
const Land = preload("res://scripts/lane/land.gd")
const Batch = preload("res://scripts/lane/batch.gd")
const Props = preload("res://assets/lane/props.glb")
const Orchard = preload("res://scripts/lane/orchard.gd")
const WATER = preload("res://assets/lane/water.gdshader")
var land: Land
var group: Node3D
var props: Node
var stone := Batch.new()
var rng := RandomNumberGenerator.new()

func dress(root: Node3D, ground: Land) -> void:
	land = ground
	rng.seed = 512
	group = Node3D.new()
	group.name = "The orchard"
	root.add_child(group)
	props = Props.instantiate()
	_stream()
	for p in [[-4.71,-3.98,1.04,true],[5.,-5.6,1.17,true],[10.4,.8,1.05,false],[-11.20,-4.13,1.12,false],
			[-5.15,9.25,1.12,true],[7.2,7.3,1.01,true],[10.8,-6.,1.25,false],[-12.9,7.02,1.08,true],
			[-3.2,-10.,1.02,false],[5.,-11.64,1.25,false],[-7.75,-10.3,1.,true],[-10.9,11.,1.,false],
			[3.45,12.9,.86,false],[9.,11.,1.1,false],[-4.7,13.,1.05,false],[-2.8,-15.,1.26,true]]:
		_tree(p[0],p[1],p[2],p[3])
	for arrangement in [
			[-5.38,-2.65,.33,1],[4.83,-2.57,-.33,3],[5.5,3.52,.27,3],[-6.28,4.63,-.23,1],
			[-5.51,-7.15,.36,1],[3.42,-8.42,.06,3],[-5.9,8.45,.68,2],[2.65,7.41,-.30,3]]:
		var yaw: float = arrangement[2]
		for i in arrangement[3]:
			var x: float = arrangement[0]+(1.1+2.20*i)*cos(yaw)
			var z: float = arrangement[1]-(1.1+2.20*i)*sin(yaw)
			if Land.bank(x,z)>.38: _prop("Fence",x,z,yaw)
	_prop("PaperLantern",-3.08,-1.95,.24)
	_prop("PaperLantern",3.89,3.05,-.23)
	_prop("Waypost",3.46,-1.74,-.22)
	_prop("StoneLantern",-3.33,2.76,.33)
	_prop("StoneLantern",7.3,-2.71,-.32)
	_prop("PaperLantern",1.46,-7.55,.41)
	_prop("PaperLantern",1.28,7.4,-.23)
	for i in 39:
		var x := rng.randf_range(-13.,13.)
		var z := rng.randf_range(-12.,12.)
		if Land.margin(x,z)<1.2 or Land.bank(x,z)<.6 or Vector2(x,z).length()<3.3: continue
		for j in rng.randi_range(2,5):
			_rock(x+cos(j*2.4)*.45,z+sin(j*2.4)*.44,rng.randf_range(.19,.52))
	for i in 2380:
		var x := rng.randf_range(-13.,13.)
		var z := rng.randf_range(-13.,13.)
		if absf(Land.margin(x,z)+.19)>.24 or Land.bank(x,z)<.18: continue
		for j in rng.randi_range(2,6):
			_rock(x+rng.randf_range(-.14,.14),z+rng.randf_range(-.12,.12),rng.randf_range(.032,.087))
	for p in [[-14.76,-2.7,.94,true],[-14.4,-8.75,1.24,false],[15.6,-4.,1.16,true],[14.5,7.,1.4,true],[-13.,-12.4,1.3,true]]:
		_tree(p[0],p[1],p[2],p[3])
	_prop("StoneLantern",-11.17,-1.18,.17)
	_prop("Fence",-13.46,2.13,-.24)
	stone.build(group,"River rock and grit",land.finishes[4])
	props.free()

func _prop(id: String,x: float,z: float,yaw: float) -> void:
	var asset := props.get_node(id).duplicate() as Node3D
	group.add_child(asset)
	asset.position = Vector3(x,Land.floor_at(x,z)-.028,z)
	asset.rotation.y = yaw
	if id=="Fence":
		var step := Vector2(cos(yaw),-sin(yaw))*1.1
		asset.rotation.z = atan2(Land.level(x+step.x,z+step.y)-Land.level(x-step.x,z-step.y),2.2)
		for s in [-1.,1.]: land.shadow(x+step.x*s,z+step.y*s,.42,.42,.79)
		land.shadow(x+.24,z-.17,1.71,.56,.46)
	else:
		land.shadow(x,z,.68,.62,.85)
		land.shadow(x+.48,z-.24,.88,.52,.55)

func _tree(x: float,z: float,size: float,pink: bool) -> void:
	var node := Orchard.make(rng.randi(),pink)
	group.add_child(node)
	node.position = Vector3(x,Land.level(x,z)-.07,z)
	node.scale = Vector3.ONE*size
	node.rotation.y = rng.randf_range(-.32,.32)
	land.shadow(x,z,1.34,1.16,.83)
	land.shadow(x+.97,z-.59,3.67*size,2.85*size,.74)
	for i in 14:
		var a := i*2.4
		land.shadow(x+.97+cos(a)*2.08*size,z-.59+sin(a)*1.39*size,rng.randf_range(.68,1.7),1.05,.42)
		if i%2==0: _rock(x+cos(a)*.63,z+sin(a)*.49,rng.randf_range(.12,.32))

func _rock(x: float,z: float,r: float) -> void:
	var pos := Vector3(x,Land.level(x,z)-r*.19,z)
	var tint := Color(["897c6b","afa086","938c83","a49282","9b896c"][rng.randi()%5])
	if r<.1: tint=tint.lerp(Color('ccaa7e'),.51)
	var cap := Color("899348") if r>.15 and rng.randf()<.45 else tint.lightened(.12)
	var rotation := rng.randf()*TAU
	var h := r*rng.randf_range(.71,1.34)
	var k := stone.positions.size()
	var n := 8 if r>.11 else 5
	for j in n:
		var a := rotation+j*TAU/n
		var dir := Vector3(cos(a),0,sin(a))
		var v := Vector3(dir.x,0,.83*dir.z)*r*rng.randf_range(.81,1.18)
		stone.vertex(pos+v,tint*.60,dir)
		stone.vertex(pos+v*.82+Vector3.UP*h*.61,tint,dir.lerp(Vector3.UP,.36).normalized())
		stone.vertex(pos+v*.51+Vector3.UP*h*.83,cap,dir.lerp(Vector3.UP,.76).normalized())
	var center := stone.vertex(pos+Vector3.UP*h*.89,cap)
	for j in n:
		var u := k+j*3
		var v := k+((j+1)%n)*3
		stone.quad(u,u+1,v+1,v)
		stone.quad(u+1,u+2,v+2,v+1)
		stone.tri(u+2,v+2,center)
	if r>.055: land.shadow(x+.12*r,z,1.74*r,1.56*r,.76)

func _stream() -> void:
	var water := Batch.new()
	for i in 257:
		var z := (i-128)*.137
		for j in 33:
			var x := Land.stream(z)+(j-16)*.161
			var depth := clampf(-Land.level(x,z)-.165,0.,1.)
			var k := water.vertex(Vector3(x,-.165,z),Color(depth,0,0))
			if i>0 and j>0: water.quad(k-34,k-33,k,k-1)
		for s in [-1.,1.]:
			if rng.randf()<.64 and absf(z)>.94:
				var x: float = Land.stream(z)+s*(1.17+.19*sin(z*1.02+.72)+rng.randf_range(-.22,.12))
				_rock(x,z,rng.randf_range(.18,.44))
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("flow",land.finishes[0].get_shader_parameter("field_noise"))
	water.build(group,"Willow brook",mat)
	var bridge = preload("res://scripts/lane/bridge.gd").new()
	bridge.build(group,land,rng)
