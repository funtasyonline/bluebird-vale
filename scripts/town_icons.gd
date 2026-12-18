extends RefCounted
## Use the village's illustrated toolbar on both the field and combat HUD.
const Art = preload("res://scripts/emblems.gd")
const S = preload("res://scripts/skin.gd")
const SHEET = preload("res://assets/vale/toolbar.webp")
const ICONS := {
	"traveler_face": preload("res://assets/vale/traveler.svg"),
	"status": preload("res://assets/vale/attributes.svg"),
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
	"emotes": 11,
	"motions": 12,
	"settings": 13,
	"chat": 14,
	"eat": 15
}
static var cache := {}

static func _growth() -> Texture2D:
	if cache.has("growth"): return cache.growth
	var defs:=Art.gradient("gold","fff4aa","ffc441","bf5a20")+Art.gradient("jade","dcff8e","68e552","098864")
	var body:='<g stroke="#482039" stroke-width="3" fill="url(#gold)"><rect x="5" y="39" width="15" height="20" rx="3"/><rect x="24" y="30" width="15" height="29" rx="3"/><rect x="43" y="20" width="15" height="39" rx="3"/><path d="M4 27L22 13L30 18L42 9L36 4H58L56 24L49 17L31 29L22 24L9 35Z" fill="url(#jade)"/></g><path fill="none" stroke="#fff4b5" stroke-width="2" d="M9 44h6M28 35h6M47 28h7"/>'
	cache.growth=Art.raster(defs,body)
	return cache.growth

static func icon(key: String) -> Texture2D:
	if key=="growth": return _growth()
	if key in S.SUBJECTS or key in S.PET_TILES: return S.texture(key)
	if key in ICONS: return ICONS[key]
	if cache.has(key): return cache[key]
	if key in CELLS:
		var i: int = CELLS[key]
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		var cell := SHEET.get_size() * .25
		tile.region = Rect2(Vector2(i%4,floori(i/4.0))*cell,cell)
		tile.filter_clip = true
		cache[key] = tile
	return cache.get(key)
