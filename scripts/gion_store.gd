extends RefCounted
## The Gion caravan sells imported bundles and all active custom items.
## Individual merchants sell only their assigned custom inventory.
const S = preload("res://scripts/skin.gd")
const CustomItems = preload("res://scripts/custom_items.gd")
const CustomNPCs = preload("res://scripts/custom_npcs.gd")
const PAGE_SIZE := 12
const STOCK := {
	"Honey":1, "Shell Herb":5, "Mutton":5, "Copper Ore":5, "Bamboo Shoot":5, "Deer Meat":3,
	"Cotton":5, "Grape":5, "Wheat":5, "Vinegar":2, "Iron Ore":5, "Hunter's Delight":1
}

static func price(p,item: String) -> int:
	if item in p.CAPSULE_PRICES: return p.CAPSULE_PRICES[item]
	if item in STOCK: return 2 * STOCK[item] * p.Work.price(item)
	var row: Dictionary = CustomItems.items.get(item,{})
	return 0 if row.is_empty() or row.get("archived",false) else int(row.price)

static func stock(merchant: String) -> Array:
	var goods := STOCK.keys() + ["stone","capsule_2","capsule_3"] if merchant.is_empty() else []
	var custom: Array = CustomItems.items.keys() if merchant.is_empty() else CustomNPCs.npcs.get(merchant,{}).get("shop",[])
	for id in custom:
		if id in CustomItems.items and not CustomItems.items[id].get("archived",false):
			goods.append(id)
	return goods

static func purchase(p,area,item: String,merchant := "") -> bool:
	var key := "gion_09" if merchant.is_empty() else merchant
	if area.id!=p.area or key not in area.points or p.spot.distance_to(area.points[key].landing)>15:
		return p._reject("Visit the merchant to buy an item.")
	if merchant.is_empty():
		if p.area!="gion_09": return false
	elif item not in stock(merchant):
		return p._reject("That merchant does not sell this item.")
	var total:=price(p,item)
	if total<=0: return p._reject("That item is unavailable.")
	if p.gion_coins<total: return p._reject("Not enough coins.")
	var count: int = STOCK.get(item,1)
	if p.bag_count(item)+count>p.Work.MAX_ITEM_COUNT: return p._reject("Make space for this bundle.")
	var old: Dictionary=p._snapshot()
	if p.add_stack(item,count)!=count: return false
	p.gion_coins-=total
	return p._commit(old)

static func open(game,notice:="",page:=0,merchant:="",back:=Callable()) -> void:
	game._open_modal()
	var p=game.profile
	var goods := stock(merchant)
	var pages := maxi(1,ceili(goods.size() / float(PAGE_SIZE)))
	page = clampi(page,0,pages-1)
	var panel:=S.plate(game.modal,Rect2(((game.modal.size-Vector2(610,386))*.5).round(),Vector2(610,386)),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var title := "Gion Store   ·   Caravan goods"
	if merchant: title = "%s   ·   Shop" % CustomNPCs.npcs[merchant].name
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
		if item in p.CAPSULES:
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
		buy.disabled=p.gion_coins<price(p,item)
		buy.tooltip_text=tooltip
	var footer := Rect2(16,337,580,33)
	if back.is_valid():
		footer.size.x -= 110
		S.button(panel,Rect2(495,338,100,31),"Back",back)
	if notice.is_empty():
		notice = "Hover for details. Click a price to buy one." if merchant else "Hover for the base price per item. Click a price to buy the listed quantity."
	var status := S.label(panel,footer,"",14,S.INK,true)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.text = notice

static func _buy(game,item: String,page: int,merchant: String,back: Callable) -> void:
	if purchase(game.profile,game.world.area,item,merchant):
		var receipt := "Bought %s × %d."%[game.profile.item_name(item),STOCK.get(item,1)]
		game._changed(receipt)
		open(game,"%s     •     In your bag  %d"%[receipt,game.profile.bag_count(item)],page,merchant,back)
	else: open(game,game.profile.error_message,page,merchant,back)
