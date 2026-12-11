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
	s.content_margin_left = 7
	s.content_margin_right = 7
	return s

static func place(parent: Node, node: Control, r: Rect2) -> void:
	parent.add_child(node)
	node.position = r.position
	node.size = r.size

static func panel(parent: Node, r: Rect2, fill: Color = TEAL, border: Color = BORDER) -> Panel:
	var p := Panel.new()
	var style := box(fill,border)
	style.shadow_color = Color(0.06,0.09,0.07,0.36)
	style.shadow_size = 4
	style.shadow_offset = Vector2(1,3)
	p.add_theme_stylebox_override("panel",style)
	place(parent,p,r)
	return p

static func label(parent: Node, r: Rect2, value: String, px: int = 16, color: Color = CREAM, center: bool = false, display: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Georgia","Liberation Serif","DejaVu Serif"])
		face.font_weight = 700
		l.add_theme_font_override("font",face)
	place(parent,l,r)
	return l

static func button(parent: Node, r: Rect2, title: String, callback: Callable, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_stylebox_override("normal",box(Color("#e5c17b") if gold else Color("#36595a")))
	b.add_theme_stylebox_override("hover",box(Color("#f6d891") if gold else Color("#476d67"),GOLD))
	b.add_theme_stylebox_override("pressed",box(Color("#cba35c") if gold else Color("#294c4e")))
	b.add_theme_stylebox_override("disabled",box(Color("#3c4846"),Color("#738074")))
	b.add_theme_color_override("font_disabled_color",Color("#aab4a9"))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,INK if gold else CREAM)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	place(parent,b,r)
	return b

static func tex(parent: Node, r: Rect2, texture: Texture2D, fill: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent,t,r)
	return t

static func texture(key: String) -> Texture2D:
	return load("res://assets/%s.png" % key)

static func bar(parent: Node, r: Rect2, current: int, cap: int, color: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = cap
	p.value = current
	p.add_theme_stylebox_override("background",box(Color("#14282b"),Color("#61736a"),3))
	p.add_theme_stylebox_override("fill",box(color,color,3,0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(parent,p,r)
	return p

static func shade(parent: Node, alpha: float, block: bool = false) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.055,0.10,0.12,alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	place(parent,dim,Rect2(0,0,1152,768))
	return dim

static func dye_material(index: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/dye.gdshader")
	mat.set_shader_parameter("shift", [0.0, -0.27, 0.29][clampi(index,0,2)])
	return mat

