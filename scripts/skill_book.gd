extends Control
## Selecting a path previews it. Only the confirmation writes a class change.
signal promoted(message: String)
signal field_skill(id: String)

const Data = preload("res://scripts/profile.gd")
const Skills = preload("res://scripts/class_skills.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")
const SkillDrag = preload("res://scripts/skill_drag.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const WINDOW = Vector2(514,396)
const PER_PAGE = 5
const CAUTION = Color("#ffb591")

var profile: Data
var selected_class := ""
var selected_index := 0
var confirming := false
var pulse := false

static func description(row: Dictionary, testing: bool) -> String:
	if testing:
		match row.get("id",""):
			"prayer": return "Recover MP over 30 seconds."
			"merge": return "Combine forces with your pet to strike all foes."
			"recovery": return "Restore HP to one traveler."
			"whirlpool": return "Try to wash a foe out of battle."
			"god_of_beast_impact": return "Strike the whole pack with your pet."
			"bribe": return "Bribe a foe to stop an attack."
			"treachery": return "Bribe a foe to turn against its side."
			"cash": return "Hurl coins at one foe."
			"cash_flow": return "Hurl coins at a row of foes."
			"cash_rain": return "Shower the pack with coins."
	return row.description

# Battle and shortcut lists share the same search in all-skills mode. Keep the
# original buttons so filtering never changes their actions or drag sources.
static func add_search(parent: Panel, scroll: ScrollContainer, rows: Array, buttons: Array[Button], preview := Callable()) -> void:
	var search := Art.field(parent,Rect2(scroll.position-Vector2(0,31),Vector2(scroll.size.x,26)),"Search by skill or class",48)
	search.clear_button_enabled = true
	var empty := S.label(parent,Rect2(scroll.position,Vector2(scroll.size.x,35)),"No matching skills",13,S.PALE,true)
	empty.hide()
	search.text_changed.connect(func(value: String):
		var query := value.strip_edges()
		var first := -1
		for i in rows.size():
			var row: Dictionary = rows[i]
			buttons[i].visible = query.is_empty() or row.name.findn(query) >= 0 or row.get("job","").findn(query) >= 0
			if first < 0 and buttons[i].visible: first = i
		scroll.scroll_vertical = 0
		empty.visible = first < 0
		if preview.is_valid(): preview.call(first)
	)
	search.text_submitted.connect(func(_value: String):
		for b in buttons:
			if b.visible and not b.disabled:
				b.grab_focus()
				return
	)

func setup(traveler: Data) -> void:
	profile = traveler
	mouse_filter = MOUSE_FILTER_IGNORE
	_preview(profile.current_class())

func _preview(path: String, index := 0) -> void:
	selected_class = path
	selected_index = index
	pulse=true
	confirming = false
	refresh()

func refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var by_class := {}
	if not profile.testing_skills():
		for path in [profile.job,profile.current_class(),profile.specialization]:
			if path!="" and not by_class.has(path): by_class[path]=[]
		if profile.apprentice: by_class[profile.current_class()] = by_class[profile.job]
		var options := profile.class_options()
		for path in options:
			if profile.level>=options[path] and not by_class.has(path): by_class[path]=[]
	# Battle and shortcut lists contain learned actions only. A traveler
	# browsing an available class should also see the next rank and trial.
	for row in Skills.all().values():
		if not by_class.has(row.job):
			if not profile.testing_skills(): continue
			by_class[row.job] = []
		if profile.apprentice and row.job == profile.job and not profile.knows(row.id): continue
		by_class[row.job].append(row)
	if not by_class.has(selected_class):
		selected_class = profile.current_class()
		selected_index = 0
		confirming = false
	var title := "%s   ·   Lv. %d" % [profile.current_class(),profile.level]
	if profile.testing_skills(): title = "Test mode   ·   "+profile.current_class()
	S.label(self,Rect2(238,0,260,24),title,14,S.GOLD,true,true)
	_paths(by_class)
	_skills(by_class[selected_class])

func _paths(by_class: Dictionary) -> void:
	var column := S.plate(self,Rect2(0,29,194,331),"inset")
	if profile.testing_skills():
		_test_paths(column)
		return
	if profile.job == "" or profile.apprentice:
		S.label(column,Rect2(5,5,184,26),"Class path",14,S.GOLD,true,true)
		if not profile.apprentice:
			_text(column,Rect2(10,34,174,114),"Meet Mae outside Gion Town Center to choose an apprenticeship.",S.CREAM)
			return
		var promotions := profile.class_options()
		_text(column,Rect2(10,32,174,58),"Basic technique\n%s" % Data.SKILL[profile.job],S.CREAM)
		if profile.level >= 10 and not promotions.is_empty():
			_text(column,Rect2(10,89,174,45),"Orin · Level 10 training",S.GOLD)
			var row_y := 142
			for path in promotions:
				_path_button(column,Rect2(22,row_y,150,26),path,false)
				row_y += 28
			_advancement(column,Skills.PATHS[profile.job])
		else:
			_text(column,Rect2(10,102,174,125),"At level 10, speak to Orin near Bluebird Town Center to choose your class.",S.PALE)
		return
	S.label(column,Rect2(5,1,33,23),"Level",11,S.PALE,true)
	S.label(column,Rect2(40,1,148,23),"Class path",14,S.GOLD,true,true)
	var paths: Dictionary = Skills.PATHS[profile.job]
	var levels := {profile.job:1}
	for path in paths:
		if path in by_class:
			levels[path] = 10
			if paths[path] in by_class: levels[paths[path]] = 60
	var y := 25
	for path in levels:
		var tier: int = levels[path]
		var current: bool = path == profile.current_class()
		var level_text := ("↳ " if tier == 60 else "") + str(tier)
		S.label(column,Rect2(4,y,34,24),level_text,12,S.GOLD if current else S.PALE,true)
		_path_button(column,Rect2(40,y,148,24),path,current)
		y += 26
	if levels.size() == 3:
		S.tex(column,Rect2(72,y+11,50,50),S.texture({"Diviner":"magic","Soldier":"guard","Journeyman":"sun"}[profile.job]))
		S.label(column,Rect2(6,y+65,182,22),"%d HP     %d MP" % [profile.hp,profile.mp],13,S.CREAM,true)
		S.label(column,Rect2(6,y+88,182,22),"%d coins" % profile.gion_coins,13,S.GOLD,true)
	if levels.size() < 9:
		var learned := 0
		for row in by_class[selected_class]:
			if profile.skill_lock(row.id).is_empty(): learned += 1
		S.label(column,Rect2(7,225,180,28),"%d / %d skills learned" % [learned,by_class[selected_class].size()],13,S.PALE,true)
	_advancement(column,paths)

func _path_button(column: Panel, rect: Rect2, path: String, highlighted := false) -> Button:
	var b := S.button(column,rect,path,_preview.bind(path))
	b.add_theme_font_size_override("font_size",12)
	if highlighted: b.add_theme_stylebox_override("normal",S.frame("jade"))
	b.disabled = path == selected_class
	b.add_theme_stylebox_override("disabled",S.frame("amber"))
	b.add_theme_color_override("font_disabled_color",S.CREAM)
	b.tooltip_text = "View %s skills" % path
	return b

func _test_paths(column: Panel) -> void:
	var paths := {}
	var x := 5
	for family in Data.JOBS:
		var branches: Dictionary = Skills.PATHS[family]
		var active: bool = selected_class == family or selected_class in branches or selected_class in branches.values()
		if active: paths = branches
		var width := 76 if family == "Journeyman" else 52
		var tab := _path_button(column,Rect2(x,6,width,27),family,active)
		tab.add_theme_font_size_override("font_size",11)
		x += width+2
	var y := 41
	for path in paths:
		_path_button(column,Rect2(6,y,182,24),path)
		S.label(column,Rect2(6,y+26,19,24),"↳",13,S.PALE,true)
		_path_button(column,Rect2(25,y+26,163,24),paths[path])
		y += 54
	var footer := S.plate(column,Rect2(5,262,184,64),"glass")
	_text(footer,Rect2(6,3,172,58),"All skills are free. Drag an active skill to a traveler shortcut.",S.GOLD)

func _advancement(column: Panel, paths: Dictionary) -> void:
	var options := profile.class_options()
	var footer := S.plate(column,Rect2(5,262,184,64),"glass")
	if selected_class in options and profile.level >= options[selected_class]:
		if confirming:
			_text(footer,Rect2(5,2,174,30),"This choice is permanent.",CAUTION)
			S.button(footer,Rect2(5,32,84,26),"Back",_confirm.bind(false))
			S.button(footer,Rect2(95,32,84,26),"Confirm",_promote,true)
		else:
			_text(footer,Rect2(5,2,174,30),"Ready to advance",S.GOLD)
			S.button(footer,Rect2(6,32,172,26),"Choose this class",_confirm.bind(true),true)
		return
	var message := "Visit the class master in Bluebird." if profile.apprentice else "You keep the skills of both earlier classes."
	if selected_class in options:
		message = "%s unlocks at level %d." % [selected_class,options[selected_class]]
	elif selected_class in paths.values() and profile.current_class() == profile.job:
		message = "Choose %s first. Advance again at level 60." % paths.find_key(selected_class)
	elif not options.is_empty():
		if profile.level >= options.values()[0]:
			message = "Ready to advance. Select a class above to choose your path."
		else:
			message = "Your next class choice opens at level %d." % options.values()[0]
	_text(footer,Rect2(6,3,172,58),message,S.CREAM)

func _confirm(value: bool) -> void:
	confirming = value
	refresh()

func _promote() -> void:
	if not confirming: return
	confirming = false
	if profile.promote(selected_class):
		promoted.emit("Advanced to %s." % selected_class)
	else:
		promoted.emit(profile.error_message)

func _skills(rows: Array) -> void:
	selected_index=clampi(selected_index,0,maxi(0,rows.size()-1))
	var page := floori(selected_index / float(PER_PAGE))
	var count := ceili(rows.size() / float(PER_PAGE))
	var column := S.plate(self,Rect2(200,29,298,331),"inset")
	S.label(column,Rect2(6,2,184,29),selected_class,14,S.GOLD,true,true)
	if count > 1:
		var back := S.button(column,Rect2(192,5,25,23),"‹",_preview.bind(selected_class,(page-1)*PER_PAGE))
		back.accessibility_name = "Previous page"
		back.disabled = page == 0
		S.label(column,Rect2(217,4,48,24),"%d / %d" % [page+1,count],12,S.CREAM,true)
		var next := S.button(column,Rect2(266,5,25,23),"›",_preview.bind(selected_class,(page+1)*PER_PAGE))
		next.accessibility_name = "Next page"
		next.disabled = page+1 == count
	for index in range(page*PER_PAGE,mini((page+1)*PER_PAGE,rows.size())):
		var row: Dictionary = rows[index]
		var reason := profile.skill_lock(row.id)
		var learned := reason.is_empty()
		var state: String = row.kind.capitalize() if learned else ("Quest" if row.quest else "Locked")
		var b := S.button(column,Rect2(6,33+28*(index%PER_PAGE),286,26),row.name,_preview.bind(selected_class,index))
		b.add_theme_font_size_override("font_size",12)
		b.add_theme_stylebox_override("normal",S.frame("jade" if index == selected_index else "key"))
		b.tooltip_text = description(row,profile.testing_skills()) if learned else reason
		b.accessibility_description = "%s. %s" % [state,b.tooltip_text]
		var requirement := "Rank %d" % row.rank if row.rank_school != "" else "Lv. %d" % row.rank
		S.label(b,Rect2(2,1,49,24),requirement,11,S.PALE,true)
		SkillIcons.place(b,Rect2(51,2,22,22),row.id)
		SkillIcons.align_row(b,78,58)
		SkillDrag.attach(b,profile,row)
		S.label(b,Rect2(230,1,54,24),state,11,S.GOLD if learned else CAUTION,true)
	if rows.is_empty():
		if profile.apprentice and selected_class==profile.current_class():
			var title: String = Data.SKILL[profile.job]
			var spell := profile.job=="Diviner"
			var basic := S.button(column,Rect2(6,36,286,34),title,_preview.bind(selected_class))
			S.tex(basic,Rect2(15,3,28,28),S.texture("magic" if spell else "skills"))
			basic.tooltip_text = "Drag onto a traveler shortcut."
			SkillDrag.attach(basic,profile,{"action":"skill","name":title})
			_text(column,Rect2(25,92,248,102),Data.DESCRIPTIONS[profile.job]+"\n\nDrag the technique onto your shortcut bar.",S.CREAM)
			return
		var message := "Choose this class to learn its skills." if selected_class in profile.class_options() else "No skills learned yet."
		S.label(column,Rect2(6,111,286,48),message,13,S.CREAM,true)
	else:
		_details(column,rows[selected_index])

func _preview_passive(fx: Node2D) -> void:
	await fx.play()
	fx.queue_free()

func _details(column: Panel, row: Dictionary) -> void:
	var card := S.plate(column,Rect2(6,175,286,150),"glass")
	if pulse and row.kind=="passive":
		var fx:=preload("res://scripts/technique_fx.gd").new()
		card.add_child(fx)
		fx.scale=Vector2(.47,.47)
		fx.position=Vector2(143,124)
		fx.setup(row,Vector2.ZERO,[Vector2.ZERO])
		_preview_passive(fx)
	pulse=false
	SkillIcons.place(card,Rect2(7,12,74,74),row.id)
	var inset := 78
	var usage: String = {"battle":"Battle","field":"Field","both":"Field & battle","passive":"Passive"}[row.use]
	_card_line(card,Rect2(7+inset,2,272-inset,22),"%s  ·  %s" % [row.group,usage],true)
	var costs := PackedStringArray()
	if row.element != "": costs.append(row.element)
	if row.use != "passive": costs.append(Skills.TARGETS[row.target])
	if profile.testing_skills():
		if row.use != "passive": costs.append("Free")
	else:
		if row.mp: costs.append("%d MP" % Skills.mana(profile,row))
		var hp: int = profile.prayer_cost() if row.id == "prayer" else Skills.health(profile,row)
		if hp: costs.append("%d HP" % hp)
		if row.coins > 0: costs.append("%d coins" % row.coins)
		if row.coins < 0: costs.append("%d coins × enemy level" % -row.coins)
		if row.quest: costs.append("Quest")
	if costs.is_empty(): costs.append("Automatic")
	_card_line(card,Rect2(5+inset,25,276-inset,19)," · ".join(costs),false)
	var detail := description(row,profile.testing_skills())
	if row.whip_rank > 0 and not profile.testing_skills(): detail += " Requires Whip %d and Merge." % row.whip_rank
	if row.trainer_rank > 0 and not profile.testing_skills():
		detail += " %s grade %d." % [row.group,row.trainer_rank]
	var school := Data.Mastery.school(row.id)
	if school != "" and not profile.testing_skills():
		var rank := profile.skill_rank(row.id)
		var xp: int = profile.mastery.get(school,{}).get("xp",0)
		var progress := "%s  ·  Rank %d  ·  %d / %d XP" % [
			school.capitalize(),rank,xp,Data.Progression.skill_cost(rank)]
		_card_line(card,Rect2(6,87,274,20),progress,false)
		_text(card,Rect2(9+inset,43,268-inset,44),detail,S.CREAM)
	else:
		_text(card,Rect2(9+inset,44,268-inset,56),detail,S.CREAM)
	var reason := profile.skill_lock(row.id)
	SkillDrag.attach(card,profile,row)
	if reason.is_empty(): reason = profile.equipment_error(row.id)
	if reason.is_empty() and row.use in ["field","both"]:
		reason = profile.field_error(row.id)
		if reason.is_empty():
			var use := S.button(card,Rect2(70,108,146,31),"Use in field",field_skill.emit.bind(row.id),true)
			use.tooltip_text = "Click to use now or drag to a traveler shortcut."
			SkillDrag.attach(use,profile,row)
			return
	if reason.is_empty():
		var hint := "Active automatically." if row.kind == "passive" else "Choose %s in battle or drag to a shortcut." % row.kind.capitalize()
		_text(card,Rect2(8,107,270,40),hint,S.GOLD)
	else:
		_text(card,Rect2(8,107,270,40),reason,CAUTION)

func _card_line(card: Panel, rect: Rect2, line: String, heading: bool) -> void:
	var px := 13 if heading else 12
	var label := S.label(card,rect,"",px,S.GOLD if heading else S.PALE,true,heading)
	var font := label.get_theme_font("font")
	while px > 10 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > rect.size.x:
		px -= 1
	label.add_theme_font_size_override("font_size",px)
	label.text = line

func _text(parent: Node, rect: Rect2, caption: String, color: Color) -> void:
	var label := S.label(parent,rect,"",12,color,true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = caption
