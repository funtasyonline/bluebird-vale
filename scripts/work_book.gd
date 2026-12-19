extends Panel
## Learned trades stay on the left. The list of results and its recipe travel
## with the title bar, and collapse together when switching category.
signal closed
signal walk(skill: String, index: int)
signal start(skill: String, index: int)

const Work = preload("res://scripts/work_skills.gd")
const Gion = preload("res://scripts/gion.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const WINDOW := Vector2(252,448)
const SPAN := 524
const PAGE := 4
const LOW := Color("#ffb899")
var expanded := false
var profile
var area
var skill: String
var index: int
var group: String
var lessons := []
var directory := false
var results := []
var history := []
var item_icon: Callable
var body := Control.new()
var extent := WINDOW

func setup(traveler, field, preferred := "", recipe := 0) -> void:
	profile = traveler
	area = field
	size = WINDOW
	add_theme_stylebox_override("panel",S.bevel("azure"))
	S.titlebar(self,"Work Skills",closed.emit)
	S.place(self,body,Rect2(Vector2.ZERO,WINDOW))
	body.mouse_filter = MOUSE_FILTER_IGNORE
	var learned: Array = profile.work_xp.keys().filter(Work.local_trade)
	if learned.is_empty():
		directory = true
		_render()
		return
	# Select a nearby trade without showing it twice or exposing a separate tab.
	if area.id in Work.REGIONAL_SITES:
		for site in Work.REGIONAL_SITES[area.id]:
			var origin:=Work.find_item(Work.REGIONAL_SITES[area.id][site][0])
			if origin[0] in learned and origin[0] not in lessons and Work.at_station(profile,area,origin[0],origin[1]):
				lessons.append(origin[0])
	else:
		for id in learned:
			if Work.at_station(profile,area,id): lessons.append(id)
	var requested := preferred in learned
	if not requested:
		preferred = learned[0] if lessons.is_empty() else lessons[0]
		recipe = -1
	_select(preferred,recipe,requested or preferred in lessons)

func _contain() -> void:
	if is_inside_tree():
		S.fit_window(self,true)

func _select(id: String, recipe := -1, open_items := true) -> void:
	expanded = open_items
	skill = id
	results.clear()
	if area.id in Work.REGIONAL_SITES:
		# The first local recipe can require an advanced level. Show its
		# requirement instead of silently falling back to a Gion product.
		var nearby:=-1
		for items in Work.REGIONAL_SITES[area.id].values():
			for item in items:
				var source:=Work.find_item(item)
				if source[0]!=id or source in results: continue
				results.append(source)
				if nearby<0 and Work.at_station(profile,area,id,source[1]): nearby=source[1]
		index=recipe if [id,recipe] in results else nearby
		if index<0 and results: index=results[0][1]
	else:
		for i in Work.RECIPES[skill].size():
			if Work.available(profile,skill,i): results.append([skill,i])
		index = recipe if Work.available(profile,id,recipe) else 0
	for category in Work.GROUPS:
		if skill in Work.GROUPS[category]: group = category
	_render()

func _choose(at: int) -> void:
	index = results[at][1]
	_render()

func _ingredient(item: String) -> void:
	var origin := Work.find_item(item)
	if origin.is_empty() or not Work.available(profile,origin[0],origin[1]): return
	history.append([skill,index])
	_select(origin[0],origin[1])

func _back() -> void:
	var previous: Array = history.pop_back()
	_select(previous[0],previous[1])

func _render() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if directory:
		size.y = 110
		var frame:=S.plate(body,Rect2(9,34,234,66),"inset")
		S.label(frame,Rect2(2,13,230,40),"NO WORK SKILLS LEARNED",13,S.GOLD,true,true)
	else:
		var ids := _tabs()
		var list_height := _trades(ids)
		size.y = 104 + list_height
	extent = size
	if expanded and not results.is_empty():
		var height := _products()
		extent = Vector2(SPAN,maxf(size.y,height+5+_details(height+5)))
	elif expanded and area.id in Work.REGIONAL_SITES:
		var unavailable:=S.plate(body,Rect2(258,0,264,48),"azure")
		S.label(unavailable,Rect2(8,10,248,28),"No local work site",14,S.CREAM,true)
		extent.x=SPAN
	set_meta("drag_width",extent.x)
	set_meta("drag_height",extent.y)
	_contain()

func _tabs() -> Array:
	var selected := []
	var i := 0
	for category in Work.GROUPS:
		var ids: Array = Work.GROUPS[category].filter(func(id): return id in profile.work_xp and Work.local_trade(id))
		if category==group: selected=ids
		var rect := Rect2(9+119*(i%2),32+30*floori(i/2.),115,27)
		var tab := S.button(body,rect,category,_select.bind(ids.front() if ids else skill,0,false),category==group)
		tab.disabled = ids.is_empty()
		i += 1
	return selected

func _trades(ids: Array) -> int:
	var step := mini(40, floori(315./ids.size()))
	var height := 29+step*ids.size()
	var list := S.plate(body,Rect2(9,95,234,height),"inset")
	S.label(list,Rect2(12,1,142,23),"Skill",14,S.GOLD,false,true)
	S.label(list,Rect2(188,1,37,23),"Lv.",12,S.PALE,true)
	for i in ids.size():
		var id: String=ids[i]
		var selected: bool=expanded and id==skill
		var b := S.button(list,Rect2(5,25+i*step,224,step-3),"",_select.bind(id))
		b.add_theme_stylebox_override("normal",S.bevel("jade" if selected else "slot"))
		b.accessibility_name = Work.NAMES[id]
		b.tooltip_text = _place(id)
		if item_icon.is_valid(): S.tex(b,Rect2(5,2,30,b.size.y-4),item_icon.call(Work.TOOLS[id]))
		_line(b,Rect2(39,0,143,b.size.y),Work.NAMES[id],S.CREAM)
		S.label(b,Rect2(184,0,34,b.size.y),str(Work.level(profile,id)),13,S.GOLD,true)
	return height

func _products() -> int:
	var current := results.find([skill,index])
	var page := floori(current / float(PAGE))
	var start_at := page*PAGE
	var end_at := mini(results.size(),start_at+PAGE)
	var height := 38+34*(end_at-start_at)
	var list := S.plate(body,Rect2(258,0,264,height),"azure")
	list.name = "AvailableMaterials"
	S.label(list,Rect2(13,4,161,24),"Items",15,S.GOLD,false,true)
	if results.size()>PAGE:
		var prev := S.button(list,Rect2(190,4,29,23),"‹",_choose.bind(start_at-PAGE))
		prev.accessibility_name = "Previous recipes"
		prev.disabled = start_at==0
		var next := S.button(list,Rect2(223,4,29,23),"›",_choose.bind(end_at))
		next.accessibility_name = "Next recipes"
		next.disabled = end_at==results.size()
	for i in range(start_at,end_at):
		var row: Array = Work.RECIPES[skill][results[i][1]]
		var b := S.button(list,Rect2(10,30+(i-start_at)*34,244,31),"",_choose.bind(i))
		b.add_theme_stylebox_override("normal",S.bevel("jade" if i==current else "slot"))
		b.accessibility_name = row[0]
		b.tooltip_text = _item_note(row[0])
		if item_icon.is_valid(): S.tex(b,Rect2(5,1,29,29),item_icon.call(row[0]))
		if row[1]>Work.level(profile,skill):
			_line(b,Rect2(41,0,138,31),row[0],S.CREAM)
			S.label(b,Rect2(180,0,58,31),"Lv. %d"%row[1],12,LOW,true)
		else:
			_line(b,Rect2(41,0,195,31),row[0],S.CREAM)
	return height

func _line(parent: Control, rect: Rect2, caption: String, color: Color) -> void:
	var line := S.label(parent,rect,"",13,color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.text = caption
	if line.get_theme_font("font").get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>rect.size.x:
		line.add_theme_font_size_override("font_size",11)

func _place(id: String) -> String:
	if area.id in Work.REGIONAL_SITES:
		var names:=PackedStringArray()
		for key in Work.REGIONAL_SITES[area.id]:
			var point: Dictionary=area.points.get(key,{})
			if point.get("trade")!=id or point.title in names: continue
			if id==skill and index>=0 and Work.RECIPES[id][index][0] not in Work.REGIONAL_SITES[area.id][key]: continue
			names.append(point.title)
		return " · ".join(names) if names else "No local work site"
	var site:=Work.station(id,index if id==skill else 0)
	if site in Gion.WORK_TITLES: return Gion.WORK_TITLES[site]
	return Gion.PINS[site.right(2).to_int()-1][2]

func _item_note(item: String) -> String:
	if item in profile.Affixes.TABLE:
		var ranges: Dictionary = profile.Affixes.TABLE[item]
		var possible := PackedStringArray()
		for pool in ["max_hp","max_mp"]:
			if ranges.has(pool):
				var span: Array = ranges[pool]
				possible.append("%d–%d %s" % [span[0],span[1],pool.right(2).to_upper()])
		return "May add " + ", ".join(possible)
	return profile.item_note(item)

func _details(top: int) -> int:
	var row: Array = Work.RECIPES[skill][index]
	var level := Work.level(profile,skill)
	var xp: int = profile.work_xp.get(skill,0) % Work.XP_PER_LEVEL
	var here := Work.at_station(profile,area,skill,index)
	var reason := Work.work_error(profile,area,skill,index) if here else ""
	if profile.area in Work.REGIONAL_SITES:
		if level<row[1]: reason="Requires %s Lv. %d"%[Work.NAMES[skill],row[1]]
	elif profile.area!="gion" and profile.area not in profile.Rooms.ROOMS: reason = "Visit Gion to begin work."
	# Only crafting requires a materials section. Size the panel to its actual
	# contents so a single gather action does not leave a blank recipe area.
	var y := 68
	var material_count: int = row[2].size()
	var height := y+43+(26+32*material_count if material_count else 0)+(23 if reason else 0)
	var panel := S.plate(body,Rect2(258,top,264,height),"azure")
	var icon: Texture2D = item_icon.call(row[0]) if item_icon.is_valid() else Art.texture("work")
	S.tex(panel,Rect2(12,11,44,44),icon)
	var title := S.label(panel,Rect2(64,5,190,22),Work.NAMES[skill],14,S.GOLD,false,true)
	if title.get_minimum_size().x > 190: title.add_theme_font_size_override("font_size",12)
	var progress := "%d / %d XP" % [xp,Work.XP_PER_LEVEL] if level<Work.MAX_LEVEL else "Mastered"
	S.label(panel,Rect2(64,26,68,18),"Lv. %d" % level,12,S.CREAM)
	var xp_text:=S.label(panel,Rect2(134,26,113,18),progress,12,S.PALE)
	xp_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var meter := Art.meter(panel,Rect2(64,48,183,8),"green")
	meter.ratio = float(xp)/Work.XP_PER_LEVEL if level<Work.MAX_LEVEL else 1.0
	if material_count:
		S.label(panel,Rect2(16,y,140,20),"Materials",13,S.GOLD,false,true)
		S.label(panel,Rect2(166,y,78,20),"Have / Need",11,S.PALE,true)
		y += 22
		for input in row[2]:
			_material(panel,y,input,row[2][input])
			y += 32
		y += 4
	if reason:
		var hint := S.label(panel,Rect2(10,y,244,20),reason,12,LOW,true)
		hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		y += 23
	var action := S.button(panel,Rect2(11,y,242 if history.is_empty() else 153,32),"Start" if here else "Walk to site",
		start.emit.bind(skill,index) if here else walk.emit.bind(skill,index),true)
	action.disabled = not reason.is_empty()
	action.tooltip_text = reason if reason else (_place(skill) if not here else "")
	if not history.is_empty():
		S.button(panel,Rect2(169,y,84,32),"‹ Back",_back)
	return height

func _material(panel: Panel, y: int, item: String, need: int) -> void:
	var have: int = profile.bag_count(item)
	var b := S.button(panel,Rect2(11,y,242,29),"",_ingredient.bind(item))
	b.accessibility_name = "Find " + item
	var source := Work.find_item(item)
	var distant: bool = not source.is_empty() and not Work.local_recipe(source[0],source[1])
	b.disabled = source.is_empty() or not Work.available(profile,source[0],source[1])
	b.tooltip_text = "Find %s  ·  %s" % [item,Work.source(item)]
	if b.disabled: b.tooltip_text = "Gather this material elsewhere." if distant else "Learn the required trade and reach the recipe level."
	if item_icon.is_valid(): S.tex(b,Rect2(4,1,27,27),item_icon.call(item))
	_line(b,Rect2(35,0,124,29),item,S.CREAM)
	S.label(b,Rect2(158,0,76,29),"%d / %d" % [have,need],11,LOW if have<need else S.GOLD,true)
