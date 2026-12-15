extends RefCounted
## Item IDs are save keys. Display names and effects can change independently.
const ContentFile = preload("res://scripts/content_file.gd")
const Catalog = preload("res://scripts/item_catalog.gd")
const PATH = "res://content/items.json"
const MAX_RESALE := 1000
static var ICONS := Catalog.LOOT_ICONS + ["herb","stone","egg","money","bag","sun","moon"] + Catalog.GEAR_ICONS.keys()
static var items := load_items(PATH)

static func load_items(path: String) -> Dictionary:
	var data := ContentFile.read(path)
	for id in data.keys():
		var error := validate({id:data[id]})
		if error:
			push_warning("%s — %s" % [path,error])
			data.erase(id)
	return data

static func defaults(kind: String) -> Dictionary:
	var row := {"kind":kind,"name":"New " + kind,"icon":"Apple","description":"","price":10,"archived":false}
	match kind:
		"consumable": row.merge({"icon":"herb","hp":18,"mp":0,"food":0},true)
		"gear": row.merge({"icon":"ring","template":"ring","attribute":4,"bonus":1},true)
	return row

static func icon(key: String) -> Texture2D:
	return Catalog.icon(key)

static func resale(price: int) -> int:
	return clampi(floori(price / 2.0),1,MAX_RESALE)

# JSON.parse() returns numbers as floats. Reject fractions before converting
# the fields used as array indices or stat bonuses.
static func _integer(value, low: int, high: int) -> bool:
	return (value is int or value is float) and value >= low and value <= high and int(value) == value

static func validate(data: Dictionary) -> String:
	for id in data:
		if not id is String or not id.begins_with("item_") or id.length() < 6 or id.length() > 48:
			return "Item IDs must start with item_ followed by 1 to 43 characters."
		if not id.is_valid_ascii_identifier() or id != id.to_lower():
			return "Use only lowercase letters, digits and underscores in item IDs."
		var row = data[id]
		if not row is Dictionary or row.get("kind") not in ["material","consumable","gear"]:
			return "%s needs a valid item type." % id
		if not row.get("name") is String or row.name.is_empty() or row.name != row.name.strip_edges() \
				or row.name.length() > 40 or "\n" in row.name or "\r" in row.name:
			return "%s needs a name of 1 to 40 characters without leading or trailing spaces." % id
		if not row.get("description") is String or row.description.length() > 160:
			return "%s needs a description of at most 160 characters." % id
		if not _integer(row.get("price"),1,9999):
			return "%s needs a price between 1 and 9999 coins." % id
		if row.get("icon") not in ICONS or not row.get("archived",false) is bool:
			return "%s has an invalid icon or archive status." % id
		if row.kind == "consumable":
			if not _integer(row.get("hp"),0,999) or not _integer(row.get("mp"),0,999) or not _integer(row.get("food"),0,100):
				return "%s must restore 0–999 HP, 0–999 MP and 0–100 food." % id
			if row.hp + row.mp + row.food == 0:
				return "%s must restore some HP, MP or food." % id
		if row.kind == "gear":
			if row.get("template") not in Catalog.GEAR_ITEMS or not _integer(row.get("attribute"),0,5):
				return "%s needs a gear template and attribute." % id
			if not _integer(row.get("bonus"),1,99):
				return "%s needs a stat bonus between 1 and 99." % id
	return ""

static func gear(row: Dictionary) -> Dictionary:
	if row.kind != "gear": return {}
	var result: Dictionary = Catalog.GEAR_ITEMS[row.template].duplicate()
	result.erase("note")
	result.name = row.name
	result.attribute = int(row.attribute)
	result.bonus = int(row.bonus)
	return result

static func effect(row: Dictionary) -> Dictionary:
	if row.kind != "consumable": return {}
	var result := {}
	var notes := PackedStringArray()
	for key in ["hp","mp","food"]:
		if row[key] > 0:
			result[key] = int(row[key])
			notes.append("+%d %s" % [row[key],"Food" if key == "food" else key.to_upper()])
	result.note = " · ".join(notes)
	return result

# A traveler might open a save on a checkout without the item file.
# Recovered items never enter the store or override project definitions.
static func recover(saved) -> void:
	if not saved is Dictionary: return
	for id in saved:
		if id not in items and validate({id:saved[id]}).is_empty():
			var row: Dictionary = saved[id].duplicate()
			row.archived = true
			items[id] = row
