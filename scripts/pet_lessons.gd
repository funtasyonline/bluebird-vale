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
	var panel := S.plate(self,Rect2(5,36,size.x-10,107),"paper")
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
	var slot := S.plate(panel,Rect2(11,23,60,60),"slot")
	slot.name = "AccessorySlot"
	slot.set_drag_forwarding(_grab.bind(slot,item),_can_equip,_drop)
	slot.tooltip_text = "Drag a pet accessory here from Inventory.\nKai sells accessories in Bluebird Village."
	if item:
		S.tex(slot,Rect2(4,4,52,52),S.Paint.icon(Goods.design(item)))
		slot.tooltip_text = item+"\n"+profile.item_note(item)+"\nDrag back to Inventory to remove."
	S.label(panel,Rect2(82,26,132,22),"Equipped",12,S.INK)
	S.label(panel,Rect2(82,48,132,30),item if item else "None",14,S.INK,false,true)

func _grab(_at: Vector2, slot: Panel, item: String) -> Variant:
	if not item or profile.pet_progress[pet].accessory != item: return null
	var preview := TextureRect.new()
	preview.texture = S.Paint.icon(Goods.design(item))
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(40,40)
	slot.set_drag_preview(preview)
	return {"pet_slot":self,"key":item}

func _can_equip(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("bag") is Control and data.bag.is_ancestor_of(self) \
		and data.get("key") is String and Data.base_id(data.key) in Data.PetStats.ACCESSORIES \
		and profile.stack_count(data.key)>0 and profile.bag_slots[data.key]==data.get("slot")

func _drop(at: Vector2, data: Variant) -> void:
	if _can_equip(at,data): exchange(data.key)

func exchange(key: String, index := -1) -> void:
	var ok := profile.set_pet_accessory(pet,key,index)
	var message := "Equipped %s." % Data.base_id(key) if key else "Accessory returned to your bag."
	updated.emit(message if ok else profile.error_message)
