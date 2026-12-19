extends "res://scripts/props.gd"
## Align the artwork with its foot position in the Y-sorted street.
# Source pixels below the floor, including transparent atlas padding.
const BASE := {
	"scroll_oak":12, "coco":16, "scroll_elm":18, "curl_tree":12, "grass_bluff":21,
	"curl_fence":14, "dome_hut":22, "straw_hut":16, "lily_sprout":26,
	"portal":17, "cedar_lantern":5, "sign":11, "fence":13, "stones":24, "flowers":23,
	"old_oak":18, "apple":18, "fir":15, "sakura":18, "crown":18, "elm":18,
	"azalea":18, "hedge":18, "daisy":18,
}
# The crowns are asymmetric. Keep the trunk over its collider when mirroring.
const TRUNK := {"scroll_oak":23, "scroll_elm":0, "coco":0, "curl_tree":0, "old_oak":2, "apple":5, "fir":7, "sakura":15, "crown":-9, "elm":-4}
static var shadows := {}
static var ink: ShaderMaterial

func _init(key: String, at: Vector2, w: float, flipped := false) -> void:
	super(key, at, w, flipped)
	# The smithy has a baked shadow. Livestock use the animated base prop.
	var building: bool = RECT[key][0] in GION_BUILDINGS
	if not building and not BASE.has(key): return
	if building or RECT[key][0] in ["woodland","whorls"]:
		if not ink:
			ink = ShaderMaterial.new()
			ink.shader = preload("res://assets/gion/scenery.gdshader")
		sprite.material = ink
	var direction := -1 if flipped else 1
	var shift := Vector2(TRUNK.get(key, 0), 20 if building else BASE[key])
	sprite.position.x = direction * shift.x * sprite.scale.x
	sprite.offset.y += shift.y
	height -= shift.y * sprite.scale.y
	var variant := key + ("_left" if flipped else "_right")
	if not shadows.has(variant):
		var region := sprite.region_rect
		var foot := region.position + Vector2(region.size.x * 0.5, region.size.y) - shift
		var shadow := ShaderMaterial.new()
		shadow.shader = preload("res://assets/gion/contact.gdshader")
		shadow.set_shader_parameter("foot", Vector3(foot.x, foot.y, direction * region.size.x))
		shadow.set_shader_parameter("canopy", 0.39 if key in ["scroll_oak","scroll_elm","curl_tree","coco"] else 0.27 if TRUNK.has(key) else 0.0)
		shadows[variant] = shadow
	material = shadows[variant]

func _draw() -> void:
	if material == null:
		super()
		return
	draw_texture_rect(sprite.texture, Rect2(-width * 0.7, -width * 0.2, width * 1.4, width * 0.4), false)
