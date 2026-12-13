extends "res://scripts/lane/batch.gd"
## One opaque surface per tree, including the individual leaves or blossoms.

const PAINT := preload("res://assets/lane/orchard.gdshader")
const PETAL_RADII := [.23,.89,1.,.89]
static var _variants := {}
static var _material: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _uv := PackedVector2Array()
var _pink := false
var _lean := 0.0
var _spread := 1.0

static func make(seed_value: int, blossom: bool) -> Node3D:
	var key := posmod(seed_value, 4) + int(blossom) * 4
	if not _variants.has(key):
		var grower = new()
		_variants[key] = grower._grow(key, blossom)
	var tree := MeshInstance3D.new()
	tree.name = "FloweringCherry" if blossom else "OrchardTree"
	tree.mesh = _variants[key]
	tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return tree

func _random(low: float, high: float) -> float:
	return _rng.randf_range(low, high)

func _point(p: Vector3, n: Vector3, c: Color, tex := Vector2.ZERO) -> int:
	_uv.append(tex)
	p.x = p.x*_spread + p.y*_lean
	n.x *= signf(_spread)
	return vertex(p, c, n)

func _grow(key: int, blossom: bool) -> ArrayMesh:
	_rng.seed = key * 347 + 331
	_pink = blossom
	_spread = -.909 if key % 2 == 0 else .909
	_lean = [.084,0.,-.082,-.051][key%4]
	var trunk := [Vector3(.09,-.14,.04),Vector3(-.13,.29,.05),Vector3(.31,.79,-.02),
		Vector3(.27,1.1,-.12),Vector3(-.28,1.57,0),Vector3(-.36,2.04,.06),
		Vector3(-.19,2.43,0),Vector3(.24,2.82,-.04),Vector3(.22,3.12,-.1),
		Vector3(.56,3.44,-.1),Vector3(.56,3.8,-.12),Vector3(.42,4.13,-.11)]
	for i in range(1, trunk.size()):
		trunk[i] += Vector3(_random(-.085,.085),0,_random(-.055,.055))
		trunk[i].x *= [1.18,1.,.62,.86][key%4]
	_wood(trunk, .254, .038, 16, 4)
	for i in 6:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6 + _random(-.46,.46))
		var side := dir.rotated(Vector3.UP, _random(-.78,.78))
		_wood([trunk[1],dir*.26+Vector3.UP*.095,side*.42-Vector3.UP*.011,
			dir*_random(.51,.76)-Vector3.UP*.069],_random(.095,.172),.011,8,3)
	# Offset tiers leave windows of light between the lower boughs.
	_bough(trunk[4],Vector3(-.88,1.95,.15),Vector3(-1.46,1.89,.45),Vector3(-1.98,1.83,.83))
	_bough(trunk[3],Vector3(.72,1.83,-.15),Vector3(1.47,2.17,-.39),Vector3(2.01,1.87,-.22))
	_bough(trunk[5],Vector3(-.59,2.5,-.46),Vector3(-1.28,2.61,-.79),Vector3(-1.76,2.96,-.97))
	_bough(trunk[6],Vector3(.27,2.83,.17),Vector3(.94,3.11,.29),Vector3(1.72,3.05,.57))
	_bough(trunk[7],Vector3(.72,3.19,-.62),Vector3(1.31,3.11,-1.12),Vector3(1.87,3.42,-.99))
	_bough(trunk[7],Vector3(-.46,3.17,.29),Vector3(-1.21,3.11,.52),Vector3(-1.64,3.43,.86))
	_bough(trunk[8],Vector3(-.28,3.54,-.43),Vector3(-.84,3.64,-.93),Vector3(-1.21,3.9,-.94))
	_bough(trunk[9],Vector3(.86,3.72,.22),Vector3(1.29,3.73,.45),Vector3(1.53,3.97,.71))
	_bough(trunk[10],Vector3(.27,4.04,.07),Vector3(-.33,4.07,.33),Vector3(-.6,4.23,.64))
	_pad(trunk.back(), .48)
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = PAINT
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = positions
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = indices
	data[Mesh.ARRAY_TEX_UV] = _uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, _material)
	return mesh

# Carry a continuous frame down the curve so the grain follows every bend.
func _wood(knots: Array, base: float, tip: float, sides := 7, steps := 2) -> void:
	var path := PackedVector3Array()
	var end := knots.size() - 1
	for i in end:
		var a: Vector3 = knots[i]
		for j in steps:
			path.append(a.cubic_interpolate(knots[i+1],knots[maxi(0,i-1)],knots[mini(i+2,end)],float(j)/steps))
	path.append(knots[end])
	var length := 0.0
	var u := Vector3.FORWARD
	for i in path.size():
		var axis := (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		if absf(axis.dot(u)) > .99:
			u = Vector3.RIGHT if absf(axis.x) < .9 else Vector3.UP
		u = u.slide(axis).normalized()
		var v := axis.cross(u)
		var t := float(i) / (path.size()-1)
		var radius := lerpf(base, tip, t) * (1.0 + .28*exp(-17*t))
		if i:
			length += path[i].distance_to(path[i-1])
		for j in sides+1:
			var angle := TAU*j/sides + length*.83
			var n := u*cos(angle)+v*sin(angle)
			var r := radius*(1+.12*sin(angle*5-length*2.1)+.07*cos(length*9+angle*2))
			var k := _point(path[i]+n*r,n,Color.WHITE,Vector2(TAU*j/sides,length))
			if i and j:
				quad(k-sides-2,k-sides-1,k,k-1)

func _bough(origin: Vector3, elbow: Vector3, wrist: Vector3, tip: Vector3) -> void:
	wrist += Vector3(_random(-.1,.1),_random(-.1,.1),_random(-.15,.15))
	tip += Vector3(_random(-.1,.1),_random(-.13,.13),_random(-.22,.22))
	var thickness := lerpf(.128,.055,clampf((origin.y-1.5)/2.1,0,1))
	_wood([origin,origin.lerp(elbow,.49)+Vector3(-.09,.04,.074),elbow,
		elbow.lerp(wrist,.5)+Vector3(.063,-.083,.047),wrist,tip],thickness,.02,8,3)
	_pad(tip,.35)
	if _pink and tip.y < 3.6:
		# Sparse hanging tips beyond the heavier sprays.
		var stem := Vector3(signf(tip.x)*.21,-.46,.17)
		_wood([tip,tip+stem*.56+Vector3(.09,.037,0),tip+stem],.021,.006,5,2)
		for j in 5:
			var bud := tip+stem*(.42+.14*j)
			bud.x += .058 + .075*sin(j*2.1)
			_flower(bud,.12-j*.01,Color("f9b09c",.08))
	for i in 4:
		var start := elbow if i < 2 else wrist
		var reach := Vector3(signf(tip.x)*_random(.09,.34),_random(.08,.41),(-1 if i%2 else 1)*_random(.26,.56))
		_wood([start,start+reach*.6-Vector3.UP*.092,start+reach],thickness*.4,.012,6,2)
		_pad(start+reach,_random(.245,.37))

func _pad(center: Vector3, radius: float) -> void:
	var sun := clampf((center.y-1.8)*.28 - center.x*_spread*.062 + _random(-.18,.32),0,1)
	var shade := Color("b95872").lerp(Color("ffb8ac"),sun) if _pink else Color("30572d").lerp(Color("9fbe49"),sun)
	if not _pink:
		radius *= 1.33
	# Nested, scalloped sprays form an irregular skirt under the individual flowers.
	for i in 4:
		var a := i*TAU/4
		var anchor := center + Vector3(cos(a),_random(-.1,.17),sin(a))*radius*.54
		var size := radius*_random(.51,.73)
		var tint := Color(shade.lightened(_random(0,.09)),.7)
		var apex := _point(anchor+Vector3.UP*size*.54,Vector3.UP,tint)
		var base := _point(anchor-Vector3.UP*size*.49,Vector3.DOWN,tint.darkened(.13))
		for j in 11:
			var angle := j*TAU/11
			var n := Vector3(cos(angle),_random(-.32,.32),sin(angle))
			_point(anchor+n*size*_random(.73,1.14),n.normalized(),tint)
			var k := base+1+(j+1)%11
			tri(apex,base+1+j,k)
			tri(base,k,base+1+j)
	for i in (17 if _pink else 55):
		var a := i * 2.39996
		var r := sqrt(_rng.randf())
		var dir := Vector3(cos(a),0,sin(a))
		var p := center+(dir*r*1.29 + Vector3.UP*(.61-.58*r*r+_random(-.1,.14)))*radius
		var tint := shade.lerp(Color("ffe9cf") if _pink else Color("cbdc55"),_random(.0,.43))
		if _pink and i % 3 != 0:
			tint = tint.lightened(_random(.0,.34)).darkened(.17*r*r)
			_flower(p+Vector3(0,.034,.051),_random(.104,.174),Color(tint,.08))
		else:
			_leaf(p,dir,_random(.064,.153),Color(tint,.35))

func _leaf(p: Vector3, dir: Vector3, size: float, tint: Color) -> void:
	var axis := dir.rotated(Vector3.UP,_random(-.88,.88))
	var side := axis.cross(Vector3.UP)*size*.51
	var n := (Vector3.UP+dir*.57).normalized()
	var k := _point(p+Vector3.UP*size*.23,n,tint)
	_point(p-axis*size,n,tint.darkened(.21))
	_point(p-side,n,tint)
	_point(p+(axis+Vector3.UP*_random(-.77,.47))*size,n,tint,Vector2.ONE)
	_point(p+side,n,tint)
	for i in 4:
		tri(k,k+1+i,k+1+(i+1)%4)

func _flower(p: Vector3, size: float, tint: Color) -> void:
	var n := Vector3(_random(-.7,.7),_random(.2,.86),_random(.47,1)).normalized()
	var side := n.cross(Vector3.UP).normalized()
	var up := n.cross(side)
	var k := _point(p,n,tint)
	var start := _random(0,TAU)
	for i in 20:
		var a := start + TAU*i/20
		var uv: Vector2 = Vector2(cos(a),sin(a)) * PETAL_RADII[i%4]
		var rim := side*uv.x + up*uv.y
		_point(p+(rim+n*.19)*size,(n-rim*.47).normalized(),tint,uv)
		tri(k,k+i+1,k+(i+1)%20+1)
