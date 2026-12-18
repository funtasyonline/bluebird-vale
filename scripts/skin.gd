extends RefCounted

const CREAM = Color("#fff1c7")
const GOLD = Color("#f0cd80")
const TEAL = Color("#54311d")
const DEEP = Color("#311c13")
const INK = Color("#432818")
const PALE = Color("#eed5ad")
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

const Emblems = preload("res://scripts/emblems.gd")
const GLYPHS = {
	"dove":"steel wing", "map":"jade scroll", "bag":"earth pouch", "book":"orange paw",
	"sun":"gold sun", "moon":"sky moon", "strike":"steel sword", "guard":"sky shield",
	"skill":"orange fist", "skills":"orange fist", "magic":"red flame", "egg":"pink orb star",
	"herb":"green leaf", "stone":"sky orb", "chat":"gold speak", "log":"gold speak",
	"smile":"gold heart", "money":"gold pouch coin", "flee":"jade runner","satchel":"earth satchel","wisdom":"sky crystal","luck":"green clover","charm":"pink heart","health":"jade shield cross"
}
static var glyph_cache := {}
static var frames := {}

# Shared surfaces for the field, menus and the battle dock. These are drawn
# at the output resolution so the one-pixel outlines survive display changes.
const FINISHES = {
	"spell":["245cb2","f8d889",6], "technique":["ad303e","f8d889",6],
	"honey":["ffdb91","cb7e39",8], "honey_hover":["ffe9a5","fff0bb",8], "honey_down":["f1ab5a","c17736",8],
	"ocean":["2c585c","dea65e",8], "ocean_hover":["3c7775","ffdd99",8], "ocean_down":["1b414b","cca363",8],
	"indigo":["222c40","e5b972",10],
	"azure":["28384a","dfb270",9],
	"ivory":["f3d49a","bd864c",5],
	"paper":["fff0ca","c39454",7],
	"key":["3e5164","ac9067",6],
	"sky":["197275","9ee5cb",6],
	"amber":["984723","ffc77c",6],
	"ruby":["702e24","ce8854",5],
	"jade":["285954","d6b77c",5],
	"inset":["152130","937655",5],
	"slot":["2d3a4b","967751",5],
	"rim":["202b3bfa","d3a771",8],
	"glass":["32445b","b99358",5],
	"well":["162137","987445",5],
	"gold":["14555a","ffd388",6],
	"pearl":["324459","dfa95f",6]
}
const DISPLAY_FACE = preload("res://assets/fonts/BreeSerif.ttf")

static func frame(key: String) -> StyleBoxFlat:
	if not frames.has(key):
		var spec: Array = FINISHES.get(key,FINISHES.inset)
		var style := box(Color(spec[0]),Color(spec[1]),spec[2])
		style.set_content_margin_all(0)
		if key in ["key","sky","amber","gold","jade","ruby"]: style.border_width_bottom=2
		if key in ["indigo","azure","rim","paper"]:
			style.shadow_color = Color("#22100673")
			style.shadow_size = 5 if key=="indigo" else 3
			style.shadow_offset = Vector2(0,2)
		frames[key] = style
	return frames[key]

# Stretch only the middle of each edge. The painted corners and double
# brass lip stay the same size on both the compact HUD and tall windows.
static var bevels := {}
static func bevel(key: String) -> StyleBoxTexture:
	if bevels.has(key): return bevels[key]
	var spec: Array = FINISHES[key]
	var fill := Color(spec[0])
	var edge := Color(spec[1])
	var radius := float(spec[2])
	var outer := key in ["indigo","azure","rim","paper"]
	var image := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var q := (Vector2(x,y)-Vector2(15.5,15.5)).abs()-Vector2.ONE*(16.-radius)
			var inset := radius-q.max(Vector2.ZERO).length()-minf(0.,maxf(q.x,q.y))
			var t := float(y)/31.
			var c := fill.lightened((.075 if outer else .18)*(1.-t)).darkened((.11 if outer else .24)*t)
			if key=="gold":
				c=Color("298283").lerp(Color("10363e"),t)
			if key in ["slot","inset","well"]:
				c=fill.darkened(.25*(1.-t)).lightened(.07*t)
			if key=="ruby": c=Color("bd5142").lerp(Color("661e29"),t)
			if key.begins_with("honey") or key.begins_with("ocean"):
				var sun:=key.begins_with("honey")
				c=fill.lightened(.22*(1.-t)).darkened((.04 if sun else .18)*t)
				if y<5: c=c.lightened(.2)
				if y>27: c=c.darkened(.15)
			if key=="paper": c=Color("fff3d2").lerp(Color("edcc95"),t)
			elif not outer and y<12: c=c.lightened(.09*(1.-y/12.))
			if inset < 1.: c = Color("462637") if key=="paper" else Color("100f1e")
			elif inset < 2.: c = edge.lightened(.42*(1.-t)).darkened(.16*t)
			elif outer and inset < 3.: c = edge.darkened(.23+.22*t)
			elif inset < 4. and outer: c = c.lightened(.18)
			elif y < 5: c = c.lightened(.13)
			c.a *= clampf(inset+.45,0.,1.)
			image.set_pixel(x,y,c)
	image.fix_alpha_edges()
	var result := StyleBoxTexture.new()
	result.texture = ImageTexture.create_from_image(image)
	result.set_texture_margin_all(8 if outer else 5)
	result.set_content_margin_all(0)
	bevels[key] = result
	return result

static func plate(parent: Node, r: Rect2, key: String) -> Panel:
	var tile := Panel.new()
	tile.add_theme_stylebox_override("panel", bevel(key) if key in ["indigo","azure","paper","rim","inset","slot","jade"] else frame(key))
	place(parent, tile, r)
	if key in ["azure","indigo","paper","rim"]:
		tile.draw.connect(_binding.bind(tile,key=="paper"))
	return tile

# Beveled edge, tiny brass pins, and a leather seam around larger panels.
static func _binding(tile: Panel, paper: bool) -> void:
	var w:=tile.size.x
	var h:=tile.size.y
	if w<44 or h<18: return
	if not paper and h>80:
		# Draw just outside the lip so shadows also work for draggable panels.
		for i in range(7,0,-1):
			var outside:=Rect2(Vector2(0,i*.48),tile.size).grow(i*.65)
			var shade:=box(Color.TRANSPARENT,Color(.025,.03,.065,.023+.08*(1.-i/7.)),10+i,1)
			tile.draw_style_box(shade,outside)
	var trim:=Color("8f582777") if paper else Color("ffe1a957")
	tile.draw_line(Vector2(7,2),Vector2(w-7,2),trim,1.)
	tile.draw_line(Vector2(6,h-2),Vector2(w-6,h-2),Color("26130780"),1.)
	if w<102 or h<55: return
	for x in [5.,w-5.]:
		tile.draw_line(Vector2(x,14),Vector2(x,h-14),trim*.54,1.)
		for y in [6.,h-6.]:
			tile.draw_circle(Vector2(x,y),2.5,Color("5e351b"))
			tile.draw_circle(Vector2(x,y-.4),1.7,Color("e9af59"))
			tile.draw_circle(Vector2(x-.5,y-1.),.7,Color("fff2af"))

static func panel(parent: Node, r: Rect2, fill: Color = TEAL, _border: Color = BORDER) -> Panel:
	return plate(parent, r, "inset" if fill == DEEP else "azure")

static func label(parent: Node, r: Rect2, value: String, px: int = 16, color: Color = CREAM, center: bool = false, display: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_constant_override("outline_size", 0 if color == INK else 1)
	l.add_theme_color_override("font_outline_color", Color("#301709"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if display:
		l.add_theme_font_override("font", DISPLAY_FACE)
	place(parent, l, r)
	return l

static func button(parent: Node, r: Rect2, title: String, callback: Callable, gold: bool = false, b := Button.new()) -> Button:
	b.text = title
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_constant_override("outline_size", 1)
	b.add_theme_color_override("font_outline_color", Color("#291305"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, frame("inset") if state in ["pressed", "disabled"] else bevel("sky" if state == "hover" else "amber" if gold else "key"))
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color("#c5a789"))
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

static func emblem(recipe: String) -> Texture2D:
	if not glyph_cache.has(recipe): glyph_cache[recipe] = Emblems.paint(recipe)
	return glyph_cache[recipe]

const Paint = preload("res://scripts/painted.gd")
const SUBJECTS = {
	"bag":"backpack","satchel":"backpack","work":"forge","map":"map","book":"paw","herb":"apple",
	"strike":"sword","guard":"shield","magic":"flame","skills":"fist","skill":"fist",
	"flee":"sprint","egg":"egg","money":"pouch","wisdom":"gem","luck":"clover",
	"charm":"heart","health":"heal","sun":"sun","moon":"moon","dove":"dove",
	"stone":"stone","capsule_2":"capsule_2","capsule_3":"capsule_3","paw":"paw"
}
static func texture(key: String) -> Texture2D:
	if key in SUBJECTS: return Paint.icon(SUBJECTS[key])
	if key in GLYPHS: return emblem(GLYPHS[key])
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

static func _title_trim(top: Panel, title: Label) -> void:
	var center:=top.size.x*.5
	var measured:=title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var start:=ceilf(measured*.5)+11.
	if center-start<38: return
	for direction in [-1.,1.]:
		var x: float=center+direction*start
		top.draw_line(Vector2(x,11),Vector2(center+direction*(center-28.),11),Color("f8db9373"),1.,true)
		var diamond:=PackedVector2Array([Vector2(x-3,11),Vector2(x,8),Vector2(x+3,11),Vector2(x,14)])
		top.draw_colored_polygon(diamond,GOLD)
		top.draw_circle(Vector2(x,10.5),1.,CREAM)

static func titlebar(parent: Control, title: String, close: Callable, drag: bool = true) -> Label:
	var top := plate(parent, Rect2(3, 3, parent.size.x - 6, 22), "key")
	top.add_theme_stylebox_override("panel",bevel("gold"))
	var caption := label(top, Rect2(24, 0, top.size.x - 48, 22), title, 14, CREAM, true, true)
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if title!="": top.draw.connect(_title_trim.bind(top,caption))
	var x := button(top, Rect2(top.size.x - 23, 1, 21, 20), "×", close, true)
	x.add_theme_stylebox_override("normal", bevel("ruby"))
	x.add_theme_font_size_override("font_size",16)
	x.accessibility_name="Close"
	if drag:
		top.mouse_default_cursor_shape = Control.CURSOR_MOVE
		top.gui_input.connect(func(e):
			if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
				parent.position = (parent.position + e.relative).clamp(Vector2.ZERO, (parent.get_viewport().get_visible_rect().size - Vector2(parent.get_meta("drag_width",parent.size.x),parent.size.y)).max(Vector2.ZERO))
		)
	return caption
