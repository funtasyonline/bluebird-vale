extends RefCounted
## Retarget the field, combat and emote pivots to the authored bind poses.
## Rest frames differ between travelers. Cache both sides of each joint.
const HEIGHT := {"human":2.42,"elf":2.60,"dwarf":2.02}
const ART = preload("res://assets/cast/adventurers/paint.gdshader")
var model: Node3D
var skeleton: Skeleton3D
var joints: Array[int] = []
var sources: Array[Node3D] = []
var parent_space: Array[Basis] = []
var bind: Array[Basis] = []
var fitted := false
var neck := Vector3.ZERO
var factor := 1.

func _init(f, equipment: Dictionary, hair: Color, skin: Color, suit: Color, natural: Color, hats: Array) -> void:
	var id: String = f.model_id.to_lower()
	if id in ["kale","tarano","tobi"]: id += "-v2"
	var scene := load("res://assets/cast/adventurers/%s.glb"%id) as PackedScene
	model = scene.instantiate()
	f.add_child(model)
	skeleton = model.find_child("*Skeleton*",true,false) as Skeleton3D
	skeleton.reset_bone_poses()
	# Equipment follows the original tailored body, including the actual
	# glove and tool grips. Keep the new character's face and hairstyle.
	fitted = not equipment.is_empty() or f.using_tool
	for piece: MeshInstance3D in (f.head if fitted else f.body).find_children("*","MeshInstance3D",true,false):
		if piece not in hats: piece.layers = 0
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		bounds = bounds.merge(mesh.get_aabb())
		var face := mesh.name in ["Hair","Head","Head_Hair"]
		mesh.visible = not fitted or face
		if not mesh.visible: continue
		var source := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		var paint := ShaderMaterial.new()
		paint.shader = ART
		paint.set_shader_parameter("art",source.albedo_texture)
		if mesh.name in ["Hair","Head_Hair"] and not hair.is_equal_approx(natural):
			paint.set_shader_parameter("hair",hair)
		if mesh.name in ["Head","Head_Hair","Hands"]:
			paint.set_shader_parameter("skin",skin)
		if mesh.name in ["Torso","Torso_Arms"] and suit.a>0: paint.set_shader_parameter("cloth",suit)
		mesh.material_override = paint
	factor = HEIGHT[f.kind] / bounds.size.y
	var skull := "Head_2" if skeleton.find_bone("Head_2")>=0 else "Head"
	if fitted:
		neck = _rest(skull).origin * .01
		return
	model.scale = Vector3.ONE*factor
	_joint("Spine02",f.chest)
	_joint(skull,f.head)
	for i in 2:
		var side := "Left" if i else "Right"
		var reach := _rest(side+"Hand").origin-_rest(side+"Arm").origin
		var roll := atan2(reach.x,-reach.y)
		var align := Basis(Vector3.BACK,-roll)
		_joint(side+"Arm",f.arms[i],Basis.IDENTITY,align)
		_joint(side+"ForeArm",f.elbows[i],align,align)
		_joint(side+"UpLeg",f.legs[i])
		_joint(side+"Leg",f.knees[i])
		_joint(side+"Foot",f.feet[i])

func _rest(key: String) -> Transform3D:
	return skeleton.get_bone_global_rest(skeleton.find_bone(key))

func _joint(key: String, source: Node3D, before := Basis.IDENTITY, after := Basis.IDENTITY) -> void:
	var bone := skeleton.find_bone(key)
	var parent := skeleton.get_bone_parent(bone)
	joints.append(bone)
	sources.append(source)
	parent_space.append((before * skeleton.get_bone_global_rest(parent).basis.orthonormalized()).transposed())
	bind.append(after * _rest(key).basis.orthonormalized())

func sync_pose(f) -> void:
	if fitted:
		var socket: Transform3D = f.body.transform * f.chest.transform * f.head.transform
		var basis := socket.basis.orthonormalized().scaled(Vector3.ONE*factor)
		model.transform = Transform3D(basis,socket.origin - basis*neck)
		return
	model.position = f.body.position
	model.rotation = f.body.rotation
	for i in joints.size():
		var local := parent_space[i] * sources[i].basis.orthonormalized() * bind[i]
		skeleton.set_bone_pose_rotation(joints[i],local.get_rotation_quaternion())
