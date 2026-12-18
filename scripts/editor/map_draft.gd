extends RefCounted
## Editor defaults only. Kept separate from the game's layout and validation.
const Maps = preload("res://scripts/custom_maps.gd")
const Areas = preload("res://scripts/areas.gd")
const GROUPS = {
	"Nature": ["oak","cherry","pine","bush","flowers","stones","apple","old_oak","fir","sakura","crown","elm","azalea","hedge","daisy"],
	"Village": ["cottage","inn","forge","hall","fruit","wares","stores","sign","fountain","fence","cedar_lantern","bridge","cow","sheep"],
	"Town": ["rose","leaf","moss","acorn","council","deli","healer","store","butcher","farm","tailor","tavern","carpenter","armorer","fish","willow","smith"],
	"Indoors": ["table","chair","plant","books","desk","lamp","closed","open","stairs"]
}
const WIDTHS = {
	"bush":84, "flowers":54, "stones":44, "azalea":96, "hedge":90, "daisy":56,
	"fruit":166, "wares":168, "stores":110, "sign":60, "fountain":154, "fence":90,
	"cedar_lantern":68, "cow":86, "sheep":66, "table":110, "chair":48,
	"plant":60, "books":115, "desk":220, "lamp":48, "closed":52, "open":52, "stairs":125
}
const PORTAL_ORIGINS = {"gion":Vector2(2580,3192),"town":Vector2(612,516),"village":Vector2(804,864),"dungeon":Vector2(672,396)}

static func prop(kind: String, pos: Vector2) -> Dictionary:
	var width: int = WIDTHS.get(kind,228 if kind in GROUPS.Nature else 360)
	return {"kind":kind, "x":int(pos.x), "y":int(pos.y), "width":width,
		"solid":kind not in ["flowers","stones","daisy","bridge"], "flip":false}

static func template(map_name: String, style: String, decorated: bool) -> Dictionary:
	var row := {"name":map_name,"style":style,"width":1536,"height":1056,"spawn":[768,576],"props":[],"blocks":[]}
	if not decorated: return row
	var props: Array = {
		"meadow":[["cottage",408,420],["cherry",696,324],["pine",1092,372],["oak",1248,420],
			["bush",1128,432],["sign",576,468],["flowers",636,432],["flowers",528,480],
			["fence",1068,636],["fence",1152,636],["fence",1236,636],["sheep",1188,564],
			["pine",204,804],["oak",360,888],["bush",432,852],["flowers",492,888],
			["cherry",1260,900],["daisy",1332,900],["stones",996,780]],
		"hall":[["books",420,204],["books",540,204],["lamp",636,216],["lamp",900,216],
			["desk",768,324],["plant",576,336],["plant",960,336],["table",408,576],
			["chair",408,504],["table",1128,576],["chair",1128,504],["plant",252,864],["plant",1284,864]],
		"dungeon":[["stores",252,264],["stores",360,312],["lamp",492,240],["lamp",1044,240],
			["lamp",492,768],["lamp",1044,768],["stones",1308,840],["stores",1236,804],["stores",1308,720]]
	}[style]
	for entry in props: row.props.append(prop(entry[0],Vector2(entry[1],entry[2])))
	return row

static func next_id(map_name: String, maps: Dictionary) -> String:
	return preload("res://scripts/editor/ui.gd").next_id(map_name, maps, "map_", "area", 64)

static func area_for(id: String, data: Dictionary) -> Areas:
	if id not in data.maps: return Areas.new(id,false)
	var area := Areas.new("",false)
	area.id = id
	Maps.build(area,data.maps[id])
	return area

static func title(id: String, data: Dictionary) -> String:
	if id in data.maps: return data.maps[id].name
	return Areas.TITLES.get(id,id)

static func other(link: Dictionary, id: String) -> Array:
	return link.b if link.a[0] == id else link.a

static func local(link: Dictionary, id: String) -> Array:
	return link.a if link.a[0] == id else link.b

static func point(portal: Array) -> Vector2:
	return Vector2(portal[1],portal[2])

static func endpoint(id: String, pos: Vector2) -> Array:
	return [id,int(pos.x),int(pos.y)]

# Start near the entrance. Space successive portals apart so labels stay readable.
static func free_position(area: Areas, data: Dictionary) -> Vector2:
	var start: Vector2
	if area.id in PORTAL_ORIGINS:
		start = PORTAL_ORIGINS[area.id]
	else:
		var spawn: Array = data.maps[area.id].spawn
		start = Vector2(spawn[0],spawn[1]) + Vector2(240,0)
	for radius in 13:
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(y)) != radius: continue
				var p := start + Vector2(x*228,y*120)
				if Maps.endpoint_error(area,p,data.links).is_empty(): return p
	return Vector2.INF
