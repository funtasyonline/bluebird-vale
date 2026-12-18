extends Control
## The field guide shows each species' lessons. Only a trainer can teach.
## Field actions and accessory changes go through the profile transaction.
signal closed
signal tab(gear: bool)
signal updated(message: String)

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Actions = preload("res://scripts/foe_pet_actions.gd")
const Trainers = preload("res://scripts/foe_pet_trainers.gd")
var profile: Data
var pet: String
var rows: VBoxContainer

func setup(p: Data, id: String, gear: bool) -> void:
	profile = p
	pet = id
	var record: Dictionary = p.pet_progress[id]
	var title := S.label(self,Rect2(4,0,192,28),"%s  ·  Lv. %d" % [p.pet_name(id),record.level],14,S.GOLD)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	S.button(self,Rect2(198,0,82,27),"Skills",tab.emit.bind(false),not gear).disabled = not gear
	S.button(self,Rect2(284,0,124,27),"Accessories",tab.emit.bind(true),gear).disabled = gear
	S.button(self,Rect2(412,0,86,27),"Back",closed.emit)
	var status := "%d / %d slots    ·    Your MP %d    ·    Pet HP %d / %d" % [
		record.skills.size(),Actions.slots(record.species),p.mp,record.hp,record.max_hp]
	if gear: status = "%d coins    ·    Equipped    %s" % [p.gion_coins,record.accessory if record.accessory else "None"]
	S.label(self,Rect2(4,29,494,24),status,13,S.CREAM,true)
	var scroll := ScrollContainer.new()
	S.place(self,scroll,Rect2(2,55,498,205))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",4)
	scroll.add_child(rows)
	if gear:
		for item in Data.PetStats.ACCESSORIES: _accessory(item,record)
	else:
		for skill in record.skills: _ability(skill,true)
		for skill in Actions.offered(p,id):
			if skill not in record.skills: _ability(skill,false)
	var hint := "Visit the listed teacher. Ravel hosts visiting teachers at Gion #13."
	if gear: hint = "Equip from your bag or buy with coins. Replaced gear returns to your bag."
	S.label(self,Rect2(2,262,498,22),hint,12,S.PALE,true)

func _row(title: String, detail: String, active: bool) -> Panel:
	var row := S.plate(rows,Rect2(),"jade" if active else "slot")
	row.custom_minimum_size.y = 62
	var heading := S.label(row,Rect2(9,2,329,21),"",13,S.GOLD,false,true)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.text = title
	var description := S.label(row,Rect2(9,23,329,36),"",12,S.CREAM)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.clip_text = true
	description.text = detail
	row.tooltip_text = title + "\n" + detail
	return row

func _ability(skill: int, known: bool) -> void:
	var move := Actions.row(skill)
	var kind := "Field" if move.field and not move.battle else str(move.kind).capitalize()
	var cost := "%d MP" % move.cost if move.cost else "Free"
	if skill == 1111: cost = "25 MP required"
	if move.kind == "passive": cost = "Auto"
	var detail := "Lv. %d  ·  %s  ·  %s" % [move.level,kind,cost]
	if not known:
		_lesson(move,"Pet " + detail)
		return
	var row := _row("%s  ·  %s" % [move.name,detail],move.description,true)
	row.name = "Known%d" % skill
	for label in row.get_children():
		if label is Label:
			label.position.x+=38
			label.size.x-=38
	preload("res://scripts/skill_icons.gd").place_pet(row,Rect2(7,13,34,34),move)
	if move.battle: preload("res://scripts/skill_drag.gd").attach_pet(row,profile,move,skill)
	var teacher := Trainers.teacher(skill)
	var place := "Teacher   ·   %s   ·   %s" % [teacher,Trainers.venue(teacher)]
	row.custom_minimum_size.y = 82
	S.label(row,Rect2(9,59,460,20),place,12,S.GOLD)
	row.tooltip_text += "\n" + place
	if not move.field:
		S.label(row,Rect2(346,15,123,31),"Learned",13,S.CREAM,true)
		return
	var verb := "Use"
	if skill == 1111: verb = "Stop cart" if profile.cart_pet == pet else "Pull cart"
	var reason := Actions.field_error(profile,pet,skill)
	var b := S.button(row,Rect2(346,15,123,31),verb,_activate.bind(skill),true)
	b.name = "Action%d"%skill
	b.disabled = reason != ""
	b.accessibility_name = verb + " " + move.name
	if reason: row.tooltip_text += "\n" + reason
	b.tooltip_text = row.tooltip_text

func _lesson(move: Dictionary, detail: String) -> void:
	var teacher := Trainers.teacher(move.id)
	var place := "%s  ·  %s" % [teacher,Trainers.venue(teacher)]
	var reason := Actions.learn_error(profile,pet,move.id)
	var requirement := reason
	if reason.is_empty():
		requirement = "Ready · 1 slot" if move.id % 10 == 1 else "Replaces %s" % Actions.row(move.id - 1).name
	var row := S.plate(rows,Rect2(),"slot")
	row.name = "Lesson%d" % move.id
	row.tooltip_text = "%s  ·  %s\n%s\n%s\n%s" % [move.name,detail,move.description,place,requirement]
	row.accessibility_name = move.name
	row.accessibility_description = row.tooltip_text
	row.focus_mode = FOCUS_ALL
	row.focus_entered.connect(func(): row.add_theme_stylebox_override("panel",S.frame("sky")))
	row.focus_exited.connect(func(): row.add_theme_stylebox_override("panel",S.frame("slot")))
	S.label(row,Rect2(9,2,238,20),move.name,13,S.GOLD,false,true)
	S.label(row,Rect2(248,2,221,20),detail,12,S.PALE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var effect := S.label(row,Rect2(9,22,460,19),"",12,S.CREAM)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.text = move.description
	var y := 22 + maxf(19,effect.get_minimum_size().y)
	row.custom_minimum_size.y = y + 23
	S.label(row,Rect2(9,y,277,20),place,12,S.GOLD).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var tone := Color("#99e3bf") if reason.is_empty() else Color("#ffb591")
	S.label(row,Rect2(286,y,183,20),requirement,12,tone).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _activate(skill: int) -> void:
	var ok := profile.use_pet_skill(pet,skill)
	updated.emit("%s used %s." % [profile.pet_name(pet),Actions.row(skill).name] if ok else profile.error_message)

func _accessory(item: String, record: Dictionary) -> void:
	var gear: Dictionary = Data.PetStats.ACCESSORIES[item]
	var active: bool = record.accessory == item
	var owned := profile.bag_count(item) > 0
	var row := _row("%s  ·  Lv. %d" % [item,gear.level],profile.item_note(item),active)
	var label := "Remove" if active else ("Equip" if owned else "Buy · %d" % gear.price)
	var b := S.button(row,Rect2(346,15,123,31),label,_equip.bind("" if active else item),true)
	b.accessibility_name = label + " " + item
	b.tooltip_text = row.tooltip_text
	if not active:
		b.disabled = record.level < gear.level or (not owned and profile.gion_coins < gear.price)
		if not owned: b.tooltip_text += "\nPurchase and equip for %d coins." % gear.price

func _equip(item: String) -> void:
	var ok := profile.set_pet_accessory(pet,item)
	var message := "Equipped %s." % item if item else "Accessory returned to your bag."
	updated.emit(message if ok else profile.error_message)
