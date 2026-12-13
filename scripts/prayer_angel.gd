extends "res://scripts/miniature.gd"
## Small winged attendants, lit with the same palette shader as the traveler.
const IVORY := Color("#fff9e9")
const PLUME := Color("#e6e3ff")
const GOLD := Color("#ffbf44")
const SKIN := Color("#ffca9f")
const HAIR := Color("#ffcc65")
const INK := Color("#5d302b")

var wings: Array[Node3D] = []
var arms: Array[Node3D] = []
var face: Node3D
var halo: MeshInstance3D

func _ready() -> void:
	# A bell-shaped robe with a double hem and small slippers.
	taper(self,Vector3(0,-.43,0),Vector3(.85,.86,.74),.26,.52,IVORY)
	taper(self,Vector3(0,-.83,0),Vector3(.91,.067,.79),.49,.51,GOLD)
	taper(self,Vector3(0,-.36,0),Vector3(.69,.07,.58),.48,.5,GOLD)
	oval(self,0,-.12,0,.63,.5,.48,IVORY)
	oval(self,0,-.135,.236,.18,.19,.07,GOLD)
	oval(self,0,-.125,.26,.112,.13,.063,Color("#ee5292"))
	face = joint(self,Vector3(0,.4,.03))
	oval(face,0,.06,-.09,1.03,1.05,.97,Color("#de8736"))
	oval(face,0,0,.048,.98,.91,.91,SKIN)
	oval(face,0,.26,-.025,1.05,.73,1.,HAIR)
	for side in [-1.,1.]:
		_wing(side)
		oval(self,side*.16,-.91,.04,.23,.26,.27,GOLD)
		var sleeve := joint(self,Vector3(side*.24,-.08,.085))
		arms.append(sleeve)
		oval(sleeve,0,-.12,.065,.26,.4,.29,IVORY)
		oval(sleeve,-side*.064,-.24,.171,.23,.175,.2,GOLD)
		oval(sleeve,-side*.15,-.275,.226,.19,.245,.215,SKIN)
		oval(face,side*.42,.022,.18,.23,.62,.34,HAIR).rotation.z = side*.18
		oval(face,side*.45,-.16,.125,.27,.29,.31,Color("#efaa43"))
		oval(face,side*.26,.32,.318,.52,.31,.31,HAIR).rotation.z = -side*.76
		oval(face,side*.29,-.124,.402,.153,.084,.032,Color("#ff936f"))
		# Curved closed eyelids.
		var lid := Vector3(side*.185,-.046,.477)
		stripe(face,lid+Vector3(-side*.078,.04,.004),lid,.036,INK)
		stripe(face,lid,lid+Vector3(side*.103,.045,-.046),.036,INK)
	oval(face,-.032,.387,.357,.33,.43,.26,Color("#ffe393")).rotation.z = -.68
	oval(face,0,-.196,.458,.069,.034,.028,INK)
	var ring := TorusMesh.new()
	ring.inner_radius = .377
	ring.outer_radius = .47
	ring.rings = 32
	halo = _piece(self,ring,Vector3(0,1.17,0),Vector3.ONE,GOLD)
	halo.rotation.x = .14

func _wing(side: float) -> void:
	var shoulder := joint(self,Vector3(.18*side,-.04,-.17))
	wings.append(shoulder)
	# The overlapping flight feathers fan from a pitched shoulder.
	for i in 5:
		var root := Vector3(.18*side,-i*.043,.012*i)
		var tip := Vector3((1.61-i*.143)*side,.96-i*.34,-.24+i*.074)
		var mid := root.lerp(tip,.5)
		var feather := oval(shoulder,mid.x,mid.y,mid.z,.31,root.distance_to(tip),.187,PLUME if i%2 else IVORY)
		feather.quaternion = Quaternion(Vector3.UP,root.direction_to(tip))
	oval(shoulder,.485*side,.035,.058,1.07,.66,.31,IVORY).rotation.z = side*.35
	for i in 3:
		oval(shoulder,(.39+.18*i)*side,.155-.12*i,.22,.57,.235,.127,PLUME if i==1 else IVORY).rotation.z = side*(.48-i*.22)

func fly(time: float, side: float, blessing: float) -> void:
	var beat := sin(time*9.3 + side*.41)
	rotation.y = -side*(.34+.23*blessing)
	rotation.z = -side*(.05+.03*beat)
	face.rotation.x = .035 + blessing*.155
	halo.position.y = 1.16 + .036 * sin(time*4.7)
	for i in 2:
		var sign_x := i*2 - 1
		wings[i].rotation.z = sign_x*(.09+.28*beat)
		wings[i].rotation.y = sign_x*(.26+.32*cos(time*9.3+side*.41))
		arms[i].rotation.x = -.88 + .45*blessing
		arms[i].rotation.z = sign_x * (.5*blessing)
