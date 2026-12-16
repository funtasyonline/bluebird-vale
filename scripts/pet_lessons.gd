extends Control
## Field controls for one pet. Mutations go through the profile transaction
## so a failed save restores the previous skills, item stacks and resources.
signal closed
signal tab(gear: bool)
signal updated(message: String)

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Actions = preload("res://scripts/foe_pet_actions.gd")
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
	var hint := "Choose new skills carefully. Only upgrades replace learned skills."
	if gear: hint = "Equip from your bag or buy with coins. Replaced gear returns to your bag."
	S.label(self,Rect2(2,262,498,22),hint,12,S.PALE,true)

func _row(title: String, detail: String, active: bool) -> Panel:
	var row := S.plate(rows,Rect2(),"jade" if active else "slot")
	row.custom_minimum_size.y = 62
	S.label(row,Rect2(9,2,329,21),title,13,S.GOLD,false,true).clip_text = true
	var description := S.label(row,Rect2(9,23,329,35),detail,12,S.CREAM)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.clip_text = true
	row.tooltip_text = title + "\n" + detail
	return row

func _ability(skill: int, known: bool) -> void:
	var move := Actions.row(skill)
	var kind := "Field" if move.field and not move.battle else str(move.kind).capitalize()
	var cost := "%d MP" % move.cost if move.cost else "Free"
	if skill == 1111: cost = "25 MP required"
	if move.kind == "passive": cost = "Auto"
	var title := "%s  ·  Lv. %d  ·  %s  ·  %s" % [move.name,move.level,kind,cost]
	var row := _row(title,move.description,known)
	var verb := "Upgrade" if skill % 10 > 1 else "Learn"
	var reason := ""
	if known:
		verb = "Use" if move.field else "Learned"
		if skill == 1111: verb = "Stop cart" if profile.cart_pet == pet else "Pull cart"
		if move.field: reason = Actions.field_error(profile,pet,skill)
	else:
		reason = Actions.learn_error(profile,pet,skill)
		if reason == "Already upgraded.": verb = "Upgraded"
	var b := S.button(row,Rect2(346,15,123,31),verb,_activate.bind(skill,known),true)
	b.name = "Action%d"%skill
	b.disabled = reason != "" or (known and not move.field)
	b.accessibility_name = verb + " " + move.name
	b.tooltip_text = reason if reason else row.tooltip_text
	if reason: row.tooltip_text += "\n" + reason

func _activate(skill: int, known: bool) -> void:
	var ok := profile.use_pet_skill(pet,skill) if known else profile.learn_pet_skill(pet,skill)
	var verb := "used" if known else "learned"
	updated.emit("%s %s %s." % [profile.pet_name(pet),verb,Actions.row(skill).name] if ok else profile.error_message)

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
