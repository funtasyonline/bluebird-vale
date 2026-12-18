extends Node3D
## The imported cast and procedural outfits use the same portrait lighting.
## Only undyed materials are shared across characters.
const PAINT = preload("res://assets/cast/miniature.gdshader")
# Match the swatch names already exported by docs/cast/finishes.py.
const FABRIC := ["Linen","Cream","Seam","Pigment_523823","Pigment_573c27",
	"Pigment_44377c","Pigment_6555a8","Pigment_291f51"]
const HIDE := ["Honey","Hide","Cordovan","Sole","Walnut","Pigment_936343","Pigment_60381f","Pigment_97522b","Pigment_ab7447","Pigment_42312a","Pigment_844422"]
const FUR := ["Pigment_fff0d3","Pigment_e86805","Pigment_dc9b63","Pigment_422018","Pigment_542b20","Pigment_46211b","Pigment_381918","Pigment_efb377","Pigment_e86706","Pigment_ffc19a"]
static var _round_mesh: SphereMesh
static var _tapers := {}
static var _originals := {}
var _palette := {}
var painted_face: ShaderMaterial

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

static func _brush(tint: Color, roughness := 1.0, swatch := "") -> ShaderMaterial:
	var brush := ShaderMaterial.new()
	brush.shader = PAINT
	brush.set_shader_parameter("pigment", tint)
	brush.set_shader_parameter("gloss", 1.0 - smoothstep(0.15, 0.58, roughness))
	if not swatch.is_empty():
		brush.set_shader_parameter("sculpted", true)
		brush.set_shader_parameter("jewel", swatch in ["Droplet", "Jade"])
		brush.set_shader_parameter("dew", swatch == "Dew")
		brush.set_shader_parameter("complexion", swatch.begins_with("Skin"))
		brush.set_shader_parameter("hair", swatch.begins_with("Hair"))
		brush.set_shader_parameter("cloth", swatch.begins_with("Trim") or swatch in FABRIC)
		brush.set_shader_parameter("leather", swatch in HIDE)
		brush.set_shader_parameter("brass", swatch in ["Gold","Gilt","Antique","Pigment_865028"])
		brush.set_shader_parameter("fur", swatch in FUR)
		brush.set_shader_parameter("eye",swatch.begins_with("Iris") or swatch=="Eye")
	return brush

# Keep the artist's shadows and highlights relative to the base swatch.
# Each RGB channel retains its position between black, the dye and white.
static func _shade(original: Color, base: Color, dye: Color) -> Color:
	var result := dye
	for i in 3:
		if original[i] < base[i]:
			result[i] *= original[i] / base[i]
		elif original[i] > base[i]:
			result[i] = lerpf(dye[i], 1.0, (original[i] - base[i]) / (1.0 - base[i]))
	return result

func _finish(source: BaseMaterial3D, bases: Dictionary, dyes: Dictionary) -> ShaderMaterial:
	if source.resource_name in ["WayfarerFace","WayfarerPaint"]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://assets/cast/wayfarer.gdshader")
		paint.set_shader_parameter("atlas",preload("res://assets/cast/travelers/wayfarer.webp"))
		if source.resource_name == "WayfarerFace":
			painted_face = paint
			paint.set_shader_parameter("portrait",true)
			paint.set_shader_parameter("skin",dyes.get("Skin",Color("#efbd95")))
			if dyes.has("Hair"):
				paint.set_shader_parameter("dye_locks",true)
				paint.set_shader_parameter("hair",dyes.Hair)
		return paint
	for group: String in bases:
		if source.resource_name.begins_with(group):
			var color := _shade(source.albedo_color, bases[group], dyes[group])
			return _brush(color, source.roughness, source.resource_name)
	if not _originals.has(source):
		_originals[source] = _brush(source.albedo_color, source.roughness, source.resource_name)
	return _originals[source]

func _model(scene: PackedScene, dyes: Dictionary = {}) -> Node3D:
	var model := scene.instantiate() as Node3D
	_paint_model(model,dyes)
	add_child(model)
	return model.get_node("Body")

func _paint_model(model: Node3D, dyes: Dictionary) -> void:
	var pieces := model.find_children("*", "MeshInstance3D", true, false)
	var bases := {}
	if not dyes.is_empty():
		for piece: MeshInstance3D in pieces:
			for index in piece.mesh.get_surface_count():
				var source := piece.mesh.surface_get_material(index) as BaseMaterial3D
				if source.resource_name in dyes:
					bases[source.resource_name] = source.albedo_color
				elif source.resource_name == "WayfarerFace" and dyes.has("Hair"):
					# The nape lining has a shade swatch, but the base is painted.
					bases.Hair = Color("#823c20")

	# Reuse a dyed swatch only within this model. A ring and a staff may
	# share the same original gold but have different workshop finishes.
	var paints := {}
	for piece: MeshInstance3D in pieces:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(index) as BaseMaterial3D
			if not paints.has(source):
				paints[source] = _finish(source, bases, dyes)
			piece.set_surface_override_material(index, paints[source])

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, dims: Vector3, tint: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	if not _palette.has(tint):
		_palette[tint] = _brush(tint)
	piece.material_override = _palette[tint]
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	piece.position = at
	piece.scale = dims
	return piece

func oval(parent: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> MeshInstance3D:
	if not _round_mesh:
		_round_mesh = SphereMesh.new()
		_round_mesh.radial_segments = 16
		_round_mesh.rings = 10
	return _piece(parent, _round_mesh, Vector3(x, y, z), Vector3(w, h, d), tint)

# Radii are multiples of the requested width and depth. Low-sided tapers
# make small facets, for example on a pin, jewel or leaf-shaped lock of hair.
func taper(parent: Node3D, at: Vector3, dims: Vector3, top: float, bottom: float, tint: Color, sides := 16) -> MeshInstance3D:
	var shape := Vector3(top, bottom, sides)
	if not _tapers.has(shape):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = sides
		mesh.height = 1
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		_tapers[shape] = mesh
	return _piece(parent, _tapers[shape], at, dims, tint)

func stripe(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var segment := b - a
	var piece := taper(parent, a.lerp(b, 0.5), Vector3(width, segment.length(), width), 0.5, 0.5, tint, 8)
	piece.quaternion = Quaternion(Vector3.UP, segment.normalized())
