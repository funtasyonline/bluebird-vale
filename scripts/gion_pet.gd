extends "res://scripts/miniature.gd"
## Articulated miniatures, built once per actor. The body is centered at
## ground level and faces forward along +Z like the imported cast.
const IDS = preload("res://scripts/pet_stats.gd").GION
const INK := Color("#22162e")
const CREAM := Color("#fff0ce")
const BRASS := Color("#df9234")
const SUN := Color("#ffdf68")
const PINK := Color("#ff9196")
var id: String
var body: Node3D
var head: Node3D
var eyes: Node3D
var legs: Array[Node3D] = []
var flaps: Array[Node3D] = []
var tail: Node3D
var base: Vector3

func build(key: String) -> void:
	id=key
	body=joint(self,Vector3.ZERO)
	match id:
		"wood_rat": _rat()
		"metal_slug": _slug()
		"water_spider": _bug(true)
		"fire_beetle": _bug(false)
		"earth_slime": _slime()
		"light_bull": _grazer(true)
		"dark_sheep": _grazer(false)
	base=head.position

func _face(spacing: float, y: float, z: float, size := .155) -> void:
	eyes=joint(head,Vector3(0,y,z))
	for side in [-1,1]:
		oval(eyes,side*spacing,0,0,size*.77,size,size*.65,INK)
		oval(eyes,side*spacing-.012,size*.22,size*.28,size*.29,size*.31,size*.25,Color.WHITE)

func _paws(height: float, width: float, length: float, fur: Color, foot: Color) -> void:
	for k in 4:
		var paw:=joint(body,Vector3(width*(-1 if k%2 else 1),height,length*(-1 if k<2 else 1)))
		legs.append(paw)
		oval(paw,0,-height*.38,0,.27,height,.28,fur)
		oval(paw,0,-height+.105,.038,.26,.21,.31,foot)

func _rat() -> void:
	var fur:=Color("#b36a32")
	_paws(.35,.228,.28,fur,Color("#f1ae70"))
	oval(body,0,.47,-.12,.87,.84,1.09,fur)
	oval(body,0,.42,.14,.74,.66,.82,CREAM)
	tail=joint(body,Vector3(0,.38,-.53))
	stripe(tail,Vector3.ZERO,Vector3(0,.07,-.55),.075,PINK)
	stripe(tail,Vector3(0,.07,-.55),Vector3(.21,.28,-.74),.06,PINK)
	oval(tail,.26,.32,-.76,.21,.33,.07,Color("#7eb630")).rotation.z=-.72
	head=joint(body,Vector3(0,.78,.38))
	oval(head,0,0,0,.97,.82,.83,fur)
	for s in [-1,1]:
		var ear:=joint(head,Vector3(.34*s,.28,-.09))
		flaps.append(ear)
		oval(ear,0,0,0,.46,.49,.18,Color("#773b28"))
		oval(ear,0,0,.07,.33,.36,.09,PINK)
		oval(head,s*.108,-.10,.346,.31,.28,.235,CREAM)
		var leaf:=oval(head,.14*s,.405,.025,.23,.44,.125,Color("#78ba39"))
		leaf.rotation.z=-s*.87
		leaf.rotation.x=.32
		oval(head,.22*s,-.355,.18,.32,.165,.30,Color("#437b32")).rotation.z=.47*s
	_face(.205,.032,.351)
	oval(head,0,-.045,.487,.142,.104,.102,INK)
	oval(head,0,-.216,.448,.084,.116,.05,Color.WHITE)

func _slug() -> void:
	var skin:=Color("#528999")
	oval(body,0,.152,0,.96,.315,1.70,Color("#234765"))
	oval(body,0,.25,0,1.03,.29,1.64,Color("#9de6df"))
	for i in 4:
		var z:=.01-.19*i
		var plate:=Color("#cee4fa") if i%2==0 else Color("#758bae")
		oval(body,0,.418,z,1.03-i*.085,.93-i*.111,.49,plate)
		oval(body,0,.423,z-.093,1.035-i*.085,.92-i*.11,.34,BRASS)
		for s in [-1,1]: oval(body,s*(.49-.045*i),.46,z,.084,.102,.102,SUN)
	head=joint(body,Vector3(0,.515,.427))
	oval(head,0,0,0,.92,.806,.79,skin)
	oval(head,0,-.092,.232,.775,.533,.40,Color("#bdf4ef"))
	for s in [-1,1]:
		var stalk:=joint(head,Vector3(.19*s,.218,.082))
		flaps.append(stalk)
		stripe(stalk,Vector3.ZERO,Vector3(.087*s,.302,.018),.078,INK)
		oval(stalk,.087*s,.30,0,.205,.207,.205,SUN)
	_face(.177,.002,.396,.17)
	oval(head,0,-.13,.421,.107,.055,.042,INK)

func _bug(spider: bool) -> void:
	var shell:=Color("#1468b1") if spider else Color("#c41f32")
	var light:=Color("#55eaff") if spider else Color("#ff972b")
	var count:=4 if spider else 3
	scale=Vector3(.89,1.,.90)
	for i in count:
		for s in [-1,1]:
			var z:=float(i)/(count-1)-.5
			var leg:=joint(body,Vector3(.28*s,.40,z*.64))
			legs.append(leg)
			var knee:=Vector3(.377*s,.162,z*.63)
			var toe:=Vector3((.498-.23*absf(z))*s,-.36,z*.97)
			stripe(leg,Vector3.ZERO,knee,.108,INK)
			stripe(leg,knee,toe,.099,INK)
			oval(leg,knee.x,knee.y,knee.z,.158,.159,.167,light)
			oval(leg,toe.x,toe.y,toe.z,.135,.11,.16,shell)
	oval(body,0,.578,-.207,1.22,1.072,1.15,shell)
	for s in [-1,1]:
		oval(body,s*.245,.781,-.182,.687,.657,1.02,Color("#209dce") if spider else Color("#fa4922"))
		for j in 3:
			oval(body,s*(.302+.16*sin(j*1.4)),1.064-.038*j,-.49+j*.235,.151,.112,.16,light if spider else INK)
	oval(body,0,.997,-.60,.265,.254,.27,light)
	head=joint(body,Vector3(0,.533,.415))
	oval(head,0,0,0,1.,.787,.78,Color("#18294b") if spider else INK)
	for s in [-1,1]:
		oval(head,.21*s,0,.318,.265,.331,.158,light)
		oval(head,.14*s,-.193,.325,.15,.20,.155,CREAM)
	_face(.212,0,.397,.198)
	if spider:
		for s in [-1,1]: oval(head,s*.12,.205,.326,.116,.128,.10,Color("#b2ffff"))
	else:
		taper(head,Vector3(0,.422,.24),Vector3(.26,.675,.25),.08,.53,BRASS).rotation.x=.18
		for s in [-1,1]: taper(head,Vector3(.076*s,.694,.30),Vector3(.127,.228,.13),.04,.54,SUN).rotation.z=-s*.56

func _slime() -> void:
	oval(body,0,.305,0,1.35,.61,1.15,Color("#804324"))
	head=joint(body,Vector3(0,.554,0))
	oval(head,0,-.027,0,1.244,.966,1.098,Color("#df873a"))
	oval(head,0,-.145,.287,1.047,.641,.593,Color("#ffc365"))
	_face(.246,-.038,.509,.188)
	oval(head,0,-.154,.571,.108,.076,.046,INK)
	for i in 5:
		var angle:=i*TAU/5.
		taper(head,Vector3(.278*cos(angle),.395,.215*sin(angle)),Vector3(.33,.30,.31),.29,.54,Color("#9e562c"),6)
	taper(head,Vector3(0,.547,0),Vector3(.36,.402,.38),.06,.55,SUN,5).rotation.z=-.22
	for s in [-1,1]: oval(head,s*.361,-.131,.476,.163,.063,.059,Color("#fb764f"))

func _grazer(bull: bool) -> void:
	var fur:=CREAM if bull else Color("#483266")
	var skin:=Color("#ffd68c") if bull else Color("#241c41")
	_paws(.55,.32,.34,fur,Color("#5b3343") if bull else INK)
	oval(body,0,.724,-.06,1.22,1.093,1.52,fur)
	tail=joint(body,Vector3(0,.91,-.68))
	stripe(tail,Vector3.ZERO,Vector3(0,-.38,-.205),.084,fur)
	oval(tail,0,-.393,-.204,.243,.293,.262,BRASS if bull else Color("#ba8bef"))
	head=joint(body,Vector3(0,.998,.498))
	oval(head,0,0,0,1.072,1.018,.943,skin)
	for s in [-1,1]:
		var ear:=joint(head,Vector3(.456*s,.144,0))
		flaps.append(ear)
		oval(ear,.14*s,0,0,.413,.218,.208,fur)
		oval(ear,.14*s,0,.065,.27,.133,.127,PINK)
		if bull:
			taper(head,Vector3(s*.454,.398,-.052),Vector3(.329,.624,.349),.025,.5,BRASS).rotation.z=-s*.59
			taper(head,Vector3(s*.587,.598,-.05),Vector3(.156,.255,.164),.01,.5,SUN).rotation.z=-s*.59
			oval(head,s*.235,.021,.36,.258,.302,.187,CREAM)
		else:
			for i in 9:
				var angle:=i*.576
				var radius:=.262-i*.018
				oval(head,s*(.51+cos(angle)*radius),.17+sin(angle)*radius,.136+i*.025,.185,.187,.213,Color("#ac76ed"))
	if bull:
		oval(head,0,-.20,.394,.796,.423,.367,Color("#ffa382"))
		for s in [-1,1]: oval(head,.15*s,-.179,.561,.093,.084,.056,Color("#72303a"))
		oval(head,0,.326,.392,.185,.29,.131,SUN)
		oval(head,0,-.46,.20,.245,.238,.255,BRASS)
	else:
		for i in 11:
			var a:=i*TAU/11.
			oval(body,.489*cos(a),.864,-.14+.54*sin(a),.505,.672,.549,fur.lightened(.07*(i%2)))
		for i in 5:
			oval(head,(i-2)*.183,.418-.033*absf(i-2),.168,.389,.406,.428,Color("#755498"))
		oval(head,0,-.13,.453,.105,.076,.078,PINK)
	_face(.232,.049,.438,.158)
	if not bull:
		for s in [-1,1]: oval(eyes,.232*s,.00,.034,.08,.126,.07,SUN)

func pose(stride: float, walking: bool, time: float, hit: float) -> void:
	var wave:=sin(stride) if walking else 0.
	var breath:=sin(time*3.2)
	eyes.scale.y=.1 if fmod(time+.47,4.17)<.116 else 1.
	head.position=base+Vector3(0,.019*breath+.037*wave,0)
	head.rotation.x=.051*breath+hit*.26
	body.position=Vector3(0,absf(wave)*.068,hit*.19)
	body.rotation.z=.052*wave
	body.rotation.x=.136*hit
	if id in ["earth_slime","metal_slug"]:
		var squash:=.04*breath+.12*wave-.12*absf(hit)
		body.scale=Vector3(1.-squash*.52,1.+squash,1.-squash*.44)
		if id=="earth_slime": body.position.y+=maxf(0.,wave)*.257
		else: head.position.z+=.1*wave
	for i in legs.size():
		var phase:=stride+PI*((i%2+floori(i/2.))%2)
		var leg:=legs[i]
		leg.rotation.x=.55*sin(phase) if walking else 0.
		if legs.size()>4:
			leg.rotation.x*=.36
			leg.rotation.y=.27*sin(phase) if walking else 0.
			leg.position.y=.40+.078*maxf(0.,cos(phase)) if walking else .40
	for i in flaps.size():
		flaps[i].rotation.z=(1 if i==0 else -1)*(.16*breath+.19*wave)
	if tail: tail.rotation.y=.48*sin(time*4.6)+.24*wave
