extends RefCounted
## Use the village's illustrated toolbar on both the field and combat HUD.
const Art = preload("res://scripts/emblems.gd")
const S = preload("res://scripts/skin.gd")
const SHEET = preload("res://assets/vale/toolbar.webp")
const ICONS := {
	"status": preload("res://assets/vale/attributes.svg"),
	"work": preload("res://assets/vale/work-skills.svg"),
	"friends": preload("res://assets/vale/friends.svg"),
	"Party": preload("res://assets/vale/party.svg"),
	"journal": preload("res://assets/vale/quest.svg"),
	"Guild": preload("res://assets/vale/guild.svg"),
}
const CELLS := {
	"mail": 0,
	"Trade": 2,
	"PvP": 3,
	"album": 4,
	"bag": 9,
	"map": 10,
	"emotes": 11,
	"motions": 12,
	"settings": 13,
	"chat": 14,
	"eat": 15
}
const COMMANDS := ["strike","guard","skills","flee","paw"]
const MARKS := {
	"book": '<path fill="#4cadd4" d="M31 5Q43 18 53 26C68 44 55 58 32 58S-4 43 11 26Q26 14 31 5Z"/><path fill="#7aecdf" stroke="none" d="M30 12Q18 23 13 30C-4 57 64 57 51 31Q37 18 30 12Z"/><path d="M19 28L25 23" stroke="white" stroke-width="5"/><path d="M21 35V39M43 35V39M28 41Q32 46 36 41" fill="none" stroke-width="4"/>',
	"skill": '<path fill="#663a33" d="M12 12L20 6H54V51L47 58H12Z"/><path fill="#fff0bc" d="M13 55Q8 47 17 43H53L48 50L50 55Z"/><path fill="#5983b2" d="M11 47V15Q11 6 19 6H51V44H17Z"/><path d="M19 8V42" stroke="#ffd576"/><path fill="#ffdf71" d="M35 11L39 21L47 25L39 29L35 39L31 29L23 25L31 21Z"/>',
	"magic": '<path fill="#f57840" d="M33 4C33 16 50 19 49 32L55 24C68 47 46 60 32 60C10 60 1 43 10 25L19 34Q17 20 33 4Z"/><path fill="#ffe27c" d="M33 26Q31 36 23 41Q17 54 32 56Q50 53 40 41Z"/>',
}
static var cache := {}

static func icon(key: String) -> Texture2D:
	if key=="bag": return S.texture("satchel")
	if key=="book": return S.emblem("orange paw")
	if key in ICONS: return ICONS[key]
	if key=="traveler_face": return Art.reaction("Joy")
	if cache.has(key): return cache[key]
	if key in CELLS:
		var i: int = CELLS[key]
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		var cell := SHEET.get_size() * .25
		tile.region = Rect2(Vector2(i%4,floori(i/4.0))*cell,cell)
		tile.filter_clip = true
		cache[key] = tile
	elif key in ["stone","capsule_2","capsule_3"]:
		var tier := ["stone","capsule_2","capsule_3"].find(key)
		var hue: Array = [["93fff1","24c7ba","136587"],["b3dfff","5385eb","4532a5"],["ffe4b2","fe8b56","b5265c"]][tier]
		var defs := Art.gradient("glass",hue[0],hue[1],hue[2]) + Art.gradient("rim","fff4c7","eeb456","b5681e")
		var art := '<g stroke="#412331" stroke-width="3"><circle cx="32" cy="32" r="27" fill="url(#glass)"/><path fill="url(#rim)" d="M5 27Q32 36 59 27V36Q32 45 5 36Z"/><circle cx="32" cy="34" r="9" fill="url(#rim)"/><circle cx="32" cy="34" r="4" fill="#fffdda"/></g>'
		art += '<path d="M14 23Q19 13 29 12" stroke="#fff9de" stroke-width="4" fill="none" stroke-linecap="round"/>'
		for i in tier+1:
			art += '<rect x="%d" y="45" width="4" height="9" rx="2" fill="#fff3af" stroke="#4d2931"/>' % (30-tier*4+i*8)
		cache[key] = Art.raster(defs,art)
	elif key in COMMANDS:
		cache[key] = Art.paint("gold paw") if key=="paw" else S.texture(key)
	elif key in MARKS:
		var defs := Art.gradient("gel","e9ffdb","61efcd","2190c5")
		defs += Art.gradient("cover","81dbee","3381b6","514488")
		defs += Art.gradient("gilt","fffacf","ffe480","ec8924")
		defs += Art.gradient("heat","ffef7d","ff8927","c73535")
		var motif: String = MARKS[key].replace("#7aecdf","url(#gel)").replace("#5983b2","url(#cover)")
		motif = motif.replace("#ffdf71","url(#gilt)").replace("#f57840","url(#heat)")
		cache[key] = Art.raster(defs,'<g stroke="#382434" stroke-width="3.5">'+motif+'</g>')
	return cache.get(key)
