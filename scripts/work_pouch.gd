extends Control
## Work items stack separately from the traveler's numbered equipment slots.
signal changed(message: String)

const Data = preload("res://scripts/profile.gd")
const Work = preload("res://scripts/work_skills.gd")
const Site = preload("res://scripts/work_site.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const PER_PAGE := 8

var profile: Data
var selected := ""
var page := 0
var pending := 0
var search: LineEdit
var body := Control.new()
var _gear_icon: Callable

func setup(traveler: Data, gear_icon := Callable()) -> void:
	profile = traveler
	_gear_icon = gear_icon
	search = Art.field(self,Rect2(0,0,size.x-103,26),"Find an item…",64)
	search.clear_button_enabled = true
	search.accessibility_name = "Search work items"
	search.text_changed.connect(func(_query): _page(0))
	search.text_submitted.connect(func(_query): search.release_focus())
	S.place(self,body,Rect2(Vector2.ZERO,size))
	body.mouse_filter = MOUSE_FILTER_IGNORE
	refresh()

func _page(index: int) -> void:
	page = index
	_select("")

func _select(item: String, count := 0) -> void:
	selected = item
	pending = count
	refresh()

func _coins(value: int) -> String:
	return "1 coin" if value == 1 else "%d coins" % value

func _sell(count: int) -> void:
	pending = 0
	var amount := count * Work.price(selected)
	if profile.sell_work_item(selected,count):
		changed.emit("Sold %d × %s for %s." % [count,selected,_coins(amount)])
	else:
		changed.emit(profile.error_message)

func _use(gear: bool) -> void:
	var ok := profile.equip(selected) if gear else profile.consume_work_item(selected)
	var message := ("Equipped " if gear else "Used ") + selected + "."
	changed.emit(message if ok else profile.error_message)

func refresh() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var w := size.x
	var wallet := S.plate(body,Rect2(w-98,0,98,26),"slot")
	wallet.tooltip_text = _coins(profile.gion_coins)
	_line(wallet,Rect2(3,0,92,26),wallet.tooltip_text,S.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var items := profile.work_items.keys()
	var query := search.text.strip_edges()
	if not query.is_empty():
		items = items.filter(func(item: String): return item.containsn(query))
	if items.is_empty():
		var empty := profile.work_items.is_empty()
		var hint := S.plate(body,Rect2(0,31,w,size.y-31),"inset")
		S.tex(hint,Rect2(w*.5-26,90,52,52),Art.texture("work"))
		S.label(hint,Rect2(5,150,w-10,23),"Your pouch is empty" if empty else "No matching items",15,S.GOLD,true,true)
		S.label(hint,Rect2(5,176,w-10,22),"Press W to open Work Skills." if empty else "Try another item name.",12,S.CREAM,true)
		selected = ""
		pending = 0
		return
	items.sort()
	var pages := ceili(items.size()/float(PER_PAGE))
	# Keep a selection on screen if a new stack sorts ahead of it.
	if selected in items:
		page = floori(items.find(selected)/float(PER_PAGE))
	else:
		selected = ""
		pending = 0
		page = clampi(page,0,pages-1)
	var start := page * PER_PAGE
	for i in range(start,mini(start+PER_PAGE,items.size())):
		var item: String = items[i]
		var count: int = profile.work_items[item]
		var row := S.button(body,Rect2(0,31+(i-start)*26,w,24),"",_select.bind(item))
		row.add_theme_stylebox_override("normal",S.frame("jade" if item==selected else "slot"))
		row.accessibility_name = "%s × %d" % [item,count]
		row.tooltip_text = row.accessibility_name + "\n" + Work.source(item)
		var sources := Data.Loot.sources(item)
		if not sources.is_empty(): row.tooltip_text += "\nCommon  ·  " + sources
		var skill: String = Work.find_item(item)[0]
		if not sources.is_empty() and _gear_icon.is_valid():
			S.tex(row,Rect2(5,2,20,20),_gear_icon.call(item))
		elif skill in Work.GROUPS.Gathering:
			row.draw.connect(Site.badge.bind(row,Vector2(15,12),skill,.39))
		else:
			var icon := Art.texture("work")
			if _gear_icon.is_valid() and skill in Work.PATTERNS:
				icon = _gear_icon.call(item)
			elif skill == "cooking": icon = Art.texture("eat")
			elif skill == "apothecary": icon = S.texture("herb")
			S.tex(row,Rect2(5,2,20,20),icon)
		var number_width := 59 if count > 999 else 38
		_line(row,Rect2(30,0,w-41-number_width,24),item,S.CREAM if sources.is_empty() else Data.Loot.color("Common"))
		_line(row,Rect2(w-8-number_width,0,number_width,24),"× %d" % count,S.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var back := S.button(body,Rect2(0,240,38,24),"‹",_page.bind(page-1))
	back.accessibility_name = "Previous work items"
	back.disabled = page==0
	var next := S.button(body,Rect2(w-38,240,38,24),"›",_page.bind(page+1))
	next.accessibility_name = "Next work items"
	next.disabled = page+1==pages
	S.label(body,Rect2(40,240,w-80,24),"%d / %d" % [page+1,pages],12,S.PALE,true)
	_details(S.plate(body,Rect2(0,269,w,size.y-269),"inset"))

func _line(parent: Control, rect: Rect2, caption: String, color: Color) -> Label:
	var line := S.label(parent,rect,"",12,color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.text = caption
	return line

func _details(card: Panel) -> void:
	var w := card.size.x
	if selected.is_empty():
		S.label(card,Rect2(6,17,w-12,22),"Select an item to see its value.",12,S.CREAM,true)
		S.label(card,Rect2(6,39,w-12,22),"Recipes use items from this pouch.",12,S.PALE,true)
		return
	var price := Work.price(selected)
	var count: int = profile.work_items[selected]
	# A work cycle may add to the stack while the traveler is confirming.
	# Sell only the quantity shown, and cancel if the materials were used up.
	if pending > count: pending = 0
	card.tooltip_text = selected
	_line(card,Rect2(6,3,w-12,20),selected,S.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var left := Rect2(6,46,w*.5-9,28)
	var right := Rect2(w*.5+3,46,w*.5-9,28)
	if pending:
		S.label(card,Rect2(6,23,w-12,20),"Sell %d for %s?" % [pending,_coins(price*pending)],12,S.CREAM,true)
		# A double click on Sell all should never confirm the sale.
		S.button(card,left,"Confirm",_sell.bind(pending),true)
		S.button(card,right,"Cancel",_select.bind(selected))
		return
	var gear := not Data.gear_item(selected,profile.job).is_empty()
	var effect := Work.effect(selected)
	var usable := gear or not effect.is_empty()
	var note := Work.source(selected)
	if not Data.Loot.sources(selected).is_empty(): note = "Common · " + note
	var color := S.PALE
	if usable:
		var width := (w-24)/3.0
		var caption := "Equip" if gear else "Eat" if effect.get("food",0)>0 else "Use"
		var action := S.button(card,Rect2(6,46,width,28),caption,_use.bind(gear),true)
		note = profile.item_note(selected)
		if gear and profile.is_equipped(selected):
			note = "Equipped · " + note
			action.disabled = true
		elif gear and not profile.can_equip(selected):
			color = Color("#ffb899")
			action.disabled = true
		action.tooltip_text = note
		action.accessibility_description = note
		card.tooltip_text += "\n" + Work.source(selected) + " · " + note
		left = Rect2(12+width,46,width,28)
		right = Rect2(18+2*width,46,width,28)
	S.label(card,Rect2(6,23,w-12,20),"%s · %s each" % [note,_coins(price)],11,color,true)
	S.button(card,left,"Sell one",_sell.bind(1),not usable)
	S.button(card,right,"Sell all…",_select.bind(selected,count)).disabled = count==1
