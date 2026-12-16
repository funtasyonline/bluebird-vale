extends RefCounted
## The caravan, workshop counters and custom shops share one purchase path.
const S = preload("res://scripts/skin.gd")
const Buffs = preload("res://scripts/foe_buffs.gd")
const ShopGear = preload("res://scripts/gion_equipment.gd")
const CustomItems = preload("res://scripts/custom_items.gd")
const CustomNPCs = preload("res://scripts/custom_npcs.gd")
const PAGE_SIZE := 12
const STOCK := {
	"Honey":1, "Shell Herb":5, "Mutton":5, "Copper Ore":5, "Bamboo Shoot":5, "Deer Meat":3,
	"Cotton":5, "Grape":5, "Wheat":5, "Vinegar":2, "Iron Ore":5, "Hunter's Delight":1
}

static func price(p,item: String) -> int:
	if item in Buffs.ITEMS: return Buffs.bundle_price(item)
	if item in ShopGear.ITEMS: return ShopGear.ITEMS[item].price
	if item in p.CAPSULE_PRICES: return p.CAPSULE_PRICES[item]
	if item in STOCK: return 2 * STOCK[item] * p.Work.price(item)
	var row: Dictionary = CustomItems.items.get(item,{})
	return 0 if row.is_empty() or row.get("archived",false) else int(row.price)

static func stock(merchant: String) -> Array:
	if merchant == "gion_09": return Buffs.ITEMS.keys()
	if merchant in ShopGear.STOCK: return ShopGear.STOCK[merchant].duplicate()
	var goods := STOCK.keys() + ["stone","capsule_2","capsule_3"] if merchant.is_empty() else []
	var custom: Array = CustomItems.items.keys() if merchant.is_empty() else CustomNPCs.npcs.get(merchant,{}).get("shop",[])
	for id in custom:
		if id in CustomItems.items and not CustomItems.items[id].get("archived",false):
			goods.append(id)
	return goods

static func bundle_size(item: String) -> int:
	return Buffs.ITEMS[item].uses if item in Buffs.ITEMS else STOCK.get(item,1)

static func purchase(p,area,item: String,merchant := "") -> bool:
	var key := "gion_09" if merchant.is_empty() else merchant
	if area.id!=p.area or key not in area.points or p.spot.distance_to(area.points[key].landing)>15:
		return p._reject("Visit the merchant to buy an item.")
	if (key == "gion_09" or merchant in ShopGear.STOCK) and p.area != key:
		return p._reject("Visit the merchant inside the shop.")
	if item not in stock(merchant):
		return p._reject("That merchant does not sell this item.")
	if item in ShopGear.ITEMS:
		var requirement: String = p.gear_requirement(ShopGear.ITEMS[item])
		if requirement: return p._reject(requirement + ".")
	var total:=price(p,item)
	if total<=0: return p._reject("That item is unavailable.")
	if p.gion_coins<total: return p._reject("Not enough coins.")
	var count := bundle_size(item)
	if p.bag_count(item)+count>p.Work.MAX_ITEM_COUNT: return p._reject("Make space for this bundle.")
	var old: Dictionary=p._snapshot()
	if p.add_stack(item,count)!=count: return false
	p.gion_coins-=total
	return p._commit(old)

static func open(game,notice:="",page:=0,merchant:="",back:=Callable()) -> void:
	game._open_modal()
	if merchant in ShopGear.STOCK:
		_equipment(game,merchant,notice,back)
		return
	var p=game.profile
	var goods := stock(merchant)
	var pages := maxi(1,ceili(goods.size() / float(PAGE_SIZE)))
	page = clampi(page,0,pages-1)
	var panel:=S.plate(game.modal,Rect2(((game.modal.size-Vector2(610,386))*.5).round(),Vector2(610,386)),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var title := "Gion Store   ·   Caravan goods"
	if merchant == "gion_09": title = "Gion Store   ·   Tonics and dolls"
	elif merchant: title = "%s   ·   Shop" % CustomNPCs.npcs[merchant].name
	S.titlebar(panel,title,game.close_modal)
	if pages > 1:
		S.button(panel,Rect2(16,35,92,28),"Previous",open.bind(game,"",page-1,merchant,back)).disabled = page == 0
		S.label(panel,Rect2(108,35,104,28),"%d  /  %d" % [page+1,pages],15,S.INK,true)
		S.button(panel,Rect2(212,35,92,28),"Next",open.bind(game,"",page+1,merchant,back)).disabled = page == pages-1
	else:
		S.label(panel,Rect2(21,36,348,26),"Choose an item" if merchant else "Buy a bundle of imported supplies",15,S.INK)
	S.label(panel,Rect2(409,36,180,26),"%d coins"%p.gion_coins,16,S.INK,true)
	for i in mini(PAGE_SIZE,goods.size()-page*PAGE_SIZE):
		var item: String = goods[page*PAGE_SIZE+i]
		var row:=S.plate(panel,Rect2(14+295*floori(i/6.0),70+44*(i%6),287,41),"indigo")
		var tooltip := "%s each\nIn your bag   %d" % [game.Vendor.base_price_label(item),p.bag_count(item)]
		if item in Buffs.ITEMS:
			var count := bundle_size(item)
			var caption := item + (" ×%d" % count if count > 1 else "")
			var name_tag := S.label(row,Rect2(7,1,177,20),caption,12,S.GOLD)
			name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var detail := Buffs.description(item)
			S.label(row,Rect2(7,20,177,18),detail,11,S.CREAM)
			tooltip = item + "\n" + detail + ("\n%d uses per purchase" % count if count > 1 else "") + "\n" + tooltip
		elif item in p.CAPSULES:
			S.tex(row,Rect2(6,5,30,30),game.hud.panels.item_icon(item))
			S.label(row,Rect2(42,2,140,20),p.item_name(item),14,S.GOLD)
			S.label(row,Rect2(42,21,140,17),"Pet Lv. 1–%d" % p.CAPSULES[item],12,S.CREAM)
			tooltip = p.item_note(item) + "\n" + tooltip
		elif item in STOCK:
			S.label(row,Rect2(9,0,177,40),"%s  × %d"%[item,STOCK[item]],14,S.CREAM)
		else:
			var definition: Dictionary = CustomItems.items[item]
			S.tex(row,Rect2(6,5,30,30),CustomItems.icon(definition.icon))
			var label := S.label(row,Rect2(41,0,142,40),"",14,S.CREAM)
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			label.text = definition.name
			var note: String = p.item_note(item)
			if definition.description != "" and definition.description != note: note += "\n" + definition.description
			tooltip = definition.name + "\n" + note + "\n" + tooltip
		row.tooltip_text = tooltip
		var buy:=S.button(row,Rect2(188,5,93,31),"%d coins"%price(p,item),_buy.bind(game,item,page,merchant,back),true)
		buy.accessibility_name = "Buy %s for %d coins" % [p.item_name(item),price(p,item)]
		buy.disabled=p.gion_coins<price(p,item)
		buy.tooltip_text=tooltip
	var footer := Rect2(16,337,580,33)
	if back.is_valid():
		footer.size.x -= 110
		S.button(panel,Rect2(495,338,100,31),"Back",back)
	if notice.is_empty():
		notice = "Hover for details. Click a price to buy one." if merchant else "Hover for the base price per item. Click a price to buy the listed quantity."
		if merchant == "gion_09": notice = "Use from Inventory. Dolls marked ×10 give ten uses. Timers run while offline."
	var status := S.label(panel,footer,"",14,S.INK,true)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.text = notice

# Keep each line in one row so the traveler can compare upgrades at a glance.
static func _equipment(game, merchant: String, notice: String, back: Callable) -> void:
	var p = game.profile
	var goods := stock(merchant)
	var columns := ShopGear.LEVELS.size()
	var rows := ceili(float(goods.size())/columns)
	var size := Vector2(770,127+rows*50)
	var panel := S.plate(game.modal,Rect2(((game.modal.size-size)*.5).round(),size),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER)
	S.titlebar(panel,game.world.area.points[merchant].title + "   ·   Equipment",game.close_modal)
	S.label(panel,Rect2(18,28,470,25),"%s   ·   Level %d" % [p.current_class(),p.level],15,S.INK,false,true)
	var wallet := S.label(panel,Rect2(size.x-229,28,210,25),"%d coins" % p.gion_coins,15,S.INK,false,true)
	wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in columns:
		var level: int = ShopGear.LEVELS[i]
		var bar := S.plate(panel,Rect2(14+248*i,56,244,24),"jade" if p.level >= level else "key")
		S.label(bar,Rect2(0,0,244,24),"Level %d" % level,14,S.CREAM,true,true)
	for i in goods.size():
		var id: String = goods[i]
		var gear: Dictionary = ShopGear.ITEMS[id]
		var row := S.plate(panel,Rect2(14+248*(i%columns),83+50*floori(float(i)/columns),244,47),"indigo")
		S.tex(row,Rect2(5,7,32,32),game.hud.panels.item_icon(id))
		S.label(row,Rect2(41,2,125,22),gear.name,12 if gear.name.length()>15 else 13,S.GOLD)
		var stats := "+%d %s · %s" % [gear.bonus,p.ATTRIBUTES[gear.attribute],gear.get("job","All classes")]
		if gear.has("max_hp") or gear.has("max_mp"):
			var pool := "+%d HP" % gear.max_hp if gear.has("max_hp") else "+%d MP" % gear.max_mp
			stats = "+%d %s · %s" % [gear.bonus,p.ATTRIBUTES[gear.attribute],pool]
		S.label(row,Rect2(41,23,125,19),stats,12,S.CREAM)
		var buy := S.button(row,Rect2(170,8,68,31),"%d coins" % gear.price,_buy.bind(game,id,0,merchant,back),true)
		buy.accessibility_name = "Buy %s for %d coins" % [gear.name,gear.price]
		var reason: String = p.gear_requirement(gear)
		if reason.is_empty() and p.gion_coins < gear.price: reason = "Not enough coins"
		buy.disabled = not reason.is_empty()
		var tip := "%s   ·   %s\n%s\n%s" % [gear.name,gear.slot.capitalize(),p.item_note(id),game.Vendor.base_price_label(id)]
		if p.bag_count(id): tip += "\nIn your bag   %d" % p.bag_count(id)
		var current: String = p.equipment.get(gear.slot,"")
		if current: tip += "\nWearing   %s   %s" % [p.item_name(current),p.item_note(current,true)]
		if reason: tip += "\n" + reason
		row.tooltip_text = tip
		buy.tooltip_text = tip
	if notice.is_empty(): notice = "Click a price to buy one item. Hover to compare with your gear."
	S.label(panel,Rect2(18,size.y-40,610,31),notice,14,S.INK)
	if back.is_valid(): S.button(panel,Rect2(size.x-115,size.y-40,100,31),"Back",back)

static func _buy(game,item: String,page: int,merchant: String,back: Callable) -> void:
	if purchase(game.profile,game.world.area,item,merchant):
		var receipt := "Bought %s × %d."%[game.profile.item_name(item),bundle_size(item)]
		game._changed(receipt)
		open(game,"%s     •     In your bag  %d"%[receipt,game.profile.bag_count(item)],page,merchant,back)
	else: open(game,game.profile.error_message,page,merchant,back)
