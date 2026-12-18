extends RefCounted
## Tight bounds in the painted source sheets, including detached glints.
## Each crop is fitted into a square and mipmapped independently. This
## keeps neighboring illustrations out of tiny badges and shortcut slots.
const SHEETS = [
	preload("res://assets/painted/hud.png"),
	preload("res://assets/painted/provisions.png"),
	preload("res://assets/painted/combat.png"),
	preload("res://assets/painted/magic.png"),
	preload("res://assets/painted/workshop.png"),
	preload("res://assets/painted/harvest.png"),
	preload("res://assets/painted/specialties.png"),
]
const REGIONS = {
	"backpack":[0,Rect2i(18,35,198,182)],
	"forge":[0,Rect2i(237,27,176,196)],
	"map":[0,Rect2i(425,48,195,165)],
	"sword":[0,Rect2i(640,23,182,201)],
	"shield":[0,Rect2i(853,23,169,202)],
	"flame":[0,Rect2i(1058,26,174,198)],
	"fist":[0,Rect2i(31,243,165,194)],
	"paw":[0,Rect2i(234,241,163,193)],
	"sprint":[0,Rect2i(423,237,195,193)],
	"bullion":[0,Rect2i(638,242,181,188)],
	"plus":[0,Rect2i(852,261,164,160)],
	"cupid":[0,Rect2i(1033,262,216,165)],
	"leaf":[0,Rect2i(17,468,185,158)],
	"diploma":[0,Rect2i(218,455,192,171)],
	"helmet":[0,Rect2i(436,448,171,184)],
	"wand":[0,Rect2i(641,445,176,188)],
	"boot":[0,Rect2i(842,453,178,178)],
	"axe":[0,Rect2i(1053,445,190,187)],
	"blade":[0,Rect2i(14,639,190,198)],
	"belt":[0,Rect2i(221,668,183,159)],
	"pouch":[0,Rect2i(420,643,198,189)],
	"cross":[0,Rect2i(638,640,178,196)],
	"wings":[0,Rect2i(827,662,215,152)],
	"gem":[0,Rect2i(1081,644,148,189)],
	"mitre":[0,Rect2i(25,840,176,192)],
	"dagger":[0,Rect2i(234,850,164,177)],
	"book":[0,Rect2i(403,866,218,155)],
	"whip":[0,Rect2i(620,849,209,176)],
	"hat":[0,Rect2i(827,841,205,183)],
	"crown":[0,Rect2i(1045,847,200,177)],
	"heart":[0,Rect2i(15,1063,193,172)],
	"clover":[0,Rect2i(233,1048,177,188)],
	"glove":[0,Rect2i(425,1046,186,194)],
	"pendant":[0,Rect2i(649,1045,152,197)],
	"ring":[0,Rect2i(837,1051,184,185)],
	"armour":[0,Rect2i(1041,1049,202,185)],
	"apple":[1,Rect2i(27,23,186,200)],
	"peach":[1,Rect2i(230,29,190,194)],
	"rice":[1,Rect2i(434,38,191,179)],
	"wheat":[1,Rect2i(639,20,187,201)],
	"cotton":[1,Rect2i(841,34,188,186)],
	"flax":[1,Rect2i(1044,24,188,201)],
	"fish":[1,Rect2i(19,252,199,169)],
	"fillet":[1,Rect2i(227,254,189,154)],
	"crab":[1,Rect2i(427,248,200,168)],
	"shrimp":[1,Rect2i(635,245,191,172)],
	"steak":[1,Rect2i(832,246,195,169)],
	"chicken":[1,Rect2i(1043,244,188,172)],
	"soup":[1,Rect2i(24,423,185,201)],
	"meal":[1,Rect2i(216,447,207,171)],
	"honey":[1,Rect2i(431,436,176,197)],
	"ale":[1,Rect2i(639,436,191,188)],
	"redPotion":[1,Rect2i(856,432,164,197)],
	"mana":[1,Rect2i(1058,428,157,200)],
	"ginger":[1,Rect2i(22,643,193,180)],
	"herbs":[1,Rect2i(220,628,199,199)],
	"mushroom":[1,Rect2i(428,642,193,178)],
	"bamboo":[1,Rect2i(638,632,181,194)],
	"logs":[1,Rect2i(833,643,198,179)],
	"leather":[1,Rect2i(1045,634,187,191)],
	"ore":[1,Rect2i(20,841,197,172)],
	"coal":[1,Rect2i(231,841,189,171)],
	"crystal":[1,Rect2i(431,832,181,184)],
	"ingot":[1,Rect2i(629,846,196,165)],
	"ruby":[1,Rect2i(842,849,187,166)],
	"emerald":[1,Rect2i(1047,845,188,166)],
	"wool":[1,Rect2i(20,1040,192,183)],
	"silk":[1,Rect2i(235,1039,171,189)],
	"thread":[1,Rect2i(417,1034,183,192)],
	"cloth":[1,Rect2i(617,1039,210,184)],
	"egg":[1,Rect2i(848,1035,169,196)],
	"milk":[1,Rect2i(1049,1032,187,198)],
	"cut":[2,Rect2i(26,33,187,169)],
	"claw":[2,Rect2i(236,26,175,184)],
	"impact":[2,Rect2i(432,34,181,167)],
	"bolt":[2,Rect2i(663,30,142,178)],
	"dash":[2,Rect2i(841,49,185,122)],
	"wall":[2,Rect2i(1053,20,170,191)],
	"wing":[2,Rect2i(22,230,182,172)],
	"vortex":[2,Rect2i(229,231,178,179)],
	"eye":[2,Rect2i(427,224,193,188)],
	"wave":[2,Rect2i(633,235,185,172)],
	"dragon":[2,Rect2i(842,226,182,186)],
	"phoenix":[2,Rect2i(1037,225,200,186)],
	"mask":[2,Rect2i(17,431,200,179)],
	"hood":[2,Rect2i(223,431,188,184)],
	"skull":[2,Rect2i(434,433,173,175)],
	"trap":[2,Rect2i(628,448,194,166)],
	"target":[2,Rect2i(839,428,193,187)],
	"lion":[2,Rect2i(1046,429,188,190)],
	"dice":[2,Rect2i(19,646,183,174)],
	"abacus":[2,Rect2i(214,641,198,177)],
	"scale":[2,Rect2i(426,632,194,189)],
	"coin":[2,Rect2i(636,645,179,175)],
	"magnet":[2,Rect2i(836,643,186,181)],
	"harp":[2,Rect2i(1046,637,193,189)],
	"angel":[2,Rect2i(15,837,196,187)],
	"spark":[2,Rect2i(231,842,173,180)],
	"dove":[2,Rect2i(426,847,188,168)],
	"sun":[2,Rect2i(632,841,185,182)],
	"moon":[2,Rect2i(842,846,176,176)],
	"ghost":[2,Rect2i(1040,845,195,173)],
	"poison":[2,Rect2i(22,1039,183,194)],
	"curse":[2,Rect2i(224,1038,186,191)],
	"void":[2,Rect2i(423,1034,196,199)],
	"bat":[2,Rect2i(625,1070,204,130)],
	"bell":[2,Rect2i(840,1036,183,197)],
	"hexeye":[2,Rect2i(1039,1037,199,195)],
	"heal":[3,Rect2i(22,21,192,189)],
	"drop":[3,Rect2i(256,29,131,176)],
	"mallet":[3,Rect2i(446,21,168,189)],
	"mute":[3,Rect2i(642,20,175,186)],
	"spiral":[3,Rect2i(847,28,187,175)],
	"enchant":[3,Rect2i(1053,17,181,188)],
	"spear":[3,Rect2i(32,218,175,196)],
	"spears":[3,Rect2i(230,218,182,189)],
	"icicle":[3,Rect2i(434,225,170,182)],
	"iceDragon":[3,Rect2i(632,219,193,194)],
	"snow":[3,Rect2i(850,218,174,191)],
	"orb":[3,Rect2i(1050,224,187,189)],
	"meteor":[3,Rect2i(19,425,187,195)],
	"hail":[3,Rect2i(228,434,184,167)],
	"blast":[3,Rect2i(421,424,194,197)],
	"fireblade":[3,Rect2i(634,427,189,191)],
	"flameguard":[3,Rect2i(851,426,172,196)],
	"heph":[3,Rect2i(1057,431,182,188)],
	"peak":[3,Rect2i(14,649,195,165)],
	"rock":[3,Rect2i(230,646,175,166)],
	"spires":[3,Rect2i(427,637,187,182)],
	"tunnel":[3,Rect2i(633,645,191,168)],
	"portal":[3,Rect2i(840,639,192,174)],
	"gate":[3,Rect2i(1050,632,188,181)],
	"natureShield":[3,Rect2i(30,839,165,184)],
	"pine":[3,Rect2i(222,840,187,183)],
	"vine":[3,Rect2i(422,841,185,179)],
	"sprout":[3,Rect2i(635,842,170,177)],
	"rainbow":[3,Rect2i(830,849,204,165)],
	"spring":[3,Rect2i(1052,839,186,180)],
	"bones":[3,Rect2i(14,1039,193,199)],
	"clasp":[3,Rect2i(223,1052,184,181)],
	"blood":[3,Rect2i(452,1044,134,188)],
	"raise":[3,Rect2i(621,1041,205,192)],
	"speak":[3,Rect2i(845,1044,182,190)],
	"star6":[3,Rect2i(1052,1043,183,193)],
	"pick":[4,Rect2i(29,30,191,181)],
	"woodaxe":[4,Rect2i(256,22,139,193)],
	"rod":[4,Rect2i(428,29,184,183)],
	"scissors":[4,Rect2i(635,26,186,185)],
	"hoe":[4,Rect2i(848,36,191,177)],
	"shovel":[4,Rect2i(1063,31,158,182)],
	"mortar":[4,Rect2i(28,231,173,189)],
	"ladle":[4,Rect2i(232,235,182,185)],
	"tongs":[4,Rect2i(431,233,186,186)],
	"plane":[4,Rect2i(634,238,192,178)],
	"pliers":[4,Rect2i(846,231,166,190)],
	"chisel":[4,Rect2i(1047,231,185,192)],
	"hammer":[4,Rect2i(38,434,170,187)],
	"quill":[4,Rect2i(244,431,168,191)],
	"needle":[4,Rect2i(438,442,173,176)],
	"shuttle":[4,Rect2i(634,457,190,144)],
	"brush":[4,Rect2i(838,435,179,189)],
	"file":[4,Rect2i(1054,437,174,181)],
	"grimoire":[4,Rect2i(19,637,193,182)],
	"shirt":[4,Rect2i(228,637,186,179)],
	"jerkin":[4,Rect2i(430,641,179,176)],
	"robe":[4,Rect2i(630,633,191,184)],
	"wizard":[4,Rect2i(835,638,205,169)],
	"staff":[4,Rect2i(1054,633,182,185)],
	"boots":[4,Rect2i(20,838,188,184)],
	"whiteglove":[4,Rect2i(229,839,180,183)],
	"guard":[4,Rect2i(430,831,176,196)],
	"redglove":[4,Rect2i(633,839,188,185)],
	"broadsword":[4,Rect2i(835,832,189,195)],
	"chest":[4,Rect2i(1045,845,194,169)],
	"stone":[4,Rect2i(30,1041,161,187)],
	"capsule_2":[4,Rect2i(230,1041,162,187)],
	"capsule_3":[4,Rect2i(430,1041,161,188)],
	"medal":[4,Rect2i(625,1045,195,179)],
	"carpet":[4,Rect2i(829,1061,206,161)],
	"cart":[4,Rect2i(1035,1055,209,163)],
	"grape":[5,Rect2i(35,23,170,190)],
	"fig":[5,Rect2i(228,25,188,187)],
	"orange":[5,Rect2i(433,33,176,181)],
	"berries":[5,Rect2i(633,35,189,176)],
	"coffee":[5,Rect2i(848,49,173,155)],
	"anise":[5,Rect2i(1048,36,188,169)],
	"cane":[5,Rect2i(18,230,177,186)],
	"lily":[5,Rect2i(223,235,190,177)],
	"lotus":[5,Rect2i(425,240,190,175)],
	"seaweed":[5,Rect2i(638,233,187,186)],
	"cactus":[5,Rect2i(859,227,148,191)],
	"tea":[5,Rect2i(1046,233,193,183)],
	"coral":[5,Rect2i(14,433,194,184)],
	"pearl":[5,Rect2i(224,439,183,178)],
	"turtle":[5,Rect2i(424,456,194,152)],
	"eel":[5,Rect2i(632,440,197,176)],
	"seahorse":[5,Rect2i(868,428,135,197)],
	"octopus":[5,Rect2i(1036,435,203,180)],
	"carp":[5,Rect2i(23,635,181,191)],
	"bass":[5,Rect2i(220,644,188,171)],
	"puffer":[5,Rect2i(422,647,196,168)],
	"lobster":[5,Rect2i(629,639,193,183)],
	"urchin":[5,Rect2i(835,639,195,183)],
	"sushi":[5,Rect2i(1042,655,197,142)],
	"burger":[5,Rect2i(20,847,190,177)],
	"bun":[5,Rect2i(227,832,182,192)],
	"wine":[5,Rect2i(428,839,187,186)],
	"amethyst":[5,Rect2i(644,844,162,186)],
	"sand":[5,Rect2i(837,844,186,180)],
	"antler":[5,Rect2i(1040,851,197,161)],
	"fang":[5,Rect2i(24,1044,176,174)],
	"dragonScale":[5,Rect2i(234,1044,167,180)],
	"horn":[5,Rect2i(444,1045,163,179)],
	"feather":[5,Rect2i(634,1043,184,181)],
	"topaz":[5,Rect2i(838,1047,179,175)],
	"diamond":[5,Rect2i(1046,1059,181,157)],
	"flute":[6,Rect2i(38,34,163,188)],
	"lute":[6,Rect2i(240,22,177,202)],
	"trumpet":[6,Rect2i(436,36,196,162)],
	"violin":[6,Rect2i(641,18,182,205)],
	"tambourine":[6,Rect2i(844,46,189,147)],
	"drum":[6,Rect2i(1065,23,164,189)],
	"pipes":[6,Rect2i(24,253,185,167)],
	"ocarina":[6,Rect2i(222,247,187,161)],
	"mic":[6,Rect2i(470,235,116,189)],
	"accordion":[6,Rect2i(622,252,210,161)],
	"brass":[6,Rect2i(839,248,206,160)],
	"triangle":[6,Rect2i(1055,239,168,185)],
	"rage":[6,Rect2i(21,439,187,190)],
	"airblade":[6,Rect2i(220,444,189,181)],
	"flysword":[6,Rect2i(426,435,187,189)],
	"iceaxe":[6,Rect2i(641,436,187,189)],
	"thunderaxe":[6,Rect2i(844,441,189,183)],
	"counter":[6,Rect2i(1058,437,172,188)],
	"kingpaw":[6,Rect2i(14,633,197,195)],
	"whipbolt":[6,Rect2i(224,647,184,178)],
	"heartpaw":[6,Rect2i(425,655,186,170)],
	"bateye":[6,Rect2i(619,658,211,156)],
	"riches":[6,Rect2i(840,650,189,168)],
	"light":[6,Rect2i(1040,633,202,197)],
	"archstaff":[6,Rect2i(33,840,171,188)],
	"gospel":[6,Rect2i(220,842,192,186)],
	"halo":[6,Rect2i(426,874,187,124)],
	"scroll":[6,Rect2i(621,847,195,180)],
	"loot":[6,Rect2i(836,840,193,189)],
	"greenheart":[6,Rect2i(1042,849,197,170)],
	"tonic":[6,Rect2i(12,1037,186,201)],
	"goldPotion":[6,Rect2i(243,1040,148,198)],
	"wingPotion":[6,Rect2i(418,1036,200,201)],
	"violetPotion":[6,Rect2i(651,1038,150,200)],
	"herbPotion":[6,Rect2i(843,1040,171,198)],
	"rose":[6,Rect2i(1057,1042,185,192)],
}

const EDGE := 144
static var _images := {}
static var _tiles := {}
static var _textures := {}
const INLAYS = {
	"teal":"34b3b1","violet":"8e56d8","rose":"e5405b","jade":"31ad61","blue":"3b88d8",
	"amber":"ef9938","ice":"73cff6","bronze":"c1773b","steel":"839ab6","ebony":"59445a",
	"gold":"ffcc36","purple":"7652b7","ivory":"eed5c7","indigo":"4059ba","pink":"eb80bb",
	"silver":"a3bed9","ruby":"c33241","orange":"ff852b","pine":"458c71","yellow":"ffdc51"
}

# A named inlay shifts the dominant material while retaining gold edging,
# bright reflections and the deep outline. Tint once per archetype.
static func _tint(image: Image, color: Color) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var p:=image.get_pixel(x,y)
			if p.a < .1 or p.v < .20: continue
			if p.h>.075 and p.h<.155 and p.s>.54: continue
			var mid:=Color.from_hsv(color.h,lerpf(color.s,p.s,.25),p.v,p.a)
			image.set_pixel(x,y,p.lerp(mid,.83*(1.-smoothstep(.84,1.,p.v))))

static func _sprite(token: String, extent: int) -> Image:
	var code := token+str(extent)
	if _tiles.has(code): return _tiles[code]
	var name:=token.get_slice(".",0)
	var entry: Array=REGIONS[name]
	var atlas: int=entry[0]
	if not _images.has(atlas):
		var sheet: Image=SHEETS[atlas].get_image()
		sheet.clear_mipmaps()
		sheet.convert(Image.FORMAT_RGBA8)
		_images[atlas]=sheet
	var source: Image=_images[atlas]
	var crop: Image=source.get_region(entry[1])
	var ratio:=float(extent)/maxi(crop.get_width(),crop.get_height())
	crop.resize(roundi(crop.get_width()*ratio),roundi(crop.get_height()*ratio),Image.INTERPOLATE_LANCZOS)
	if "." in token: _tint(crop,Color(INLAYS[token.get_slice(".",1)]))
	_tiles[code]=crop
	return crop

static func _layer(canvas: Image, symbol: String, extent: int, center: Vector2i) -> void:
	var sprite:=_sprite(symbol,extent)
	canvas.blend_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),center-sprite.get_size()/2)

# The smaller symbol sits in the lower right, opposite the shortcut number.
static func icon(design: String) -> Texture2D:
	if _textures.has(design): return _textures[design]
	var result:=Image.create_empty(EDGE,EDGE,false,Image.FORMAT_RGBA8)
	var parts:=design.split(" ")
	if parts.size()==1:
		_layer(result,parts[0],132,Vector2i(72,72))
	else:
		_layer(result,parts[0],119,Vector2i(65,65))
		_layer(result,parts[1],64,Vector2i(107,105))
	result.fix_alpha_edges()
	result.generate_mipmaps()
	var texture:=ImageTexture.create_from_image(result)
	_textures[design]=texture
	return texture
