extends Control
## A quick look at the pet's own slots. New moves are taught at the tutor.
signal closed
signal updated(message: String)

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Actions = preload("res://scripts/foe_pet_actions.gd")
const Goods = preload("res://scripts/goods_art.gd")
var profile: Data
var pet: String

func setup(p: Data, id: String, gear: bool) -> void:
	profile = p
	pet = id
	var record: Dictionary = p.pet_progress[id]
	S.button(self,Rect2(7,4,65,26),"Back",closed.emit)
	var panel := S.plate(self,Rect2(5,36,288,107),"paper")
	if gear:
		_accessories(panel,record.accessory)
		return
	var skills: Array = record.skills
	# Leave three wells visible on a fresh sheet. Preserve a learned fourth move.
	var count := maxi(3,skills.size())
	var spacing := mini(84, floori(268.0/count))
	for i in count:
		var at := 144 + (i-count*.5)*spacing + (spacing-60)*.5
		var slot := S.plate(panel,Rect2(at,23,60,60),"slot")
		slot.name = "PetSkill%d"%i
		slot.tooltip_text = "Empty skill slot" if i<Actions.slots(record.species) else "Unavailable for this species"
		if i>=skills.size(): continue
		var skill: int = skills[i]
		var move := Actions.row(skill)
		var title: String = move.name + "\n" + move.description
		if move.cost: title += "\n%d MP"%move.cost
		preload("res://scripts/skill_icons.gd").place_pet(slot,Rect2(4,4,52,52),move)
		if move.battle: preload("res://scripts/skill_drag.gd").attach_pet(slot,profile,move,skill)
		if move.field:
			var reason := Actions.field_error(profile,pet,skill)
			title += "\n"+(reason if reason else "Right-click to use")
			slot.gui_input.connect(_use.bind(skill))
		slot.tooltip_text = title
		slot.accessibility_name = move.name

func _use(event: InputEvent, skill: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT): return
	accept_event()
	var ok := profile.use_pet_skill(pet,skill)
	updated.emit("%s used %s." % [profile.pet_name(pet),Actions.row(skill).name] if ok else profile.error_message)

func _accessories(panel: Panel, item: String) -> void:
	# One equipped item per pet. Click the well to choose a replacement.
	var slot := S.button(panel,Rect2(20,23,60,60),"",_choose.bind(panel,item))
	slot.name = "AccessorySlot"
	slot.add_theme_stylebox_override("normal",S.bevel("slot"))
	slot.tooltip_text = "Choose an accessory"
	if item:
		S.tex(slot,Rect2(4,4,52,52),S.Paint.icon(Goods.design(item)))
		slot.tooltip_text = item+"\n"+profile.item_note(item)+"\nClick to change · Right-click to remove"
		slot.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
				accept_event()
				_equip(""))
	S.label(panel,Rect2(98,26,175,22),"Equipped",12,S.INK)
	S.label(panel,Rect2(98,48,181,30),item if item else "None",16,S.INK,false,true)

func _choose(panel: Panel, active: String) -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var i := 0
	for item: String in Data.PetStats.ACCESSORIES:
		var gear: Dictionary = Data.PetStats.ACCESSORIES[item]
		var owned := profile.bag_count(item)>0
		var equipped := active==item
		var b := S.button(panel,Rect2(17+(i%5)*52,6+floori(i/5.0)*49,46,46),"",_equip.bind("" if equipped else item),equipped)
		b.name = "Choose%d"%i
		b.tooltip_text = "%s · Lv. %d\n%s\n"%[item,gear.level,profile.item_note(item)]
		b.tooltip_text += "Remove" if equipped else ("Equip" if owned else "Buy and equip · %d coins"%gear.price)
		b.disabled = profile.pet_progress[pet].level<gear.level or (not equipped and not owned and profile.gion_coins<gear.price)
		S.tex(b,Rect2(2,2,42,42),S.Paint.icon(Goods.design(item))).modulate.a = .48 if b.disabled else 1.
		i+=1

func _equip(item: String) -> void:
	var ok := profile.set_pet_accessory(pet,item)
	var message := "Equipped %s." % item if item else "Accessory returned to your bag."
	updated.emit(message if ok else profile.error_message)
