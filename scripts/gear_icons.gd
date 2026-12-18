extends RefCounted
## Use the same painted silhouettes in the shop and bag. Material and
## jewel accents distinguish the three tiers at inventory scale.
const Equipment = preload("res://scripts/gion_equipment.gd")
const Paint = preload("res://scripts/painted.gd")
const Catalog = preload("res://scripts/item_catalog.gd")

static func icon(id: String) -> Texture2D:
	if not Equipment.ITEMS.has(id): return null
	var item: Dictionary=Equipment.ITEMS[id]
	var subject: String=Catalog.GEAR_ICONS[item.visual].get_slice(".",0)
	if id=="shop_amethyst_necklace_5": return Paint.icon("pendant.violet")
	if id=="shop_coral_necklace_10": return Paint.icon("pendant.rose")
	if item.equip_level>=10: return Paint.icon(subject+".indigo ruby")
	if item.equip_level>=5: return Paint.icon(subject+".teal")
	return Paint.icon(subject+".bronze")
