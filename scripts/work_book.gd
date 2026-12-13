extends Panel
## Browse anywhere, walk to a station from inside Gion, then confirm there.
signal closed
signal walk(skill: String, index: int)
signal start(skill: String, index: int)
signal pouch

const Work = preload("res://scripts/work_skills.gd")
const Gion = preload("res://scripts/gion.gd")
const Site = preload("res://scripts/work_site.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const WINDOW := Vector2(736,422)
const PAGE := 10
const MINT := Color("#93efd0")
const LOW := Color("#ffb899")
var profile
var area
var skill: String
var index: int
var group: String
var nearby := []
var results := []
var history := []
var item_icon: Callable
var search: LineEdit
var body := Control.new()

func setup(traveler, field, preferred := "", recipe := 0) -> void:
	profile = traveler
	area = field
	add_theme_stylebox_override("panel",S.frame("azure"))
	S.titlebar(self,"Work Skills",closed.emit,false)
	search = Art.field(self,Rect2(472,32,254,28),"Search all items…",48)
	search.clear_button_enabled = true
	search.accessibility_name = "Search all work items"
	search.text_changed.connect(_search)
	search.text_submitted.connect(func(_query): search.release_focus())
	S.place(self,body,Rect2(Vector2.ZERO,WINDOW))
	body.mouse_filter = MOUSE_FILTER_IGNORE
	for id in Work.RECIPES:
		if Work.at_station(profile,area,id): nearby.append(id)
	if preferred.is_empty(): preferred = "farming" if nearby.is_empty() else nearby[0]
	_select(preferred,recipe,preferred in nearby and nearby.size()>1)

func _select(id: String, recipe := 0, local := false) -> void:
	skill = id
	index = recipe
	search.text = ""
	results.clear()
	for i in Work.RECIPES[skill].size(): results.append([skill,i])
	for category in Work.GROUPS:
		if skill in Work.GROUPS[category]: group = category
	if local: group = "Here"
	_render()

func _search(query: String) -> void:
	query = query.strip_edges()
	if query.is_empty():
		_select(skill,index,group=="Here")
		return
	results.clear()
	for id in Work.RECIPES:
		for i in Work.RECIPES[id].size():
			if Work.RECIPES[id][i][0].containsn(query): results.append([id,i])
	if results.is_empty(): _render()
	else: _choose(0)

func _choose(at: int) -> void:
	skill = results[at][0]
	index = results[at][1]
	if not search.text.is_empty():
		for category in Work.GROUPS:
			if skill in Work.GROUPS[category]: group = category
	_render()

func _ingredient(item: String) -> void:
	history.append([skill,index])
	var origin := Work.find_item(item)
	_select(origin[0],origin[1])

func _back() -> void:
	var previous: Array = history.pop_back()
	_select(previous[0],previous[1],previous[0] in nearby and nearby.size()>1)

func _render() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var x := 10
	for category in Work.GROUPS.keys() + ["Here"]:
		var local: bool = category == "Here"
		var ids: Array = nearby if local else Work.GROUPS[category]
		var width := 68 if local else 94
		var callback := _select.bind(ids[0] if not ids.is_empty() else skill,0,local)
		var tab := S.button(body,Rect2(x,32,width-3,28),category,callback,category==group)
		tab.add_theme_font_size_override("font_size",12)
		tab.disabled = ids.is_empty()
		if local: tab.tooltip_text = "Skills available at your current location"
		x += width
	_trades()
	if results.is_empty():
		var empty := S.plate(body,Rect2(214,68,512,344),"inset")
		S.label(empty,Rect2(6,135,500,28),"No matching items",16,S.GOLD,true,true)
		S.button(empty,Rect2(182,174,148,30),"Clear search",_select.bind(skill,index))
		return
	_products()
	_details()

func _trades() -> void:
	var list := S.plate(body,Rect2(10,68,197,344),"inset")
	S.label(list,Rect2(12,2,127,25),"Skill",14,S.GOLD,false,true)
	S.label(list,Rect2(154,2,35,25),"Lv.",12,S.PALE,true)
	var y := 28
	var ids: Array = nearby if group=="Here" else Work.GROUPS[group]
	for id in ids:
		var b := S.button(list,Rect2(5,y,187,26),"",_select.bind(id,0,group=="Here"))
		b.add_theme_stylebox_override("normal",S.frame("jade" if id==skill else "slot"))
		b.accessibility_name = Work.NAMES[id]
		b.tooltip_text = "%s  ·  %s" % [Work.NAMES[id],_place(id)]
		var offset := 7
		if id in Work.GROUPS.Gathering:
			b.draw.connect(Site.badge.bind(b,Vector2(15,13),id,.41))
			offset = 31
		_line(b,Rect2(offset,0,154-offset,26),Work.NAMES[id],S.CREAM if id==skill else S.PALE)
		S.label(b,Rect2(151,0,29,26),str(Work.level(profile,id)),12,S.GOLD,true)
		y += 28
	if y < 258:
		var caption := "Select a material to find\nwhere to make or gather it."
		if skill in Work.GROUPS.Gathering: caption = "Choose an item, then walk\nto its work site in Gion."
		var cycle := "Every %d sec   ·   +%d XP" % [Work.SECONDS,Work.gain(skill)]
		if Work.level(profile,skill)==Work.MAX_LEVEL: cycle = "Maximum skill level"
		S.label(list,Rect2(4,250,189,24),cycle,13,S.GOLD,true)
		S.label(list,Rect2(4,279,189,40),caption,12,S.PALE,true)

func _products() -> void:
	var list := S.plate(body,Rect2(214,68,251,344),"inset")
	var current := results.find([skill,index])
	var page := floori(current / float(PAGE))
	var pages := ceili(results.size() / float(PAGE))
	S.label(list,Rect2(10,2,126,25),"Items   ·   %d" % results.size(),14,S.GOLD,false,true)
	var prev := S.button(list,Rect2(138,3,26,23),"‹",_choose.bind((page-1)*PAGE))
	prev.accessibility_name = "Previous recipes"
	prev.disabled = page==0
	S.label(list,Rect2(164,2,55,25),"%d / %d" % [page+1,pages],12,S.PALE,true)
	var next := S.button(list,Rect2(219,3,26,23),"›",_choose.bind((page+1)*PAGE))
	next.accessibility_name = "Next recipes"
	next.disabled = page+1==pages
	for i in range(page*PAGE,mini(results.size(),(page+1)*PAGE)):
		var pair: Array = results[i]
		var row: Array = Work.RECIPES[pair[0]][pair[1]]
		var locked: bool = row[1] > Work.level(profile,pair[0])
		var b := S.button(list,Rect2(5,30+(i%PAGE)*31,241,29),"",_choose.bind(i))
		b.add_theme_stylebox_override("normal",S.frame("jade" if i==current else "slot"))
		b.accessibility_name = row[0]
		b.tooltip_text = "%s\n%s  ·  Lv. %d" % [row[0],Work.NAMES[pair[0]],row[1]]
		S.label(b,Rect2(2,0,51,29),"Lv. %d"%row[1],11,LOW if locked else MINT,true)
		_line(b,Rect2(56,0,180,29),row[0],S.PALE if locked else S.CREAM)

func _line(parent: Control, rect: Rect2, caption: String, color: Color) -> void:
	var line := S.label(parent,rect,"",12,color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.text = caption

func _place(id: String) -> String:
	if id in Gion.WORK_TITLES: return Gion.WORK_TITLES[id]
	var number := Work.station(id).right(2).to_int()
	return "%s  ·  #%d" % [Gion.PINS[number-1][2],number]

func _details() -> void:
	var panel := S.plate(body,Rect2(472,68,254,344),"glass")
	var row: Array = Work.RECIPES[skill][index]
	var level := Work.level(profile,skill)
	var xp: int = profile.work_xp.get(skill,0) % Work.XP_PER_LEVEL
	var gathering: bool = row[2].is_empty()
	if gathering:
		panel.draw.connect(Site.badge.bind(panel,Vector2(31,31),skill,.94))
	else:
		var icon := Art.texture("work")
		if skill in Work.PATTERNS and item_icon.is_valid(): icon = item_icon.call(row[0])
		elif skill == "cooking": icon = Art.texture("eat")
		elif skill == "apothecary": icon = S.texture("herb")
		S.tex(panel,Rect2(9,8,44,44),icon)
	var title := S.label(panel,Rect2(60,4,190,22),Work.NAMES[skill],14,S.GOLD,false,true)
	if title.get_minimum_size().x > 190: title.add_theme_font_size_override("font_size",12)
	var progress := "%d / %d XP" % [xp,Work.XP_PER_LEVEL] if level<Work.MAX_LEVEL else "Mastered"
	S.label(panel,Rect2(60,25,190,18),"Lv. %d    ·    %s" % [level,progress],12,S.CREAM)
	var meter := Art.meter(panel,Rect2(60,47,181,7),"green")
	meter.ratio = float(xp)/Work.XP_PER_LEVEL if level<Work.MAX_LEVEL else 1.0
	var item := S.plate(panel,Rect2(7,62,240,160),"inset")
	var name_line := S.label(item,Rect2(5,1,230,40),"",14,S.CREAM,true,true)
	name_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_line.text = row[0]
	var note: String = profile.item_note(row[0])
	if note.is_empty(): note = "%d sec each" % Work.SECONDS
	S.label(item,Rect2(3,39,234,21),"In pouch   × %d     ·     %s" % [profile.work_items.get(row[0],0),note],12,S.PALE,true)
	if gathering:
		S.label(item,Rect2(5,65,230,20),"No materials needed",13,MINT,true)
		S.label(item,Rect2(5,91,230,53),"Work repeats until you stop.\nItems go into your work pouch.",12,S.CREAM,true)
	else:
		S.label(item,Rect2(12,60,141,20),"Materials",11,S.GOLD)
		S.label(item,Rect2(154,60,78,20),"Have / Need",11,S.GOLD,true)
		var y := 81
		for input in row[2]:
			var have: int = profile.work_items.get(input,0)
			var need: int = row[2][input]
			var b := S.button(item,Rect2(6,y,228,24),"",_ingredient.bind(input))
			b.accessibility_name = "Find " + input
			b.tooltip_text = "Find %s  ·  %s" % [input,Work.source(input)]
			_line(b,Rect2(5,0,144,24),input,S.CREAM)
			S.label(b,Rect2(148,0,78,24),"%d / %d" % [have,need],11,LOW if have<need else MINT,true)
			y += 26
	var here := skill in nearby
	var reason := Work.work_error(profile,area,skill,index)
	var label := "Gion  ·  " + _place(skill)
	S.label(panel,Rect2(5,222,244,20),label,14,S.GOLD,true,true)
	S.label(panel,Rect2(5,241,244,18),"Tool provided  ·  " + Work.tool(skill,index),12,MINT,true)
	var hint := "Stop to move again." if here else "Walk to this site to begin."
	if profile.area!="gion": hint = "Visit Gion to begin work."
	elif level < row[1]: hint = "Requires skill level %d." % row[1]
	elif here and reason!="": hint = reason
	S.label(panel,Rect2(5,258,244,18),hint,12,LOW if here and reason!="" else S.PALE,true)
	var action := S.button(panel,Rect2(9,277,236,33),"Start" if here else "Walk to site",
		start.emit.bind(skill,index) if here else walk.emit.bind(skill,index),true)
	action.disabled = profile.area!="gion" or (here and reason!="")
	if not history.is_empty():
		S.button(panel,Rect2(9,314,75,24),"‹ Back",_back)
		S.button(panel,Rect2(88,314,157,24),"Work pouch",pouch.emit)
	else:
		S.button(panel,Rect2(9,314,236,24),"Work pouch",pouch.emit)
