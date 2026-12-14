extends Node3D
## Gion companions are separate sculpted meshes on named pivots. Every
## instance shares its mesh data and glaze. Only the pose belongs to the actor.
const IDS = preload("res://scripts/pet_stats.gd").GION
const PAINT = preload("res://assets/cast/gion/companion.gdshader")
const FORMS = {
	"wood_rat":preload("res://assets/cast/gion/wood_rat.glb"),
	"metal_slug":preload("res://assets/cast/gion/metal_slug.glb"),
	"water_spider":preload("res://assets/cast/gion/water_spider.glb"),
	"fire_beetle":preload("res://assets/cast/gion/fire_beetle.glb"),
	"earth_slime":preload("res://assets/cast/gion/earth_slime.glb"),
	"light_bull":preload("res://assets/cast/gion/light_bull.glb"),
	"dark_sheep":preload("res://assets/cast/gion/dark_sheep.glb"),
}
static var glaze: ShaderMaterial
static var smoke: ShaderMaterial
var id:String
var body:Node3D
var head:Node3D
var eyes:Node3D
var legs:Array[Node3D]=[]
var rests:Array[Vector3]=[]
# Resting contact centers, measured from each mesh pivot during setup.
var soles:Array[Vector3]=[]
var flaps:Array[Node3D]=[]
var tail:Node3D
var crest:Node3D
var mark:Vector3
var base:Vector3
var glints:Array[MeshInstance3D]=[]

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
			rests.append(leg.position)
			var mesh:MeshInstance3D=leg
			soles.append(_sole(mesh))
	for i in 2:
		var flap:Node3D=rig.find_child("Flap%d"%i,true,false)
		if flap: flaps.append(flap)
	if not glaze:
		glaze=ShaderMaterial.new()
		glaze.shader=PAINT
		smoke=ShaderMaterial.new()
		smoke.shader=preload("res://assets/cast/gion/wisp.gdshader")
	for piece:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if id=="dark_sheep" and piece==crest:
			piece.material_override=smoke
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		piece.material_override=glaze
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if piece==crest or piece==head or piece in flaps or piece==eyes: glints.append(piece)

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

var _pulse:=0.
func pose(stride:float,walking:bool,time:float,hit:float) -> void:
	var wave:=sin(stride) if walking else 0.
	var spring:=wave*wave
	var idle:=sin(time*2.76)
	var drift:=sin(time*1.95+.4)
	var force:=maxf(0.,hit)
	var recoil:=maxf(0.,-hit)
	var t:=absf(hit)
	eyes.scale.y=.072 if fmod(time+.47,4.17)<.116 else 1.
	head.position=base+Vector3(0,.014*idle+.026*spring,0)
	head.rotation=Vector3(.048*idle+.21*hit-.042,.05*drift,.032*wave)
	body.position=Vector3(0,.047*spring,.18*hit)
	body.rotation=Vector3(.088*hit,0,.042*wave)
	crest.position=mark
	var gleam:=force+.35*recoil
	if gleam!=_pulse:
		_pulse=gleam
		for pivot in glints: pivot.set_instance_shader_parameter("flare",gleam)
	if tail: tail.rotation.y=.37*sin(time*3.48)+.23*wave
	for i in legs.size():
		var leg:=legs[i]
		var phase:=stride+PI*(i%2) if legs.size()==2 else stride+PI*((i%2+floori(i/2.0))%2)
		var lift:=maxf(0.,cos(phase)) if walking else 0.
		var step:=sin(phase) if walking else 0.
		leg.position=rests[i]
		if legs.size()>4:
			leg.rotation=Vector3(.163*step,(1 if i%2 else -1)*.238*step,.07*lift*(-1 if i%2 else 1))
			leg.position.y+=.091*lift
		else:
			leg.rotation.x=.45*step
			leg.position.y+=.07*lift
		if i<soles.size():
			# Cancel stride-induced roll at the planted foot, retaining the
			# airborne part of the step and the full attack/recoil arc.
			var contact:=body.transform*(leg.transform*soles[i])
			var high:=.108 if legs.size()>4 else .085
			leg.position.y+=(high*lift-contact.y)*(1.-t)
	for i in flaps.size():
		var side:=1 if i==0 else -1
		flaps[i].rotation.z=side*(.084*idle+.154*wave+.14*hit)
	match id:
		"wood_rat":
			# The cheeks and trunk are a single husk.
			head.position.y=base.y+.012*idle
			head.rotation.z+=.047*drift
			head.rotation.x-=.072
			tail.rotation.x=.084*idle+.134*spring+.18*hit
			tail.rotation.y=.18*drift+.076*wave
			crest.rotation.x=.114*idle+.17*wave
		"metal_slug":
			var stretch:=.064*wave+.022*idle
			body.scale=Vector3(1.-stretch*.43,1.-stretch*.6,1.+stretch)
			body.position.y=.009*spring
			head.position.z+=.063*wave
			head.rotation.x=head.rotation.x*.46-.118
			crest.rotation.x=-.036*idle+.056*wave-.079*force
			for i in 2:
				flaps[i].rotation.z=0.
				flaps[i].rotation.x=.103*sin(time*2.52+i*1.24)+.24*force
		"water_spider":
			crest.rotation.z=.065*wave+.039*drift
			crest.position.y+=.016*idle+.024*spring
			for i in 2:
				flaps[i].rotation.x=.19*sin(time*4.2+i*.88)-.41*force
		"fire_beetle":
			# Elytra stay open. The actual flight wings lie between them.
			for i in 2:
				var spread:=.061*idle+.093*spring+.194*force
				flaps[i].rotation=Vector3(-.13*force,0.,spread*(1 if i==0 else -1))
			head.rotation.x-=.31*force
			crest.position.y+=.033*idle+.112*force
		"earth_slime":
			var squash:=.027*idle+.112*wave-.124*t
			body.scale=Vector3(1.-squash*.49,1.+squash,1.-squash*.42)
			body.position.y+=maxf(0.,wave)*.182
			head.position.y=base.y+.008*idle
			head.rotation*=.46
			head.rotation.x-=.043
			for i in 2:
				flaps[i].rotation.x=.065*idle+.105*wave-.37*force
		"light_bull":
			head.rotation.x+=.16*force-.05*spring-.163
			crest.rotation.z=.091*drift+.21*wave
			crest.rotation.x=-.051*idle-.16*spring-.36*force
			tail.rotation.x=.219*idle
			for i in 2:
				flaps[i].rotation.x=(1 if i==0 else -1)*.46*wave-.42*force
				flaps[i].rotation.z=(1 if i==1 else -1)*(.066*idle+.24*force)
		"dark_sheep":
			crest.position+=Vector3(.022*drift,.028*idle+.042*force,0.)
			crest.rotation.z=.041*drift+.055*wave
			crest.rotation.x=.051*idle+.078*spring+.14*force
			head.rotation.x-=.065*idle+.098
			tail.rotation.x=.09*idle-.1*wave
