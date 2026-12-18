extends RefCounted
## The collection index, inventory and large card use the same species key.
## The fixed atlas order is independent of save order and dictionary sorting.
const S = preload("res://scripts/skin.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Print = preload("res://scripts/card_print.gd")
const SHELF = preload("res://assets/keepsakes/shelf.png")
const BOOK = preload("res://assets/keepsakes/book.png")
const DOLLS = preload("res://assets/keepsakes/dolls.png")
const PAINTINGS = preload("res://assets/keepsakes/cards.png")

const INDEX := ["slime","fox","hare","wood_rat","metal_slug","water_spider","fire_beetle","earth_slime","light_bull","dark_sheep"]
# Sprite boxes stop before the neighboring silhouette. Every base rests on
# the same shelf line, including the shorter slimes and the long rabbit ears.
const DOLL_RECTS := [
	Rect2i(56,45,307,331), Rect2i(416,17,369,359), Rect2i(832,8,306,368),
	Rect2i(1199,18,341,358), Rect2i(1583,52,342,324),
	Rect2i(25,437,370,319), Rect2i(421,402,359,354), Rect2i(794,445,363,311),
	Rect2i(1199,402,312,354), Rect2i(1574,401,384,355)
]
const STORIES := {
	"slime":"It wakes up early to catch the first dewdrop. Some mornings it catches a whole puddle.",
	"fox":"When a lantern blows out, a little tail appears to light the way home.",
	"hare":"It always leaves one clover behind for tomorrow’s luck.",
	"wood_rat":"A pocketful of seeds and a thousand places to forget them.",
	"metal_slug":"Tap its shell twice and it will ring back. Once means hello.",
	"water_spider":"It stitches raindrops into tiny necklaces for the pond lilies.",
	"fire_beetle":"Its favorite job is warming the baker’s windowsill before sunrise.",
	"earth_slime":"It practices a fearsome scowl in every muddy puddle.",
	"light_bull":"A little bell announces the sunrise. On cloudy days it rings twice.",
	"dark_sheep":"It counts the stars until they fall asleep. The moon always stays up last."
}
const SIGNS := {"Water":"drop","Fire":"flame","Wood":"leaf","Earth":"peak","Light":"sun","Dark":"moon","Metal":"crystal"}
const ENAMEL := {"Water":"126695","Fire":"a42b2c","Wood":"226136","Earth":"91431d","Light":"a76e15","Dark":"574693","Metal":"3a4d68"}

static var cache := {}

static func card_back() -> Texture2D:
	if not cache.has("back"): cache.back=Print.print_card(Color("285779"))
	return cache.back

static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var pet := id.get_slice(":",1)
	var i := INDEX.find(pet)
	if i<0: return null
	if id.begins_with("doll:"):
		var sprite := AtlasTexture.new()
		sprite.atlas = DOLLS
		sprite.region = DOLL_RECTS[i]
		sprite.filter_clip = true
		cache[id] = sprite
	else:
		var origin := Vector2i(5+roundi((i%5)*396.5),5+396*floori(i/5.))
		var art := PAINTINGS.get_image().get_region(Rect2i(origin,Vector2i(386,386)))
		art.convert(Image.FORMAT_RGBA8)
		var enamel := Color(ENAMEL[Pets.SPECIES[pet].element])
		cache[id] = Print.print_card(enamel,art,id.begins_with("card:"))
	return cache[id]

# Pose each figurine above the floor of its bay, using a paler reflection
# behind the missing dolls to keep their outlines readable against velvet.
static func _figurine(parent: Control, pet: String, owned: bool, width: float) -> void:
	var texture := icon("doll:"+pet)
	var size := texture.get_size() * (width/maxf(texture.get_width(),texture.get_height()))
	var rect := Rect2(Vector2((parent.size.x-size.x)*.5,parent.size.y-size.y),size)
	if not owned:
		var rim := S.tex(parent,rect.grow(width*.018),texture)
		rim.self_modulate=Color(1.6,1.3,1.1,.56)
	var toy:=S.tex(parent,rect,texture)
	toy.name="Doll"
	if not owned: toy.self_modulate=Color.BLACK

static func _slot(parent: Control, rect: Rect2, activate: Callable, id: String, owned: bool) -> Button:
	var b:=Button.new()
	b.name="Slot_"+id
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.tooltip_text=Pets.SPECIES[id].name if owned else "Uncollected"
	b.accessibility_name=b.tooltip_text if owned else "Missing "+Pets.SPECIES[id].name
	b.pressed.connect(activate)
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	S.place(parent,b,rect)
	b.pivot_offset=Vector2(rect.size.x*.5,rect.size.y)
	b.mouse_entered.connect(func(): b.scale=Vector2.ONE*1.06)
	b.mouse_exited.connect(func(): b.scale=Vector2.ONE)
	return b

static func _label(parent: Control, rect: Rect2, value: String, px: int, color: Color) -> Label:
	var text:=S.label(parent,rect,"",px,color,true,true)
	text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	text.clip_text=true
	text.text=value
	return text

static func overview(parent: Panel, dolls: bool, found: Array, selected: Callable) -> void:
	var scene:=S.tex(parent,Rect2(10,33,626,389),SHELF if dolls else BOOK)
	scene.name="Cabinet" if dolls else "Pages"
	for i in INDEX.size():
		var id: String=INDEX[i]
		var owned:=id in found
		var title: String=Pets.SPECIES[id].name if owned else "?"
		if dolls:
			var x := 115+99*(i%5)
			var y := 175+141*floori(i/5.)
			var button:=_slot(scene,Rect2(x-48,y-98,96,98),selected.bind(i),id,owned)
			_figurine(button,id,owned,96.)
			_label(scene,Rect2(x-47,y+11,94,23),title,13,S.CREAM if owned else S.GOLD)
		else:
			# Three cards on the top half and two staggered below on each leaf.
			var n:=i%5
			var x:=164+298*floori(i/5.)+((n-1)*77 if n<3 else (n-3)*77-39)
			var y:=67 if n<3 else 190
			var button:=_slot(scene,Rect2(x-35,y,70,98),selected.bind(i),id,owned)
			var shadow:=S.plate(button,Rect2(0,2,70,98),"slot")
			shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
			shadow.add_theme_stylebox_override("panel",S.box(Color("5c2b1666"),Color.TRANSPARENT,6,0))
			S.tex(button,Rect2(0,0,70,98),icon("card:"+id) if owned else card_back())
			_label(scene,Rect2(x-38,y+99,76,18),title,11,S.INK)
	_label(parent,Rect2(67,432,512,32),"%d / %d    ·    %s"%[found.size(),INDEX.size(),"Choose a doll to inspect" if dolls else "Choose a card to enlarge"],15,S.GOLD)

static func _card(parent: Control, pet: String, owned: bool) -> void:
	var scene:=S.tex(parent,Rect2(173,32,300,420),icon("print:"+pet) if owned else card_back())
	scene.name="TradingCard"
	if not owned: return
	var info: Dictionary=Pets.SPECIES[pet]
	_label(scene,Rect2(35,9,202,40),info.name,23,S.CREAM)
	var setting:=S.plate(scene,Rect2(240,11,38,38),"rim")
	setting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	setting.add_theme_stylebox_override("panel",S.box(Color("251533"),Color("ffda85"),19,2))
	S.tex(setting,Rect2(3,3,32,32),S.Paint.icon(SIGNS[info.element]))
	_label(scene,Rect2(90,292,120,30),info.element,16,S.CREAM)
	var story:=S.label(scene,Rect2(31,327,238,58),"",13,S.INK,true)
	story.add_theme_constant_override("line_spacing",-2)
	story.name="Story"
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story.text=STORIES[pet]

static func _case(parent: Control, pet: String, owned: bool) -> void:
	var case:=S.plate(parent,Rect2(158,44,330,393),"indigo")
	case.name="DisplayCase"
	var title: String=Pets.SPECIES[pet].name if owned else "Uncollected"
	_label(case,Rect2(12,12,306,40),title,24,S.GOLD)
	var figure:=Control.new()
	figure.mouse_filter=Control.MOUSE_FILTER_IGNORE
	S.place(case,figure,Rect2(20,55,290,275))
	_figurine(figure,pet,owned,271.)
	if owned:
		var element: String=Pets.SPECIES[pet].element
		S.tex(case,Rect2(107,347,30,30),S.Paint.icon(SIGNS[element]))
		_label(case,Rect2(138,347,91,30),element,18,S.CREAM)

static func detail(parent: Panel, index: int, dolls: bool, owned: bool, back: Callable) -> Control:
	var dim:=S.button(parent,Rect2(4,26,638,465),"",back)
	dim.name="Inspect"
	dim.accessibility_name="Back to collection"
	for state in ["normal","hover","pressed"]:
		dim.add_theme_stylebox_override(state,S.box(Color("160f1cdc"),Color.TRANSPARENT,5,0))
	var view:=Control.new()
	S.place(dim,view,Rect2(0,-26,638,490))
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.position.x=-4
	if dolls: _case(view,INDEX[index],owned)
	else: _card(view,INDEX[index],owned)
	if owned:
		S.button(view,Rect2(236,456,174,30),"Back to shelf" if dolls else "Back to album",back)
	else:
		_label(view,Rect2(35,451,576,34),"Right-click this rare drop in your inventory to add it.",14,S.CREAM)
	return dim
