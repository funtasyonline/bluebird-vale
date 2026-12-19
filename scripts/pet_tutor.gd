extends Panel
## FOE's pet teaching dialogue. A visitor has the same single chain and
## roster checks as a resident teacher. No lesson is committed on preview.
signal closed
signal updated(message: String)

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Actions = preload("res://scripts/foe_pet_actions.gd")
const Trainers = preload("res://scripts/foe_pet_trainers.gd")
const WINDOW := Vector2(548,394)
const PER_PAGE := 5
var profile: Data
var teacher := ""
var revision := 0

func setup(p: Data, npc: String) -> void:
	profile = p
	add_theme_stylebox_override("panel",S.frame("azure"))
	_meet(npc)

func _page(title: String, heading: String, detail: String) -> void:
	revision += 1
	for child in get_children():
		remove_child(child)
		child.queue_free()
	S.titlebar(self,title,closed.emit,false)
	S.label(self,Rect2(14,28,520,28),heading,18,S.GOLD,true,true)
	var subtitle := S.label(self,Rect2(12,55,524,23),"",13,S.CREAM,true)
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subtitle.text = detail
	subtitle.tooltip_text = detail
	subtitle.mouse_filter = Control.MOUSE_FILTER_PASS

# A queued release from an earlier page must never spend a second slot
# or erase a new rank after the player has changed conversations.
func _choice(rect: Rect2, caption: String, action: Callable, gold := false) -> Button:
	var expected := revision
	var guarded := func():
		if expected == revision and is_visible_in_tree(): action.call()
	var button := S.button(self,rect,caption,guarded,gold)
	button.focus_mode = Control.FOCUS_ALL
	button.clip_text = true
	return button

func _description(card: Control, text: String) -> void:
	var label := S.label(card,Rect2(12,23,card.size.x-24,38),"",12,S.CREAM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.text = text
	card.tooltip_text = text

func _meet(npc: String, message := "") -> void:
	if not profile.begin_pet_lesson(npc):
		closed.emit()
		return
	teacher = npc
	var line := message if message else "Choose a pet to learn the next rank or forget a skill."
	if profile.roster.is_empty(): line = "Bring a companion back after you hatch your Beast Egg."
	_page("Pet teacher   ·   " + Trainers.venue(npc),npc,line)
	var skills := Trainers.skills(npc)
	var top := 81 + 33 * (3 - skills.size())
	for i in skills.size():
		var move := Actions.row(skills[i])
		var card := S.plate(self,Rect2(14,top+66*i,520,62),"inset")
		S.label(card,Rect2(12,1,365,23),"%s   ·   Pet Lv. %d"%[move.name,move.level],14,S.GOLD,false,true)
		var cost := "%d MP to use"%move.cost if move.cost else "Free to use"
		if move.id == 1111: cost = "25 MP required to use"
		if move.kind == "passive": cost = "Passive"
		S.label(card,Rect2(372,1,137,23),cost,12,S.PALE,true)
		_description(card,move.description)
	var teach := _choice(Rect2(14,288,256,37),"Teach pet a skill",_roster.bind(false),true)
	var erase := _choice(Rect2(278,288,256,37),"Erase a pet skill",_roster.bind(true))
	teach.disabled = profile.roster.is_empty()
	erase.disabled = profile.roster.is_empty()
	if npc == "Ravel":
		_choice(Rect2(14,341,256,35),"Visiting teachers",_visitors.bind(true))
	elif npc != "Modrey":
		_choice(Rect2(14,341,256,35),"Back to visiting teachers",_visitors.bind(true))
	_choice(Rect2(278,341,256,35),"Close",closed.emit)

func _visitors(filter_roster: bool) -> void:
	profile.end_pet_lesson()
	var eligible := {}
	for id in profile.roster:
		for skill in Actions.offered(profile,id): eligible[Trainers.teacher(skill)] = true
	if eligible.is_empty(): filter_roster = false
	_page("Ravel’s House   ·   Gion #13","Visiting teachers",
		"Teachers for your species, including lessons for later levels." if filter_roster else "Choose a teacher to see their lessons and pet level requirements.")
	var scroll := ScrollContainer.new()
	S.place(self,scroll,Rect2(14,84,520,244))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var names := Trainers.names()
	names.sort()
	for npc in names:
		if npc == "Ravel" or Trainers.area(npc) != profile.area: continue
		if filter_roster and npc not in eligible: continue
		var skills := PackedStringArray()
		for skill in Trainers.skills(npc): skills.append(Actions.row(skill).name)
		var button := _choice(Rect2(),npc,_meet.bind(npc))
		button.reparent(list,false)
		button.custom_minimum_size.y = 44
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("h_separation",8)
		button.tooltip_text = "%s   ·   %s\n%s"%[npc,Trainers.location(npc),", ".join(skills)]
		button.accessibility_description = button.tooltip_text
		var moves := S.label(button,Rect2(156,1,337,42),"",12,S.GOLD)
		moves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		moves.clip_text = true
		moves.text = "  ·  ".join(skills)
	_choice(Rect2(14,341,256,35),"Back to Ravel",_meet.bind("Ravel"))
	var toggle := "Show all visitors" if filter_roster else "My pets’ teachers"
	_choice(Rect2(278,341,256,35),toggle,_visitors.bind(not filter_roster)).disabled = eligible.is_empty()

func _roster(erase: bool, page := 0) -> void:
	var first := Actions.row(Trainers.skills(teacher)[0])
	var heading := "Forget a skill" if erase else "Learn or upgrade"
	_page(teacher+"   ·   "+first.name,heading,"Choose a companion. Level requirements use the pet’s level.")
	for index in range(page*PER_PAGE,mini(profile.roster.size(),(page+1)*PER_PAGE)):
		var id := profile.roster[index]
		var record: Dictionary = profile.pet_progress[id]
		var current := Trainers.current_skill(record,teacher)
		var skill := current if erase else Trainers.next_skill(record,teacher)
		var reason := ""
		if skill == 0:
			reason = "No skill to forget." if erase else "Highest rank learned."
		else:
			reason = profile.pet_lesson_error(id,skill,erase)
		var name_tag := "%s  ·  Lv. %d" % [profile.pet_name(id),record.level]
		var b := _choice(Rect2(14,82+(index%PER_PAGE)*50,520,46),"",_preview.bind(id,skill,erase,page),reason.is_empty())
		b.name = "Pet_"+id
		b.disabled = not reason.is_empty()
		var name_label := S.label(b,Rect2(12,2,174,21),"",13,S.CREAM)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.text = profile.pet_name(id)
		var slots := "%d/%d slots" % [record.skills.size(),maxi(record.skills.size(),Actions.slots(record.species))]
		S.label(b,Rect2(12,23,174,19),"Lv. %d   ·   %s"%[record.level,slots],11,S.GOLD)
		var detail: String = Data.PETS[record.species].name
		if skill:
			var move := Actions.row(skill)
			var verb := "Forget" if erase else ("Upgrade to" if current else "Learn")
			detail = "%s%s   ·   Lv. %d"%["" if reason else verb+" ",move.name,move.level]
		S.label(b,Rect2(194,2,314,21),detail,12,S.PALE if b.disabled else S.CREAM).clip_text = true
		S.label(b,Rect2(194,23,314,19),reason if reason else Data.PETS[record.species].name,11,Color("#ffb591") if reason else S.GOLD)
		b.tooltip_text = name_tag+"   ·   "+slots+"\n"+detail+("\n"+reason if reason else "")
		b.accessibility_name = name_tag
		b.accessibility_description = b.tooltip_text
	_choice(Rect2(14,341,156,35),"Back",_meet.bind(teacher))
	if page > 0: _choice(Rect2(196,341,156,35),"Previous page",_roster.bind(erase,page-1))
	if (page+1)*PER_PAGE < profile.roster.size():
		_choice(Rect2(378,341,156,35),"Next page",_roster.bind(erase,page+1))

func _preview(id: String, skill: int, erase: bool, page: int) -> void:
	if not profile.pet_lesson_error(id,skill,erase).is_empty():
		_roster(erase,page)
		return
	var record: Dictionary = profile.pet_progress[id]
	var current := Trainers.current_skill(record,teacher)
	var move := Actions.row(skill)
	var verb := "Forget" if erase else ("Upgrade to" if current else "Learn")
	_page(teacher+"   ·   Pet training",verb+" "+move.name+"?",
		"%s   ·   Lv. %d   ·   %d/%d slots"%[profile.pet_name(id),record.level,record.skills.size(),maxi(record.skills.size(),Actions.slots(record.species))])
	var card := S.plate(self,Rect2(14,111,520,62),"inset")
	S.label(card,Rect2(12,1,490,23),"%s   ·   Requires pet Lv. %d"%[move.name,move.level],14,S.GOLD,false,true)
	_description(card,move.description)
	var effect := "This lesson uses one free slot. Teaching is free."
	if erase: effect = "This frees one slot and removes all ranks of this skill. Relearning starts at the first rank."
	elif current: effect = "This replaces %s in the same slot."%Actions.row(current).name
	var note := S.label(self,Rect2(42,188,464,94),"",15,S.CREAM,true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = effect
	_choice(Rect2(14,341,256,35),"Cancel",_roster.bind(erase,page))
	_choice(Rect2(278,341,256,35),"Confirm",_confirm.bind(id,skill,erase),true)

func _confirm(id: String, skill: int, erase: bool) -> void:
	var ok := profile.erase_pet_skill(id,skill) if erase else profile.learn_pet_skill(id,skill)
	if not ok:
		_meet(teacher,profile.error_message)
		return
	var message := "%s %s %s." % [profile.pet_name(id),"forgot" if erase else "learned",Actions.row(skill).name]
	updated.emit(message)
	_meet(teacher,message)
