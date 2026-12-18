extends Panel
## One menu at a time. Choice callbacks also identify the actor so a late
## release from a previous menu cannot choose the pet's action.
signal selected(action: String, round_no: int, companion: bool)
signal targeted(action: String, target: int, round_no: int)
signal dismissed
const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const SkillBook = preload("res://scripts/skill_book.gd")
const SkillIcons = preload("res://scripts/skill_icons.gd")
const SkillDrag = preload("res://scripts/skill_drag.gd")
const TITLES = {"magic":"Spell","skills":"Skill","bag":"Battle inventory","pets":"Change pet"}
const WIDTH := 250
const LIST_WIDTH := 312
const ROW_HEIGHT := 36
const MAX_ROWS := 7
var item_icon: Callable
var choices: Array[Button] = []
var round_no := 0
var companion := false

func _ready() -> void:
	add_theme_stylebox_override("panel",S.frame("azure"))
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hide()

func _open(title: String, width: int, height: int) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	choices.clear()
	size = Vector2(width,height)
	position = Vector2(get_parent().size.x-width-62,64)
	S.titlebar(self,title,dismissed.emit,false)

func _focus_first() -> void:
	show()
	for b in choices:
		if not b.disabled:
			b.grab_focus()
			break

func show_list(key: String, fight: Combat, pet: String, hero_order := "") -> void:
	round_no = fight.round_no
	companion = pet!=""
	if key in ["skills","magic"]:
		if companion: _pet_list(key,fight,pet,hero_order)
		else: _traveler_list(key,fight)
		_focus_first()
		return
	var p := fight.profile
	var capsules := Combat.CAPSULE_ORDERS.keys().filter(func(order): return p.bag_count(Combat.CAPSULE_ORDERS[order]) > 0)
	for item in p.bag_slots:
		if not p.item_effect(p.base_id(item)).is_empty(): capsules.append("use:"+item)
	_open(TITLES[key],WIDTH,{"magic":150,"skills":150,"pets":min(345,90+32*p.roster.size()),"bag":clampi(74 + 37*capsules.size(),112,345)}[key])
	match key:
		"bag":
			var scroll := ScrollContainer.new()
			scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
			scroll.follow_focus=true
			S.place(self,scroll,Rect2(9,33,WIDTH-18,size.y-72))
			var list := VBoxContainer.new()
			scroll.add_child(list)
			for order: String in capsules:
				var item: String = Combat.CAPSULE_ORDERS.get(order,order.substr(4))
				var b := choice(Rect2(),p.item_name(item),order)
				b.reparent(list,false)
				b.custom_minimum_size=Vector2(212,33)
				SkillIcons.align_row(b,37,43)
				var why := fight.unavailable(order)
				b.disabled=why!=""
				b.tooltip_text=why if b.disabled else p.item_note(item)
				var icon: Texture2D = item_icon.call(item) if item_icon.is_valid() else S.emblem("red flask")
				S.tex(b,Rect2(4,2,29,29),icon)
				S.label(b,Rect2(169,2,39,29),"×%d"%p.stack_count(item),12,S.GOLD,true)
			hint(int(size.y)-39,"No usable items" if capsules.is_empty() else "Use an item",S.GOLD)
		"pets":
			if p.roster.is_empty():
				hint(63,"You have no companions yet.",S.GOLD)
			else:
				var scroll := ScrollContainer.new()
				S.place(self,scroll,Rect2(8,32,234,size.y-86))
				scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
				scroll.follow_focus=true
				var rows := VBoxContainer.new()
				rows.add_theme_constant_override("separation",2)
				scroll.add_child(rows)
				for i in p.roster.size():
					var id: String = p.roster[i]
					var b := choice(Rect2(12,33+41*i,226,35),p.pet_name(id)+("   ·   Active" if id==p.pet else "   ·   %d MP"%fight.order_cost("call:"+id)),"call:"+id)
					b.reparent(rows,false)
					b.clip_text = true
					b.custom_minimum_size=Vector2(216,30)
					var sheet: Dictionary = fight.pet_sheets[id]
					var species: Dictionary = Data.PETS[p.pet_species(id)]
					b.tooltip_text = "%s   ·   %s   ·   Lv. %d   ·   %s\nHP %d/%d   ·   DMG %d   ·   DEF %d" % [
						p.pet_name(id),species.name,sheet.level,species.element,fight.pet_health[id],sheet.max_hp,sheet.damage,sheet.defense]
					if id in p.pet_roles.values():
						b.tooltip_text += "\nCalling ends the %s function." % p.pet_role(id).capitalize()
					var reason := fight.unavailable("call:"+id)
					b.disabled = not reason.is_empty()
					if b.disabled: b.tooltip_text += "\n"+reason
				hint(int(size.y)-49,"Switching uses your action. Choose the new pet’s move next.",S.GOLD)
	_focus_first()

func _pet_list(key: String, fight: Combat, pet: String, order: String) -> void:
	var p := fight.profile
	var kind := "magic" if key == "magic" else "skill"
	var moves := fight.pet_choices(pet,kind)
	var mana := maxi(0,p.mp - fight.order_cost(order))
	var height := mini(maxi(1,moves.size()),MAX_ROWS)*ROW_HEIGHT
	_open("%s   ·   %d MP left"%[TITLES[key],mana],LIST_WIDTH,height+106)
	if moves.is_empty():
		var eligible := Combat.PetActions.offered(p,pet).any(func(skill):
			var move := Combat.PetActions.row(skill)
			return move.battle and move.kind == kind)
		var heading := "No learned %ss here." if eligible else "This species cannot learn battle %ss."
		hint(35,heading%TITLES[key].to_lower(),S.GOLD)
		hint(76,"Find the teacher and required pet level in Pets (P) → Skills." if eligible else "Open Pets → Skills to see which abilities this pet can learn.")
		return
	var scroll := ScrollContainer.new()
	S.place(self,scroll,Rect2(9,32,LIST_WIDTH-18,height))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var info := S.label(self,Rect2(13,height+36,LIST_WIDTH-26,61),"",12,S.GOLD)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for action in moves:
		var move := Combat.PetActions.row(action.substr(4).to_int())
		var reason := fight.pet_error(pet,action,-1,order)
		var cost := fight.order_cost(action)
		var b := choice(Rect2(),"%s    ·    %d MP"%[move.name,cost],action)
		b.reparent(list,false)
		SkillIcons.place_pet(b,Rect2(5,3,ROW_HEIGHT-10,ROW_HEIGHT-10),move)
		SkillIcons.align_row(b,ROW_HEIGHT)
		preload("res://scripts/skill_drag.gd").attach_pet(b,p,move,action.substr(4).to_int())
		b.custom_minimum_size.y = ROW_HEIGHT-4
		b.disabled = not reason.is_empty()
		b.tooltip_text = reason if b.disabled else move.description
		b.accessibility_description = b.tooltip_text
		var show_note := func(): info.text = b.tooltip_text
		b.focus_entered.connect(show_note)
		b.mouse_entered.connect(show_note)
		if choices.size()==1: show_note.call()

func _traveler_list(key: String, fight: Combat) -> void:
	var p := fight.profile
	var testing := p.testing_skills()
	var spell := key=="magic"
	var moves := fight.available_skills("spell" if spell else "skill")
	# Apprentice attacks and borrowed spells still use their original commands.
	var starter := not p.apprentice and ((spell and p.job=="Diviner") or (not spell and p.job=="Journeyman"))
	if starter or (spell and fight.borrowed_spell()!=""):
		var action := "skill" if starter else "magic"
		var detail := "Leave at least 1 HP. Choose Defend for your pet to spare the target."
		if spell:
			detail = "Send a bolt of fire at one enemy." if starter else ("Cast your Magic pet’s spell." if testing else "Cast your Magic pet’s spell using your own MP.")
			var support := fight.active_support(p,"magic")
			if support!="":
				detail += " " + p.pet_effect_note(support,"magic")
		moves.push_front({"action":action,"name":fight.action_name(action),"target":"enemy",
			"mp":Combat.SKILL_COST,"hp":0,"coins":0,"element":"","description":detail})
		if testing and starter: moves[0].job = p.job
	if moves.is_empty():
		_open(TITLES[key],WIDTH,130)
		hint(33,"No battle techniques here.",S.GOLD)
		hint(71,"Assign a pet to Magic to borrow a spell." if spell else "Use Spell or press F6 for your magic.")
		return
	var height := mini(moves.size(),MAX_ROWS)*ROW_HEIGHT
	var extra := 31 if testing else 0
	var caption := "Test mode" if testing else "%s   ·   %d MP" % [p.current_class(),p.mp]
	_open("%s   ·   %s" % [TITLES[key],caption],LIST_WIDTH,height+124+extra)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	S.place(self,scroll,Rect2(9,31+extra,LIST_WIDTH-18,height))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",4)
	scroll.add_child(list)
	var info := S.plate(self,Rect2(9,height+36+extra,LIST_WIDTH-18,79),"inset")
	var preview_icon := S.tex(info,Rect2(7,7,65,65),null)
	var aim := S.label(info,Rect2(9,3,276,20),"",12,S.GOLD)
	var summary := S.label(info,Rect2(9,23,276,52),"",12)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	summary.clip_text = true
	var previews: Array[Callable] = []
	for move in moves:
		var action: String = move.action if move.has("action") else "cast:"+move.id
		var reason := fight.unavailable(action)
		var cost := "Free" if testing else "%d MP"%fight.battle_mana(move)
		if not testing:
			if move.hp>0: cost+="\n%d HP"%Data.Skills.health(p,move)
			if move.coins>0: cost+="\n%d coins"%move.coins
			if move.coins<0: cost+="\n%d × foe Lv."%(-move.coins)
		var title: String = Data.Skills.TARGETS[move.target]
		if move.element!="": title+="   ·   "+move.element
		if move.has("job"): title+="   ·   "+move.job
		var b := S.button(list,Rect2(),move.name,selected.emit.bind(action,round_no,false))
		b.custom_minimum_size.y = ROW_HEIGHT-4
		b.focus_mode = Control.FOCUS_ALL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.disabled = reason!=""
		b.accessibility_name = move.name
		var detail := SkillBook.description(move,testing)
		b.tooltip_text = title+"\n"+detail+("\n"+reason if b.disabled else "")
		b.accessibility_description = cost+"\n"+b.tooltip_text
		var icon := SkillIcons.place(b,Rect2(6,3,26,26),move.get("id",""))
		SkillDrag.attach(b,p,move)
		for state in ["normal","hover","pressed","disabled"]:
			var style := b.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_left = 39 if icon else 9
			style.content_margin_right = 51 if testing else 87
			b.add_theme_stylebox_override(state,style)
		var label := S.label(b,Rect2(),cost,11 if cost.contains("\n") else 12,S.PALE if b.disabled else S.GOLD)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		label.offset_left = -87
		label.offset_right = -9
		var preview := func():
			SkillDrag.attach(info,p,move)
			preview_icon.texture = icon.texture if icon else null
			for line in [aim,summary]:
				line.position.x = 80 if icon else 9
				line.size.x = info.size.x-line.position.x-9
			aim.text = title
			summary.text = reason if b.disabled else detail
			summary.add_theme_color_override("font_color",Color("#ffb591") if b.disabled else S.CREAM)
		b.mouse_entered.connect(preview)
		b.focus_entered.connect(preview)
		if testing: previews.append(preview)
		if choices.is_empty(): preview.call()
		choices.append(b)
	if testing:
		SkillBook.add_search(self,scroll,moves,choices,func(first: int):
			info.visible = first >= 0
			if first >= 0: previews[first].call()
		)

func show_targets(fight: Combat, action: String, pet := "") -> void:
	var targets := fight.friendly_targets(action,pet)
	var either := fight.target_mode(action)=="any"
	_open(fight.action_name(action),LIST_WIDTH,75+targets.size()*38)
	for id in targets:
		var b := S.button(self,Rect2(10,32+choices.size()*38,LIST_WIDTH-20,32),targets[id],
			targeted.emit.bind(action,id,fight.round_no),true)
		b.focus_mode = Control.FOCUS_ALL
		b.clip_text = true
		b.tooltip_text = targets[id]
		b.accessibility_name = targets[id]
		choices.append(b)
	S.label(self,Rect2(9,size.y-39,LIST_WIDTH-18,30),
		"Choose an ally or click an enemy ring." if either else "Choose a target   ·   Esc to cancel",12,S.GOLD,true)
	_focus_first()

func hint(y: int,message: String,tone: Color=S.CREAM) -> void:
	var label := S.label(self,Rect2(11,y,size.x-22,35),"",12,tone,true)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=message

func choice(rect: Rect2,title: String,action: String) -> Button:
	var button := S.button(self,rect,title,selected.emit.bind(action,round_no,companion),true)
	button.focus_mode=Control.FOCUS_ALL
	button.accessibility_name=title
	choices.append(button)
	return button

func row(y: int,action: String,title: String,cost: String,description: String,reason: String) -> void:
	var button := choice(Rect2(11,y,153,31),title,action)
	button.disabled=reason!=""
	button.tooltip_text=reason if button.disabled else description
	button.accessibility_description="%s. %s"%[cost,button.tooltip_text]
	S.label(self,Rect2(166,y,71,31),cost,14,S.GOLD,true)
	hint(y+32,button.tooltip_text,Color("#ffb591") if button.disabled else S.CREAM)
