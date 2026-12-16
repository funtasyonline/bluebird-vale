extends RefCounted
## Workshop pieces share the character's materials. Draw each 64-unit icon
## once on demand, including in exports where the source SVGs aren't bundled.
const Art = preload("res://scripts/emblems.gd")
const Equipment = preload("res://scripts/gion_equipment.gd")
const Finish = preload("res://scripts/gear_finish.gd")
const INK := "#342239"
const LIGHT := "#fffde6"
static var _cache: Dictionary[String, Texture2D] = {}

var _body := ""
var _fine := false
var _elite := false

static func icon(id: String) -> Texture2D:
	if not Equipment.ITEMS.has(id):
		return null
	if not _cache.has(id):
		var painter := new()
		_cache[id] = painter._draw(Equipment.ITEMS[id])
	return _cache[id]

func _draw(gear: Dictionary) -> Texture2D:
	if gear.visual == "book": return preload("res://assets/gear/book.svg")
	_fine = gear.equip_level >= 5
	_elite = gear.equip_level >= 10
	var colors := Finish.palette(gear.equip_level)
	var defs := ""
	for key in colors:
		var color: Color = colors[key]
		if key == "gem" and gear.has("gem"): color = gear.gem
		var gleam := 0.64 if key in ["plate", "edge", "trim", "gem"] else 0.38
		defs += Art.gradient(key, color.lightened(gleam).to_html(false),
			color.to_html(false), color.darkened(0.44).to_html(false))
	match gear.visual:
		"staff": _wand()
		"wayfarer_staff": _staff()
		"necklace": _pendant()
		"ring": _ring()
		"sword", "blade": _sword(gear.visual == "blade")
		"axe": _axe()
		"armour": _armor()
		"helm": _helm()
		"shield": _shield()
		"robe": _robe()
		"jerkin": _jerkin()
		"hat": _hat()
		"soldier_gloves", "trail_gloves": _gloves(gear.visual == "soldier_gloves")
		"soldier_boots", "trail_boots": _boots(gear.visual == "soldier_boots")
		_: return null
	return Art.raster(defs, _body)

func _paint(key: String) -> String:
	return key if key.begins_with("#") else "url(#%s)" % key

func _path(d: String, material: String, width := 2.8) -> void:
	_body += '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d, _paint(material), INK, width]

func _line(d: String, material := LIGHT, width := 2.3) -> void:
	_body += '<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>' % [d, _paint(material), width]

func _disc(x: int, y: int, radius: int, material: String, width := 2.0) -> void:
	_body += '<circle cx="%d" cy="%d" r="%d" fill="%s" stroke="%s" stroke-width="%s"/>' % [x, y, radius, _paint(material), INK, width]

func _jewel(x: int, y: int, scale := 1.0) -> void:
	_body += '<g transform="translate(%d %d) scale(%s)">' % [x, y, scale]
	_path("M0 -10L9 0 0 10 -9 0Z", "trim", 2.0)
	_path("M0 -6L5 0 0 6 -5 0Z", "gem", 1.4)
	_line("M-2 -1L0 -3", LIGHT, 1.7)
	_body += "</g>"

func _wand() -> void:
	_path("M28 23H36L35 56 32 61 29 56Z", "wood")
	_line("M31 35V51", "#ffdc9d", 1.6)
	if _fine:
		_path("M28 31L36 33V39L28 37ZM28 53H36L32 61Z", "trim", 1.8)
	if _elite:
		_path("M28 25Q18 22 12 8L11 21 17 24 13 25 28 32H36L51 25 47 24 53 21 52 8Q46 22 36 25Z", "trim")
		_line("M15 18L19 22M49 18L45 22")
	_path("M28 30L18 21 17 13 27 21H37L47 13 46 21 36 30Z", "trim" if _fine else "wood")
	_path("M32 3L42 14 32 26 22 14Z", "gem")
	_path("M32 7L26 14 32 12 38 14Z", LIGHT, 0.0)
	if _elite:
		_jewel(32, 28, 0.67)

func _staff() -> void:
	_path("M4 54L37 19 45 27 11 60Z", "wood")
	_line("M10 52L30 31", "#ffdb9a")
	if _fine:
		_path("M5 51L9 48 16 55 12 60Q1 63 5 51ZM26 31L28 18 46 35 34 39Z", "trim")
	if _elite:
		_path("M29 29L20 23 27 22 22 12 38 16 47 26 52 43 42 37 41 44 35 35Z", "trim")
		_disc(9, 55, 3, "gem", 1.3)
	_disc(45, 19, 16, "trim" if _fine else "wood", 3.0)
	_disc(45, 19, 11, "gem")
	_line("M39 16Q40 13 44 12", LIGHT, 3.3)
	if _elite:
		_jewel(32, 32, 0.76)

func _pendant() -> void:
	var chain := "M7 7Q10 26 32 36Q54 26 57 7"
	_line(chain, INK, 8.0)
	_line(chain, "trim" if _fine else "leather", 4.0)
	if _fine:
		for side in [-1, 1]:
			_disc(32 + side * 22, 16, 5, "trim")
			_disc(32 + side * 15, 25, 5, "trim")
	if _elite:
		_path("M32 34L9 29Q9 39 18 40L12 42 21 50H43L52 42 46 40Q55 39 55 29Z", "trim")
		_jewel(32, 27, 0.9)
	_disc(32, 34, 6, "trim")
	_path("M32 31C-15 70 79 70 32 31Z", "trim" if _fine else "wood")
	_path("M32 38C3 62 61 62 32 38Z", "gem", 1.8)
	_line("M27 48L30 44")

func _ring() -> void:
	_path("M32 12C1 12 1 60 32 60C63 60 63 12 32 12Z M32 22C50 22 50 51 32 51C14 51 14 22 32 22Z", "trim" if _fine else "wood")
	_line("M14 39Q13 30 18 26M25 54L30 55")
	if _fine:
		_path("M21 29L7 22 11 14 25 17H39L53 14 57 22 43 29Z", "trim")
	if _elite:
		_jewel(13, 21, 0.7)
		_jewel(51, 21, 0.7)
		_path("M21 25L17 7 32 13 47 7 43 25Z", "trim")
	_jewel(32, 18, 1.5 if _fine else 1.15)

func _sword(curved: bool) -> void:
	_path("M5 54L22 36 29 43 11 60Z", "leather")
	if curved:
		_path("M17 34Q45 26 59 4Q58 33 29 46Z", "edge")
		_path("M22 35Q43 27 55 14Q45 33 26 40Z", "plate", 0.0)
		_line("M33 40Q46 32 52 23")
	else:
		_path("M17 35L44 8 60 4 56 20 29 47Z", "edge")
		_path("M23 41L57 7 54 19 29 44Z", "plate", 0.0)
		_line("M24 34L47 11")
	if _fine:
		_line("M31 34L43 25" if curved else "M30 34L48 16", "trim", 3.0)
		_disc(9, 55, 6, "trim")
	if _elite:
		_path("M24 36L12 20 6 20 9 34 19 40 25 49 43 57 42 49Z", "trim")
		_line("M10 24L13 31M34 48L39 51")
	_path("M9 31L14 26 38 50 33 55Z", "trim" if _fine else "plate")
	if _fine:
		_jewel(24, 40, 1.02 if _elite else 0.73)

func _axe() -> void:
	_path("M4 53L46 6 53 13 11 60Z", "wood")
	_line("M10 52L29 31", "#ffdb9a")
	_path("M16 13L33 5Q43 21 60 24Q59 41 40 48L37 31 24 20Z", "plate")
	_path("M54 23L60 24Q59 41 40 48L39 40Q50 35 54 23Z", "edge", 1.8)
	_line("M23 13L31 10M44 41Q51 37 55 30")
	if _fine:
		_path("M26 22L35 14 46 25 38 34ZM4 54L10 47 17 54 11 61Z", "trim")
	if _elite:
		_path("M32 14L15 5 18 15 9 20 27 23Z", "trim")
		_jewel(36, 24, 1.08)

func _armor() -> void:
	_path("M13 14L22 6Q32 12 42 6L51 14 47 36 51 53 32 60 13 53 17 36Z", "plate")
	_path("M18 6H24Q32 17 40 6H46L42 18 32 24 22 18Z", "trim" if _fine else "leather")
	_path("M17 8Q2 10 3 28L16 31 24 14ZM47 8Q62 10 61 28L48 31 40 14Z", "plate")
	_line("M8 21Q9 14 16 13M48 13L54 16M21 24L25 29")
	_path("M16 39L32 44 48 39 49 47 32 53 15 47Z", "trim" if _fine else "leather", 2.1)
	if _fine:
		_path("M3 21L18 25 16 31 3 28ZM61 21L46 25 48 31 61 28Z", "trim", 1.8)
		_line("M23 34L32 39 41 34", "edge", 3.0)
	if _elite:
		_path("M32 26L14 17 19 29 32 36 45 29 50 17Z", "trim", 2.0)
		_jewel(32, 29, 1.1)

func _helm() -> void:
	var crest := "M23 17Q29 -2 43 4Q57 8 60 23L51 21 54 26Q44 22 37 14L33 22Z"
	_path(crest if _fine else "M24 18Q29 1 43 8L51 18 36 14 32 22Z", "plume")
	_line("M34 10Q40 7 46 12")
	_path("M6 44Q4 23 19 18Q37 11 50 26Q56 34 58 51L46 55 33 58 28 44 10 49Z", "plate")
	_line("M12 32Q17 23 24 23", LIGHT, 3.0)
	_path("M8 42Q20 40 35 44L30 58 24 51 9 51Z", INK)
	if _fine:
		_path("M27 18L32 16Q45 21 47 39L42 44Q40 26 27 18Z", "trim", 2.0)
	_path("M5 36Q15 32 31 36L53 31 56 39 34 44 27 41 20 54 17 53 17 40 5 44Z", "trim" if _fine else "edge", 2.3)
	_path("M36 40L48 36 51 48 35 60 30 56Z", "plate", 2.5)
	_line("M38 50L44 46")
	if _elite:
		_path("M38 39L59 22 57 32 51 33 55 36 41 44Z", "trim", 2.0)
		_jewel(39, 39)
	else:
		_disc(39, 39, 5, "trim")

func _shield() -> void:
	_disc(32, 32, 28, "trim" if _fine else "plate", 3.2)
	_disc(32, 32, 21, "cloth" if _fine else "wood", 2.3)
	_line("M12 20Q17 12 25 9M48 50L54 43")
	if _fine:
		_path("M32 12L37 26 52 32 37 38 32 52 27 38 12 32 27 26Z", "trim", 2.0)
		for x in [15, 49]:
			for y in [15, 49]:
				_disc(x, y, 3, "edge", 1.4)
	else:
		_line("M23 16V48M41 16V48", INK, 1.6)
	if _elite:
		_path("M32 23L17 17 23 32 17 47 32 41 47 47 41 32 47 17Z", "trim", 1.8)
		_jewel(32, 32, 1.35)
	else:
		_disc(32, 32, 10, "plate")
		_line("M26 31L30 27")

func _robe() -> void:
	_path("M21 7H43L54 13 61 31 49 38 43 26Q46 42 54 53Q32 67 10 53Q18 40 21 26L15 38 3 31 10 13Z", "cloth")
	_path("M19 9L24 4Q32 0 40 4L45 9 32 27Z", INK, 2.5)
	_path("M18 10L23 5 32 17 41 5 46 10 36 25 35 34 42 57Q31 61 22 57L29 34 28 25Z", "lining", 2.0)
	_line("M13 17L11 22M49 16L51 21")
	if _fine:
		_path("M5 25L17 31 15 38 3 31ZM59 25L47 31 49 38 61 31Z", "trim", 1.8)
		_line("M14 51L20 54 26 36M50 51L44 54 38 36", "trim", 3.0)
	if _elite:
		_path("M11 14L22 6 32 19 42 6 53 14 41 15 32 31 23 15Z", "trim", 1.8)
	_path("M20 28Q32 31 44 28L45 35Q32 39 19 35Z", "trim" if _fine else "leather", 2.0)
	if _fine:
		_jewel(32, 32, 1.1 if _elite else 0.71)

func _jerkin() -> void:
	_path("M17 9L5 15 3 28 15 32 19 47 12 55Q32 63 52 55L45 39 49 32 61 28 59 15 47 9Z", "cloth")
	_path("M13 12L23 5 32 16 41 5 51 12Q43 20 48 30L44 40 48 50 35 55 32 50 29 55 16 50 20 40 16 30Q21 19 13 12Z", "leather")
	_path("M15 10L23 4 32 15 41 4 49 10 42 13 44 17 32 27 20 17 22 13Z", "trim" if _fine else "lining", 2.0)
	_line("M23 25L24 30M10 26L6 25M54 26L58 25")
	_path("M19 34Q33 37 46 32L47 40Q31 45 17 42Z", INK, 2.0)
	_path("M22 32L35 33 34 45 21 44Z M26 36H31V41H26Z", "trim", 2.0)
	if _fine:
		_path("M38 31L54 28 57 46Q51 51 40 50L37 40Z", "leather")
		_path("M36 32L54 28 56 35 47 41 37 38Z", "cloth", 2.0)
		_disc(48, 39, 4, "trim")
	if _elite:
		_line("M7 21L15 24M57 21L49 24M22 48L28 50", "trim", 3.4)
		_jewel(32, 19, 0.9)

func _hat() -> void:
	_path("M5 41Q3 26 23 17Q34 12 44 21Q58 27 57 44L45 48 22 48Z", "cloth")
	_line("M10 34Q13 26 23 23M31 22L35 24")
	_path("M4 42Q28 30 55 38L60 47Q52 60 26 56Q5 54 4 42Z", "leather")
	if _fine:
		_path("M10 48Q34 38 55 43L59 47Q30 44 15 53Z", "trim", 1.5)
	if _elite:
		_path("M40 42Q24 32 29 8L39 16 41 27 44 24Z", "trim", 2.0)
	var feather := "M42 39Q30 28 39 18L40 23 44 12Q49 6 60 4L57 19 51 22 56 23Q54 32 42 39Z"
	_path(feather if _fine else "M42 39Q34 23 56 10Q56 31 42 39Z", "plume", 2.4)
	_line("M42 41Q45 27 52 17", "lining", 2.0)
	if _elite:
		_jewel(40, 43, 1.22)
	else:
		_disc(40, 43, 7, "trim")
		_line("M36 41L39 39")

func _gloves(armored: bool) -> void:
	var base := "plate" if armored else "cloth"
	_path("M21 48L12 36 5 24Q4 18 10 19L17 27 11 14Q11 9 17 10L24 22 20 8Q23 3 27 7L33 21 30 10Q34 5 37 10L43 26 48 20Q53 15 56 21L52 34 45 43 40 52Z", "leather")
	if armored:
		_line("M10 29L15 26M15 20L20 17M23 15L29 13M32 17L38 15M46 24L52 28", "edge", 3.0)
		_path("M13 31L35 21 44 27 40 36 25 43Z", "plate", 2.0)
		_line("M18 31L30 26")
	else:
		_line("M20 33L29 29M24 37L33 33", "lining")
	_path("M21 43L45 36 53 53 19 61Z", base)
	_path("M17 40L45 33 48 40 20 47Z", "trim" if _fine else base, 2.0)
	if _fine:
		_path("M19 55L51 47 54 54 18 61Z", "trim", 2.0)
		_line("M22 42L29 40")
	if _elite:
		_path("M23 37L23 25 34 33 43 21 43 35Z", "trim", 1.7)
		_jewel(35, 41, 1.02)

func _boots(armored: bool) -> void:
	var base := "plate" if armored else "leather"
	# Draw the far foot first, leaving a clear gap between the cuffs.
	for near in [false, true]:
		_body += '<g transform="translate(13 6)">' if near else '<g transform="translate(-1 -2) scale(.91)">'
		_path("M21 13L44 10 43 47Q14 56 7 47Q4 38 20 35Z", "cloth")
		_path("M7 44Q16 48 43 41V49Q4 58 7 44Z", INK, 2.0)
		_path("M17 10L47 6 46 16 36 21 19 17Z", "trim" if _fine else base)
		if armored:
			_path("M21 14L43 11 40 27 29 34 22 27Z", base, 2.2)
			_line("M25 16L35 14M27 19L30 25")
		_path("M7 44Q9 34 23 32L41 29 44 43Q21 51 7 44Z", base, 2.4)
		if armored:
			_line("M20 34Q26 37 26 46M29 33Q34 36 34 44", INK)
		_line("M10 41L17 38")
		if _fine:
			_path("M18 27L43 23 44 30 17 34Z", "trim", 2.0)
		if _elite:
			_path("M37 26L48 15 47 24 42 29Z", "trim", 1.8)
			_jewel(33, 27, 0.84)
		_body += "</g>"
