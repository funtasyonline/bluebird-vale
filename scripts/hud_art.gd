extends RefCounted
const S = preload("res://scripts/skin.gd")
const SHEET = preload("res://assets/vale/toolbar.webp")
const TILES = ["mail","Party","Trade","PvP","album","status","work","book","friends","bag","map","emotes","motions","settings","chat","eat"]
const PALETTES = {
	"rim":["1a3554","ecfaff","bbebff","609ed3","355f9c","204575"],
	"pearl":["294674","fffefa","e3f8ff","a6dcfa","69abdc","467ba9"],
	"gold":["704526","fff9da","ffecab","f4bd62","d98637","875030"],
	"glass":["14365c","83b9e4","4278ac","235384","163368","0d223f"],
	"well":["172f4a","486a90","1c3653","274868","33577a","80aecc"],
	"paper":["81552c","ffe2a4","ffefc3","ffdea2","efbf75","fff2c9"],
	"green":["14314b","b5ffb7","61e587","14b867","0b764b","144764"],
	"blue":["14314b","bbefff","51ccff","1680ea","1258c1","144764"],
	"food":["14314b","fff9bb","ffe75f","ffc222","d0800a","144764"],
	"xp":["14314b","d7f8ff","74e7fd","36c5f5","2973c7","144764"]
}
static var styles := {}
static func face(finish: String) -> StyleBoxTexture:
	if styles.has(finish): return styles[finish]
	var tex := GradientTexture2D.new()
	tex.width = 12
	tex.height = 20
	tex.fill_from = Vector2(.5,0)
	tex.fill_to = Vector2(.5,1)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.06,.17,.55,.91,1])
	var palette := PackedColorArray()
	for hex in PALETTES[finish]: palette.append(Color(hex))
	gradient.colors = palette
	tex.gradient = gradient
	var style := StyleBoxTexture.new()
	style.texture = tex
	style.set_content_margin_all(0)
	style.set_texture_margin(SIDE_TOP,2)
	style.set_texture_margin(SIDE_BOTTOM,2)
	styles[finish] = style
	return style

static func plate(parent: Node,r: Rect2,finish := "rim") -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",face(finish))
	S.place(parent,p,r)
	return p

static func texture(key: String) -> Texture2D:
	var n := TILES.find(key)
	if n < 0: return S.texture(key)
	var tile := AtlasTexture.new()
	tile.atlas = SHEET
	tile.region = Rect2(n%4*96,floori(n/4.0)*96,96,96)
	tile.filter_clip = true
	return tile

static func keycap(parent: Node,r: Rect2,icon: String,tip: String,callback: Callable,finish := "pearl") -> Button:
	var b := S.button(parent,r,"",callback)
	b.add_theme_stylebox_override("normal",face(finish))
	b.add_theme_stylebox_override("pressed",face("well"))
	b.add_theme_stylebox_override("hover",face("gold"))
	b.tooltip_text = tip
	b.accessibility_name = tip.get_slice("\n",0)
	if icon != "": S.tex(b,Rect2(Vector2(2,2),r.size-Vector2(4,4)),texture(icon))
	return b

static func field(parent: Node,r: Rect2,hint: String,limit: int) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = hint
	edit.max_length = limit
	edit.add_theme_font_size_override("font_size",12)
	edit.add_theme_color_override("font_color",Color("#243453"))
	edit.add_theme_color_override("font_placeholder_color",Color("#755736"))
	edit.add_theme_color_override("caret_color",Color("#402145"))
	var paper := face("paper").duplicate() as StyleBoxTexture
	paper.set_content_margin(SIDE_LEFT,6)
	paper.set_content_margin(SIDE_RIGHT,5)
	edit.add_theme_stylebox_override("normal",paper)
	edit.add_theme_stylebox_override("focus",S.box(Color.TRANSPARENT,Color("#fff7a6"),2,2))
	edit.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			edit.release_focus()
			edit.accept_event()
	)
	S.place(parent,edit,r)
	return edit

static func meter(parent: Node,r: Rect2,fill: String) -> ProgressBar:
	var gauge := S.bar(parent,r,0,100,Color.WHITE)
	gauge.add_theme_stylebox_override("background",face("well"))
	gauge.add_theme_stylebox_override("fill",face(fill))
	return gauge

static func reject_mark(parent: Button) -> Control:
	var mark := Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(parent,mark,Rect2(Vector2.ZERO,parent.size))
	mark.draw.connect(func():
		for ink in [[Color("#490a18"),6],[Color("#ff3b37"),3.5],[Color("#ffac89"),1]]:
			for side in [-1,1]:
				var arm := Vector2(12,side*12)
				mark.draw_line(mark.size*.5-arm,mark.size*.5+arm,ink[0],ink[1],true)
	)
	return mark

static func sky(dial: Control,day: bool) -> void:
	var p := dial.size*.5
	for ring in [[20,"163755"],[19,"ffde8e"],[17,"814c26"],[16,"65b9ef" if day else "143369"]]:
		dial.draw_circle(p,ring[0],Color(ring[1]),true,-1,true)
	if day:
		for i in 10:
			var ray := Vector2.from_angle(TAU*i/10)
			dial.draw_line(p+ray*11,p+ray*14,Color("#fff384"),2.2,true)
		dial.draw_circle(p,10,Color("#cb6224"),true,-1,true)
		dial.draw_circle(p,9,Color("#ffcd31"),true,-1,true)
		dial.draw_circle(p+Vector2(-2,-2),6,Color("#fff581"),true,-1,true)
		dial.draw_circle(p+Vector2(-4,-5),2,Color.WHITE,true,-1,true)
	else:
		dial.draw_circle(p,11,Color("#fff1b7"),true,-1,true)
		dial.draw_circle(p+Vector2(5,-4),10,Color("#143369"),true,-1,true)
		for v in [Vector2(5,-9),Vector2(10,1),Vector2(-11,7)]: dial.draw_circle(p+v,1.5,Color.WHITE,true,-1,true)
