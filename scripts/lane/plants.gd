extends RefCounted
const Land = preload("res://scripts/lane/land.gd")
const Batch = preload("res://scripts/lane/batch.gd")
const GREEN := ["86993c","9ca744","748836","7d923c","647e38","a1ab49","748d3a"]
const LEAF := ["526f37","48642b","709133","74933d","67892f","526933"]
const PINK := ["f28894","df5779","f8a4a1","e67291","f792b5"]
const DAISY := ["fff4dd","fff6e3","fff2d7","f8cf61","fff6e1"]
const BLUE := ["9c96da","b99de0","8298de","c6c1ea"]
var rng := RandomNumberGenerator.new()
var blades := Batch.new()
var flowers := Batch.new()
var land: Land

func _leaf(p: Vector3,a: float,h: float,w: float,s: float,col: Color) -> void:
	var forward := Vector3(cos(a),0,sin(a))
	var side := Vector3(-forward.z,0,forward.x)*w
	var m := p + forward*s*.374+Vector3.UP*h*.784
	var tip := p+forward*s+Vector3.UP*h*(1.-clampf(s/max(.02,h)-.54,0.,.9)*.29)
	var i := blades.vertex(p-side*.59,col*.60)
	blades.vertex(p+side*.59,col*.67)
	blades.vertex(m-side,col*.96)
	blades.vertex(m+side,col)
	blades.vertex(tip,col.lerp(Color('e4df7d'),.38))
	blades.quad(i,i+1,i+3,i+2)
	blades.tri(i+2,i+3,i+4)

func _flower(p: Vector3,r: float,palette: Array) -> void:
	var a := rng.randf()*TAU
	var tint := Color(palette[rng.randi()%palette.size()])
	var tilt := Vector2(rng.randf_range(-.51,.51),rng.randf_range(.05,.68))
	var count := 5 if palette!=DAISY else 8
	var center := p+Vector3.UP*r*.18
	for i in count:
		var t := a+i*TAU/count
		var u := Vector3(cos(t),0,sin(t))
		var v := Vector3(-u.z,0,u.x)
		var tilt_y := -tilt.dot(Vector2(u.x,u.z))
		var mid := p+r*(u*.61+Vector3.UP*(.14+.61*tilt_y))
		var tip := p+r*(u*.91+Vector3.UP*(.31+.91*tilt_y))
		var side := v*r*(.215 if count==8 else .36)
		var k := flowers.vertex(p,tint*.72)
		flowers.vertex(mid-side,tint)
		flowers.vertex(tip-side*.67,tint.lightened(.13))
		flowers.vertex(tip+u*r*.12,tint.lightened(.16))
		flowers.vertex(tip+side*.67,tint.lightened(.1))
		flowers.vertex(mid+side,tint)
		for j in range(1,5): flowers.tri(k,k+j,k+j+1)
		var base := p+r*.29*u+Vector3.UP*r*(.21+.29*tilt_y)
		k = flowers.vertex(center,Color("ffd466"))
		flowers.vertex(base-v*r*.2,Color("eca93e"))
		flowers.vertex(base+v*r*.2,Color("ffce54"))
		flowers.tri(k,k+1,k+2)

func _clump(x: float,z: float,r: float,kind: int) -> void:
	land.shadow(x,z,r*1.61,r*1.43,.45)
	var red := kind==0
	var palette := [PINK,DAISY,BLUE][kind] as Array
	for i in int(58*r)+10:
		var d := sqrt(rng.randf())
		var t := i*2.4
		var u := x+cos(t)*r*d
		var v := z+sin(t)*r*d
		var h := r*(.78-.43*d*d)*rng.randf_range(.8,1.18)
		var p := Vector3(u,Land.level(u,v)-.015,v)
		var glade := Color(LEAF[rng.randi()%LEAF.size()])
		for j in 5:
			var angle := j*2.4+t
			_leaf(p,angle,h*rng.randf_range(.7,1.),r*.072,r*.36,glade)
		if rng.randf() < (.83 if red else .47):
			var stem := h+rng.randf_range(.02,.09)
			_leaf(p,t,stem,.008,.018,glade)
			_flower(p+Vector3.UP*stem,rng.randf_range(.041,.078) if red else rng.randf_range(.033,.059),palette)

func grow(parent: Node, terrain: Land) -> void:
	land = terrain
	rng.seed = 81072
	# Short swards in the meadow, broken lines of finer shoots at the verges.
	for i in 35900:
		var x := rng.randf_range(-14.8,14.8) if i<26500 else Land.lane(i*.17)+rng.randf_range(-3.8,3.8)
		var z := rng.randf_range(-14.,14.)
		var gap := Land.margin(x,z)
		if gap<rng.randf_range(-.21,.09) or Land.bank(x,z)<.11: continue
		var p := Vector3(x,Land.level(x,z)-.012,z)
		var h := rng.randf_range(.064,.208)*lerpf(.49,1.,smoothstep(-.09,.38,gap))
		var col := Color(GREEN[rng.randi()%GREEN.size()])
		var n := rng.randi_range(4,7)
		for j in n:
			_leaf(p,i+j*2.4,h*rng.randf_range(.65,1.1),h*.105,h*rng.randf_range(.56,1.55),col)
	for i in 8020:
		var x := rng.randf_range(-17.,17.)
		var z := rng.randf_range(-17.,17.)
		if (absf(x)<14.8 and absf(z)<14.) or Land.margin(x,z)<.05 or Land.bank(x,z)<.14: continue
		var p := Vector3(x,Land.level(x,z)-.013,z)
		var col := Color(GREEN[rng.randi()%GREEN.size()])
		for j in 5: _leaf(p,i+j*2.4,.144,.016,rng.randf_range(.105,.24),col)
	for p in land.corners:
		if rng.randf() < .58 and Land.margin(p.x,p.y)<-.4: continue
		var start := Vector3(p.x,Land.level(p.x,p.y),p.y)
		for j in 6: _leaf(start,j*2.4,.042,.009,rng.randf_range(.024,.11),Color("97a341"))
	for i in 58:
		var x := rng.randf_range(-12.,12.)
		var z := rng.randf_range(-11.,11.)
		if Vector2(x,z).length()<3.4 or Land.margin(x,z)<.6 or Land.bank(x,z)<.44: continue
		var kind := rng.randi_range(0,2)
		for j in rng.randi_range(2,5):
			_clump(x+cos(j*2.3)*.39,z+sin(j*2.3)*.39,rng.randf_range(.17,.48),kind)
	for group in [[-1.92,1.55,.47,0],[-2.16,1.85,.39,0],[-2.44,1.48,.29,0],[2.07,-1.81,.36,1],[2.45,-1.61,.26,1],[-2.04,-2.27,.24,1],[1.93,2.1,.35,2],[2.58,1.88,.37,2]]:
		_clump(group[0],group[1],group[2],group[3])
	# Low tufts at the stone margins fill in between the taller blades.
	for i in 6900:
		var p := Vector2(rng.randf_range(-12.,12.),rng.randf_range(-10.,10.))
		var gap := Land.margin(p.x,p.y)
		if gap<-.18 or gap>1.3 or Land.bank(p.x,p.y)<.23: continue
		var start := Vector3(p.x,Land.level(p.x,p.y)-.007,p.y)
		for j in 9:
			_leaf(start,i+j*2.4,rng.randf_range(.056,.124),.012,rng.randf_range(.075,.17),Color('9aaa39'))
	for q in [Vector2(-3.45,-1.4),Vector2(2.74,-2.34),Vector2(-2.77,1.74),Vector2(3.22,2.6)]:
		for i in 44:
			var a := i*2.4
			var p: Vector2 = q+Vector2.from_angle(a)*rng.randf_range(.06,1.53)
			var point := Vector3(p.x,Land.floor_at(p.x,p.y)+.025,p.y)
			var axis := Vector3(cos(a),0,sin(a))
			var side := Vector3(-axis.z,0,axis.x)*.012
			var k := flowers.vertex(point-axis*.021,Color('d16075'))
			flowers.vertex(point+side,Color('ffafaf'))
			flowers.vertex(point+axis*.024,Color('fff1e3'))
			flowers.vertex(point-side,Color('ffa498'))
			flowers.quad(k,k+1,k+2,k+3)
	blades.build(parent,"Sward and foliage",land.finishes[2])
	flowers.build(parent,"Azaleas and wildflowers",land.finishes[3])
