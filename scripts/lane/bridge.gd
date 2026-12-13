extends RefCounted
## Cambered cedar crossing. Local X follows the path, local Z spans the deck.
const Batch = preload("res://scripts/lane/batch.gd")
const CENTER := Vector3(-6.84,0,.08)
const LACQUER := Color("a83d24")
const OXBLOOD := Color("72281e")
const GILT := Color("e9ae4e")
const BRONZE := Color("96511e")
const IRON := Color("483031")
const PLANKS := [Color("b77645"),Color("bd804e"),Color("ab653b"),Color("b26e44")]
var mesh := Batch.new()

func build(group: Node3D,land,rng := RandomNumberGenerator.new()) -> void:
	for j in range(-8,9):
		var x := j*.263
		var p := CENTER + Vector3(x,.431-.077*x*x,0)
		var pitch := atan(-.154*x)
		var depth := 1.95+rng.randf_range(-.028,.028)
		_board(p,Vector3(.252,.112,depth),pitch,PLANKS[rng.randi()%4],.012)
		for side in [-1,1]:
			for dx in [-.067,.067]:
				var nail := Vector3(dx,.055,side*.735).rotated(Vector3.BACK,pitch)
				_turn(p+nail,[[0,.018],[.006,.013]],IRON,6)
	for side in [-1,1]:
		for j in range(-2,3):
			var x := j*1.03
			var p := CENTER + Vector3(x,.423-.077*x*x,side*.89)
			_post(p)
			if j==2: continue
			var pitch := atan(-.154*(x+.515))
			var mid := p+Vector3(.515,-.077*x-.041,0)
			for h in [.65,.365,-.055]:
				var rail: Vector3 = mid+Vector3.UP*h
				_board(rail,Vector3(1.095,.095,.11),pitch,LACQUER if h>0 else OXBLOOD,.014)
				if h==.65:
					_board(rail+Vector3(0,.017,.054*side),Vector3(.92,.012,.009),pitch,GILT,.002)
			# Dark stringers fill the seams between the beveled planks.
			_board(mid+Vector3(0,-.117,-.085*side),Vector3(1.09,.132,.14),pitch,Color("633326"),.012)
	mesh.build(group,"Vermilion bridge",land.finishes[5])

func _post(p: Vector3) -> void:
	_board(p+Vector3.UP*.19,Vector3(.169,1.10,.17),0,OXBLOOD,.014)
	_board(p+Vector3.UP*.416,Vector3(.175,.596,.176),0,LACQUER,.014)
	for h in [.097,.722]:
		_board(p+Vector3.UP*h,Vector3(.194,.068,.194),0,IRON,.007)
		_board(p+Vector3.UP*(h+.006),Vector3(.196,.025,.196),0,BRONZE,.004)
	_board(p+Vector3.UP*.76,Vector3(.205,.048,.203),0,GILT,.009)
	_turn(p,[[.78,.089],[.792,.088],[.805,.056],[.818,.069],[.839,.046],[.856,.008]],GILT,12)
	for side in [-1,1]:
		for h in [.365,.65]:
			var start := p+Vector3(0,h,.087*side)
			_turn(start,[[0,.033],[.01,.027],[.018,.012]],GILT,8,side*PI*.5)

# Extrude clipped corners and ease both ends. A paler lip suggests worn lacquer.
func _board(p: Vector3,size: Vector3,pitch: float,tint: Color,bevel: float) -> void:
	var h := size.y*.5
	var previous := PackedVector3Array()
	for layer in 4:
		var inset := bevel if layer==0 or layer==3 else 0.
		var y: float = [-h,-h+bevel,h-bevel,h][layer]
		var x := size.x*.5-inset
		var z := size.z*.5-inset
		var a := x-bevel
		var b := z-bevel
		var ring := PackedVector3Array()
		for v in [Vector3(x,y,b),Vector3(a,y,z),Vector3(-a,y,z),Vector3(-x,y,b),
				Vector3(-x,y,-b),Vector3(-a,y,-z),Vector3(a,y,-z),Vector3(x,y,-b)]:
			ring.append(p+v.rotated(Vector3.BACK,pitch))
		if layer==0: _cap(ring,tint.darkened(.34),false)
		else: _join(previous,ring,[tint.darkened(.27),tint,tint.lightened(.16)][layer-1])
		previous = ring
	_cap(previous,tint,true)

func _turn(p: Vector3,profile: Array,tint: Color,count: int,tilt := 0.) -> void:
	var previous := PackedVector3Array()
	for pair in profile:
		var ring := PackedVector3Array()
		for i in count:
			var angle := TAU*i/count
			var v := Vector3(pair[1]*cos(angle),pair[0],pair[1]*sin(angle))
			ring.append(p+v.rotated(Vector3.RIGHT,tilt))
		if not previous.is_empty(): _join(previous,ring,tint)
		previous = ring
	_cap(previous,tint.lightened(.24),true)

func _join(bottom: PackedVector3Array,top: PackedVector3Array,tint: Color) -> void:
	for i in bottom.size():
		var a := bottom[i-1]
		var b := bottom[i]
		var c := top[i]
		var d := top[i-1]
		var n := (d-a).cross(b-a).normalized()
		var low := tint.darkened(.13)
		mesh.quad(mesh.vertex(a,low,n),mesh.vertex(b,low,n),mesh.vertex(c,tint,n),mesh.vertex(d,tint,n))

func _cap(ring: PackedVector3Array,tint: Color,up: bool) -> void:
	var n := (ring[2]-ring[0]).cross(ring[1]-ring[0]).normalized()
	if not up: n = -n
	var start := mesh.positions.size()
	for p in ring: mesh.vertex(p,tint,n)
	for i in range(2,ring.size()):
		if up: mesh.tri(start,start+i-1,start+i)
		else: mesh.tri(start,start+i,start+i-1)
