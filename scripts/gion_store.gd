extends RefCounted
## The same stock list governs which offers appear and which purchases pass.
const S = preload("res://scripts/skin.gd")
const Work = preload("res://scripts/work_skills.gd")
const Buffs = preload("res://scripts/foe_buffs.gd")
const ShopGear = preload("res://scripts/gion_equipment.gd")
const PetStats = preload("res://scripts/pet_stats.gd")
const CustomItems = preload("res://scripts/custom_items.gd")
const CustomNPCs = preload("res://scripts/custom_npcs.gd")
const PAGE_SIZE := 12
const SUPPLIES := {
	"gion_03":["Sheep Skin"],
	"gion_04":["Sheep Wool"],
	"gion_09":["stone","capsule_2","capsule_3"]
}

static func price(p,item: String) -> int:
	if Work.is_work_tool(item): return Work.TOOL_PRICE
	if item in Buffs.ITEMS: return Buffs.bundle_price(item)
	if item in ShopGear.ITEMS: return ShopGear.ITEMS[item].price
	if item in PetStats.ACCESSORIES: return PetStats.ACCESSORIES[item].price
	if item in p.CAPSULE_PRICES: return p.CAPSULE_PRICES[item]
	if item in ["Sheep Skin","Sheep Wool"]: return 2*Work.price(item)
	var row: Dictionary = CustomItems.items.get(item,{})
	return 0 if row.is_empty() or row.get("archived",false) else int(row.price)

static func stock(merchant: String) -> Array:
	if merchant=="trainer": return PetStats.ACCESSORIES.keys()
	if merchant.is_empty(): merchant="gion_09"
	var goods: Array = SUPPLIES.get(merchant,[]).duplicate()
	for trade in Work.lessons(merchant):
		for tool in Work.supplies(trade):
			if tool not in goods: goods.append(tool)
	goods.append_array(ShopGear.STOCK.get(merchant,[]))
	for id in CustomNPCs.npcs.get(merchant,{}).get("shop",[]):
		if id in CustomItems.items and not CustomItems.items[id].get("archived",false):
			goods.append(id)
	return goods

static func bundle_size(item: String) -> int:
	return Buffs.ITEMS[item].uses if item in Buffs.ITEMS else 1

static func purchase(p,area,item: String,merchant := "") -> bool:
	var key := "gion_09" if merchant.is_empty() else merchant
	if area.id!=p.area or key not in area.points or p.spot.distance_to(area.points[key].landing)>15:
		return p._reject("Visit the merchant to buy an item.")
	if key.begins_with("gion_") and p.area!=key:
		return p._reject("Visit the merchant inside the shop.")
	if item not in stock(key):
		return p._reject("That merchant does not sell this item.")
	if Work.is_work_tool(item):
		for trade in Work.lessons(key):
			if item in Work.supplies(trade): return p.buy_tool(area,trade,item)
		return p._reject("Unknown tool.")
	if item in ShopGear.ITEMS:
		var requirement: String = p.gear_requirement(ShopGear.ITEMS[item])
		if requirement: return p._reject(requirement + ".")
	var total:=price(p,item)
	if total<=0: return p._reject("That item is unavailable.")
	if p.gion_coins<total: return p._reject("Not enough coins.")
	if p.bag_count(item)>=Work.MAX_ITEM_COUNT: return p._reject("Your bag is full.")
	var old: Dictionary=p._snapshot()
	if p.add_stack(item)!=1: return p._reject("Your bag is full.")
	p.gion_coins-=total
	return p._commit(old)

static func open(game,notice:="",page:=0,merchant:="gion_09",back:=Callable()) -> void:
	game._open_modal()
	var p=game.profile
	var goods := stock(merchant)
	var pages := maxi(1,ceili(goods.size()/float(PAGE_SIZE)))
	page=clampi(page,0,pages-1)
	var columns := 1 if goods.size()<=6 else 2
	var rows := mini(6,ceili(float(goods.size())/columns))
	var extent:=Vector2(20+310*columns,105+rows*50)
	var panel:=S.plate(game.modal,Rect2(((game.modal.size-extent)*.5).round(),extent),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.set_meta("layout_key","shop")
	S.titlebar(panel,game.world.area.points[merchant].title+"   ·   Shop",game.close_modal)
	if pages>1:
		S.button(panel,Rect2(12,31,80,25),"Previous",open.bind(game,"",page-1,merchant,back)).disabled=page==0
		S.label(panel,Rect2(93,31,60,25),"%d / %d"%[page+1,pages],13,S.INK,true)
		S.button(panel,Rect2(154,31,66,25),"Next",open.bind(game,"",page+1,merchant,back)).disabled=page+1==pages
	else:
		S.label(panel,Rect2(18,31,148,25),"Choose an item",13,S.INK,false,true)
	var wallet:=S.label(panel,Rect2(extent.x-153,31,135,25),"%d coins"%p.gion_coins,14,S.INK,false,true)
	wallet.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in mini(PAGE_SIZE,goods.size()-page*PAGE_SIZE):
		var id: String=goods[page*PAGE_SIZE+i]
		var row:=S.plate(panel,Rect2(12+310*(i%columns),61+50*floori(float(i)/columns),306,47),"slot")
		var cost:=price(p,id)
		var label: String=p.item_name(id)
		var detail: String="In bag   %d"%p.bag_count(id)
		var reason := ""
		var tip: String=label+"\n"+p.item_note(id)
		if id in ShopGear.ITEMS:
			var gear: Dictionary=ShopGear.ITEMS[id]
			detail="Lv. %d   ·   %s   ·   +%d %s"%[gear.equip_level,gear.get("job","All"),gear.bonus,p.ATTRIBUTES[gear.attribute]]
			reason=p.gear_requirement(gear)
			var current: String=p.equipment.get(gear.slot,"")
			if current: tip+="\nWearing   %s   %s"%[p.item_name(current),p.item_note(current,true)]
		elif Work.is_work_tool(id):
			detail="%d uses"%Work.DURABILITY
			if p.bag_count(id):
				detail="Owned   ·   %d uses left"%p.durability(id)
				reason="Already owned"
		elif id in p.CAPSULES:
			detail="Pet Lv. 1–%d"%p.CAPSULES[id]
		elif id in PetStats.ACCESSORIES:
			var accessory: Dictionary=PetStats.ACCESSORIES[id]
			detail="Pet Lv. %d   ·   +%d %s"%[accessory.level,accessory.bonus,p.ATTRIBUTES[accessory.attribute]]
			tip+="\nDrag from Inventory to your pet’s Accessories slot."
		elif id in CustomItems.items: tip+="\n"+CustomItems.items[id].description
		if reason.is_empty() and p.gion_coins<cost: reason="Not enough coins"
		S.tex(row,Rect2(6,5,37,37),game.hud.panels.item_icon(id))
		var title:=S.label(row,Rect2(49,3,155,22),"",13,S.GOLD,false,true)
		title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		title.text=label
		S.label(row,Rect2(49,23,155,19),detail,11,S.CREAM)
		var buy:=S.button(row,Rect2(208,8,92,31),"%d coins"%cost,_buy.bind(game,id,page,merchant,back),true)
		buy.name="Buy_"+id
		buy.accessibility_name=id if Work.is_work_tool(id) else "Buy %s for %d coins"%[label,cost]
		buy.disabled=not reason.is_empty()
		if reason: tip+="\n"+reason
		buy.tooltip_text=tip
		row.tooltip_text=tip
	var message:=S.label(panel,Rect2(14,extent.y-38,extent.x-119,32),"",12,S.INK)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message.text=notice
	if back.is_valid(): S.button(panel,Rect2(extent.x-98,extent.y-36,83,27),"Back",back)

static func _buy(game,item: String,page: int,merchant: String,back: Callable) -> void:
	if purchase(game.profile,game.world.area,item,merchant):
		var receipt := "Bought %s."%game.profile.item_name(item)
		game._changed(receipt)
		game.hud.panels.refresh_inventory()
		open(game,receipt,page,merchant,back)
	else: open(game,game.profile.error_message,page,merchant,back)
