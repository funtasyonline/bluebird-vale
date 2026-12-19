extends RefCounted
## The collection index, inventory and large card use the same species key.
## The fixed atlas order is independent of save order and dictionary sorting.
const S = preload("res://scripts/skin.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Print = preload("res://scripts/card_print.gd")
const Frame=preload("res://scripts/collection_frame.gd")
const Enemies=preload("res://scripts/enemy_stats.gd")
const PlushButton = preload("res://scripts/plush_button.gd")
const DOLLS = preload("res://assets/keepsakes/plushies.png")
const PAINTINGS = [
	preload("res://assets/keepsakes/cards.png"),
	preload("res://assets/keepsakes/cards_grassland.png"),
]

# The physical atlas stays in illustration order. Only the catalog is sorted.
static var INDEX := _catalog()

static func _catalog() -> Array:
	var result:=PlushButton.Model.INDEX.duplicate()
	result.sort_custom(func(a,b): return Enemies.TEMPLATES[a].template_id < Enemies.TEMPLATES[b].template_id)
	result.make_read_only()
	return result

static func number(pet: String) -> String:
	return "#%03d"%Enemies.TEMPLATES[pet].template_id

const FIRST_PAGE := 7 # Gion
const PAGE_SIZE := 10
# The first three cells of the original card sheet are unused.
const ART_OFFSET := 3

# The regional encounter lists overlap in number. Keep the starter page,
# then paginate in monster number order as new areas add species.
static func page_start(index: int) -> int:
	if index < FIRST_PAGE: return 0
	return index - (index - FIRST_PAGE) % PAGE_SIZE

static func next_page(first: int) -> int:
	return mini(INDEX.size(),first+PAGE_SIZE if first else FIRST_PAGE)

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
	"mud_eagle":"It collects pebbles for its nest. The prettiest one is for a friend.",
	"dark_beetle":"On a moonless night, the silver threads on its wings make a map of the stars.",
	"angel_butterfly":"It holds its wings over the smallest flowers when the rain gets heavy.",
	"light_mouse":"The lotus on its tail folds up every night to tuck a firefly into bed.",
	"black_bull":"It packs its bell with moss before walking past the sleeping guards.",
	"night_monkey":"It hangs by its tail to see if the stars look different upside down.",
	"wisp":"It loves to blow bubbles. Sometimes its halo floats away with them.",
	"evil_vulture":"A shiny button will buy you a ride. Bring two if you want a flight home.",
	"light_beetle":"It sits on the temple steps each morning to polish the spots on its wings.",
	"light_sheep":"It leaves tufts of wool on the fence for birds to line their nests.",
	"night_eagle":"It can hear a mouse yawn from three hills away. Then it yawns too."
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

const ADVENTURES = preload("res://assets/keepsakes/card_adventures.png")
const TWILIGHT = preload("res://assets/keepsakes/cards_valley.png")
const TWILIGHT_ORDER = ["dark_beetle","night_monkey","evil_vulture","light_beetle","light_sheep","night_eagle"]
const ADVENTURE_ORDER = ["earth_lion","mud_eagle","wisp","black_bull","light_mouse","angel_butterfly"]

static func portrait(pet: String, index: int) -> Image:
	var album := TWILIGHT if pet in TWILIGHT_ORDER else ADVENTURES
	var scene := (TWILIGHT_ORDER if album==TWILIGHT else ADVENTURE_ORDER).find(pet)
	if scene >= 0:
		var size := Vector2i(album.get_size()/Vector2(3,2))
		var region := Rect2i(Vector2i(scene%3, floori(scene/3.0))*size, size)
		return album.get_image().get_region(region.grow(-2))
	var i:=index+ART_OFFSET
	var sheet: Texture2D=PAINTINGS[floori(i/10.)]
	var cell:=sheet.get_size()/Vector2(5.,2.)
	var center:=cell*Vector2(i%5+.5,floori((i%10)/5.)+.5)
	var side:=floori(minf(cell.x,cell.y))-10
	var crop:=Vector2(side,side)
	var origin:=Vector2i((center-crop*.5).round())
	return sheet.get_image().get_region(Rect2i(origin,Vector2i(crop)))

static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var pet := id.get_slice(":",1)
	var i := PlushButton.Model.INDEX.find(pet)
	if i<0: return null
	if id.begins_with("doll:"):
		var sprite := AtlasTexture.new()
		sprite.atlas = DOLLS
		sprite.region = Rect2i(256*(i%5),256*floori(i/5.),256,256)
		sprite.filter_clip = true
		cache[id] = sprite
	else:
		var art:=portrait(pet,i)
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
	b.tooltip_text=number(id)+"  ·  "+(Pets.SPECIES[id].name if owned else "Uncollected")
	b.accessibility_name=b.tooltip_text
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

# Small gilt inventory labels sit below the painting, or on the shelf lip.
static func _stamp(slot: Control, id: String, y: int) -> void:
	var badge:=_label(slot,Rect2(roundf(slot.size.x*.5)-23,y,46,18),number(id),12,S.INK)
	badge.name="CollectionNumber"
	var gold:=S.box(Color("ffdf94"),Color("864620"),5,1)
	gold.shadow_size=2
	gold.shadow_offset=Vector2(0,1)
	gold.shadow_color=Color("34170489")
	badge.add_theme_stylebox_override("normal",gold)

static func overview(parent: Frame, dolls: bool, found: Array, selected: Callable, first: int, angles: Dictionary) -> void:
	var count:=next_page(first)-first
	var heading:="Dolls" if dolls else "Cards"
	if first:
		heading+="  "+number(INDEX[first])+"–"+number(INDEX[first+count-1])
	else:
		heading="Gion "+heading
	parent.inscription(true,heading)
	parent.inscription(false,"%d / %d collected"%[found.size(),INDEX.size()])
	var half:=ceili(count*.5)
	for i in count:
		var id: String=INDEX[first+i]
		var owned:=id in found
		var title: String=Pets.SPECIES[id].name if owned else ""
		var group:=half if i<half else count-half
		var n:=i if i<half else i-half
		var select:=selected.bind(first+i)
		if dolls:
			var x:=roundi(368+(n-(group-1)*.5)*116)
			var y:=201 if i<half else 367
			var button:=_slot(parent.artwork,Rect2(x-54,y-104,108,108),select,id,owned)
			_figurine(button,id,owned,angles)
			_stamp(button,id,107)
			button.caption_height=36
			if owned:
				button.tooltip_text+="\nDrag to rotate"
				_label(parent.artwork,Rect2(x-57,y+20,114,21),title,13 if title.length()>12 else 14,S.CREAM)
		else:
			# Keep the artwork centered on each leaf, leaving the brass rings clear.
			var top:=ceili(group*.5)
			var col:=n if n<top else n-top
			var row:=top if n<top else group-top
			var x:=roundi((192 if i<half else 544)+(col-(row-1)*.5)*94)
			var y:=76 if n<top else 221
			var button:=_slot(parent.artwork,Rect2(x-39,y,78,109),select,id,owned)
			var shadow:=S.tex(button,Rect2(0,2,78,109),card_back())
			shadow.self_modulate=Color("5a280885")
			S.tex(button,Rect2(0,0,78,109),icon("print:"+id) if owned else card_back())
			_stamp(button,id,84)
			button.caption_height=21
			if owned:
				_label(parent.artwork,Rect2(x-47,y+111,94,20),title,11 if title.length()>12 else 12,S.INK)

static func _card(parent: Control, pet: String, owned: bool) -> void:
	var shade:=S.tex(parent,Rect2(218,25,300,420),card_back())
	shade.self_modulate=Color("31160c80")
	var scene:=S.tex(parent,Rect2(218,20,300,420),icon("print:"+pet) if owned else card_back())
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
	# Extend one lit velvet bay down to the lower rail for the full-size doll.
	var cabinet:=NinePatchRect.new()
	cabinet.name="DisplayCase"
	cabinet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cabinet.texture=Frame.SHELF
	cabinet.region_rect=Rect2(104,150,1378,318)
	cabinet.patch_margin_top=28
	cabinet.patch_margin_bottom=52
	S.place(parent,cabinet,Rect2(48,69,640,312))
	var figure:=_slot(parent,Rect2(212,69,312,312),Callable(),pet,owned)
	_figurine(figure,pet,owned,angles,true)
	if owned:
		var info: Dictionary=Pets.SPECIES[pet]
		_label(parent,Rect2(206,383,324,32),info.name,20,S.CREAM).name="DollTitle"
		S.tex(parent,Rect2(483,387,24,24),S.Paint.icon(SIGNS[info.element]))
		_label(parent,Rect2(508,385,66,28),info.element,15,S.GOLD)
		figure.tooltip_text="Drag to rotate"
	else:
		_label(parent,Rect2(136,383,464,32),"Uncollected",17,S.CREAM)

static func detail(parent: Frame, index: int, dolls: bool, owned: bool, back: Callable, angles: Dictionary) -> void:
	var pet: String=INDEX[index]
	parent.back_button(back)
	parent.inscription(false,number(pet)).name="DetailNumber"
	# Leave the border and fittings interactive while inspecting a collectible.
	var dim:=S.button(parent,Rect2(47,63,642,332),"",back)
	dim.name="Inspect"
	dim.accessibility_name="Back to collection"
	for state in ["normal","hover","pressed"]:
		dim.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var view:=Control.new()
	S.place(dim,view,Rect2(-dim.position,parent.size))
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if dolls:
		_case(view,pet,owned,angles)
	else:
		parent.artwork.self_modulate=Color("b5a589")
		_card(view,pet,owned)
		if not owned:
			_label(view,Rect2(269,322,198,34),"Uncollected",17,S.CREAM)
	if not owned:
		dim.tooltip_text="Right-click the "+("doll" if dolls else "card")+" in your inventory to add it."
