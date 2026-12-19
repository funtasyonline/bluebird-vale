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
const NAMES = {"pet_skill":"Pet skill","pet_spell":"Pet spell","Assist":"Attack","Guard":"Defend","bag":"Inventory","book":"Pet list"}
const ICONS = {"pet_skill":"skills","pet_spell":"magic","wave":"motions","Assist":"strike","Guard":"guard"}
var profile: Data
var bar := 0
var slots: Array[Button] = []
var tabs: Array[Button] = []
var battle := false
var locked := false
var _dragging_skill := false
var _activating := -1
var _aim_action := ""
var _pressed_slot := -1
var _halo: Panel
var _pulse: Tween
var _tab_mark := Panel.new()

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
				if locked: return
				if profile.bindings[bar][i] != "":
					assign("",i)
		)
		slots.append(b)
	for i in 2:
		tabs.append(Art.keycap(self,Rect2(315+i*26,-26,25,24),["traveler_face","paw"][i],["Traveler skills","Pet skills"][i],switch.bind(i)))
	_tab_mark.add_theme_stylebox_override("panel",S.box(Color.TRANSPARENT,Color("ffdb78"),5,1))
	_tab_mark.mouse_filter = MOUSE_FILTER_IGNORE
	_tab_mark.size = tabs[0].size
	if battle:
		var edge := StyleBoxFlat.new()
		edge.draw_center = false
		edge.set_border_width_all(2)
		edge.border_color = Color("fffba1")
		edge.set_corner_radius_all(6)
		edge.shadow_color = Color("ffbc12ec")
		edge.shadow_size = 6
		_halo = Panel.new()
		_halo.add_theme_stylebox_override("panel",edge)
		_halo.mouse_filter = MOUSE_FILTER_IGNORE
		backing.add_child(_halo)
	refresh()

# Keep the highlight on the actual slot pressed, even with duplicate shortcuts.
# Menu selections can use the first matching shortcut on the visible bar.
func aim(command: String) -> void:
	_aim_action = command
	_pressed_slot = _activating
	_place_halo()

func _place_halo() -> void:
	if not battle: return
	var bindings: Array = profile.bindings[bar]
	var index := bindings.find(_aim_action) if _aim_action != "" else -1
	if index >= 0 and _pressed_slot >= 0 and bindings[_pressed_slot] == _aim_action:
		index = _pressed_slot
	_halo.visible = index >= 0
	if not _halo.visible:
		if _pulse: _pulse.kill()
		_pulse = null
		return
	var bounds := slots[index].get_rect()
	_halo.position = bounds.position
	_halo.size = bounds.size
	if not _pulse:
		_halo.modulate.a = 1.
		_pulse = _halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(_halo,"modulate:a",.65,.42)
		_pulse.tween_property(_halo,"modulate:a",1.,.42)

func _accept_skill(_position: Vector2, data: Variant) -> bool:
	return data is SkillDrag and data.profile == profile and bar == data.bar and not locked \
		and is_visible_in_tree() and profile.can_bind(bar,data.action) and not _field_only(data.action)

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
	if _tab_mark.get_parent() != tabs[bar]:
		if _tab_mark.get_parent(): _tab_mark.get_parent().remove_child(_tab_mark)
		tabs[bar].add_child(_tab_mark)

	_place_halo()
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
		elif id.begins_with("pet:"):
			var move := Data.PetActions.row(id.substr(4).to_int())
			icon = SkillIcons.place_pet(b,Rect2(4,3,36,36),move)
		elif id!="":
			icon = S.tex(b,Rect2(4,3,36,36),Art.texture("book" if id in profile.pet_progress else ICONS.get(id,id)))
		var number := S.label(b,Rect2(3,2,34,13),OS.get_keycode_string(preload("res://scripts/options.gd").binding("Slot %d"%(i+1))),10,Color("#f7e2ae") if id else Color("#d4b986"))
		if icon: number.add_theme_constant_override("outline_size",3)
		var side := "Pet" if bar else "Traveler"
		var description := _name(id) if id else "Empty · Drag a skill here"
		b.accessibility_name = "%s %d · %s" % [side,i+1,description]
		b.accessibility_description = _details(id) if id.begins_with("cast:") else ""
		if blocked: b.accessibility_description = SEAL_LOCKED
		b.tooltip_text = b.accessibility_name + ("\n"+b.accessibility_description if b.accessibility_description else "") + ("\nRight-click to clear." if id else "")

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
	if id.begins_with("pet:"): return Data.PetActions.row(id.substr(4).to_int()).name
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
	if not command.is_empty():
		_activating = index
		chosen.emit(command)
		_activating = -1

func assign(id: String, index: int) -> void:
	# Preserve the pre-battle checkpoint until the player returns to the field.
	if not profile.assign_slot(bar,index,id,not battle):
		notice.emit(profile.error_message)
	elif id != "":
		notice.emit("%s slot %d  ·  %s" % ["Pet" if bar else "Traveler",index+1,_name(id)])
	refresh()
