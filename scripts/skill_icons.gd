extends RefCounted
## Shared by the skill book, drag preview, battle menus and shortcuts.
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/emblems.gd")
# Palette, silhouette and optional secondary emblem. Save files still use skill IDs.
const RECIPES := {
	"double_combo": "red cut",
	"triple_combo": "orange claw",
	"quadruple_combo": "red cut slash",
	"impact": "orange impact",
	"rush": "red dash",
	"charge": "steel dash bolt",
	"block": "steel shield",
	"protection": "gold wall",
	"shield_strike": "red shield impact",
	"axe_skill": "steel axe",
	"windy_axe": "sky axe wing",
	"thunder_axe": "purple axe bolt",
	"axe_rain": "steel rain axe",
	"axe_flash": "gold axe spark",
	"haymaker": "orange fist axe",
	"sure_hit": "gold eye",
	"blade_skill": "jade blade",
	"lightning_blade": "gold blade bolt",
	"slashing_blade": "red blade slash",
	"blade_wave": "sky blade wave",
	"air_blade": "sky wing blade",
	"phoenix": "orange wing flame",
	"crit_hit": "red impact star",
	"sword_skill": "steel sword",
	"flying_sword": "steel sword wing",
	"windy_sword": "jade sword vortex",
	"quaker": "earth peak impact",
	"air_sword": "sky sword dash",
	"draco": "jade dragon",
	"counter": "steel shield sword",
	"acceleration": "sky boot wing",
	"illusion": "purple mask",
	"mirage": "sky eye moon",
	"play_dead": "earth skull",
	"hide": "jade hood",
	"invisibility": "purple hood eye",
	"beastmaster_fist": "earth fist paw",
	"whip_skill": "earth loop",
	"ensnare": "steel trap",
	"observe": "sky eye",
	"entrap": "jade trap paw",
	"whip": "gold loop bolt",
	"strengthen": "red paw plus",
	"companion": "jade paw heart",
	"tame": "sky heart paw",
	"spur": "orange boot bolt",
	"merge": "purple paw fist",
	"synchron": "sky ring paw",
	"primal": "red claw paw",
	"unleash": "orange paw flame",
	"god_of_beast_impact": "gold dragon paw",
	"fist": "orange fist",
	"breaking_fist": "steel fist bolt",
	"smashing_fist": "red fist rock",
	"lesser_healing_force": "jade cross",
	"healing_force": "jade fist plus",
	"greater_healing_force": "gold cross fist",
	"concentration": "purple eye spark",
	"rage": "orange flame fist",
	"fury": "red fist impact",
	"fist_bust": "orange fist burst",
	"fist_wave": "sky wave fist",
	"qi_fist": "jade fist orb",
	"qi_flow": "jade vortex",
	"qi_heal": "sky spiral cross",
	"morale": "gold crown fist",
	"trader_fist": "gold fist coin",
	"abacus": "earth abacus",
	"bribe": "gold scroll coin",
	"treachery": "gold book coin",
	"bargaining": "jade scale",
	"fortuna": "gold dice",
	"looting": "earth pouch claw",
	"picking": "jade leaf coin",
	"cash": "gold coin",
	"cash_flow": "gold dash coin",
	"cash_rain": "gold rain coin",
	"fool": "sky mask question",
	"innocent": "red hood wall",
	"magnet": "red magnet",
	"magic_wand": "red staff",
	"prayer": "gold praying",
	"light_magic": "gold flare",
	"recovery": "gold cross",
	"bless": "gold raise halo",
	"bridge_of_light": "gold raise",
	"revive": "gold raise cross",
	"regeneration": "orange soul",
	"holy_word": "gold speak halo",
	"holy_light": "gold sun halo",
	"guardianship": "earth book halo",
	"blade_in_faith": "gold sword cross",
	"rainbow_bridge": "sky rainbow",
	"holy_glow": "pink soul",
	"holy_blast": "gold flame orb",
	"miracle": "gold soul cross",
	"cherubic_chorus": "gold harp wing",
	"holy_ghost": "sky ghost cross",
	"holy_star": "sky star6",
	"angels_call": "purple angel",
	"rain_of_grace": "sky rain rainbow",
	"praying_shield": "sky shield",
	"party_regeneration": "red soul cross",
	"dark_magic": "violet orb flare",
	"curse": "violet hood slash",
	"poison": "green skull drop",
	"fear": "purple ghost",
	"nightmare": "violet ghost ghost",
	"dimension_distortion": "violet void",
	"vampirism": "red bat",
	"dark_ritual": "purple star6 ghost",
	"life_altar": "violet soul moon",
	"chaos_gate": "violet vortex",
	"life_draw": "red soul drop",
	"paralyzing": "purple clasp",
	"death_toll": "violet bell skull",
	"super_burst": "purple hexeye",
	"poison_cloud": "violet miasma",
	"weakness": "violet clasp skull",
	"element_control": "steel rock spark",
	"spiritual_blade": "gold sword",
	"golden_flash": "gold raise spark",
	"spiritual_lance": "gold spears",
	"timber_strike": "green mallet",
	"silence": "green mute",
	"forest_strike": "green mallet mallet",
	"dancing_ripple": "sky flare",
	"whirlpool": "sky spiral",
	"blizzard": "sky gust",
	"combustion": "orange wisp",
	"fireball": "orange comet",
	"flame_hail": "red hail",
	"inferno": "red blast",
	"home_portal": "earth portal",
	"avalanche": "earth rockfall",
	"tunneling": "earth tunnel dash",
	"wrath_of_the_land": "orange peak",
	"town_portal": "earth gate home",
	"metal_crush": "gold blade impact",
	"ares": "gold helmet",
	"wooden_skin": "green shield leaf",
	"giant_mallet": "earth timber",
	"ice_spike": "sky icicle",
	"ice_worm": "sky dragon crystal",
	"blood_boil": "red drop flame",
	"hephaestus": "orange hammer flame",
	"meteor_blast": "orange rock flame",
	"rock_spike": "earth spires",
	"atlas": "orange rock rock",
	"divine_guardianship": "pink angel",
	"enchant_blade": "purple blade spark",
	"spiritual_shield": "steel shield orb",
	"priest_golden_flash": "gold bolt cross",
	"priest_timber_strike": "green mallet spark",
	"priest_silence": "green mute moon",
	"dryads_blessing": "green leaf cross",
	"pine_grove": "green pine",
	"pine_forest": "green pine pine",
	"healing_spring": "sky drop cross",
	"priest_dancing_ripple": "sky flare wing",
	"priest_whirlpool": "sky spiral wing",
	"wave_armor": "sky shield wave",
	"priest_combustion": "orange wisp spark",
	"burning_blade": "orange sword flame",
	"priest_home_portal": "earth portal star",
	"priest_regeneration": "green heart vine",
	"priest_tunneling": "earth tunnel wing",
	"priest_town_portal": "earth tower spark",
	"deadly_glimmer": "steel spark skull",
	"metallic_flash": "steel burst blade",
	"pontifex_wooden_skin": "green wall leaf",
	"pontifex_giant_mallet": "green timber vine",
	"force_of_nature": "green vine spark",
	"pontifex_ice_spike": "sky icicle wing",
	"spellsbane": "sky shield spark",
	"flame_shield": "orange shield",
	"pontifex_burning_blade": "red flame sword",
	"flame_blast": "orange impact flame",
	"regeneratex": "gold soul plus",
	"regen_party": "red soul soul"
}
const ENAMEL := {
	"Water":["f9fdff","b8ddf6","7190da"],
	"Wood":["fcffce","b9dc85","668b55"],
	"Earth":["fff3d0","e8c39c","ad7450"],
	"Fire":["fffbcb","ffb780","d45239"],
	"Light":["ffffed","ffebac","d8984c"],
	"Dark":["ffe0db","ce96c7","774579"],
	"Metal":["fff6b9","ffda50","cd8322"],
	"Study":["cbe8ff","89b4dc","4464ab"],
	"Rose":["ffce91","f86b5c","a62a49"],
	"":["fff2ba","e4bc73","995037"]
}
static var textures := {}
static var faces := {}

static func texture(id: String) -> Texture2D:
	if id not in RECIPES: return null
	if not textures.has(id):
		textures[id] = Art.paint(RECIPES[id])
	return textures[id]

static func place(parent: Control, rect: Rect2, id: String) -> TextureRect:
	var icon := texture(id)
	return S.tex(parent,rect,icon) if icon else null

static func button_face(row: Dictionary, state: String) -> StyleBox:
	var school: String = row.get("element","")
	if row.get("kind","") == "passive": school = "Study"
	if row.get("id","") in ["prayer","innocent"]: school = "Rose"
	var key := school + "/" + state
	if not faces.has(key):
		var colors: Array = ENAMEL.get(school,ENAMEL[""])
		var pressed := state == "pressed"
		var defs := Art.gradient("plate",colors[0],colors[1],colors[2])
		defs += Art.gradient("brass","ffefb8","ecaf58","955029")
		var face := '<rect x="1" y="1" width="62" height="62" rx="7" fill="url(#brass)" stroke="#422337" stroke-width="2"/>'
		face += '<rect x="5" y="5" width="54" height="54" rx="4" fill="url(#plate)" stroke="#633423" stroke-width="2"/>'
		if pressed:
			face += '<rect x="5" y="5" width="54" height="54" rx="4" fill="#42142b" fill-opacity=".26" stroke="#4f2726" stroke-width="4"/>'
		else:
			face += '<path d="M8 44V9H56" fill="none" stroke="#fff9da" stroke-width="3" stroke-opacity=".75"/>'
		if state == "hover":
			face += '<rect x="3" y="3" width="58" height="58" rx="5" fill="#fff3ac" fill-opacity=".3" stroke="#fffad3" stroke-width="4"/>'
		var box := StyleBoxTexture.new()
		box.texture = Art.raster(defs,face)
		box.set_content_margin_all(0)
		faces[key] = box
	return faces[key]

static func mount(b: Button, row: Dictionary) -> void:
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state,button_face(row,state))

static func align_row(b: Button, inset: int, right := 5) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for state in ["normal","hover","pressed","disabled"]:
		var style: StyleBox = b.get_theme_stylebox(state).duplicate()
		style.content_margin_left = inset
		style.content_margin_right = right
		b.add_theme_stylebox_override(state,style)
