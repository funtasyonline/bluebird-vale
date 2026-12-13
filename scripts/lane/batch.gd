extends RefCounted
## One vertex-colored mesh per finish. Flat and smooth shapes share the same arrays.
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func vertex(p: Vector3, color: Color, normal := Vector3.UP) -> int:
	positions.append(p)
	normals.append(normal)
	colors.append(color)
	return positions.size()-1

func tri(i: int,j: int,k: int) -> void:
	indices.append(i)
	indices.append(j)
	indices.append(k)

func quad(i: int,j: int,k: int,l: int) -> void:
	tri(i,j,k)
	tri(i,k,l)

func build(parent: Node, label: String, material: Material) -> MeshInstance3D:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = positions
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
