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

# The atlas has two window finishes, followed by the blue and amber keys.
# Cache smaller nine-slices for narrow title bars and small icon controls.
const BINDINGS = preload("res://assets/vale/bindings.webp")
const FINISHES = {
	"indigo": [0, 108, 20, Color("#cee2f5")],
	"azure": [0, 60, 10, Color("#c1e2f7")],
	"paper": [1, 114, 21, Color.WHITE],
	"key": [2, 46, 6, Color("#c0dbe2")],
	"sky": [2, 56, 7, Color.WHITE],
	"amber": [3, 51, 6, Color.WHITE],
	"ruby": [3, 38, 5, Color("#ff9984")],
	"jade": [0, 44, 7, Color("#98dcbf")]
}

static func frame(key: String) -> StyleBox:
	if frames.has(key):
		return frames[key]
	if key in FINISHES:
		var spec: Array = FINISHES[key]
		var image := BINDINGS.get_image().get_region(Rect2i(spec[0]%2*144, int(spec[0]/2)*144, 144,144))
		image.resize(spec[1],spec[1],Image.INTERPOLATE_LANCZOS)
		var style := StyleBoxTexture.new()
		style.texture = ImageTexture.create_from_image(image)
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			style.set_texture_margin(side,spec[2])
		style.set_content_margin_all(0)
		style.modulate_color = spec[3]
		frames[key] = style
	else:
		var slot := key == "slot"
		var style := box(Color("#122843") if slot else Color("#102039"),Color("#7899ad") if slot else Color("#8babbe"),4)
		style.set_content_margin_all(0)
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
	l.add_theme_constant_override("outline_size", 0 if color == INK else 3 if display else 2)
	l.add_theme_color_override("font_outline_color", Color("#322437"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
		face.font_weight = 700
		l.add_theme_font_override("font", face)
	place(parent, l, r)
	return l

static func button(parent: Node, r: Rect2, title: String, callback: Callable, gold: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_constant_override("outline_size", 3)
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

static func tex(parent: Node, r: Rect2, texture: Texture2D, fill: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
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

static func titlebar(parent: Control, title: String, close: Callable, drag: bool = true) -> void:
	var top := plate(parent, Rect2(2, 2, parent.size.x - 4, 22), "key")
	label(top, Rect2(5, 0, top.size.x - 27, 22), title, 13, CREAM, true, true)
	var x := button(top, Rect2(top.size.x - 19, 2, 17, 17), "×", close, true)
	x.add_theme_stylebox_override("normal", frame("ruby"))
	if drag:
		top.mouse_default_cursor_shape = Control.CURSOR_MOVE
		top.gui_input.connect(func(e):
			if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				parent.position = (parent.position + e.relative).clamp(Vector2.ZERO, parent.get_viewport().get_visible_rect().size - parent.size)
		)

static func dock(parent: Node, dispatch: Callable, battle: bool = false) -> LineEdit:
	var size: Vector2 = parent.get_viewport().get_visible_rect().size
	var left := plate(parent, Rect2(5,size.y-56,382,52), "azure")
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	var items := ["chat","smile","book","dove","bag","map","herb","stone"] if not battle else ["strike","guard","magic","skills","bag","pets","flee","log"]
	for i in items.size():
		var key: String = items[i]
		icon(left,Rect2(5+i*25,3,23,23), "book" if key == "pets" else key, key.capitalize(), dispatch.bind(key))
	label(left, Rect2(222,3,150,23),"LOCAL   ·   Chat",11,GOLD,true)
	var edit := LineEdit.new()
	edit.placeholder_text = "Local chat"
	edit.max_length = 120
	edit.add_theme_font_size_override("font_size", 12)
	edit.add_theme_stylebox_override("normal", edit_frame())
	place(left,edit,Rect2(5,28,372,21))
	var right := plate(parent,Rect2(size.x-389,size.y-51,384,47),"azure")
	right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var keys := ["strike","skill","guard","herb","stone","book","flee","chat"] if battle else ["bag","book","map","herb","egg","chat","smile","money"]
	var names := ["Strike","Skill","Guard","Herb","Seal","Pet order","Flee","Chat"] if battle else ["Inventory","Pet List","Map","Herb","Beast Egg","Chat","Wave","Status"]
	for i in keys.size():
		var b := button(right,Rect2(5+47*i,4,44,39),"",dispatch.bind(keys[i]))
		tex(b,Rect2(12,6,29,29),texture(keys[i]))
		label(b,Rect2(3,0,34,14),"F%d" % (5+i),10,GOLD)
		b.tooltip_text = names[i]
		b.accessibility_name = names[i]
	return edit
