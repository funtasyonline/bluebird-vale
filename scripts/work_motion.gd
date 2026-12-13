extends RefCounted
## Animated in the traveler's body space (+Z forward). The same station,
## grip targets and elbow bends scale with each race's proportions.
const Work = preload("res://scripts/work_skills.gd")
const Gathering = preload("res://scripts/work_gathering.gd")
const Processing = preload("res://scripts/work_processing.gd")
const Crafts = preload("res://scripts/work_crafts.gd")
const Figure = preload("res://scripts/figure.gd")

# Keep the grip on the same side of the shaft throughout a stroke, including
# when the tip crosses perpendicular to the forearm.
const OVERHAND = ["farming","harvesting","hunting","mining","woodcutting",
	"gemcutting","metalworking","weaving","abacus","axe","swordmaking",
	"armors","helmetmaking","leathermaking","robemaking"]

var f: Figure
var skill: String
var tool: String
var grip: Node3D
var site: Node3D
var palms: Array[Node3D]
var craft: Crafts
var sparks: Array[Node3D]
var special: bool
var reel := 0.

func _init(figure: Figure, id: String, recipe: int) -> void:
	f = figure
	skill = id
	tool = Work.tool(skill,recipe)
	special = tool.begins_with("Special ")
	palms = [f.elbows[0].get_node("HandL"),f.elbows[1].get_node("HandR")]
	site = f.joint(f.body,Vector3(0,0,.91))
	grip = f.joint(f.body,Vector3.ZERO)
	grip.name = tool
	if id == "fishing": return # The line crosses the portrait and ends in the pond.
	if id in Work.GROUPS.Gathering:
		site.position.z = 1.13
		Gathering.build(f,id,Work.TOOLS[id] if special else tool,grip,site)
		if special:
			f.taper(grip,Vector3(0,.16,0),Vector3(.18,.08,.18),.46,.56,Color("#ffe459"),8)
			f.oval(grip,.07,.16,0,.11,.125,.11,Color("#15fff2"))
	elif id in Work.GROUPS.Processing:
		Processing.build(f,id,grip,site)
		if id == "weaving": site.position.z = .8
	else:
		craft = Crafts.new(f,id,grip,site)
	if id in ["mining","woodcutting","axe","swordmaking","armors","helmetmaking","gemcutting","metalworking"]:
		var tint := Color("#fff265")
		if id in ["mining","gemcutting"]: tint = Color("#91ffff")
		if id == "woodcutting": tint = Color("#ffbf62")
		for i in 5:
			sparks.append(f.taper(site,Vector3.ZERO,Vector3.ONE,.25,.48,tint,4))

# A two-link reach. Solve before placing the prop, so even an out-of-reach
# target leaves the tool in the hand. The elbows bend outward and back.
func _reach(i: int, target: Vector3) -> void:
	var arm := f.arms[i]
	var elbow := f.elbows[i]
	var wrist := palms[i]
	var delta := f.chest.transform.affine_inverse() * target - arm.position
	var a := elbow.position.length()
	var b := wrist.position.length()
	var d := clampf(delta.length(),absf(a-b)+.001,a+b-.001)
	var ray := delta.normalized()
	var along := (a*a - b*b + d*d) / (2.*d)
	var pole := Vector3(.64*(2*i-1),-1.,-.9).slide(ray).normalized()
	var bend := ray*along + pole*sqrt(maxf(0.,a*a-along*along))
	arm.quaternion = Quaternion(elbow.position.normalized(),bend.normalized())
	var forearm := arm.basis.inverse() * (ray*d-bend)
	elbow.quaternion = Quaternion(wrist.position.normalized(),forearm.normalized())

func _hold(right: Vector3, rotation: Vector3, left: Vector3, lean: float, turn := -.15) -> void:
	f.chest.rotation = Vector3(lean,turn,-turn*.17)
	f.head.rotation = Vector3(.14-.48*lean,-turn*.6,.045*turn)
	if f.robe_hem:
		f.robe_hem.rotation.x = -.88*lean
		f.robe_hem.rotation.y = -.82*turn
	_reach(0,left)
	_reach(1,right)
	grip.rotation = rotation
	# Turn the closed palm around the handle without spinning the sleeve.
	var wrist := palms[1]
	var fist := wrist.get_node("GripR") as Node3D
	var forearm := f.chest.basis * f.arms[1].basis * f.elbows[1].basis
	var axis := forearm.inverse() * grip.basis.y
	if skill in OVERHAND: axis = -axis
	var twist := Quaternion(fist.basis.y.normalized(),axis.normalized())
	wrist.quaternion = Quaternion.IDENTITY.slerp(twist,minf(1.,1.22/maxf(.001,twist.get_angle())))
	grip.position = f.body.to_local(fist.global_position)

func _burst(phase: float, height: float) -> void:
	var t := phase * 3.1
	for i in sparks.size():
		var shard := sparks[i]
		shard.visible = t < 1.
		if not shard.visible: continue
		var angle := i*2.4
		shard.position = Vector3(cos(angle)*t*.44,height+.6*sin(t*PI*.85),sin(angle)*t*.38)
		shard.rotation.z = t*4.+angle
		shard.scale = Vector3(.137,.245,.137)*(1.-t*t)

# A full windup, quicker downward stroke and short settle at contact.
static func _lift(t: float) -> float:
	return smoothstep(.08,.68,t) * (1.-smoothstep(.68,1.,t))

func pose(seconds: float) -> void:
	var t := seconds / Work.SECONDS
	var a := TAU*t
	if skill in Work.GROUPS.Gathering: _gather(t,a)
	elif skill in Work.GROUPS.Processing: _process_materials(t,a)
	else: _make(t,a)

func _gather(t: float, a: float) -> void:
	var sweep := sin(a*2)
	var beat := fposmod(t*2.,1.)
	var lift := _lift(beat)
	match skill:
		"fishing":
			reel = smoothstep(.51,.66,t)*(1.-smoothstep(.73,.98,t))
			var right := Vector3(.13,1.22+.34*reel+.04*sweep,.61-.24*reel)
			var winding := Vector3(-.18,.1*sin(a*6)-.09,.1*cos(a*6))
			_hold(right,Vector3(.94-.4*reel,-.1,0),right+winding,.18-.28*reel)
			f.head.rotation.x = .03
		"farming":
			if tool == "Hoe":
				# Raise, plant the edge, then draw the furrow back.
				var pull := sin(beat*PI)*.25
				var hand := Vector3(.2,1.02+.43*lift,.55-pull)
				var angle := Vector3(2.16-.98*lift,-.2,0)
				_hold(hand,angle,hand+Basis.from_euler(angle).y*.24,.41-.32*lift)
			else:
				var close := pow(maxf(0.,cos(a*4)),3.)
				_hold(Vector3(.24+.15*sweep,1.11+.12*cos(a*2),.51+.09*close),
					Vector3(1.98,-.36-.32*sweep,.05),Vector3(-.29,1.05,.6),.24+.1*close)
				_snip(close)
		"harvesting":
			# Scoop under a plant, twist and lift it toward the other palm.
			var scoop := .5-.5*cos(2*a)
			_hold(Vector3(.23+.15*sweep,.94+.46*scoop,.61-.22*scoop),
				Vector3(2.6-1.6*scoop,-.22-.34*sweep,-.15),Vector3(-.27,1.02+.2*scoop,.61),
				.58-.5*scoop,-.17-.14*sweep)
		"hunting":
			var draw := .5-.5*cos(3*a)
			_hold(Vector3(.18+.32*draw,1.135+.075*sin(a*3),.62-.26*draw),
				Vector3(2.05+.15*sin(3*a),-.46+.28*draw,-.1),Vector3(-.24,1.,.65),
				.35-.15*draw,-.3+.39*draw)
		"mining":
			var hand := Vector3(.21,1.23+.61*lift,.43-.11*lift)
			var angle := Vector3(1.956-1.25*lift,-.23-.12*lift,-.07*lift)
			_hold(hand,angle,hand+Basis.from_euler(angle).y*.22,.36-.45*lift,-.19+.14*lift)
			_burst(beat,.54)
		"woodcutting":
			# Sweep diagonally from the right shoulder across the log.
			var hand := Vector3(.19+.27*lift,1.28+.35*lift,.33+.16*lift)
			var angle := Vector3(1.83-.94*lift,-.22+.4*lift,.25*lift)
			_hold(hand,angle,hand+Basis.from_euler(angle).y*.23,.26-.19*lift,-.41+.67*lift)
			_burst(beat,.73)

func _snip(close: float) -> void:
	for i in 2:
		grip.get_child(i).rotation.x = (1-2*i)*(.35-.34*close)

func _process_materials(t: float, a: float) -> void:
	var circle := Vector3(cos(3*a),0,sin(3*a))
	var support := Vector3(-.3,1.02,.62)
	match skill:
		"apothecary":
			var pound := .5-.5*cos(6*a)
			_hold(Vector3(.12,1.16+.34*pound,.62)+circle*.09,Vector3(-.66+.3*pound,0,-.32),
				support,.24+.13*(1.-pound),-.25-.13*circle.z)
		"brewing":
			var paddle := Vector3(.06,1.45+.06*cos(4*a),.58)+Vector3(.22*cos(2*a),0,.15*sin(2*a))
			var angle := Vector3(-.54+.16*sin(2*a),0,-.21*cos(2*a))
			_hold(paddle,angle,paddle-Basis.from_euler(angle).y*.25,.23+.13*sin(2*a),-.24+.24*cos(2*a))
		"cooking":
			var scoop := pow(.5+.5*cos(a*2),3.)
			_hold(Vector3(.18,1.185+.49*scoop,.62)+circle*.135,
				Vector3(-.74-.86*scoop,0,-.28+.36*circle.x),support,.31-.32*scoop,-.24+.2*circle.x)
		"gemcutting":
			var stroke := sin(5*a)
			_hold(Vector3(.31+.21*stroke,1.24+.06*stroke,.55-.12*stroke),
				Vector3(1.8,-.76,-.08),support,.26-.12*stroke,-.27+.19*stroke)
			_burst(fposmod(5*t+.25,1.),1.14)
		"metalworking":
			var raise := .5-.5*cos(a*2)
			_hold(Vector3(.24,1.24+.23*raise,.4+.16*raise),
				Vector3(2.17-.97*raise,-.32+.54*sin(a*2),0),Vector3(-.43,.98,.24),
				.32-.31*raise,-.19+.27*sin(a*2))
			_burst(fposmod(2*t,1.),.87)
		"weaving":
			# Pass the shuttle across the warp and beat the new row down.
			var pass_x := sin(2*a)
			var press := pow(absf(pass_x),5.)
			_hold(Vector3(.19+.32*pass_x,1.543-.234*press,.67),Vector3(1.79,-.86,0),
				Vector3(-.37+.18*pass_x,1.16+.22*press,.65),.23+.13*press,-.29+.18*pass_x)

func _make(t: float, a: float) -> void:
	var brace := Vector3(-.33,1.,.663)
	var wave := sin(3*a)
	var lift := .5-.5*cos(3*a)
	match skill:
		"abacus":
			var slide := sin(2*a)
			craft.beads.position.x = .18*slide
			_hold(Vector3(.28+.21*slide,1.456+.087*wave,.524),
				Vector3(2.394,-.58+.19*wave,0),Vector3(-.45,1.08,.57),.19,-.22+.24*slide)
		"axe","swordmaking","armors","helmetmaking":
			_hammer(t,a,brace)
		"blade":
			# Burnish the surface in overlapping circles.
			_hold(Vector3(.087+.24*wave,1.29,.65+.106*cos(3*a)),Vector3(-.46,0,-.32*wave),
				brace,.29+.08*cos(3*a),-.28+.26*wave)
		"fightinggloves":
			var tap := _lift(fposmod(t*4.,1.))
			var hand := Vector3(.195,1.406+.397*tap,.64-.12*tap+.073*sin(a))
			_hold(hand,Vector3(-.47+.21*tap,0,-.08),hand+Vector3(-.21,.112,0),.24-.21*tap)
		"macemaking":
			# Guide the chisel with the other palm.
			var hand := Vector3(.084+.33*lift,1.49+.161*lift,.611-.12*lift)
			var angle := Vector3(-.61,0,-.35-.34*lift)
			_hold(hand,angle,hand-Basis.from_euler(angle).y*.26,.31-.24*lift,-.32+.28*lift)
		"whipmaking":
			var hand := Vector3(.18+.246*wave,1.475+.24*sin(6*a),.623-.09*wave)
			_hold(hand,Vector3(-.44,0,-.66*wave),Vector3(-.24-.146*wave,1.23,.62),
				.15+.12*wave,-.26+.26*wave)
			craft.pull(Vector3(-.468,1.169,.91),grip.transform*Vector3.DOWN*.36)
		"magebook":
			var line := fposmod(t*3.,1.)
			var write := smoothstep(0.,.73,line)-smoothstep(.79,1.,line)
			var flip := pow(sin(PI*line),2.)
			_hold(Vector3(.052+.266*write,1.375-.126*flip+.045*sin(12*a),.62+.067*wave),
				Vector3(-.65+.24*wave,0,-.31-.17*sin(12*a)),brace,.38-.11*write,-.32+.21*write)
		"glovemaking":
			var pull := pow(lift,1.4)
			_hold(Vector3(.058+.55*pull,1.377+.45*pull,.628-.29*pull),
				Vector3(-.69+1.1*pull,0,-.69*pull),brace,.32-.35*pull,-.34+.54*pull)
			craft.pull(Vector3(.052,1.073,.86),grip.transform*(Vector3.UP*.393))
		"jewelmakin":
			_hold(Vector3(.14+.13*wave,1.61+.1*cos(6*a),.583),Vector3(-.72,.78*wave,-.36-.33*wave),
				Vector3(-.184,1.276,.61),.12+.07*wave,-.23-.132*wave)
		"hatmaking":
			# Sweep the brush up and over the crown.
			_hold(Vector3(.164+.284*wave,1.471+.223*absf(cos(3*a)),.65+.075*wave),
				Vector3(-.52,-.76*wave,-.67*wave),Vector3(-.422,1.16,.572),
				.146+.098*wave,-.19+.196*wave)
		"carpentry":
			var plane := smoothstep(.0,.64,fposmod(3*t,1.))-smoothstep(.64,1.,fposmod(3*t,1.))
			var hand := Vector3(.435-.59*plane,1.34+.134*maxf(0.,-wave),.626+.092*plane)
			_hold(hand,Vector3(-.25,0,-.185*wave),hand-Vector3(.309,.031,0),
				.176+.211*plane,-.05-.37*plane)
		"leathermaking":
			_hold(Vector3(.197+.125*wave,1.23+.099*wave,.594-.158*cos(3*a)),
				Vector3(2.03+.192*wave,-.27,0),brace,.265-.115*cos(3*a),-.19-.135*wave)
		"robemaking":
			var trim := .5-.5*cos(a)
			_hold(Vector3(.47-.56*trim,1.183+.093*sin(a),.521),
				Vector3(1.916,-.75+.51*trim,.14),Vector3(-.41,1.04,.65-.11*trim),
				.211+.147*trim,-.08-.284*trim)
			_snip(pow(.5+.5*cos(6*a),2.))
		"shieldmaking":
			_hold(Vector3(.14+.24*sin(2*a),1.437+.083*wave,.566+.12*wave),
				Vector3(-.728-.117*wave,.23,-.135),Vector3(-.43,1.13,.61),
				.193+.106*wave,-.24+.186*sin(2*a))
		"shoemaking":
			var pierce := pow(.5+.5*cos(5*a),2.)
			_hold(Vector3(.272+.08*wave,1.641-.207*pierce,.512+.164*pierce),
				Vector3(-.818+.231*pierce,-.1,-.313),Vector3(-.23,1.244,.63),
				.208+.144*pierce,-.148+.134*wave)

func _hammer(t: float, a: float, brace: Vector3) -> void:
	var beat := fposmod(t*2.,1.)
	var lift := _lift(beat)
	var surface := 1.03
	var hand := Vector3(.18,1.271,.391)
	var swing := Vector3(1.58,-.286,0)
	var lean := .286
	var turn := -.25
	match skill:
		"axe":
			# A slow, two-handed overhead stroke.
			hand += Vector3(.057,.637,.125)*lift
			swing.x -= .991*lift
			brace = hand+Basis.from_euler(swing).y*.219
			lean -= .38*lift
		"swordmaking":
			# Each heavy tap has a shorter rebound tap.
			var second := beat>=.5
			beat = fposmod(beat*2.,1.)
			lift = _lift(beat)*(.46 if second else 1.)
			hand += Vector3(.179*sin(a),.371*lift,.123)
			swing += Vector3(-.746*lift,-.33*lift,.21*lift)
			lean -= .26*lift
			turn += .164*sin(a)
		"armors":
			beat = fposmod(t*5.,1.)
			lift = _lift(beat)
			surface = 1.105
			hand += Vector3(.238*sin(a),.266*lift,.075)
			swing += Vector3(-.47*lift,-.246*sin(a),-.112*sin(a))
			turn += .242*sin(a)
			lean -= .15*lift
		"helmetmaking":
			beat = fposmod(t*3.,1.)
			lift = _lift(beat)
			surface = 1.23
			hand += Vector3(.184*cos(a),.198+.374*lift,.09)
			swing += Vector3(-.648*lift,-.182*cos(a)-.24*lift,-.243*cos(a)+.19*lift)
			lean -= .26*lift
			brace.y += .18
	_hold(hand,swing,brace,lean,turn)
	_burst(beat,surface)
