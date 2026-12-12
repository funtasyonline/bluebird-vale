extends Node3D
## Common modeling primitives for the articulated cast. Geometry is shared
## across actors, while a dye's material belongs only to the current model.
static var _round_mesh: SphereMesh
static var _tapers := {}
static var _paint: Shader
var _palette := {}

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func _pigment(tint: Color) -> ShaderMaterial:
	if not _paint:
		_paint = Shader.new()
		# Broad matte key light, cool reflected skylight and a fine warm
		# edge. View-space normals keep this consistent through every turn.
		_paint.code = """
			shader_type spatial;
			render_mode unshaded;
			uniform vec4 pigment : source_color;
			varying vec3 surface;
			void vertex(){
				surface = VERTEX;
			}
			void fragment() {
				vec3 n = normalize(NORMAL);
				float sun = dot(n, normalize(vec3(-0.54, 0.78, 0.51)));
				float lift = smoothstep(-0.56,0.82,sun);
				vec3 light = mix(vec3(0.44,0.38,0.50), vec3(1.14,1.06,0.94),lift);
				float rim = pow(1.0-clamp(n.z,0.0,1.0),3.0);
				light += vec3(0.34,0.28,0.25) * rim * max(0.0,n.y+0.2);
				float grain = fract(52.982 * fract(dot(surface, vec3(13.01,7.06,3.29))));
				vec3 paint = pigment.rgb * light * (0.974 + 0.072 * grain + 0.126 * surface.y);
				paint += vec3(0.083,0.056,0.048) * smoothstep(0.63,1.0,sun);
				ALBEDO = paint * (1.0 - 0.27*rim);
			}
		"""
	if not _palette.has(tint):
		var brush := ShaderMaterial.new()
		brush.shader = _paint
		brush.set_shader_parameter("pigment", tint)
		_palette[tint] = brush
	return _palette[tint]

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, dims: Vector3, tint: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = _pigment(tint)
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
