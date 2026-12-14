extends RefCounted
## Small quantities of items normally brought in from other regions.
const S = preload("res://scripts/skin.gd")
const STOCK := {
	"Honey":1, "Shell Herb":5, "Mutton":5, "Copper Ore":5, "Bamboo Shoot":5, "Deer Meat":3,
	"Cotton":5, "Grape":5, "Wheat":5, "Vinegar":2, "Iron Ore":5, "Hunter's Delight":1
}

static func price(p,item: String) -> int:
	return 2 * STOCK[item] * p.Work.price(item)

static func purchase(p,area,item: String) -> bool:
	if p.area not in ["gion","gion_09"] or area.id!=p.area or item not in STOCK or p.spot.distance_to(area.points.gion_09.landing)>15: return false
	var total:=price(p,item)
	if total<=0 or p.gion_coins<total: return p._reject("Not enough coins.")
	if p.bag_count(item)+STOCK[item]>p.Work.MAX_ITEM_COUNT: return p._reject("Make space for this bundle.")
	var old: Dictionary=p._snapshot()
	if p.add_stack(item,STOCK[item])!=STOCK[item]: return false
	p.gion_coins-=total
	return p._commit(old)

static func open(game,notice:="") -> void:
	game._open_modal()
	var p=game.profile
	var panel:=S.plate(game.modal,Rect2(((game.modal.size-Vector2(610,386))*.5).round(),Vector2(610,386)),"paper")
	S.titlebar(panel,"Gion Store   ·   Caravan goods",game.close_modal)
	S.label(panel,Rect2(21,36,348,26),"Buy a bundle of imported supplies",15,S.INK)
	S.label(panel,Rect2(409,36,180,26),"%d coins"%p.gion_coins,16,S.INK,true)
	for i in STOCK.size():
		var item:String=STOCK.keys()[i]
		var row:=S.plate(panel,Rect2(14+295*(i/6),70+44*(i%6),287,41),"indigo")
		S.label(row,Rect2(9,0,177,40),"%s  × %d"%[item,STOCK[item]],14,S.CREAM)
		var buy:=S.button(row,Rect2(188,5,93,31),"%d coins"%price(p,item),_buy.bind(game,item),true)
		buy.disabled=p.gion_coins<price(p,item)
		buy.tooltip_text="In your bag   %d"%p.bag_count(item)
	S.label(panel,Rect2(16,337,580,33),notice if notice!="" else "Sell surplus goods to Mark at the market.",14,S.INK,true)

static func _buy(game,item: String) -> void:
	if purchase(game.profile,game.world.area,item):
		game._changed("Bought %s × %d."%[item,STOCK[item]])
		open(game,"Bought %s  × %d     •     In your bag  %d"%[item,STOCK[item],game.profile.bag_count(item)])
	else: open(game,game.profile.error_message)
