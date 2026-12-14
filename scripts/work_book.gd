extends Panel
## The book lists learned trades only. Local instructors offer lessons separately.
signal closed
signal walk(skill: String, index: int)
signal start(skill: String, index: int)
signal inventory(item: String)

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
var lessons := []
var directory := false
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
	search = Art.field(self,Rect2(462,32,150,28),"Search unlocked items",48)
	search.clear_button_enabled = true
	search.accessibility_name = "Search unlocked work items"
	search.text_changed.connect(_search)
	search.text_submitted.connect(func(_query): search.release_focus())
	S.place(self,body,Rect2(Vector2.ZERO,WINDOW))
	body.mouse_filter = MOUSE_FILTER_IGNORE
	for id in Work.RECIPES:
		if Work.can_study(profile,area,id): lessons.append(id)
		if Work.at_station(profile,area,id) and id in profile.work_xp: nearby.append(id)
	if preferred.is_empty():
		if not lessons.is_empty(): preferred=lessons[0]
		elif not nearby.is_empty(): preferred=nearby[0]
		elif not profile.work_xp.keys().filter(Work.local_trade).is_empty(): preferred=profile.work_xp.keys().filter(Work.local_trade)[0]
		else:
			_directory()
			return
	_select(preferred,recipe,preferred in lessons)

func _known(category: String) -> Array:
	if category=="Here": return lessons
	return Work.GROUPS[category].filter(func(id): return id in profile.work_xp and Work.local_trade(id))

func _directory() -> void:
	directory=true
	results.clear()
	search.text=""
	_render()

func _training_list() -> void:
	var frame:=S.plate(body,Rect2(10,68,716,344),"inset")
	S.label(frame,Rect2(14,6,680,25),"Gion teachers",16,S.GOLD,false,true)
	S.label(frame,Rect2(14,31,690,22),"Select a building to walk there. Choose a lesson when you arrive.",13,S.CREAM)
	var buildings := []
	for id in Work.NAMES:
		if not Work.local_trade(id): continue
		var key := Work.teacher(id)
		if key not in buildings: buildings.append(key)
	buildings.sort()
	var i:=0
	for building in buildings:
		var trades:=Work.lessons(building)
		var names := PackedStringArray()
		var next: String=trades[0]
		for id in trades:
			names.append(Work.NAMES[id])
			if next in profile.work_xp and id not in profile.work_xp: next=id
		var n:int=building.right(2).to_int()
		var title: String=Gion.PINS[n-1][2]
		var b:=S.button(frame,Rect2(12+(i%3)*232,62+floori(i/3.)*57,226,51),"",_visit_teacher.bind(next))
		b.disabled=(profile.area!="gion" and profile.area not in profile.Rooms.ROOMS)
		b.accessibility_name=title
		b.tooltip_text=", ".join(names)
		S.label(b,Rect2(5,2,216,23),"#%d   %s"%[n,title],14,S.GOLD,true)
		_line(b,Rect2(10,24,207,21),", ".join(names),S.PALE)
		i+=1
	if (profile.area!="gion" and profile.area not in profile.Rooms.ROOMS): S.label(frame,Rect2(15,296,420,33),"Visit Gion to learn work skills.",13,LOW)
	S.button(frame,Rect2(533,297,166,33),"Inventory",inventory.emit.bind(""))

func _visit_teacher(id: String) -> void:
	if id in lessons: _select(id,0,true)
	else: walk.emit(id,-1)

func _learn() -> void:
	if profile.study(area,skill):
		nearby.clear()
		for id in Work.NAMES:
			if id in profile.work_xp and Work.at_station(profile,area,id): nearby.append(id)
		_select(skill,0,true)
	else:
		S.label(body,Rect2(228,257,482,40),profile.error_message,12,LOW,true)

func _lesson() -> void:
	var f:=S.plate(body,Rect2(214,68,512,344),"inset")
	var number:=Work.teacher(skill).right(2).to_int()
	var local:=Work.can_study(profile,area,skill)
	S.label(f,Rect2(6,34,500,32),Gion.PINS[number-1][2],16,S.GOLD,true,true)
	S.label(f,Rect2(6,82,500,32),Work.NAMES[skill],21,S.CREAM,true,true)
	var lesson := "Free lesson"
	var can_pay := true
	if skill in Work.TUITION:
		var fee: Array=Work.TUITION[skill]
		var count: int=profile.bag_count(fee[0])
		lesson = "Bring %d × %s    ·    You have %d"%[fee[1],fee[0],count]
		can_pay = count>=fee[1]
	S.label(f,Rect2(6,126,500,25),lesson,14,MINT if can_pay else LOW,true)
	S.label(f,Rect2(6,155,500,27),"Practice at "+_place(skill)+".",13,S.CREAM,true)
	if local:
		S.button(f,Rect2(134,226,244,38),"Learn "+Work.NAMES[skill],_learn,true).disabled=not can_pay
	else:
		S.button(f,Rect2(134,226,244,38),"Walk to teacher",walk.emit.bind(skill,-1),true).disabled=(profile.area!="gion" and profile.area not in profile.Rooms.ROOMS)
	if not history.is_empty(): S.button(f,Rect2(191,277,130,28),"< Back",_back)

func _select(id: String, recipe := 0, local := false) -> void:
	directory=false
	skill = id
	index = recipe if Work.available(profile,id,recipe) else 0
	search.text = ""
	results.clear()
	for i in Work.RECIPES[skill].size():
		if Work.available(profile,skill,i): results.append([skill,i])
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
			if Work.available(profile,id,i) and Work.RECIPES[id][i][0].containsn(query): results.append([id,i])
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
	if origin.is_empty(): return
	if origin[0] in profile.work_xp and not Work.available(profile,origin[0],origin[1]):
		history.pop_back()
		return
	_select(origin[0],origin[1],origin[0] in lessons)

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
		var ids := _known(category)
		var width := 68 if local else 94
		var callback := _select.bind(ids[0] if not ids.is_empty() else skill,0,local)
		var tab := S.button(body,Rect2(x,32,width-3,28),category,callback,category==group)
		tab.add_theme_font_size_override("font_size",12)
		tab.disabled = ids.is_empty()
		if local: tab.tooltip_text = "Skills available at your current location"
		x += width
	search.visible=not directory and skill in profile.work_xp
	if not search.visible:
		S.label(body,Rect2(479,33,124,26),"Work skills",13,S.PALE)
	S.button(body,Rect2(618,32,108,28),"Teachers",_directory,directory)
	if directory:
		_training_list()
		return
	_trades()
	if skill not in profile.work_xp:
		_lesson()
		return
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
	var ids := _known(group)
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
		S.label(b,Rect2(151,0,29,26),str(Work.level(profile,id)) if id in profile.work_xp else "+",12,S.GOLD,true)
		y += 28
	if y < 258 and skill in profile.work_xp:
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
		var b := S.button(list,Rect2(5,30+(i%PAGE)*31,241,29),"",_choose.bind(i))
		b.add_theme_stylebox_override("normal",S.frame("jade" if i==current else "slot"))
		b.accessibility_name = row[0]
		b.tooltip_text = "%s\n%s  ·  Lv. %d" % [row[0],Work.NAMES[pair[0]],row[1]]
		S.label(b,Rect2(2,0,51,29),"Lv. %d"%row[1],11,MINT,true)
		_line(b,Rect2(56,0,180,29),row[0],S.CREAM)

func _line(parent: Control, rect: Rect2, caption: String, color: Color) -> void:
	var line := S.label(parent,rect,"",12,color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.text = caption

func _place(id: String) -> String:
	var site:=Work.station(id,index if id==skill else 0)
	if site in Gion.WORK_TITLES: return Gion.WORK_TITLES[site]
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
	var count: int = profile.bag_count(row[0])
	var selected: String = row[0] if count > 0 else ""
	var stock := S.label(item,Rect2(3,39,234,21),"Inventory × %d  ·  %s" % [count,note],12,S.PALE,true)
	if stock.get_minimum_size().x > 234: stock.add_theme_font_size_override("font_size",10)
	if gathering:
		S.label(item,Rect2(5,65,230,20),"No materials needed",13,MINT,true)
		S.label(item,Rect2(5,91,230,53),"Work repeats until you stop.\nItems go into your inventory.",12,S.CREAM,true)
	else:
		S.label(item,Rect2(12,60,141,20),"Materials",11,S.GOLD)
		S.label(item,Rect2(154,60,78,20),"Have / Need",11,S.GOLD,true)
		var y := 81
		for input in row[2]:
			var have: int = profile.bag_count(input)
			if selected.is_empty() and have > 0: selected = input
			var need: int = row[2][input]
			var b := S.button(item,Rect2(6,y,228,24),"",_ingredient.bind(input))
			b.accessibility_name = "Find " + input
			var source := Work.find_item(input)
			var distant: bool = not source.is_empty() and not Work.local_recipe(source[0],source[1])
			var blocked: bool = distant or (not source.is_empty() and source[0] in profile.work_xp and not Work.available(profile,source[0],source[1]))
			b.disabled=blocked
			b.tooltip_text = "Find %s  ·  %s" % [input,Work.source(input)]
			if blocked: b.tooltip_text = "Imported material. Check the Store." if distant else "Improve "+Work.source(input)+" to unlock this material."
			_line(b,Rect2(5,0,144,24),input,S.CREAM)
			S.label(b,Rect2(148,0,78,24),"%d / %d" % [have,need],11,LOW if have<need else MINT,true)
			y += 26
	var here := Work.at_station(profile,area,skill,index)
	var reason := Work.work_error(profile,area,skill,index)
	var label := "Gion  ·  " + _place(skill)
	S.label(panel,Rect2(5,222,244,20),label,14,S.GOLD,true,true)
	S.label(panel,Rect2(5,241,244,18),"Tool provided  ·  " + Work.tool(skill,index),12,MINT,true)
	var hint := "Stop to move again." if here else "Walk to this site to begin."
	if (profile.area!="gion" and profile.area not in profile.Rooms.ROOMS): hint = "Visit Gion to begin work."
	elif level < row[1]: hint = "Requires skill level %d." % row[1]
	elif here and reason!="": hint = reason
	S.label(panel,Rect2(5,258,244,18),hint,12,LOW if here and reason!="" else S.PALE,true)
	var action := S.button(panel,Rect2(9,277,236,33),"Start" if here else "Walk to site",
		start.emit.bind(skill,index) if here else walk.emit.bind(skill,index),true)
	action.disabled = (profile.area!="gion" and profile.area not in profile.Rooms.ROOMS) or (here and reason!="")
	var left := 9
	if not history.is_empty():
		S.button(panel,Rect2(9,314,75,24),"‹ Back",_back)
		left = 88
	var bag := S.button(panel,Rect2(left,314,245-left,24),"Inventory",inventory.emit.bind(selected))
	if not selected.is_empty(): bag.tooltip_text = "Show " + selected + " in Inventory"
