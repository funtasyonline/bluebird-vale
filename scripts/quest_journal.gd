extends Control
## Quests.entries supplies a snapshot. Only the field can track a route,
## accept a quest or grant its reward.
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
var _tabs := ["Active", "Completed"]
const SYMBOLS := {"Story":"map", "Errand":"mail", "Companion":"book", "Beastlore":"book", "Delivery":"bag"}
const HUNT = preload("res://assets/gear/oak.svg")
const COPPER := Color("#875120")
const JADE := Color("#215f55")

var heading := "Quest Journal"
var _groups := {"Active":[], "Completed":[]}
var _tab := ""
var _selected := ""
var _go: Callable
var _close: Callable
var _window: Panel
var _list: ScrollContainer
var _sheet: Panel
var _buttons := {}
var _details: Control


func setup(entries: Array[Dictionary], callback: Callable, close_modal: Callable, show_offers := false) -> void:
	# Only an NPC conversation can offer a new quest.
	if show_offers:
		_tabs.insert(1,"Available")
		_groups["Available"] = []
	name = "QuestJournal"
	_go = callback
	_close = close_modal
	for entry in entries:
		if entry.state not in _tabs: continue
		_groups[entry.state].append(entry)
		if entry.tracked:
			_tab = entry.state
			_selected = entry.id
	if _tab.is_empty():
		for tab in _tabs:
			if not _groups[tab].is_empty():
				_tab = tab
				break
	if _tab.is_empty(): _tab = _tabs[0]
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_build)
	_build()


func _filter(tab: String) -> void:
	if _tab == tab: return
	_tab = tab
	_selected = ""
	for entry in _groups[tab]:
		if entry.tracked: _selected = entry.id
	_build()


func _build() -> void:
	if _window:
		_window.hide()
		_window.queue_free()
		_details = null
	_buttons.clear()
	var bounds := (size - Vector2(32,48)).min(Vector2(834,502))
	_window = S.plate(self,Rect2(((size-bounds)*.5).floor(),bounds),"indigo")
	S.tex(_window,Rect2(12,8,45,45),Art.texture("journal"))
	var title := S.label(_window,Rect2(66,8,210,43),"",21,S.GOLD,false,true)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.text = heading
	var close := S.button(_window,Rect2(bounds.x-42,15,29,29),"×",_close)
	close.accessibility_name = "Close journal"
	close.add_theme_stylebox_override("normal",S.frame("ruby"))
	var split := floorf(bounds.x*.36)
	var width := floorf((bounds.x-split-56)/_tabs.size())
	for i in _tabs.size():
		var tab: String = _tabs[i]
		var b := S.button(_window,Rect2(split+i*width,13,width-5,34),tab,_filter.bind(tab),tab==_tab)
		b.focus_mode = FOCUS_ALL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",11 if width<115 else 13)
		for state in ["normal","hover","pressed"]:
			var style := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
			style.content_margin_left = 5 if width<115 else 9
			b.add_theme_stylebox_override(state,style)
		var badge := S.plate(b,Rect2(width-41,6,28,22),"inset")
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		S.label(badge,Rect2(0,0,28,22),str(_groups[tab].size()),12,S.GOLD,true)
	var height := bounds.y - 72
	var rows: Array = _groups[_tab]
	if rows.is_empty():
		var frame := S.plate(_window,Rect2(12,60,bounds.x-24,height),"well")
		S.tex(frame,Rect2(frame.size.x*.5-34,height*.5-71,68,68),S.texture("map"))
		S.label(frame,Rect2(0,height*.5+11,frame.size.x,30),"No %s quests" % _tab.to_lower(),18,S.GOLD,true,true)
		return
	var rail := S.plate(_window,Rect2(12,60,split-20,height),"well")
	_list = _scroll(rail,Rect2(Vector2(5,5),rail.size-Vector2(10,10)))
	_list.follow_focus = true
	var column := _stack(_list,5)
	var selection: Dictionary = rows[0]
	for entry in rows:
		var button := S.button(column,Rect2(),entry.title,_choose.bind(entry))
		button.custom_minimum_size.y = 61
		button.focus_mode = FOCUS_ALL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.accessibility_name = entry.title
		button.tooltip_text = entry.title + "\n" + entry.objective
		_buttons[entry.id] = button
		button.add_theme_stylebox_override("normal",_row_face("pearl"))
		button.add_theme_stylebox_override("hover",_row_face("sky"))
		button.add_theme_stylebox_override("pressed",_row_face("inset"))
		var icon := HUNT if entry.category=="Hunt" else Art.texture(SYMBOLS.get(entry.category,"map"))
		S.tex(button,Rect2(9,14,33,33),icon)
		S.label(button,Rect2(51,30,111,23),entry.category,12,S.PALE)
		if entry.tracked:
			_note(button,"Tracked",S.GOLD)
		elif entry.state == "Active" and entry.total > 0:
			_note(button,"%d / %d" % [entry.count,entry.total],S.CREAM)
		if entry.id == _selected: selection = entry
	_sheet = S.plate(_window,Rect2(split,60,bounds.x-split-12,height),"paper")
	_choose(selection)
	# The list's child minimum sizes are assigned during container layout.
	_list.ensure_control_visible.call_deferred(_buttons[_selected])


func _choose(entry: Dictionary) -> void:
	if _details and _selected==entry.id: return
	if _details: _buttons[_selected].add_theme_stylebox_override("normal",_row_face("pearl"))
	_selected = entry.id
	_buttons[_selected].add_theme_stylebox_override("normal",_row_face("sky"))
	if _details:
		_details.hide()
		_details.queue_free()
	_details = Control.new()
	S.place(_sheet,_details,Rect2(Vector2.ZERO,_sheet.size))
	var width := _sheet.size.x
	var footer := _sheet.size.y-65
	var scroll := _scroll(_details,Rect2(21,14,width-42,footer-21))
	var copy := _stack(scroll,10)
	_text(copy,entry.category.to_upper()+"   ·   "+entry.giver,13,COPPER)
	_text(copy,entry.title,22,S.INK,true)
	_rule(copy)
	_text(copy,entry.description,15,S.INK)
	_rule(copy)
	var progress := HBoxContainer.new()
	copy.add_child(progress)
	var caption := "Completed" if entry.state=="Completed" else "Objective"
	_text(progress,caption,15,JADE,true).size_flags_horizontal = SIZE_EXPAND_FILL
	var count := "%d / %d" % [entry.count,entry.total]
	if entry.total > 0: _text(progress,count,14,JADE)
	# The compact HUD goal can already include its numeric suffix.
	_text(copy,entry.objective.trim_suffix("  ·  "+count),14,S.INK)
	if entry.total > 0:
		var meter := Art.meter(copy,Rect2(),"green")
		meter.custom_minimum_size.y = 9
		meter.max_value = entry.total
		meter.value = entry.count
	_text(copy,"Rewards",15,COPPER,true)
	_text(copy,entry.reward,14,S.INK)
	var band := S.plate(_details,Rect2(8,footer,width-16,57),"azure")
	if entry.action.is_empty():
		var message: String = "Quest complete" if entry.state=="Completed" else entry.state
		S.label(band,Rect2(0,0,band.size.x,57),message,15,S.GOLD,true,true)
	else:
		S.tex(band,Rect2(13,10,36,36),Art.texture("map"))
		var tag: String = "Tracked" if entry.tracked else entry.state
		S.label(band,Rect2(57,0,126,57),tag,14,S.CREAM,false,true)
		var go := S.button(band,Rect2(band.size.x-196,10,184,37),entry.action,_go.bind(entry.id),true)
		go.name = "Objective"
		go.focus_mode = FOCUS_ALL


func _scroll(parent: Control, bounds: Rect2) -> ScrollContainer:
	var viewport := ScrollContainer.new()
	viewport.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	S.place(parent,viewport,bounds)
	return viewport


func _stack(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",gap)
	parent.add_child(column)
	return column


func _text(parent: Control, value: String, px: int, color: Color, serif := false) -> Label:
	var label := S.label(parent,Rect2(),value,px,color,false,serif)
	label.add_theme_constant_override("outline_size",0)
	if parent is VBoxContainer: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("#bf9457")
	line.custom_minimum_size.y = 1
	parent.add_child(line)


func _note(parent: Button, value: String, color: Color) -> void:
	var note := S.label(parent,Rect2(-77,30,67,23),value,12,color)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.set_anchors_preset(PRESET_TOP_RIGHT,true)


func _row_face(key: String) -> StyleBoxFlat:
	var style := S.frame(key).duplicate() as StyleBoxFlat
	style.content_margin_left = 51
	style.content_margin_right = 6
	style.content_margin_bottom = 20
	return style
