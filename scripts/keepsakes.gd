extends RefCounted
# Tiny enamel likenesses double as the unlit outlines in the doll case.
const S = preload("res://scripts/skin.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/emblems.gd")
const COLORS := {
	"slime":"48dce7","earth_slime":"e18846","fox":"ff733b","hare":"f8e9bf","metal_slug":"f2b646",
	"light_bull":"fde494","fire_beetle":"f53828","water_spider":"7dcaed","wood_rat":"88ba64","dark_sheep":"7553b7"}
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
	"dark_sheep":"It counts the stars until they fall asleep. The moon always stays up last."}
const SIGNS := {"Water":"sky drop","Fire":"orange flame","Wood":"green leaf","Earth":"earth peak","Light":"gold sun","Dark":"purple moon","Metal":"steel crystal"}
static var cache := {}

static func card_back() -> Texture2D:
	if not cache.has("back"):
		var brass:=Art.gradient("trim","fff6c6","e6af4e","96522e")
		var velvet:=Art.gradient("back","685590","384062","261c46")
		var back:='<g transform="rotate(8 32 32)"><rect x="10" y="2" rx="4" width="44" height="60" stroke="#402737" stroke-width="3" fill="url(#trim)"/><rect x="13" y="5" width="38" height="54" fill="url(#back)" rx="3"/><path d="M32 8L48 32L32 56L16 32Z" stroke="#e4bb66" stroke-width="1.4" fill="none"/><path fill="url(#trim)" d="M32 15L35 28L44 32L35 36L32 49L29 36L20 32L29 28Z"/><circle fill="#fef2cf" cx="32" cy="32" r="4"/></g>'
		cache.back=Art.raster(brass+velvet,back)
	return cache.back

static func icon(id: String) -> Texture2D:
	if cache.has(id): return cache[id]
	var species:=id.get_slice(":",1)
	var tint:=Color(COLORS[species])
	var defs := Art.gradient("felt",tint.lightened(.5).to_html(false),COLORS[species],tint.darkened(.48).to_html(false))+Art.gradient("trim","fffbbc","ffcc64","9d4d2a")
	var shape: String = {
		"slime":"M30 7Q34 3 37 10C46 22 59 28 57 41C54 61 11 62 7 42C4 28 24 20 30 7Z",
		"earth_slime":"M7 45L10 27L20 16L28 17L35 7L48 16L56 31L59 46L47 54H17Z",
		"fox":"M12 31L6 5L27 18H38L58 5L52 32Q65 48 32 56Q2 49 12 31Z",
		"hare":"M17 27C-2 -7 23 -4 28 21H36C47 -9 66 3 47 28C78 64 -10 64 17 27Z",
		"dark_sheep":"M13 27Q8 15 22 15Q24 3 35 10Q50 6 49 21Q65 23 55 38Q57 53 42 52Q30 62 20 52Q2 50 9 36Q2 30 13 27Z",
		"light_bull":"M15 22Q4 27 4 9Q12 19 22 14L40 14Q52 19 60 9Q60 27 49 22Q72 57 32 56Q-7 57 15 22Z",
		"metal_slug":"M4 43Q7 30 14 32C2 7 44 -5 49 25L53 10L59 12Q54 35 57 42Q61 54 28 54Q3 56 4 43Z",
		"wood_rat":"M15 29C-7 11 14 0 25 18H39C57 -1 72 19 49 29C77 62 -12 62 15 29Z",
		"water_spider":"M18 22L28 10L43 15L46 23L56 20L61 36L51 29L48 32L60 43L57 53L46 44L34 54L20 50L14 44L6 53L3 43L15 32L12 29L4 36L9 20Z",
		"fire_beetle":"M14 23L6 12L24 18L26 3L32 11L38 3L40 18L58 12L50 23Q70 57 32 56Q-6 57 14 23Z"}[species]
	var art := '<g stroke="#382339" stroke-width="3"><path fill="url(#felt)" d="'+shape+'"/>'
	if species=="dark_sheep": art+='<path fill="url(#trim)" d="M16 14C-5 5 2 39 14 29Q3 11 20 25ZM48 14C69 5 62 39 50 29Q61 11 44 25Z"/>'
	if species=="metal_slug": art+='<path fill="none" d="M19 24Q17 11 29 12T36 26Q26 30 27 19"/>'
	if species in ["fox","light_bull","wood_rat"]: art+='<ellipse cx="32" cy="45" rx="15" ry="8" fill="#ffe7bb" stroke="none"/>'
	art+='<g fill="#302238" stroke="none"><ellipse cx="23" cy="35" rx="3.6" ry="5"/><ellipse cx="41" cy="35" rx="3.6" ry="5"/></g><path d="M28 43Q32 48 36 43" stroke-width="2" fill="none"/><path stroke="white" d="M22 33h.2M40 33h.2M20 24l5-3"/><path d="M15 42h3M46 42h3" stroke="#ff8b83"/></g>'
	if id.begins_with("card:"):
		art='<g transform="rotate(8 32 32)"><rect x="10" y="2" rx="4" width="44" height="60" stroke="#4a2e41" stroke-width="3" fill="url(#trim)"/><rect x="14" y="7" width="36" height="34" rx="3" fill="#35455b"/><rect x="14" y="44" width="36" height="13" rx="2" fill="#ffefc3"/><path stroke="#925a43" stroke-width="2" d="M19 48H45M21 53H40"/><g transform="translate(14 7) scale(.56)">'+art+'</g></g>'
	else:
		art='<ellipse cx="32" cy="55" rx="20" ry="6" fill="url(#trim)" stroke="#382339" stroke-width="3"/>'+art
	cache[id]=Art.raster(defs,art)
	return cache[id]

static func display(parent: Control, id: String, doll: bool, owned: bool) -> void:
	var info: Dictionary=Pets.SPECIES[id]
	var frame:=S.plate(parent,Rect2(217,34,225,327),"paper")
	var tint: Color=Pets.TINTS[info.element]
	S.label(frame,Rect2(14,10,165,30),info.name if owned else "Undiscovered",18,S.INK,false,true)
	if owned: S.tex(frame,Rect2(179,9,31,31),S.emblem(SIGNS[info.element]))
	var scene:=S.plate(frame,Rect2(11,47,203,167),"inset")
	scene.add_theme_stylebox_override("panel",S.box(tint.darkened(.61) if owned else Color("392c3e"),Color("b37b47"),8,2))
	scene.clip_contents=true
	scene.draw.connect(_habitat.bind(scene,tint if owned else Color("7e637b"),id))
	if doll or not owned:
		var token:=S.tex(scene,Rect2(29,9,145,145),icon(("doll:" if doll else "card:")+id))
		if not owned:
			if doll: token.modulate=Color.BLACK
			else: token.texture=card_back()
	else:
		var pet:=Actor.new()
		scene.add_child(pet)
		pet.preview=true
		pet.position=Vector2(101,132)
		pet.facing=1
		pet.setup(id,102 if id not in ["water_spider","fire_beetle"] else 76)
	S.label(frame,Rect2(10,219,205,23),info.element if owned else "Missing",14,S.INK,true,true)
	var copy:=S.label(frame,Rect2(17,243,191,73),"",13,S.INK,true)
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.text=STORIES[id] if owned else "Find this rare drop in battle, then right-click it in your bag."

static func _habitat(c: Panel,tint: Color,id: String) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=id.hash()
	for i in 14:
		c.draw_circle(Vector2(102,81),102-i*6,Color(tint,.07))
	for layer in 3:
		var ridge:=PackedVector2Array([Vector2(0,166)])
		for x in range(0,224,20):
			ridge.append(Vector2(x,105+layer*16+rng.randf_range(-31.,7.)))
		ridge.append(Vector2(220,166))
		c.draw_colored_polygon(ridge,tint.darkened(.3+.18*layer))
	for i in 28:
		var p:=Vector2(rng.randf_range(9,194),rng.randf_range(9,153))
		var r:=rng.randf_range(.4,1.9)
		c.draw_circle(p,r,Color("ffecb999"))
		if r>1.6: c.draw_line(p-Vector2(0,4),p+Vector2(0,4),Color("fff5ce"),1.)
