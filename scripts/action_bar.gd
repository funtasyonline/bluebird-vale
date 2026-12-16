extends Control
signal chosen(command: String)
signal notice(message: String)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const SkillBook = preload("res://scripts/skill_book.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")
const SkillDrag = preload("res://scripts/skill_drag.gd")
const SEAL_LOCKED := "Hatch your Beast Egg first."
const NAMES = {"pet_skill":"Pet skill","pet_spell":"Pet spell","Assist":"Attack","Guard":"Defend","herb":"Field herb","bag":"Inventory","book":"Pet list"}
const ICONS = {"pet_skill":"skills","pet_spell":"magic","wave":"motions","Assist":"strike","Guard":"guard"}
var profile: Data
var bar := 0
var slots: Array[Button] = []
var tabs: Array[Button] = []
var picker: Panel
var editing := -1
var battle := false
var locked := false
var _dragging_skill := false

func build(p: Data,in_battle := false) -> void:
	profile = p
	battle = in_battle
	bar = int(profile.preferences.pet_bar)
	mouse_filter = MOUSE_FILTER_IGNORE
	var backing := Art.plate(self,Rect2(0,0,368,46))
	for i in 8:
		var b := Art.keycap(backing,Rect2(4+i*45,2,44,42),"","",activate.bind(i),"well")
		b.set_drag_forwarding(Callable(),_accept_skill,_drop_skill.bind(i))
		if battle: b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				b.accept_event()
				configure(i)
		)
		slots.append(b)
	for i in 2:
		tabs.append(Art.keycap(self,Rect2(293+i*38,-32,35,30),["status","book"][i],["Traveler skills","Pet skills"][i],switch.bind(i)))
	refresh()

func _accept_skill(_position: Vector2, data: Variant) -> bool:
	return data is SkillDrag and data.profile == profile and bar == 0 and not locked \
		and is_visible_in_tree() and profile.can_bind(0,data.action) and not _field_only(data.action)

func _field_only(command: String) -> bool:
	return battle and command.begins_with("cast:") and Data.Skills.get_skill(command.substr(5)).use == "field"

func _drop_skill(at: Vector2, data: Variant, index: int) -> void:
	if _accept_skill(at,data): assign(data.action,index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and is_visible_in_tree():
		var data = get_viewport().gui_get_drag_data()
		if not data is SkillDrag or data.profile != profile: return
		_dragging_skill = true
		var valid := _accept_skill(Vector2.ZERO,data)
		for b in slots:
			b.add_theme_stylebox_override("normal",Art.face("jade" if valid else "ruby"))
			b.add_theme_stylebox_override("hover",Art.face("gold" if valid else "ruby"))
	elif what == NOTIFICATION_DRAG_END and _dragging_skill:
		_dragging_skill = false
		for i in slots.size():
			_face(slots[i],profile.bindings[bar][i])

func _face(b: Button, id: String) -> void:
	if id.begins_with("cast:"):
		SkillIcons.mount(b,Data.Skills.get_skill(id.substr(5)))
	else:
		b.add_theme_stylebox_override("normal",Art.face("well" if id.is_empty() else "pearl"))
		b.add_theme_stylebox_override("hover",Art.face("gold"))
		b.add_theme_stylebox_override("pressed",Art.face("well"))

func refresh() -> void:
	for i in 2:
		tabs[i].add_theme_stylebox_override("normal",Art.face("gold" if i==bar else "rim"))
		tabs[i].self_modulate = Color.WHITE if i==bar else Color("#d0b388")
	for i in 8:
		var b := slots[i]
		for child in b.get_children():
			b.remove_child(child)
			child.queue_free()
		var id: String = profile.bindings[bar][i]
		_face(b,id)
		# Existing shortcuts keep their positions and remain replaceable.
		var blocked := id in Data.CAPSULES and not profile.can_capture()
		b.modulate = Color(.72,.75,.82,.58) if blocked or _field_only(id) else Color.WHITE
		var icon: TextureRect
		if id.begins_with("cast:"):
			var row := Data.Skills.get_skill(id.substr(5))
			icon = SkillIcons.place(b,Rect2(4,3,36,36),row.id)
		elif id!="":
			icon = S.tex(b,Rect2(4,3,36,36),Art.texture("book" if id in profile.pet_progress else ICONS.get(id,id)))
		var number := S.label(b,Rect2(1,1,12,13),str(i+1),10,Color("#f7e2ae") if id else Color("#d4b986"))
		if icon: number.add_theme_constant_override("outline_size",3)
		var side := "Pet" if bar else "Traveler"
		var description := _name(id) if id else "Empty · Click to assign"
		b.accessibility_name = "%s %d · %s" % [side,i+1,description]
		b.accessibility_description = _details(id) if id.begins_with("cast:") else ""
		if blocked: b.accessibility_description = SEAL_LOCKED
		b.tooltip_text = b.accessibility_name + ("\n"+b.accessibility_description if b.accessibility_description else "") + ("\nRight-click to reassign or clear." if id else "")

func _details(id: String) -> String:
	var row := Data.Skills.get_skill(id.substr(5))
	var line := SkillBook.description(row,profile.testing_skills())
	if profile.testing_skills():
		line = row.job+"   ·   Test mode\n"+line
	else:
		if row.hp > 0: line += "\nCosts %d HP." % Data.Skills.health(profile,row)
		if row.coins > 0: line += "\nCosts %d coins." % row.coins
		if row.coins < 0: line += "\nCosts %d coins per enemy level." % -row.coins
	if row.use == "field": line += "\nField only"
	if row.use == "battle": line += "\nBattle only"
	return line

func _name(id: String) -> String:
	if id.begins_with("cast:"):
		var row := Data.Skills.get_skill(id.substr(5))
		if profile.testing_skills(): return "%s · Free" % row.name
		if row.id == "prayer": return "Prayer · %d HP" % profile.prayer_cost()
		return "%s · %d MP" % [row.name,Data.Skills.mana(profile,row,not battle)]
	if id in Data.CAPSULES: return profile.item_name(id)
	if id=="skill": return Data.SKILL.get(profile.job,"Untrained")
	if id in profile.pet_progress: return "Call "+profile.pet_name(id)
	return NAMES.get(id,id.capitalize())

func switch(index: int) -> void:
	close_picker()
	if bar==index: return
	if battle: profile.preferences.pet_bar = bool(index)
	elif not profile.toggle_preference("pet_bar"):
		notice.emit(profile.error_message)
		return
	bar = index
	refresh()

func activate(index: int) -> void:
	if locked: return
	var command: String = profile.bindings[bar][index]
	if command in Data.CAPSULES and not profile.can_capture():
		notice.emit(SEAL_LOCKED)
		return
	if _field_only(command):
		notice.emit("%s is only available outside battle." % Data.Skills.get_skill(command.substr(5)).name)
		return
	if command.is_empty(): configure(index)
	else:
		close_picker()
		chosen.emit(command)

func close_picker() -> bool:
	if not is_instance_valid(picker): return false
	picker.hide()
	picker.queue_free()
	picker = null
	editing = -1
	return true

func configure(index: int) -> void:
	if locked: return
	if editing==index:
		close_picker()
		return
	close_picker()
	# Both drawing and hit testing must put the picker above open field windows.
	move_to_front()
	editing = index
	var commands := Data.HERO_ACTIONS.duplicate() if bar==0 else Data.PET_ACTIONS + Array(profile.roster)
	if profile.job == "": commands.erase("skill")
	for item in Data.CAPSULES:
		if profile.bag_count(item)==0: commands.erase(item)
	if bar == 0 and (profile.testing_skills() or not (battle and profile.job == "Diviner" and profile.specialization == "")):
		commands.append("Class skills")
	var rows := ceili(commands.size()/2.0)
	var height := 63 + 27 * mini(rows,10)
	picker = S.plate(self,Rect2(59,-height-41,304,height),"indigo")
	picker.z_index = 3
	S.titlebar(picker,"%s slot %d" % ["Pet" if bar else "Traveler",index+1],close_picker,false)
	var list: Control = picker
	var offset := Vector2(8,29)
	if rows > 10:
		var scroll := ScrollContainer.new()
		S.place(picker,scroll,Rect2(2,29,301,270))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		list = Control.new()
		list.custom_minimum_size = Vector2(286,rows*27)
		scroll.add_child(list)
		offset = Vector2.ZERO
	for i in commands.size():
		var id: String = commands[i]
		if id == "Class skills":
			S.button(picker,Rect2(8+i%2*145,29+floori(i/2.)*27,142,25),id,_class_picker,true)
			continue
		var b := S.button(list,Rect2(offset.x+i%2*143,offset.y+floori(i/2.)*27,141,25),_name(id),assign.bind(id))
		b.add_theme_font_size_override("font_size",12)
		if id in profile.pet_progress:
			b.clip_text = true
			b.tooltip_text = b.text
			b.focus_mode = FOCUS_ALL
		if id == "skill": SkillDrag.attach(b,profile,{"action":id,"name":_name(id)})
		if id in ["skill","guard","strike"]: b.tooltip_text = "Battle command"
		if id in Data.CAPSULES: b.tooltip_text = profile.item_note(id)
	S.button(picker,Rect2(83,height-30,138,24),"Clear slot",assign.bind(""),true)

func _class_picker(page := 0) -> void:
	var rows := []
	for row in profile.skill_book():
		if row.kind != "passive" and profile.knows(row.id) and (not battle or row.use != "field"):
			rows.append(row)
	for child in picker.get_children():
		picker.remove_child(child)
		child.queue_free()
	if profile.testing_skills():
		_testing_picker(rows)
		return
	var pages := maxi(1,ceili(rows.size()/8.0))
	var height := 63 + 29 * mini(8,rows.size()-page*8)
	picker.position.y = -height-41
	picker.size.y = height
	S.titlebar(picker,"Class skills   ·   %d / %d" % [page+1,pages],close_picker,false)
	for i in range(page*8,mini(rows.size(),page*8+8)):
		_picker_row(picker,Rect2(8,29+29*(i%8),288,27),rows[i])
	S.button(picker,Rect2(8,height-30,54,24),"‹",_class_picker.bind(page-1)).disabled = page == 0
	S.button(picker,Rect2(242,height-30,54,24),"›",_class_picker.bind(page+1)).disabled = page == pages-1
	S.button(picker,Rect2(71,height-30,162,24),"Clear slot",assign.bind(""),true)

func _testing_picker(rows: Array) -> void:
	picker.size.y = 326
	picker.position.y = -picker.size.y-41
	S.titlebar(picker,"Class skills   ·   Test mode",close_picker,false)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	S.place(picker,scroll,Rect2(8,60,288,232))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",2)
	scroll.add_child(list)
	var buttons: Array[Button] = []
	for row in rows:
		var b := _picker_row(list,Rect2(),row)
		b.custom_minimum_size.y = 27
		b.focus_mode = Control.FOCUS_ALL
		buttons.append(b)
	SkillBook.add_search(picker,scroll,rows,buttons)
	S.button(picker,Rect2(71,296,162,24),"Clear slot",assign.bind(""),true)

func _picker_row(parent: Control, rect: Rect2, row: Dictionary) -> Button:
	var id: String = "cast:"+row.id
	var b := S.button(parent,rect,_name(id),assign.bind(id))
	SkillIcons.place(b,Rect2(6,2,23,23),row.id)
	SkillIcons.align_row(b,36)
	SkillDrag.attach(b,profile,row)
	b.tooltip_text = _details(id)
	b.accessibility_description = b.tooltip_text
	return b

func assign(id: String, destination := -1) -> void:
	# Preserve the pre-battle checkpoint until the player returns to the field.
	var index := editing if destination == -1 else destination
	if not profile.assign_slot(bar,index,id,not battle):
		notice.emit(profile.error_message)
	elif destination != -1:
		notice.emit("Traveler slot %d  ·  %s" % [index+1,_name(id)])
	close_picker()
	refresh()
