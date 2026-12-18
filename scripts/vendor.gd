extends Panel
## One row per physical slot. A sale never includes worn equipment or other
## copies in different slots, and the player can review the price first.
signal closed
signal sold(message: String)
const Data = preload("res://scripts/profile.gd")
const Areas = preload("res://scripts/areas.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const Site = preload("res://scripts/work_site.gd")
const WINDOW := Vector2(586,405)
const ROWS := 6
const INK := Color("#50371f")
const STORES := {"mark":"gion","market":"village","gion_09":"gion_09"}
var _profile: Data
var _area: Areas
var _npc: String
var _icon: Callable
var _wallet: Label
var _message: Label
var _list: Control
var _card: Panel
var _search: LineEdit
var _selected := ""
var _page := 0

static func in_range(p: Data, area: Areas, npc: String) -> bool:
	return STORES.get(npc) == p.area and p.area == area.id and area.points.has(npc) \
		and p.spot.distance_to(area.points[npc].landing) <= 15

static func is_bound(key: String) -> bool:
	var id := Data.base_id(key)
	return id == "egg" or id in Data.Quiz.ITEMS or id in Data.CLASS_OUTFITS or id in Data.GEAR_ITEMS

static func price(key: String) -> int:
	var id := Data.base_id(Data.bag_key(key))
	if id == "herb": return Data.CustomItems.resale(Data.HERB_PRICE)
	if id in Data.CAPSULE_PRICES: return Data.CustomItems.resale(Data.CAPSULE_PRICES[id])
	if id in Data.Buffs.ITEMS:
		var unit := int(Data.Buffs.bundle_price(id) / float(Data.Buffs.ITEMS[id].uses))
		return Data.CustomItems.resale(unit)
	if is_bound(id): return 1 if id == "egg" else 5
	if id in Data.ShopGear.ITEMS: return Data.CustomItems.resale(Data.ShopGear.ITEMS[id].price)
	if id in Data.CustomItems.items: return Data.CustomItems.resale(Data.CustomItems.items[id].price)
	if id in Data.Loot.GEAR: return Data.Loot.VENDOR_PRICE[Data.Loot.GEAR[id].rarity]
	return mini(Data.CustomItems.MAX_RESALE,Data.Work.price(id))

static func base_price_label(key: String) -> String:
	return "Base price  " + _coins(price(key))

static func sellable_count(p: Data, key: String) -> int:
	var id := Data.base_id(Data.bag_key(key))
	if id in Data.HEALER_RESERVE:
		var surplus := maxi(0,p.bag_count(id) - Data.HEALER_RESERVE[id])
		return mini(p.stack_count(key),surplus)
	return p.stack_count(key) if id in p.stacks else 0

static func _offer(p: Data, npc: String, key: String) -> int:
	if npc == "market" and Data.base_id(key) == "herb": return p.herb_price(false)
	return price(key)

# Mark supplies the town workshops. A full local material consignment
# earns fame as well as the usual price. Imports never earn fame.
static func fame(npc:String,key:String,count:int) -> int:
	if npc!="mark" or count<20: return 0
	var item:=Data.base_id(key)
	for resources in Data.Work.RESOURCE_SITES.values():
		if item in resources:
			var where:=Data.Work.find_item(item)
			var tier := int(Data.Work.RECIPES[where[0]][where[1]][1])
			return floori(count/20.0)*(3+floori(tier/2.0))
	return 0

static func _coins(value: int) -> String:
	return "1 coin" if value == 1 else "%d coins" % value

static func sell(p: Data, area: Areas, npc: String, key: String, count: int) -> bool:
	if not in_range(p,area,npc): return p._reject("Visit the vendor to sell items.")
	key=Data.bag_key(key)
	var value := _offer(p,npc,key)
	if value <= 0 or count <= 0 or count > sellable_count(p,key):
		return p._reject("That quantity is unavailable.")
	var before := p._snapshot()
	p._take_stack(key,count)
	p.gion_coins += count * value
	p.reputation += fame(npc,key,count)
	return p._commit(before)

func setup(p: Data, area: Areas, npc: String, icon: Callable) -> void:
	_profile = p
	_area = area
	_npc = npc
	_icon = icon
	name = "Vendor"
	add_theme_stylebox_override("panel",S.frame("indigo"))
	S.tex(self,Rect2(14,10,37,37),S.texture("bag"))
	var merchant: String = Areas.NPCS[npc][0] if npc in Areas.NPCS else area.points[npc].title
	S.label(self,Rect2(58,8,304,40),merchant + "  ·  Sell items",21,S.GOLD,false,true)
	S.tex(self,Rect2(374,16,24,24),S.texture("money"))
	_wallet = S.label(self,Rect2(404,11,131,34),"",15,S.GOLD)
	var close := S.button(self,Rect2(545,13,27,28),"×",closed.emit)
	close.accessibility_name = "Close vendor"
	close.add_theme_stylebox_override("normal",S.frame("ruby"))
	_search = Art.field(self,Rect2(15,56,285,29),"Find goods in inventory…",64)
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_text): _goto(0))
	_search.text_submitted.connect(func(_text): _search.release_focus())
	_list = Control.new()
	S.place(self,_list,Rect2(15,92,285,262))
	_card = S.plate(self,Rect2(311,56,260,298),"paper")
	_message = S.label(self,Rect2(17,358,552,34),"Choose an item to check its price. Equipped items stay with you.",13,S.PALE,true)
	_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_refresh()

func _goto(page: int) -> void:
	_page = page
	_selected = ""
	_refresh()

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _draw_item(parent: Control, bounds: Rect2, key: String) -> void:
	var id := Data.base_id(key)
	var recipe := Data.Work.find_item(id)
	if not recipe.is_empty() and recipe[0] in Data.Work.GROUPS.Gathering and Data.Loot.sources(id).is_empty():
		parent.draw.connect(Site.badge.bind(parent,bounds.get_center(),recipe[0],bounds.size.x/50.0))
	else:
		S.tex(parent,bounds,_icon.call(id))

func _refresh() -> void:
	_clear(_list)
	_wallet.text = _coins(_profile.gion_coins)
	var items: Array[String] = []
	var query := _search.text.strip_edges()
	for key in _profile.bag_slots:
		if sellable_count(_profile,key) == 0: continue
		if query.is_empty() or _profile.item_name(key).containsn(query): items.append(key)
	items.sort_custom(func(a,b): return _profile.bag_slots[a] < _profile.bag_slots[b])
	var pages := maxi(1,ceili(items.size()/float(ROWS)))
	_page = clampi(_page,0,pages-1)
	var visible_items := items.slice(_page*ROWS,(_page+1)*ROWS)
	if _selected not in visible_items: _selected = "" if visible_items.is_empty() else visible_items[0]
	if items.is_empty():
		var empty := "No matching items" if query != "" else "No goods to sell"
		S.label(_list,Rect2(0,83,285,34),empty,15,S.GOLD,true,true)
	for i in visible_items.size():
		var key: String = visible_items[i]
		var row := _tab_row(key,i)
		_draw_item(row,Rect2(6,3,30,30),key)
	var back := S.button(_list,Rect2(0,234,40,27),"‹",_goto.bind(_page-1))
	back.accessibility_name = "Previous vendor page"
	back.disabled = _page == 0
	var next := S.button(_list,Rect2(245,234,40,27),"›",_goto.bind(_page+1))
	next.accessibility_name = "Next vendor page"
	next.disabled = _page+1 == pages
	S.label(_list,Rect2(42,234,201,27),"%d  /  %d" % [_page+1,pages],13,S.PALE,true)
	_details()

func _tab_row(key: String, index: int) -> Button:
	var row := S.button(_list,Rect2(0,index*38,285,36),"",_select.bind(key))
	var id := Data.base_id(key)
	var item := _profile.item_name(key)
	var count := sellable_count(_profile,key)
	row.accessibility_name = "%s × %d" % [item,count]
	row.tooltip_text = "%s  ·  Slot %d\n%s" % [item,_profile.bag_slots[key]+1,base_price_label(key)]
	if key == _selected: row.add_theme_stylebox_override("normal",S.frame("jade"))
	var tint := Data.Loot.color(Data.Loot.GEAR[id].rarity) if id in Data.Loot.GEAR else S.CREAM
	var title := S.label(row,Rect2(43,0,192,36),item,13,tint)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if Data.stack_limit(key) > 1: S.label(row,Rect2(236,0,43,36),"× %d"%count,12,S.GOLD,true)
	return row

func _select(key: String) -> void:
	_selected = key
	_refresh()

func _details(pending := 0) -> void:
	_clear(_card)
	if _selected.is_empty():
		S.tex(_card,Rect2(93,49,74,74),S.texture("bag"))
		var note := S.label(_card,Rect2(20,128,220,105),"I buy materials, crafted goods, accessories and spare supplies.",15,INK,true)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var count := sellable_count(_profile,_selected)
	var amount := _offer(_profile,_npc,_selected)
	var tile := S.plate(_card,Rect2(95,15,70,70),"inset")
	_draw_item(tile,Rect2(6,6,58,58),_selected)
	var title := S.label(_card,Rect2(9,90,242,47),"",15,INK,true,true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = _profile.item_name(_selected)
	if title.get_minimum_size().y > 47: title.add_theme_font_size_override("font_size",12)
	var detail := "Slot %d  ·  %s" % [_profile.bag_slots[_selected]+1,base_price_label(_selected)]
	S.label(_card,Rect2(8,137,244,24),detail,13,INK,true)
	if pending > 0:
		var bonus:=fame(_npc,_selected,pending)
		var quote:=_coins(amount*pending)+(" + %d fame"%bonus if bonus else "")
		S.label(_card,Rect2(8,165,244,46),"Sell %d for %s?" % [pending,quote],13,INK,true,true)
		# Confirmation stays clear of both initial sale buttons.
		S.button(_card,Rect2(13,216,234,32),"Cancel",_details)
		S.button(_card,Rect2(13,254,234,32),"Confirm sale",_sell.bind(_selected,pending),true)
	else:
		S.button(_card,Rect2(13,169,234,33),"Sell one",_details.bind(1),true)
		if count > 1:
			var action := "Sell stack" if count == _profile.stack_count(_selected) else "Sell surplus"
			S.button(_card,Rect2(13,208,234,33),"%s  ·  %d" % [action,count],_details.bind(count))
		var hint := "Review the total before selling."
		if amount != price(_selected): hint = "Bargaining  ·  %s each" % _coins(amount)
		elif count < _profile.stack_count(_selected): hint = "The healer’s supplies stay with you."
		elif fame(_npc,_selected,20): hint = "Sell 20 for fame here."
		S.label(_card,Rect2(5,252,250,30),hint,12,INK,true)

func _sell(key: String, count: int) -> void:
	var caption := _profile.item_name(key)
	var entire_slot := _profile.stack_count(key) == count
	var balance := _profile.gion_coins
	if not sell(_profile,_area,_npc,key,count):
		_message.text = _profile.error_message
	else:
		_message.text = "Sold %d × %s for %s." % [count,caption,_coins(_profile.gion_coins-balance)]
		var bonus:=fame(_npc,key,count)
		if bonus: _message.text+="  +%d fame"%bonus
		sold.emit(_message.text)
		if entire_slot: _selected = ""
	_refresh()
