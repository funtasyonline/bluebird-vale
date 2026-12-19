extends Node3D
## Gion and grassland companions are sculpted meshes on named pivots. Every
## instance shares its mesh data and glaze. Only the pose belongs to the actor.
const GRASSLANDS = ["metal_rat","earth_hedgehog","metal_spider","earth_butterfly","metal_wolf","earth_lion","fire_bull","earth_poli","fire_crab","mud_eagle"]
const VALLEY = ["dark_beetle","wisp","black_bull","light_mouse","night_monkey","angel_butterfly"]
const WESTERN = ["evil_vulture","light_beetle","light_sheep","night_eagle"]
const IDS = preload("res://scripts/pet_stats.gd").GION + GRASSLANDS + VALLEY + WESTERN
const PAINT = preload("res://assets/cast/gion/companion.gdshader")
const FORMS = {
	"wood_rat":preload("res://assets/cast/gion/wood_rat.glb"),
	"metal_slug":preload("res://assets/cast/gion/metal_slug.glb"),
	"water_spider":preload("res://assets/cast/gion/water_spider.glb"),
	"fire_beetle":preload("res://assets/cast/gion/fire_beetle.glb"),
	"earth_slime":preload("res://assets/cast/gion/earth_slime.glb"),
	"light_bull":preload("res://assets/cast/gion/light_bull.glb"),
	"dark_sheep":preload("res://assets/cast/gion/dark_sheep.glb"),
	"metal_rat":preload("res://assets/cast/gion/metal_rat.glb"),
	"earth_hedgehog":preload("res://assets/cast/gion/earth_hedgehog.glb"),
	"metal_spider":preload("res://assets/cast/gion/metal_spider.glb"),
	"earth_butterfly":preload("res://assets/cast/gion/earth_butterfly.glb"),
	"metal_wolf":preload("res://assets/cast/gion/metal_wolf.glb"),
	"earth_lion":preload("res://assets/cast/gion/earth_lion.glb"),
	"fire_bull":preload("res://assets/cast/gion/fire_bull.glb"),
	"earth_poli":preload("res://assets/cast/gion/earth_poli.glb"),
	"fire_crab":preload("res://assets/cast/gion/fire_crab.glb"),
	"mud_eagle":preload("res://assets/cast/gion/mud_eagle.glb"),
	"dark_beetle":preload("res://assets/cast/gion/dark_beetle.glb"),
	"angel_butterfly":preload("res://assets/cast/gion/angel_butterfly.glb"),
	"light_mouse":preload("res://assets/cast/gion/light_mouse.glb"),
	"black_bull":preload("res://assets/cast/gion/black_bull.glb"),
	"night_monkey":preload("res://assets/cast/gion/night_monkey.glb"),
	"wisp":preload("res://assets/cast/gion/wisp.glb"),
	"evil_vulture":preload("res://assets/cast/gion/evil_vulture.glb"),
	"light_beetle":preload("res://assets/cast/gion/light_beetle.glb"),
	"light_sheep":preload("res://assets/cast/gion/light_sheep.glb"),
	"night_eagle":preload("res://assets/cast/gion/night_eagle.glb"),
}
static var glaze: ShaderMaterial
static var smoke: ShaderMaterial
static var soot: ShaderMaterial
static var violet: ShaderMaterial
var id:String
var body:Node3D
var head:Node3D
var eyes:Node3D
var legs:Array[Node3D]=[]
var rests:Array[Vector3]=[]
# Resting contact centers, measured from each mesh pivot during setup.
var soles:Array[Vector3]=[]
var flaps:Array[Node3D]=[]
var glints:Array[Node3D]=[]
var tail:Node3D
var crest:Node3D
var mark:Vector3
var base:Vector3
var _glints:ShaderMaterial

func build(key:String) -> void:
	id=key
	var rig:Node3D=FORMS[id].instantiate()
	add_child(rig)
	body=rig.get_node("Body")
	head=body.get_node("Head")
	eyes=head.get_node("Eyes")
	crest=rig.find_child("Crest",true,false)
	tail=body.get_node_or_null("Tail")
	base=head.position
	mark=crest.position
	for i in 8:
		var leg:Node3D=body.get_node_or_null("Leg%d"%i)
		if leg:
			legs.append(leg)
			# Give the sheep a little clearance between the fleece and the
			# cloven hooves, even when viewed from the rear.
			if id in ["dark_sheep","light_sheep"]: leg.scale.y=1.15
			rests.append(leg.position)
			var mesh:MeshInstance3D=leg
			soles.append(_sole(mesh))
	for i in 2:
		var flap:Node3D=rig.find_child("Flap%d"%i,true,false)
		if flap: flaps.append(flap)
		if id=="wisp": glints.append(body.get_node("Glints%d"%i))
	if not glaze:
		glaze=ShaderMaterial.new()
		glaze.shader=PAINT
		smoke=ShaderMaterial.new()
		smoke.shader=preload("res://assets/cast/gion/wisp.gdshader")
		soot=ShaderMaterial.new()
		soot.shader=preload("res://assets/cast/gion/veil.gdshader")
		violet=soot.duplicate()
		violet.set_shader_parameter("tint",Color("9064ea"))
	# One animated glaze per companion, shared across its glinting
	# parts. Static pieces still share a single material across the cast.
	_glints=glaze.duplicate()
	if id in ["angel_butterfly","light_beetle","wisp","light_mouse","light_sheep"]:
		_glints.set_shader_parameter("pearl",true)
	if id=="wisp": _glints.set_shader_parameter("floating",true)
	if id in ["night_eagle","night_monkey","black_bull","dark_beetle","evil_vulture"]:
		_glints.set_shader_parameter("moonlight",true)
	if id in GRASSLANDS: _glints.set_shader_parameter("grassland",true)
	if id in ["dark_beetle","black_bull"]: _glints.set_shader_parameter("silver_veins",true)
	if id=="fire_crab":
		# Broad plates with fine seams keep the eyes legible at field scale.
		_glints.set_shader_parameter("basalt",true)
	for piece:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id=="dark_sheep" and piece==crest:
			piece.material_override=smoke
			continue
		if piece.name.begins_with("Mist"):
			piece.material_override=violet if id in ["night_eagle","night_monkey"] else soot
			continue
		var lights:=piece==crest or piece==head or piece in flaps or piece==eyes or id in GRASSLANDS or id in VALLEY or id in WESTERN
		piece.material_override=_glints if lights else glaze

func _sole(piece:MeshInstance3D) -> Vector3:
	# One representative contact per foot, from the bottom two centimeters.
	# This also works for bent insect legs with offset tips.
	if piece.mesh.has_meta("paw"): return piece.mesh.get_meta("paw")
	var verts:PackedVector3Array=piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var bottom:=piece.get_aabb().position.y
	var count:=0
	var sum:=Vector3.ZERO
	for at in verts:
		if at.y<bottom+.02:
			sum+=at
			count+=1
	var sole:=sum/maxi(1,count)
	sole.y=bottom
	piece.mesh.set_meta("paw",sole)
	return sole

# A soft attack and release leave a quiet interval between accents.
static func _gesture(time:float, cycle:float, duration:float) -> float:
	var phase:=fposmod(time,cycle)
	var u:=clampf(phase/duration,0.,1.)
	return sin(PI*u)*sin(PI*u)

var _pulse:=0.
func pose(stride:float,walking:bool,time:float,hit:float,run:=0.,travel:=float(walking)) -> void:
	var wave:=sin(stride)*travel
	var speed:=run*travel
	var spring:=wave*wave
	var idle:=sin(time*2.76)
	var drift:=sin(time*1.95+.4)
	var force:=maxf(0.,hit)
	var recoil:=maxf(0.,-hit)
	var t:=absf(hit)
	var eyelid:=fposmod(time+.55,4.17)
	eyes.scale.y=1.-.928*smoothstep(0.,.066,eyelid)*(1.-smoothstep(.12,.224,eyelid))
	head.position=base+Vector3(0,.014*idle+.026*spring,0)
	head.rotation=Vector3(.048*idle+.21*hit-.042,.05*drift,.032*wave)
	body.position=Vector3(0,(.047+.042*run)*spring,.18*hit)
	if id in ["dark_sheep","light_sheep"]: body.position.y+=.065
	body.rotation=Vector3(.088*hit+speed*(.08+.047*cos(stride)),0,.042*wave)
	head.rotation.x-=.081*speed
	crest.position=mark
	var still:=(1.-travel)*clampf(1.-t*8.,0.,1.)
	var breath:=_gesture(time,4.1,1.35)*still
	var gleam:=force+.35*recoil
	if id in ["dark_sheep","light_sheep","night_eagle","night_monkey","wisp"]: gleam+=breath*.74
	if id in ["fire_beetle","dark_beetle","light_beetle"]: gleam+=_gesture(time,3.5,1.2)*still*.62
	if id=="light_bull": gleam+=_gesture(time,5.3,1.9)*still*.47
	if id in ["fire_crab","fire_bull"]: gleam+=_gesture(time,2.92,1.91)*.39
	if id in ["metal_spider","metal_rat","metal_wolf"]: gleam+=breath*.38
	if gleam!=_pulse and DisplayServer.get_name()!="headless":
		_pulse=gleam
		_glints.set_shader_parameter("flare",gleam)
	if tail: tail.rotation.y=.37*sin(time*3.48)+.23*wave
	for i in legs.size():
		var leg:=legs[i]
		var phase:=stride+PI*(i%2) if legs.size()==2 else stride+PI*((i%2+floori(i/2.0))%2)
		var lift:=maxf(0.,cos(phase))*travel
		# The legs point down the Y axis. A negative X rotation swings
		# a lifted paw forward along the model's positive Z axis.
		var step:=-sin(phase)*travel
		leg.position=rests[i]
		if id in ["dark_sheep","light_sheep","earth_lion","earth_hedgehog"]:
			# The sheep's fore and hind pivots are only .629 units apart. Gather
			# under the belly with a short arc, reaching further outward
			# on extension. Blend two poses, never reverse a hoof mid-step.
			var canter:=stride+(.34 if i%2 else 0.)+(PI if i>=2 else 0.)
			step=lerpf(step,-sin(canter)*travel,run)
			lift=lerpf(lift,maxf(0.,cos(canter))*travel,run)
			var outward:=1. if i<2 else -1.
			var reach:=.28 if id=="earth_lion" else .35
			leg.rotation.x=(reach+.10*run)*step+outward*(.067+.093*run)*step*step
			leg.position.y+=.07*lift
		elif legs.size()>4:
			step*=1.+.43*run
			leg.rotation=Vector3(.163*step,(1 if i%2 else -1)*.238*step,.07*lift*(-1 if i%2 else 1))
			leg.position.y+=.091*lift
		else:
			leg.rotation.x=.45*step*(1.+.43*run)
			leg.position.y+=.07*lift
		if i<soles.size():
			# Cancel stride-induced roll at the planted foot, retaining the
			# airborne part of the step and the full attack/recoil arc.
			var contact:=body.transform*(leg.transform*soles[i])
			var high:=.108 if legs.size()>4 else .085
			var flight:=run*(.044*spring if legs.size()<=4 else 0.)
			leg.position.y+=((high+run*.047)*lift+flight-contact.y)*(1.-t)/maxf(.85,body.transform.basis.y.y)
	for i in flaps.size():
		var side:=1 if i==0 else -1
		flaps[i].rotation.z=side*(.084*idle+.154*wave+.14*hit)
	match id:
		"wood_rat":
			# The cheeks and trunk are a single husk.
			head.position.y=base.y+.012*idle
			head.rotation.z+=.047*drift
			head.rotation.x-=.072
			tail.rotation.x=.084*idle+.134*spring+.18*hit+speed*(.24+.15*sin(stride-.58))
			tail.rotation.y=.18*drift+.076*wave
			crest.rotation.x=.114*idle+.17*wave
			# Nose tests the breeze, then the bud responds.
			var sniff:=_gesture(time,3.75,.87)*still
			head.rotation.x+=sniff*(.14+.08*sin(21.*time))
			tail.rotation.z=.32*still*_gesture(time-.33,3.75,1.18)
			flaps[1].rotation.z+=.20*sniff*sin(time*17.)
		"metal_slug":
			var stretch:=(.064+.059*run)*wave+.022*idle
			body.scale=Vector3(1.-stretch*.43,1.-stretch*.6,1.+stretch)
			body.position.y=.009*spring
			body.rotation.x=.021*run*wave
			head.position.z+=.063*wave
			head.rotation.x=head.rotation.x*.46-.118
			crest.rotation.x=-.036*idle+.056*wave-.079*force+.04*speed*sin(stride-.24)
			for i in 2:
				flaps[i].rotation.z=0.
				flaps[i].rotation.x=.103*sin(time*2.52+i*1.24)+.24*force
				# Close the brass shutters in sequence.
				flaps[i].rotation.x+=.66*still*_gesture(time-i*.34,4.75,.68)
			head.rotation.y+=still*.31*(_gesture(time,4.75,1.48)-_gesture(time-1.64,4.75,1.48))
			crest.rotation.x-=.069*breath
		"water_spider":
			crest.rotation.z=.065*wave+.039*drift
			crest.position.y+=.016*idle+.024*spring
			for i in 2:
				flaps[i].rotation.x=.19*sin(time*4.2+i*.88)-.41*force
				# Test the ice with alternate forelegs.
				var tap:=still*_gesture(time-i*.42,3.24,.51)
				legs[6+i].position.y+=tap*.129
				legs[6+i].rotation.x-=tap*.13
			crest.rotation.z+=still*.115*sin(4.8*time)
			head.rotation.y-=.17*breath
		"fire_beetle","dark_beetle","light_beetle":
			# Elytra stay open. The actual flight wings lie between them.
			for i in 2:
				var spread:=.061*idle+.093*spring+.194*force+speed*(.226+.106*sin(stride*2.))
				flaps[i].rotation=Vector3(-.13*force,0.,spread*(1 if i==0 else -1))
			head.rotation.x-=.31*force
			crest.position.y+=.033*idle+.112*force
			var fan:=still*_gesture(time,3.5,1.2)
			for i in 2:
				flaps[i].rotation.z+=(1. if i==0 else -1.)*fan*(.186+.082*sin(18.*time))
				flaps[i].rotation.x-=.17*fan
		"earth_slime":
			# Compress into a puddle before a slow elastic rebound.
			var slump:=still*(_gesture(time,4.65,1.68)-.47*_gesture(time-1.48,4.65,.79))
			var squash:=.027*idle+.112*wave-.124*t-.19*slump
			body.scale=Vector3(1.-squash*.49,1.+squash,1.-squash*.42)
			body.position.y+=maxf(0.,wave)*(.182+.178*run)
			head.position.y=base.y+.008*idle
			head.rotation*=.46
			head.rotation.x-=.043
			head.rotation.z+=.096*slump
			for i in 2:
				flaps[i].rotation.x=.065*idle+.105*wave-.37*force
		"light_bull":
			head.rotation.x+=.16*force-.05*spring-.163
			crest.rotation.z=.091*drift+.21*wave
			crest.rotation.x=-.051*idle-.16*spring-.36*force
			tail.rotation.x=.219*idle+.247*speed*sin(stride-.8)
			# Proud chin lift, with the pendant lagging behind.
			var toss:=still*_gesture(time,5.3,1.9)
			head.rotation.x-=.209*toss
			crest.rotation.x+=.245*still*_gesture(time-.28,5.3,1.84)
			head.rotation.y+=toss*.19
			for i in 2:
				flaps[i].rotation.x=(1 if i==0 else -1)*.46*wave-.42*force
				flaps[i].rotation.z=(1 if i==1 else -1)*(.066*idle+.24*force)
		"dark_sheep","light_sheep":
			crest.position+=Vector3(.022*drift,.028*idle+.042*force,0.)
			crest.rotation.z=.041*drift+.055*wave
			crest.rotation.x=.051*idle+.078*spring+.14*force+speed*(.18+.125*sin(stride-.42))
			head.rotation.x-=.065*idle+.098
			# Watch over one shoulder as the fleece billows.
			head.rotation.y-=.31*breath
			head.rotation.z+=.13*breath
			crest.rotation.z-=.13*still*_gesture(time-.26,4.1,1.36)
			tail.rotation.z=.18*breath*sin(time*14.)
			tail.rotation.x=.09*idle-.1*wave
		"metal_rat","light_mouse":
			# Counterbalance the two-footed stride with the wind-up lotus tail.
			head.rotation.z+=.045*wave+.024*drift
			crest.rotation.x=.091*idle-.142*spring+.21*hit
			crest.rotation.y=.173*drift+.115*wave
			var sniff:=still*_gesture(time,3.28,.91)
			head.rotation.x+=.141*sniff*sin(14.*time)-.083
			for i in 2:
				flaps[i].rotation.x=.31*_gesture(time-i*.16,3.28,.73)*still-.119*speed
		"earth_hedgehog":
			var bristle:=still*_gesture(time,4.3,.91)
			crest.rotation.x=.147*bristle-.075*wave+.19*hit
			tail.rotation.x=.106*sin(time*3.74)+.18*spring+.183*bristle
			tail.rotation.y*=.51
			head.rotation.x+=.149*breath-.054*drift
			for i in 2: flaps[i].rotation.x=.34*bristle+.11*wave
		"metal_spider":
			crest.rotation.z=.094*wave+.064*drift
			crest.rotation.y=.24*breath
			crest.position.y+=.024*idle
			head.rotation.x-=.115+.13*breath
			for i in 2:
				flaps[i].rotation.x=.19*sin(time*5.+i*.74)-.59*force
				legs[6+i].rotation.y+=.2*(1 if i else -1)*breath
		"earth_butterfly","angel_butterfly":
			# Independent wingbeat, with a floating phase during the upstroke.
			var sweep:=sin(time*7.25)+.21*wave
			body.position.y+=.153+.06*idle-.035*sweep+.06*speed
			body.rotation.z=.09*drift+.147*wave
			head.rotation.x-=.171
			crest.rotation.x=.164*idle-.21*speed-.26*force
			for i in 2:
				flaps[i].rotation.z=(1. if i==1 else -1.)*(.146+.483*sweep+.25*force)
				flaps[i].rotation.x=.105*wave-.148*idle
		"metal_wolf":
			var aim:=still*_gesture(time,5.13,1.62)
			head.rotation.y-=.37*aim
			head.rotation.x-=.084+.111*aim
			tail.rotation.x=.114*idle+.087*wave
			tail.rotation.y+=.369*aim
			for i in 2:
				flaps[i].rotation.x=(1. if i==0 else -1.)*(.359+.236*run)*wave-(.732 if i else 1.08)*force-.16*aim
		"earth_lion":
			var roar:=still*_gesture(time,5.63,1.48)
			head.rotation.x-=.093+.23*roar-.077*spring
			crest.rotation.x=.081*idle+.09*wave-.177*roar
			tail.rotation.x=.157*idle+.072*wave
			tail.rotation.y*=.65
			for i in 2: flaps[i].rotation.x=.22*roar-.141*speed
		"fire_bull","black_bull":
			# The bell trails a charging head and the arms swing in opposition.
			var toss:=still*_gesture(time,3.61,1.08)
			head.rotation.x+=.143*force-.13-.224*toss
			head.rotation.y+=.118*toss
			crest.rotation.x=-.076*idle-.176*spring-.41*force-.15*toss
			crest.rotation.z=.121*drift+.211*wave
			tail.rotation.x=.138*idle+.113*wave
			for i in 2:
				flaps[i].rotation.x=(1. if i==0 else -1.)*.535*wave-.621*force
				flaps[i].rotation.z=(1. if i==1 else -1.)*(.088*idle+.216*force)
		"earth_poli":
			var hop:=maxf(0.,wave)
			body.position.y+=hop*(.131+.2*run)
			body.rotation.z=-.114*wave
			head.rotation.x-=.141+.092*breath
			crest.position.y-=.043*breath
			for i in 2:
				var side:=1. if i==1 else -1.
				flaps[i].rotation.z=side*(.14*idle+.17*hop+.25*breath+.39*force)
				flaps[i].rotation.y=side*(.224*wave-.78*force)
		"fire_crab":
			head.rotation.x-=.151
			head.position.z+=.051+.074*force
			crest.position.y+=.021*idle+.036*spring+.07*force
			crest.rotation.z=.043*wave
			for i in 2:
				var pinch:=still*_gesture(time-i*.23,3.3,.92)
				flaps[i].rotation.x=-.216*pinch-.176*wave-.34*force
				flaps[i].rotation.y=(1. if i==1 else -1.)*(-.153*pinch+.106*idle-.038*force)
		"wisp":
			# The halo drifts into alignment a beat behind each dodge.
			var float_wave:=sin(time*3.38)
			var tip:=still*_gesture(time,4.6,1.55)
			body.position.y+=.147+.086*float_wave+.055*speed+.094*tip
			body.position.x=.078*drift+.046*wave
			body.rotation.z+=.093*drift+.085*wave
			head.rotation.x-=.013+.061*tip
			head.rotation.z+=.123*tip
			crest.position.y+=.056*cos(time*3.38)+.079*tip
			crest.rotation.z=-.178*drift-.42*tip
			crest.rotation.x=.108*wave+.141*hit+.096*float_wave
			for i in glints.size():
				glints[i].rotation.y=time*.854+i*PI
				glints[i].position.y=.925+.21*sin(time*2.15+i*PI)
				glints[i].scale=Vector3.ONE*(.924+.098*cos(time*3.21+i*PI)+.076*force)
			for i in 2:
				flaps[i].rotation.z=(1. if i==1 else -1.)*(.224*idle+.385*force+.275*tip)
				flaps[i].rotation.x=.163*wave-.417*force
		"night_monkey":
			# Twist, cock one ear, then slash with alternating wrists.
			var listen:=still*_gesture(time,4.42,1.71)
			head.rotation.y+=.38*listen
			head.rotation.z+=.104*listen
			head.rotation.x-=.123+.063*wave
			crest.rotation.x=.152*idle+.127*wave
			tail.rotation.y+=.265*drift
			tail.rotation.x=.126*wave-.134*speed
			for i in 2:
				var side:=1. if i==1 else -1.
				flaps[i].rotation.x=side*.641*wave-(1.15 if i else .718)*force
				flaps[i].rotation.z=side*(.073*idle+.341*speed+.211*force)
		"night_eagle":
			var scan:=still*(_gesture(time,5.62,1.72)-_gesture(time-1.63,5.62,1.61))
			head.rotation.y+=.75*scan
			head.rotation.z+=.124*absf(scan)
			head.rotation.x-=.17+.099*breath
			crest.rotation.x=-.081*drift+.199*hit
			tail.rotation.x=-.114*idle+.185*spring
			for i in 2:
				var side:=1. if i==1 else -1.
				flaps[i].rotation.z=side*(.133*idle+.052*spring+.94*force+speed*(.699+.306*wave))
		"mud_eagle","evil_vulture":
			# A measured neck bob and a spreading ruff before the peck.
			var peck:=still*_gesture(time,4.21,.838)
			head.position.z+=.096*wave+.113*peck
			head.rotation.x+=.316*peck-.124
			head.rotation.y-=.338*breath
			crest.rotation.z=-.061*drift+.12*wave
			tail.rotation.x=.116*idle+.181*speed
			for i in 2:
				flaps[i].rotation.z=(1. if i==1 else -1.)*(.066*idle+.08*spring+.63*force+.37*speed)
