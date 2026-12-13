extends RefCounted
## Coordinates are metres. All builders, the player and camera use the same surface.
const Batch = preload("res://scripts/lane/batch.gd")
const GARDEN = preload("res://assets/lane/garden.gdshader")
const STONE := ["ceb39a","d9bea3","c8aa92","dabfae","d4b697","c7ad9f","e0c6a4","cead85","c4a591"]
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var finishes: Array[ShaderMaterial] = []
var corners := PackedVector2Array()
# Terrain-space irradiance mask. Soft canopy and prop occlusion is static
# and works in GL Compatibility without a screen-space AO pass.
var shade := Image.create(768,768,false,Image.FORMAT_R8)

func shadow(x: float,z: float,rx: float,rz: float,density: float) -> void:
	var cx := roundi(384.+x*21.)
	var cy := roundi(384.+z*21.)
	var w := maxi(1,ceili(rx*21.))
	var h := maxi(1,ceili(rz*21.))
	for j in range(maxi(0,cy-h),mini(768,cy+h+1)):
		var yy := pow((j-cy)/float(h),2)
		for i in range(maxi(0,cx-w),mini(768,cx+w+1)):
			var dx := (i-cx)/float(w)
			var weight := 1.-dx*dx-yy
			if weight>0.:
				var darkness := shade.get_pixel(i,j).r
				var amount := 1.-(1.-darkness)*(1.-density*weight*weight)
				shade.set_pixel(i,j,Color(amount,0,0))

func bake() -> void:
	shade.generate_mipmaps()
	var map := ImageTexture.create_from_image(shade)
	for finish in finishes: finish.set_shader_parameter("cover",map)


func _init() -> void:
	rng.seed = 58194
	noise.seed = 38231
	noise.frequency = .029
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(384,384)
	image.generate_mipmaps()
	var clouds := ImageTexture.create_from_image(image)
	for i in 6:
		var mat := ShaderMaterial.new()
		mat.shader = GARDEN
		mat.set_shader_parameter("field_noise",clouds)
		mat.set_shader_parameter("surface",i)
		finishes.append(mat)

const BRIDGE := -6.84
static func path_height(p: Vector2) -> float:
	var dx := p.x-BRIDGE
	var h := floor_at(p.x,p.y)
	if absf(dx)>2.42 or absf(p.y-.08)>.92: return h
	return lerpf(.487-.077*dx*dx,h,smoothstep(2.21,2.42,absf(dx)))

static func lane(z: float) -> float:
	return -1.38*sin(z*.49)+.31*sin(z*.88)

static func crossing(x: float) -> float:
	var curve := .75*sin(x*.48)-.29*sin(x*.91)
	return lerpf(-.07,curve,smoothstep(2.36,4.76,absf(x-BRIDGE)))

static func margin(x: float,z: float) -> float:
	var a := absf(x-lane(z))-1.43-.18*sin(.95*z+.3)
	var b := absf(z-crossing(x))-1.17-.12*cos(1.6*x)
	var blend := maxf(0.,.92-absf(a-b))
	return minf(a,b)-blend*blend*.27+.09*sin(3.2*x+2.4*z)+.07*cos(5.5*z-x)+.045*sin(7.8*x-6.3*z)

static func stream(z: float) -> float:
	return -7.5+1.12*sin(.5*z-.14)+.62*cos(z*.79)

static func bank(x: float,z: float) -> float:
	return absf(x-stream(z))-1.12-.19*sin(z*1.02+.72)

static func level(x: float,z: float) -> float:
	var rise := .061*sin(x*.81+z*.37)+.052*sin(z*.91-.22*x)+.035*cos(z*1.25+x*.45)
	var mound := .22+.12*cos(x*1.46+z*.54)+.12*sin(.87*z-.31*x)
	var meadow := rise+smoothstep(.11,1.76,margin(x,z))*mound
	return lerpf(-.56,meadow,smoothstep(-.47,.49,bank(x,z)))

static func floor_at(x: float,z: float) -> float:
	return level(x,z)+.025*(1.0-smoothstep(-.30,.08,margin(x,z)))

func plant_ground(parent: Node) -> void:
	var soil := Batch.new()
	const N := 232
	const DZ := .16
	for j in N+1:
		for i in N+1:
			var x := (i-N*0.5)*DZ
			var z := (j-N*0.5)*DZ
			var col := Color.WHITE
			col.a = clampf(.5+margin(x,z)*.75,0.,1.)*smoothstep(.04,.54,bank(x,z))
			var p := soil.vertex(Vector3(x,level(x,z),z),col)
			if j>0 and i>0: soil.quad(p-N-2,p-N-1,p,p-1)
	soil.build(parent,"Loam and moss",finishes[0])
	var paving := Batch.new()
	var points := {}
	for j in range(-57,58):
		for i in range(-51,52):
			var x := (i+.41*posmod(j,2)+rng.randf_range(-.32,.32))*.366
			var z := (j+rng.randf_range(-.315,.315))*.329
			points[Vector2i(i,j)] = Vector2(x+.044*sin(z*4.8),z+.036*sin(x*4.))
	for j in range(-55,56):
		for i in range(-49,50):
			var c: Vector2 = points[Vector2i(i,j)]
			var m := margin(c.x,c.y)
			if m>rng.randf_range(-.235,.024) or bank(c.x,c.y)<.40: continue
			# Clip the cell by its neighbors' perpendicular bisectors.
			var ring := PackedVector2Array([Vector2(-.59,-.59),Vector2(.59,-.59),Vector2(.59,.59),Vector2(-.59,.59)])
			for dy in range(-2,3):
				for dx in range(-2,3):
					if dx==0 and dy==0: continue
					var d: Vector2 = points[Vector2i(i+dx,j+dy)]-c
					var limit := d.length_squared()*.5
					if limit>.4: continue
					var result := PackedVector2Array()
					var last := ring[-1]
					var a := last.dot(d)-limit
					for v in ring:
						var b := v.dot(d)-limit
						if (a>0)!=(b>0): result.append(last.lerp(v,a/(a-b)))
						if b<=0: result.append(v)
						a=b
						last=v
					ring=result
			_paver(paving,c,ring,m)
	paving.build(parent,"Water-worn limestone",finishes[1])

func _paver(mesh: Batch,c: Vector2,ring: PackedVector2Array,edge: float) -> void:
	var top := rng.randf_range(.019,.042)
	var tint := Color(STONE[rng.randi()%STONE.size()])
	var radius := rng.randf_range(.911,.987)-.38*smoothstep(-.45,.14,edge)
	var origin := mesh.vertex(Vector3(c.x,level(c.x,c.y)+top+.004,c.y),tint.lightened(.06))
	var n := ring.size()*3
	for i in ring.size():
		var corner := ring[i]
		var r := rng.randf_range(.09,.36)
		if rng.randf()<.15: corners.append(c+corner)
		var previous := ring[i-1] - corner
		var following := ring[(i+1)%ring.size()] - corner
		for t: float in [0.0, 0.5, 1.0]:
			var p: Vector2 = corner + r * ((1.0-t)*(1.0-t)*previous + t*t*following)
			p *= radius*rng.randf_range(.922,1.019)
			var dir := Vector3(p.x,0,p.y).normalized()
			var h := top+rng.randf_range(-.005,.002)
			var delta := rng.randf_range(.88,1.02)
			var foot: Vector2 = c + p
			var rim: Vector2 = c + p * .931
			var crown: Vector2 = c + p * .76
			mesh.vertex(Vector3(foot.x,level(foot.x,foot.y)-.012,foot.y),tint*.58,dir)
			mesh.vertex(Vector3(rim.x,level(rim.x,rim.y)+h-.009,rim.y),tint*delta,dir.lerp(Vector3.UP,.60).normalized())
			mesh.vertex(Vector3(crown.x,level(crown.x,crown.y)+h,crown.y),tint,dir.lerp(Vector3.UP,.91).normalized())
	for i in n:
		var a := origin+1+i*3
		var b := origin+1+((i+1)%n)*3
		mesh.quad(a,b,b+1,a+1)
		mesh.quad(a+1,b+1,b+2,a+2)
		mesh.tri(a+2,b+2,origin)
