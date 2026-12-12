extends Control
signal chosen(command: String)
signal notice(message: String)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const NAMES = {"pet_skill":"Pet skill","pet_spell":"Pet spell","Assist":"Attack","Guard":"Defend","stone":"Seal","herb":"Field herb","bag":"Inventory","book":"Pet list"}
const ICONS = {"pet_skill":"skills","pet_spell":"magic","wave":"motions","Assist":"strike","Guard":"guard","slime":"egg","hare":"book","fox":"book"}
var profile: Data
var bar := 0
var slots: Array[Button] = []
var tabs: Array[Button] = []
var picker: Panel
var editing := -1
var battle := false
var locked := false

func build(p: Data,in_battle := false) -> void:
	profile = p
	battle = in_battle
	bar = int(profile.preferences.pet_bar)
	mouse_filter = MOUSE_FILTER_IGNORE
	var backing := Art.plate(self,Rect2(0,0,368,46))
	for i in 8:
		var b := Art.keycap(backing,Rect2(4+i*45,3,44,40),"","",activate.bind(i),"well")
		if battle: b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				b.accept_event()
				configure(i)
		)
		slots.append(b)
	for i in 2:
		tabs.append(Art.keycap(self,Rect2(304+i*31,-24,30,24),["status","book"][i],["Traveler skills","Pet skills"][i],switch.bind(i)))
	refresh()

func refresh() -> void:
	for i in 2:
		tabs[i].add_theme_stylebox_override("normal",Art.face("gold" if i==bar else "rim"))
		tabs[i].self_modulate = Color.WHITE if i==bar else Color("#afc5df")
	for i in 8:
		var b := slots[i]
		for child in b.get_children():
			b.remove_child(child)
			child.queue_free()
		var id: String = profile.bindings[bar][i]
		if id!="":
			S.tex(b,Rect2(7,3,32,32),Art.texture(ICONS.get(id,id)))
		S.label(b,Rect2(4,1,13,13),str(i+1),10,Color("#f7e2ae") if id else Color("#98bddd"))
		var side := "Pet" if bar else "Traveler"
		var description := _name(id) if id else "Empty · Click to assign"
		b.accessibility_name = "%s %d · %s" % [side,i+1,description]
		b.tooltip_text = b.accessibility_name + ("\nRight-click to reassign or clear." if id else "")

func _name(id: String) -> String:
	if id=="skill": return Data.SKILL[profile.job]
	if id in Data.PETS: return "Call "+Data.PETS[id].name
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
	var commands := Data.HERO_ACTIONS.duplicate() if bar==0 else ["Assist","Guard","pet_skill","pet_spell","book"] + Array(profile.roster)
	var height := 63 + 27 * ceili(commands.size()/2.0)
	picker = S.plate(self,Rect2(59,-height-41,304,height),"indigo")
	picker.z_index = 3
	S.titlebar(picker,"%s slot %d" % ["Pet" if bar else "Traveler",index+1],close_picker,false)
	for i in commands.size():
		var id: String = commands[i]
		var b := S.button(picker,Rect2(8+i%2*145,29+floori(i/2.)*27,142,25),_name(id),assign.bind(id))
		b.add_theme_font_size_override("font_size",12)
		if id in ["skill","guard","strike","stone"]: b.tooltip_text = "Battle command"
	S.button(picker,Rect2(83,height-30,138,24),"Clear slot",assign.bind(""),true)

func assign(id: String) -> void:
	# Preserve the pre-battle checkpoint until the player returns to the field.
	if not profile.assign_slot(bar,editing,id,not battle): notice.emit(profile.error_message)
	close_picker()
	refresh()
