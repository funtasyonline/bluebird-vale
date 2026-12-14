extends RefCounted

const CREAM = Color("#fff1c7")
const GOLD = Color("#f0cd80")
const TEAL = Color("#203f43")
const DEEP = Color("#172e34")
const INK = Color("#40392d")
const PALE = Color("#c5d9c6")
const BORDER = Color("#bfa16d")

static func box(fill: Color, border: Color = BORDER, radius: int = 6, stroke: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(stroke)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 0
	s.content_margin_right = 0
	return s

static func place(parent: Node, node: Control, r: Rect2) -> void:
	parent.add_child(node)
	node.position = r.position
	node.size = r.size

const CELLS = ["dove", "map", "bag", "book", "sun", "moon", "strike", "guard", "skill", "egg", "herb", "stone", "chat", "smile", "money", "flee"]
static var frames := {}

# Shared surfaces for the field, menus and the battle dock. These are drawn
# at the output resolution so the one-pixel outlines survive display changes.
const FINISHES = {
	"indigo": ["101e32fa","bf9b60",9],
	"azure":  ["162a40fa","bda16e",7],
	"paper":  ["f3e0bc","be9253",7],
	"key":    ["253f59","506984",4],
	"sky":    ["315e77","f1cd84",4],
	"amber":  ["865028","ecbf70",4],
	"ruby":   ["5d3440","be8260",4],
	"jade":   ["163d42","579188",6],
	"inset":  ["0f1f32","394e67",4],
	"slot":   ["102238","385267",4],
	"rim":    ["102035f4","bc9d68",7],
	"glass":  ["152d43","49657a",4],
	"well":   ["0d1d30","40536a",4],
	"gold":   ["ac7641","f9cf80",4],
	"pearl":  ["223950","425d73",4]
}
static var display_face: SystemFont

static func frame(key: String) -> StyleBoxFlat:
	if not frames.has(key):
		var spec: Array = FINISHES.get(key,FINISHES.inset)
		var style := box(Color(spec[0]),Color(spec[1]),spec[2])
		style.set_content_margin_all(0)
		if key in ["indigo","azure","rim","paper"]:
			style.shadow_color = Color("#030c1b66")
			style.shadow_size = 5 if key=="indigo" else 3
			style.shadow_offset = Vector2(0,2)
		frames[key] = style
	return frames[key]

static func plate(parent: Node, r: Rect2, key: String) -> Panel:
	var tile := Panel.new()
	tile.add_theme_stylebox_override("panel", frame(key))
	place(parent, tile, r)
	return tile

static func panel(parent: Node, r: Rect2, fill: Color = TEAL, _border: Color = BORDER) -> Panel:
	return plate(parent, r, "inset" if fill == DEEP else "azure")

static func label(parent: Node, r: Rect2, value: String, px: int = 16, color: Color = CREAM, center: bool = false, display: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_constant_override("outline_size", 0 if color == INK else 1)
	l.add_theme_color_override("font_outline_color", Color("#322437"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display:
		if not display_face:
			display_face = SystemFont.new()
			display_face.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
			display_face.font_weight = 700
		l.add_theme_font_override("font", display_face)
	place(parent, l, r)
	return l

static func button(parent: Node, r: Rect2, title: String, callback: Callable, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_constant_override("outline_size", 1)
	b.add_theme_color_override("font_outline_color", Color("#392536"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, frame("inset" if state in ["pressed", "disabled"] else "sky" if state == "hover" else "amber" if gold else "key"))
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color("#96a5b6"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT,GOLD,4,2))
	b.focus_mode = Control.FOCUS_NONE

	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	place(parent, b, r)
	return b

static func tex(parent: Node, r: Rect2, image: Texture2D, fill: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = image
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, t, r)
	return t

static func texture(key: String) -> Texture2D:
	key = {"magic":"skill", "skills":"sun", "log":"chat"}.get(key,key)
	if key in CELLS:
		var i := CELLS.find(key)
		var t := AtlasTexture.new()
		t.atlas = preload("res://assets/vale/icons.png")
		t.region = Rect2((i % 4) * 313.5, floori(i / 4.0) * 313.5, 313.5, 313.5)
		t.filter_clip = true
		return t
	return load("res://assets/%s.png" % key)

static func bar(parent: Node, r: Rect2, current: int, cap: int, color: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = cap
	p.value = current
	p.add_theme_stylebox_override("background", box(Color("#14282b"), Color("#d2b4a6"), 1))
	p.add_theme_stylebox_override("fill", box(color, color.lightened(.33), 2, 1))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent, p, r)
	return p

static func shade(parent: Node, alpha: float, block: bool = false) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.055, 0.10, 0.12, alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	place(parent, dim, Rect2(Vector2.ZERO,parent.get_viewport().get_visible_rect().size))
	return dim

static func dye_material(index: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/dye.gdshader")
	mat.set_shader_parameter("shift", [0.0, -0.27, 0.29][clampi(index, 0, 2)])
	return mat


static func edit_frame() -> StyleBoxFlat:
	var bg := frame("inset").duplicate() as StyleBoxFlat
	bg.content_margin_left = 8
	bg.content_margin_right = 8
	return bg

static func icon(parent: Node, r: Rect2, key: String, tip: String, callback: Callable) -> Button:
	var b := button(parent, r, "", callback)
	tex(b, Rect2(Vector2(2, 2), r.size - Vector2(4, 4)), texture(key))
	b.tooltip_text = tip
	return b

static func titlebar(parent: Control, title: String, close: Callable, drag: bool = true) -> Label:
	var top := plate(parent, Rect2(2, 2, parent.size.x - 4, 22), "key")
	var caption := label(top, Rect2(5, 0, top.size.x - 27, 22), title, 13, CREAM, true, true)
	var x := button(top, Rect2(top.size.x - 22, 1, 21, 20), "×", close, true)
	x.add_theme_stylebox_override("normal", frame("ruby"))
	if drag:
		top.mouse_default_cursor_shape = Control.CURSOR_MOVE
		top.gui_input.connect(func(e):
			if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				parent.position = (parent.position + e.relative).clamp(Vector2.ZERO, parent.get_viewport().get_visible_rect().size - parent.size)
		)
	return caption
