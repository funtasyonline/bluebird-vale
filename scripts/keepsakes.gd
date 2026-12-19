extends RefCounted
## The collection index, inventory and large card use the same species key.
## The fixed atlas order is independent of save order and dictionary sorting.
const S = preload("res://scripts/skin.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Print = preload("res://scripts/card_print.gd")
const SHELF = preload("res://assets/keepsakes/shelf.png")
const BOOK = preload("res://assets/keepsakes/book.png")
const PlushButton = preload("res://scripts/plush_button.gd")
const DOLLS = preload("res://assets/keepsakes/plushies.png")
const PAINTINGS = preload("res://assets/keepsakes/cards.png")
const GRASSLAND = preload("res://assets/keepsakes/cards_grassland.png")

const INDEX := PlushButton.Model.INDEX
const GRASSLAND_START := 7 # The first page holds Gion's seven companions.
# The first three cells of the original painted sheets are unused.
const ART_OFFSET := 3
const STORIES := {
	"wood_rat":"A pocketful of seeds and a thousand places to forget them.",
	"metal_slug":"Tap its shell twice and it will ring back. Once means hello.",
	"water_spider":"It stitches raindrops into tiny necklaces for the pond lilies.",
	"fire_beetle":"Its favorite job is warming the baker’s windowsill before sunrise.",
	"earth_slime":"It practices a fearsome scowl in every muddy puddle.",
	"light_bull":"A little bell announces the sunrise. On cloudy days it rings twice.",
	"dark_sheep":"It counts the stars until they fall asleep. The moon always stays up last.",
	"metal_rat":"The lotus on its tail opens at noon. The lilies set their clocks by it.",
	"earth_hedgehog":"One seed between its spines, one nap in the sun, and a garden is born.",
	"metal_spider":"It weaves bookmarks of fine gold. It likes a happy ending.",
	"earth_butterfly":"Sunflowers turn to follow it when the sky is grey.",
	"metal_wolf":"You can hear its little armor clink long before you hear its howl.",
	"earth_lion":"It shakes its mane when it sneezes. The hills sneeze right back.",
	"fire_bull":"Its first hoofprint of the day is just right for toasting a bun.",
	"earth_poli":"It taps out a tune with its two axes. The wheat sways in time.",
	"fire_crab":"It warms the shallows so the tiny fish can take a bath.",
	"mud_eagle":"It collects pebbles for its nest. The prettiest one is for a friend."
}
const SIGNS := {"Water":"drop","Fire":"flame","Wood":"leaf","Earth":"peak","Light":"sun","Dark":"moon","Metal":"silverBars"}
const ENAMEL := {"Water":"126695","Fire":"a42b2c","Wood":"226136","Earth":"91431d","Light":"a76e15","Dark":"574693","Metal":"3a4d68"}

static var cache := {}

static func card_back() -> Texture2D:
	if not cache.has("back"): cache.back=Print.print_card(Color("285779"))
	return cache.back

static func menu_icon(parent: Button, dolls: bool) -> void:
	if dolls:
		S.tex(parent,Rect2(2,2,36,36),icon("doll:dark_sheep"))
		return
	S.tex(parent,Rect2(8,3,24,34),icon("card:wood_rat"))

static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var pet := id.get_slice(":",1)
	var i := INDEX.find(pet)
	if i<0: return null
	i+=ART_OFFSET
	if id.begins_with("doll:"):
		var sprite := AtlasTexture.new()
		sprite.atlas = DOLLS
		sprite.region = Rect2i(256*(i%5),256*floori(i/5.),256,256)
		sprite.filter_clip = true
		cache[id] = sprite
	else:
		var sheet:=PAINTINGS if i<10 else GRASSLAND
		var cell:=sheet.get_size()/Vector2(5.,2.)
		var center:=cell*Vector2(i%5+.5,floori((i%10)/5.)+.5)
		var side:=floori(minf(cell.x,cell.y))-10
		var origin:=Vector2i((center-Vector2.ONE*side*.5).round())
		var art := sheet.get_image().get_region(Rect2i(origin,Vector2i(side,side)))
		art.convert(Image.FORMAT_RGBA8)
		var enamel := Color(ENAMEL[Pets.SPECIES[pet].element])
		cache[id] = Print.print_card(enamel,art,id.begins_with("card:"))
	return cache[id]

# Pose each figurine above the floor of its bay, using a paler reflection
# behind the missing dolls to keep their outlines readable against velvet.
static func _figurine(parent: PlushButton, pet: String, owned: bool, angles: Dictionary, detail:=false) -> void:
	var texture := icon("doll:"+pet)
	var rect := Rect2(Vector2.ZERO,parent.size)
	if not owned:
		var rim := S.tex(parent,rect.grow(parent.size.x*.018),texture)
		rim.self_modulate=Color(1.6,1.3,1.1,.56)
	var toy:=S.tex(parent,rect,texture)
	toy.name="Doll"
	if owned: parent.display(pet,toy,angles,detail)
	else: toy.self_modulate=Color.BLACK

static func _slot(parent: Control, rect: Rect2, activate: Callable, id: String, owned: bool) -> PlushButton:
	var b:=PlushButton.new()
	b.name="Slot_"+id
	b.flat=true
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.tooltip_text=Pets.SPECIES[id].name if owned else "Uncollected"
	b.accessibility_name=b.tooltip_text if owned else "Missing "+Pets.SPECIES[id].name
	if activate.is_valid(): b.pressed.connect(func():
		if not b.dragged: activate.call()
	)
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	S.place(parent,b,rect)
	b.pivot_offset=Vector2(rect.size.x*.5,rect.size.y)
	if activate.is_valid():
		b.mouse_entered.connect(func(): b.scale=Vector2.ONE*1.06)
		b.mouse_exited.connect(func(): b.scale=Vector2.ONE)
	else:
		b.name="Turntable"
		b.tooltip_text=""
	return b

static func _label(parent: Control, rect: Rect2, value: String, px: int, color: Color) -> Label:
	var text:=S.label(parent,rect,"",px,color,true,true)
	text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	text.clip_text=true
	text.text=value
	return text

static func overview(parent: Panel, dolls: bool, found: Array, selected: Callable, first: int, angles: Dictionary) -> void:
	var scene:=S.tex(parent,Rect2(10,33,626,389),SHELF if dolls else BOOK)
	scene.name="Cabinet" if dolls else "Pages"
	var count := GRASSLAND_START if first==0 else INDEX.size()-first
	for i in count:
		var id: String=INDEX[first+i]
		var owned:=id in found
		var title: String=Pets.SPECIES[id].name if owned else "?"
		if dolls:
			var top:=ceili(count*.5)
			var n:=i if i<top else i-top
			var x := 313+99*n-49.5*((top if i<top else count-top)-1)
			var y := 175 if i<top else 316
			var button:=_slot(scene,Rect2(x-49,y-94,98,98),selected.bind(first+i),id,owned)
			_figurine(button,id,owned,angles)
			_label(scene,Rect2(x-49,y+11,98,23),title,11 if title.length()>12 else 13,S.CREAM if owned else S.GOLD)
		else:
			# Center each row on its leaf, including the shorter Gion set.
			var left:=ceili(count*.5)
			var leaf:=left if i<left else count-left
			var top:=ceili(leaf*.5)
			var n:=i if i<left else i-left
			var col:=n if n<top else n-top
			var x:=(164 if i<left else 462)+77*col-38.5*((top if n<top else leaf-top)-1)
			var y:=67 if n<top else 190
			var button:=_slot(scene,Rect2(x-35,y,70,98),selected.bind(first+i),id,owned)
			var shadow:=S.plate(button,Rect2(0,2,70,98),"slot")
			shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
			shadow.add_theme_stylebox_override("panel",S.box(Color("5c2b1666"),Color.TRANSPARENT,6,0))
			S.tex(button,Rect2(0,0,70,98),icon("card:"+id) if owned else card_back())
			_label(scene,Rect2(x-38,y+99,76,18),title,9 if title.length()>12 else 11,S.INK)
	_label(parent,Rect2(83,427,480,26),"%s   ·   %d / %d collected"%["Grasslands" if first else "The Vale",found.size(),INDEX.size()],15,S.INK)
	_label(parent,Rect2(83,451,480,22),"Drag to turn a doll or click to inspect" if dolls else "Click a card to enlarge",13,S.INK)

static func _card(parent: Control, pet: String, owned: bool) -> void:
	var scene:=S.tex(parent,Rect2(173,32,300,420),icon("print:"+pet) if owned else card_back())
	scene.name="TradingCard"
	if not owned: return
	var info: Dictionary=Pets.SPECIES[pet]
	_label(scene,Rect2(18,9,264,40),info.name,21 if info.name.length()>12 else 23,S.CREAM).name="CardTitle"
	var story:=S.label(scene,Rect2(31,319,238,54),"",13,S.INK,true)
	story.add_theme_constant_override("line_spacing",-2)
	story.name="Story"
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story.text=STORIES[pet]
	S.tex(scene,Rect2(87,375,26,26),S.Paint.icon(SIGNS[info.element])).name="ElementIcon"
	_label(scene,Rect2(114,373,72,30),info.element,16,S.CREAM).name="ElementName"

static func _case(parent: Control, pet: String, owned: bool, angles: Dictionary) -> void:
	var case:=S.plate(parent,Rect2(158,44,330,393),"indigo")
	case.name="DisplayCase"
	var title: String=Pets.SPECIES[pet].name if owned else "Uncollected"
	_label(case,Rect2(12,12,306,40),title,24,S.GOLD)
	var figure:=_slot(case,Rect2(25,53,280,280),Callable(),pet,owned)
	_figurine(figure,pet,owned,angles,true)
	if owned:
		var element: String=Pets.SPECIES[pet].element
		S.tex(case,Rect2(109,330,30,30),S.Paint.icon(SIGNS[element]))
		_label(case,Rect2(138,330,87,30),element,18,S.CREAM)
		_label(case,Rect2(19,358,292,23),"Drag to rotate",13,S.GOLD)

static func detail(parent: Panel, index: int, dolls: bool, owned: bool, back: Callable, angles: Dictionary) -> Control:
	var dim:=S.button(parent,Rect2(4,26,638,465),"",back)
	dim.name="Inspect"
	dim.accessibility_name="Back to collection"
	for state in ["normal","hover","pressed"]:
		dim.add_theme_stylebox_override(state,S.box(Color("160f1cdc"),Color.TRANSPARENT,5,0))
	var view:=Control.new()
	S.place(dim,view,Rect2(0,-26,638,490))
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.position.x=-4
	if dolls: _case(view,INDEX[index],owned,angles)
	else: _card(view,INDEX[index],owned)
	if owned:
		S.button(view,Rect2(236,456,174,30),"Back to shelf" if dolls else "Back to album",back)
	else:
		_label(view,Rect2(35,451,576,34),"Right-click this rare drop in your inventory to add it.",14,S.CREAM)
	return dim
