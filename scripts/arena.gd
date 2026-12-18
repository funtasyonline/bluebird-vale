extends Control
signal finished
signal message(text: String)
const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const BattleMenu = preload("res://scripts/battle_menu.gd")
const Art = preload("res://scripts/hud_art.gd")
const QuickBar = preload("res://scripts/action_bar.gd")
const Formation = preload("res://scripts/battle_stage.gd")
const Wand = preload("res://assets/vale/wand.svg")
const Sword = preload("res://assets/vale/attack_cursor.svg")
const SHORTCUTS = ["strike","skill","guard","bag","stone","pets","flee","chat"]
const COMMANDS = [
	["strike","strike","Attack  ·  F5"],
	["guard","guard","Defend  ·  F7"],
	["magic","magic","Spell"],
	["skills","skills","Skill"],
	["bag","bag","Use an item"],
	["pets","book","Change pet  ·  F10"],
	["flee","flee","Run  ·  F11"]
]
var fight: Combat
var hud
var stage := Formation.new()
var command_menu := BattleMenu.new()
var quick := QuickBar.new()
var actors: Dictionary
var target_button: Button
var commands: Array[Button] = []
var returning := false
var chat: LineEdit
var round_text: Label
var time_label: Label
var timer_bar: ProgressBar
var hp_top: ProgressBar
var mana_bar: ProgressBar
var hp_text: Label
var mp_text: Label
var pet_panel: Control
var pet_name: Label
var pet_vitals: Label
var support_panel: Control
var support_text: Label
var turn_name: Label
var prompt: Label
var inspect: Panel
var details: Label
var portrait := preload("res://scripts/actor.gd").new()
var pending := ""
var hero_order := ""
var hero_target := -1
var companion := ""
var panel_key := ""
var busy := false
var current_action := ""
var pace := 1.0
var decision_seconds := 25.0
var _clock: Callable
var _deadline := 0.0
var _round := 0
var _submitted := true
var _conversation_index: int
var _tools_index: int

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var field := ColorRect.new()
	var tint := ShaderMaterial.new()
	tint.shader = preload("res://assets/battle_field.gdshader")
	field.material=tint
	field.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	stage.build(fight)
	actors=stage.actors
	target_button=stage.targets[0]
	stage.targeted.connect(commit_target)
	stage.inspecting.connect(_inspect)
	stage.impact.connect(_on_impact)
	stage.cast_changed.connect(_on_cast_changed)
	_build_vitals()
	_build_commands()
	_build_dock()
	add_child(command_menu)
	if hud: command_menu.item_icon=hud.panels.item_icon
	command_menu.selected.connect(_on_choice)
	command_menu.targeted.connect(_on_friendly_target)
	command_menu.dismissed.connect(close_panel)
	message.emit("Encounter · "+fight.name_of(0) if fight.enemies.size()==1 else "%d wild creatures appeared."%fight.enemies.size())
	_prepare_turn()

func _build_vitals() -> void:
	var cap := Art.plate(self,Rect2(4,4,199,28),"rim")
	timer_bar=Art.meter(cap,Rect2(5,5,189,18),"xp")
	timer_bar.max_value=1.
	timer_bar.step=0.
	round_text=S.label(cap,Rect2(12,4,121,20),"",12,S.CREAM)
	time_label=S.label(cap,Rect2(142,4,44,20),"",12,Color.WHITE,true)
	var panel := Art.plate(self,Rect2(4,32,168,42),"glass")
	hp_top=Art.meter(panel,Rect2(31,4,131,16),"green")
	mana_bar=Art.meter(panel,Rect2(31,22,131,16),"blue")
	for i in 2: S.label(panel,Rect2(2,3+i*18,29,18),["HP","MP"][i],11,S.CREAM,true)
	hp_text=S.label(panel,Rect2(31,3,131,18),"",11,Color.WHITE,true)
	mp_text=S.label(panel,Rect2(31,21,131,18),"",11,Color.WHITE,true)
	for label in [round_text,time_label,hp_text,mp_text]: label.add_theme_constant_override("outline_size",3)
	pet_panel=Art.plate(self,Rect2(4,75,168,44),"glass")
	pet_name=S.label(pet_panel,Rect2(4,2,160,19),"",12,S.GOLD,true,true)
	pet_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	pet_vitals=S.label(pet_panel,Rect2(4,21,160,19),"",11,S.CREAM,true)
	support_panel=Art.plate(self,Rect2(4,120,168,26),"glass")
	support_text=S.label(support_panel,Rect2(4,2,160,22),"",11,S.GOLD,true)
	var banner := S.plate(self,Rect2(size.x*.5-141,5,282,52),"azure")
	banner.set_anchors_preset(PRESET_CENTER_TOP)
	banner.add_child(portrait)
	portrait.position=Vector2(28,43)
	portrait.facing=1
	turn_name=S.label(banner,Rect2(49,4,225,22),"",14,S.GOLD,true,true)
	prompt=S.label(banner,Rect2(48,25,226,21),"",12,S.CREAM,true)
	turn_name.clip_text=true
	prompt.clip_text=true
	inspect=S.plate(self,Rect2(size.x-399,size.y-142,390,49),"paper")
	inspect.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	inspect.mouse_filter=MOUSE_FILTER_IGNORE
	details=S.label(inspect,Rect2(5,3,380,43),"",13,S.INK,true)
	inspect.hide()

func _build_commands() -> void:
	var strip := Art.plate(self,Rect2(size.x-50,4,48,301))
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	for i in COMMANDS.size():
		var data: Array = COMMANDS[i]
		var b := Art.keycap(strip,Rect2(4,4+i*42,40,40),data[1],data[2],dispatch.bind(data[0]),"gold")
		var action: String=["Attack","Defend","","","Use item","Change pet","Run"][i]
		if action!="":
			var key:=preload("res://scripts/options.gd").binding(action)
			b.tooltip_text = ("Use an item" if i==4 else action)+"  ·  "+OS.get_keycode_string(key)
			b.accessibility_name = b.tooltip_text
		b.mouse_entered.connect(_hint.bind(i))
		b.mouse_exited.connect(_hint.bind(-1))
		b.focus_mode=Control.FOCUS_ALL
		b.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
		if i==6: b.tooltip_text+="\n%d%% chance from Luck. Failure costs your action."%fight.escape_chance()
		if i==1: b.tooltip_text+="\nSkip this attack and reduce incoming damage."
		commands.append(b)

func _hint(index: int) -> void:
	if _submitted: return
	if index<0:
		_show_plan()
		return
	if commands[index].disabled:
		prompt.text="Traveler only   ·   Esc to go back"
	elif index==6:
		prompt.text="Run   ·   %d%% escape chance"%fight.escape_chance()
	else:
		prompt.text=["Attack   ·   Choose a target","Defend   ·   Skip your attack","Spell   ·   Use magic","Skill   ·   Use a technique","Use an item","Pet   ·   Switch companion"][index]

func _build_dock() -> void:
	# Reuse the exact conversation, recipient, channel and scrollback in the field.
	_conversation_index=hud.conversation.get_index()
	_tools_index=hud.tools.get_index()
	hud.conversation.reparent(self,false)
	hud.tools.reparent(self,false)
	hud.tools.in_battle=true
	chat=hud.chat
	S.place(self,quick,Rect2(size.x-374,size.y-52,368,46))
	quick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quick.build(fight.profile,true)
	quick.chosen.connect(_shortcut)
	quick.notice.connect(message.emit)

func restore_dock() -> void:
	hud.tools.close()
	hud.tools.in_battle=false
	hud.conversation.reparent(hud,false)
	hud.tools.reparent(hud,false)
	# Reparent appends children, which otherwise leaves chat above field windows.
	hud.move_child(hud.conversation,_conversation_index)
	hud.move_child(hud.tools,mini(_tools_index,hud.get_child_count()-1))
	_cursor(false)

func _shortcut(key: String) -> void:
	if not _accepts_input(): return
	# Pet List is assigned on the pet bar, but switching uses the traveler turn.
	if key=="book":
		dispatch(key)
		return
	if quick.bar!=int(companion!=""):
		message.emit("Choose the current actor’s action first.")
		return
	if key in fight.profile.roster:
		message.emit("Use that shortcut in the field.")
		return
	if key.begins_with("cast:") or key.begins_with("pet:"):
		select_action(key)
		return
	match key:
		"Assist": dispatch("strike")
		"Guard": dispatch("guard")
		"pet_skill": show_panel("skills")
		"pet_spell": show_panel("magic")
		"skill": select_action("skill")
		"wave","map": message.emit("Use that shortcut in the field.")
		_: dispatch(key)

func _on_cast_changed(id: String) -> void:
	if id.is_empty():
		prompt.text = "Resolving actions…"
		return
	var row := Data.Skills.get_skill(id)
	prompt.text = ("Using %s…" if row.kind=="skill" else "Casting %s…") % row.name

func _on_impact(event: Dictionary) -> void:
	message.emit(event.text)
	_vitals(event.hp,event.max_hp,event.mp,event.max_mp)
	_pet_vitals(event.pet,event.pet_hp)

func _support_status(preview: String) -> void:
	var p := fight.profile
	var lines := PackedStringArray()
	var tips := PackedStringArray()
	for role in ["arms","armor","magic","soul"]:
		var id := p.pet_for_role(role)
		if id.is_empty() or id == preview: continue
		var element := p.pet_element(role)
		var text := ""
		var note := p.pet_role_error(id,role)
		if element.is_empty():
			text = "%s  ·  Paused" % role.capitalize()
		else:
			text = "%s %s" % [element,{"arms":"weapon","armor":"armor","magic":"orb","soul":"Soul"}[role]]
			if role == "soul": text += "  ·  %ds" % p.soul_seconds_left(id)
			note = p.pet_effect_note(id,role)
		lines.append(text)
		tips.append("%s  ·  %s\n%s" % [role.capitalize(),p.pet_name(id),note])
	support_panel.visible = not lines.is_empty()
	support_panel.position.y = 120 if pet_panel.visible else 75
	support_panel.size.y = 8 + 18 * lines.size()
	support_text.size.y = support_panel.size.y - 4
	support_text.text = "\n".join(lines)
	support_panel.tooltip_text = "\n".join(tips)

func _pet_vitals(id: String, hp: int) -> void:
	pet_panel.visible = id != ""
	if id == "": return
	var sheet: Dictionary = fight.pet_sheets[id]
	pet_name.text = "%s   ·   Lv. %d" % [fight.profile.pet_name(id),sheet.level]
	pet_vitals.text = "HP %d/%d    DEF %d" % [hp,sheet.max_hp,sheet.defense]
	pet_panel.tooltip_text = "Damage %d   ·   Hit %d   ·   Dodge %d\nDefend halves physical damage to your pet.\nAbilities use your MP." % [
		sheet.damage,sheet.hit,sheet.dodge]

func _vitals(hp: int,maximum: int,mp: int,capacity: int) -> void:
	hp_top.max_value=maximum
	hp_top.value=hp
	mana_bar.max_value=capacity
	mana_bar.value=mp
	hp_text.text="%d / %d"%[hp,maximum]
	mp_text.text="%d / %d"%[mp,capacity]

func _melee_hint(defense: String, effect := "") -> String:
	var attack := fight.physical_element(fight.profile,effect)
	if attack.is_empty(): return ""
	var source := "pet" if effect == "unleash" else "weapon"
	return "%s %s ×%.1f" % [attack,source,Combat.F.element(attack,defense)]

func _inspect(id: int) -> void:
	inspect.visible=id>=0
	if id<0: return
	var e := fight.enemies[id]
	var can_seal := fight.profile.can_capture()
	var hint := ""
	if can_seal and (pending in Combat.CAPSULE_ORDERS or (pending.is_empty() and fight.live_count()==1 and e.hp*2 <= e.maximum)):
		var order := pending
		if order not in Combat.CAPSULE_ORDERS:
			for candidate in Combat.CAPSULE_ORDERS:
				if fight.unavailable(candidate,id).is_empty():
					order = candidate
					break
		hint = fight.unavailable(order,id) if order != "" else "Use an item"
		if hint=="": hint="%.2f%% catch   ·   Item → %s" % [fight.capture_chance(id)*100,fight.action_name(order)]
	if pending.begins_with("pet:"):
		hint = fight.pet_error(companion,pending,id,hero_order)
		if hint.is_empty(): hint = "%s   ·   %d MP" % [fight.action_name(pending),fight.order_cost(pending)]
	elif pending.begins_with("cast:") or (companion=="" and pending=="skill" and fight.profile.job=="Soldier"):
		var row := Data.Skills.get_skill("impact" if pending=="skill" else pending.substr(5))
		var reason := fight.unavailable(pending,id)
		if reason!="": hint=reason
		elif fight.profile.testing_skills():
			hint="%s   ·   Free" % row.name
		elif row.coins!=0:
			hint="%s   ·   %d coins" % [row.name,fight.coin_cost(row,id)]
		else:
			hint="%s   ·   %d MP" % [row.name,fight.battle_mana(row)]
		var element := _melee_hint(e.element,row.effect)
		if reason.is_empty() and not element.is_empty(): hint += "   ·   " + element
	elif pending in ["attack","skill","magic"]:
		if companion != "":
			var element: String = Data.PETS[fight.profile.pet_species(companion)].element
			hint = "%s pet ×%.1f" % [element,Combat.F.element(element,e.element)]
		elif pending=="attack": hint = _melee_hint(e.element)
		elif pending=="magic": hint = fight.profile.pet_element("magic")+" orb"
	var move := "Spell" if fight.wild_casts(id) else "Attack"
	if pending.is_empty() and companion.is_empty() and hint.is_empty():
		hint = _melee_hint(e.element)
		var armor := Combat.F.defense_element(fight.profile)
		if move == "Attack" and not armor.is_empty():
			move = "Attack vs %s armor ×%.1f" % [armor,Combat.F.element(e.element,armor)]
	if hint.is_empty(): hint = "Next move   ·   " + move
	elif pending=="": hint += "   ·   " + move
	details.text="%s  ·  Lv. %d  ·  %s  ·  %d / %d HP\n%s" % [fight.name_of(id),e.level,e.element,e.hp,e.maximum,hint]

func _cursor(sword: bool) -> void:
	quick.aim(pending if sword and pending!="attack" else "")
	if DisplayServer.get_name()!="headless":
		Input.set_custom_mouse_cursor((Sword if pending=="attack" else Wand) if sword else null,Input.CURSOR_CROSS,Vector2(2,2) if sword else Vector2.ZERO)
	mouse_default_cursor_shape=CURSOR_CROSS if sword else CURSOR_ARROW
	for b in stage.targets: b.mouse_default_cursor_shape=CURSOR_CROSS if sword else CURSOR_POINTING_HAND

func _set_controls(enabled: bool) -> void:
	quick.locked=not enabled
	for b in quick.slots+quick.tabs: b.disabled=not enabled
	for i in commands.size():
		var b := commands[i]
		b.disabled=not enabled or (companion!="" and i>=4)
		b.modulate.a=.52 if b.disabled else 1.

func _show_plan() -> void:
	var pet := companion!=""
	var name_of_actor := fight.profile.pet_name(companion) if pet else fight.profile.hero_name
	var step := "2 / 2" if pet else ("1 / 2" if fight.profile.pet!="" else "1 / 1")
	turn_name.text="%s   ·   %s"%[name_of_actor,step]
	if pet:
		var species := fight.profile.pet_species(companion)
		portrait.setup(species,27 if species=="slime" else 31)
	else: portrait.setup(fight.profile.race.to_lower(),38,fight.profile.dye,fight.profile)
	var move := "Attack"
	if pending!="": move=fight.action_name(pending)
	prompt.text="%s   ·   Click an enemy"%move
	if panel_key=="targets":
		prompt.text="Choose an ally or enemy" if fight.target_mode(pending)=="any" else "Click a character to target"
	if pet:
		turn_name.text+="   ·   %d MP"%maxi(0,fight.profile.mp-fight.order_cost(hero_order))
		if pending=="":
			prompt.text="Click to attack   ·   Esc to undo"
			if hero_order=="flee": prompt.text="Run queued   ·   Pick a pet action"
			elif hero_order in Combat.CAPSULE_ORDERS: prompt.text=fight.action_name(hero_order)+" queued   ·   Pick a pet action"
			elif hero_order.begins_with("cast:"): prompt.text="Queued   ·   "+fight.action_name(hero_order)
	if panel_key in ["skills","magic"]:
		prompt.text="Choose a %s   ·   Esc to cancel"%("skill" if panel_key=="skills" else "spell")
	for i in commands.size():
		var selected: bool = (i==0 and pending=="attack") or panel_key==COMMANDS[i][0]
		commands[i].add_theme_stylebox_override("normal",Art.face("pearl" if selected else "gold"))

func _plan(id: String) -> void:
	companion=id
	pending=""
	_cursor(false)
	_set_controls(true)
	quick.bar=int(id!="")
	quick.refresh()
	var active := id if id!="" else fight.profile.pet
	stage.preview_pet(active)
	_pet_vitals(active,fight.pet_health.get(active,0))
	_support_status(active)
	var friend := ""
	if hero_target < -1:
		var row := Data.Skills.get_skill(hero_order.trim_prefix("cast:"))
		friend = Combat.Techniques.friend_key(-2-hero_target,row.target=="any_pet")
	stage.choose("pet" if id!="" else "hero",hero_target,friend)
	_show_plan()

func refresh_vitals() -> void:
	var p := fight.profile
	_vitals(p.hp,p.max_hp(),p.mp,p.max_mp())

func _prepare_turn() -> void:
	_round=fight.round_no
	current_action=""
	hero_order=""
	hero_target=-1
	refresh_vitals()
	_plan("")
	_update_clock(decision_seconds)

func start_turn() -> void:
	# The first turn is drawn during the reveal, before its clock starts.
	_submitted=false
	# Leave the full catalog open while experimenting with targets and shortcuts.
	_deadline=INF if fight.profile.testing_skills() else _now()+decision_seconds

func _now() -> float:
	return float(_clock.call()) if _clock.is_valid() else Time.get_ticks_usec()*.000001

func use_clock(source: Callable) -> void:
	_clock=source
	if not _submitted:
		start_turn()
		_update_clock(decision_seconds)

func time_left() -> float:
	return 0. if _submitted else maxf(0.,_deadline-_now())

func _update_clock(left: float) -> void:
	if fight.profile.testing_skills():
		timer_bar.value=1.
		round_text.text="Round %02d   ·   Test"%_round
		time_label.text="∞"
		return
	timer_bar.value=left/decision_seconds
	var urgent := left<=5.
	var seconds := "%d s"%ceili(left)
	if time_label.text==seconds: return
	time_label.text=seconds
	time_label.add_theme_color_override("font_color",Color("#ff9970") if urgent else Color.WHITE)
	timer_bar.add_theme_stylebox_override("fill",Art.face("food" if urgent else "xp"))
	round_text.text="Round %02d"%_round if not urgent else "Time is short!"

func _process(_delta: float) -> void:
	tick_clock()

func tick_clock() -> void:
	if _submitted or is_inf(_deadline): return
	var left := time_left()
	if left<=0.: _resolve(true)
	else: _update_clock(left)

func _accepts_input() -> bool:
	if _submitted: return false
	if _now()>=_deadline:
		_resolve(true)
		return false
	return true

func dispatch(key: String) -> void:
	if fight.outcome!="" and not busy: return
	if key=="chat":
		chat.grab_focus()
		return
	if key in ["mask","channel","motions","emotes"]:
		if hud.tools.current==key: hud.tools.close()
		else: hud.tools.open(key)
		return
	if key.begins_with("show:"):
		if not busy: actors.hero.perform(key.trim_prefix("show:"))
		return
	if not _accepts_input(): return
	hud.tools.close()
	if companion!="" and (key in Data.CAPSULES or key in ["bag","pets","book","flee"]):
		message.emit("Choose a pet action or press Esc to change your own.")
		return
	match key:
		"strike": select_action("attack")
		"guard","flee": select_action(key)
		"stone": select_action("seal")
		"capsule_2","capsule_3": select_action(key)
		"skill": show_panel("magic" if companion=="" and fight.profile.job=="Diviner" else "skills")
		"magic","skills","bag","pets": show_panel(key)
		"book": show_panel("pets")
		_: message.emit("This menu is available in the field.")

func show_panel(key: String) -> void:
	_cancel_target()
	if panel_key==key:
		close_panel()
		return
	panel_key=key
	command_menu.show_list(key,fight,companion,hero_order)
	_show_plan()

func close_panel() -> void:
	var targeting := panel_key=="targets"
	panel_key=""
	command_menu.hide()
	if targeting: _cancel_target()
	elif not _submitted: _show_plan()

func _on_choice(action: String, expected: int, pet: bool) -> void:
	if expected==_round and pet==(companion!="") and panel_key not in ["","targets"]: select_action(action)

func _on_friendly_target(action: String, id: int, expected: int) -> void:
	if expected==_round and panel_key=="targets" and pending==action: commit_target(id)

func select_action(action: String) -> void:
	if not _accepts_input(): return
	close_panel()
	_cancel_target()
	var reason := fight.unavailable(action) if companion=="" else fight.pet_error(companion,action,-1,hero_order)
	if reason!="":
		message.emit(reason)
		return
	var mode := fight.target_mode(action)
	if mode=="auto":
		_order(action,-1)
		return
	pending=action
	for button in stage.targets:
		if button.has_focus(): button.release_focus()
	_cursor(true)
	if action.begins_with("cast:"): stage.aiming=Data.Skills.get_skill(action.substr(5))
	if mode in ["friend","any"]:
		panel_key="targets"
		stage.aim_friends(action,companion)
	stage.highlight(-1)
	_show_plan()

func _cancel_target() -> void:
	if pending=="": return
	pending=""
	stage.clear_friends()
	stage.aiming={}
	_cursor(false)
	for b in stage.targets:
		if b.has_focus(): b.release_focus()
	stage.highlight(-1)
	if not _submitted: _show_plan()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _submitted:
		if event.button_index==MOUSE_BUTTON_RIGHT: _back()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			close_panel()
			_cancel_target()
			hud.tools.close()

func _back() -> void:
	if not _accepts_input(): return
	if hud.tools.close(): return
	if panel_key!="": close_panel()
	elif pending!="": _cancel_target()
	elif companion!="":
		hero_order=""
		hero_target=-1
		_plan("")

func commit_target(id: int) -> void:
	if not _accepts_input(): return
	if id>=0 and (not fight.living(id) or fight.target_mode(pending)=="friend"): return
	if id==-1 or (id<0 and panel_key!="targets"): return
	var action := pending if pending!="" else "attack"
	var reason := fight.unavailable(action,id) if companion=="" else fight.pet_error(companion,action,id,hero_order)
	if reason!="":
		message.emit(reason)
		return
	close_panel()
	hud.tools.close()
	_cancel_target()
	_order(action,id)

func _order(action: String,id: int) -> void:
	if companion!="":
		_resolve(false,action,id)
		return
	hero_order=action
	hero_target=id
	var next := fight.following(action)
	if next!="": _plan(next)
	else: _resolve(false)

func _input(e: InputEvent) -> void:
	# Check focus before the GUI handles Enter. Choosing a target can release
	# its button during this same event and must not also open chat.
	if e is InputEventKey and e.pressed and not e.echo and not e.alt_pressed and e.keycode==KEY_ENTER:
		if get_viewport().gui_get_focus_owner()==null:
			get_viewport().set_input_as_handled()
			if pending!="" and fight.target_mode(pending)=="enemy":
				commit_target(stage.hovered if stage.hovered>=0 else fight.first_alive())
			else: dispatch("chat")

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	var action := preload("res://scripts/options.gd").action_for(e.keycode)
	if action.begins_with("Slot "):
		if _accepts_input(): quick.activate(action.right(1).to_int()-1)
	elif action in ["Attack","Techniques","Defend","Use item","Capture","Change pet","Run","Chat"]:
		dispatch(SHORTCUTS[preload("res://scripts/options.gd").DEFAULTS[action]-KEY_F5])
	elif e.keycode==KEY_ESCAPE: _back()
	else: return
	get_viewport().set_input_as_handled()

func _resolve(timeout: bool,pet_action := "",id := -1) -> void:
	if _submitted: return
	timeout = timeout or _now()>=_deadline
	var action := "timeout" if timeout else hero_order
	if not fight.resolve(action,pet_action,hero_target,id):
		hero_order=""
		hero_target=-1
		_plan("")
		message.emit("Choose both actions again.")
		return
	_submitted=true
	current_action=action
	busy=true
	close_panel()
	hud.tools.close()
	_cancel_target()
	_set_controls(false)
	stage.preview_pet(fight.profile.pet)
	stage.choose("")
	turn_name.text="Round %02d"%_round
	prompt.text="Resolving actions…"
	timer_bar.value=0
	time_label.text="—"
	_play_turn()

func _play_turn() -> void:
	var speed := pace*clampf(5.0/maxi(1,fight.events.size()),.5,1.)
	await stage.play_events(fight.events,speed)
	busy=false
	if fight.outcome=="":
		_prepare_turn()
		start_turn()
	else: result()

func result() -> void:
	if returning or busy or fight.outcome.is_empty(): return
	returning=true
	turn_name.text = fight.outcome
	prompt.text = "Round %02d" % _round
	turn_name.get_parent().hide()
	inspect.hide()
	hud.tools.close()
	chat.release_focus()
	if fight.outcome in ["Victory","Sealed"]:
		# Remove combat-only controls and pre-reward vitals during the cheer.
		for panel in [timer_bar.get_parent(),hp_top.get_parent(),pet_panel,support_panel,commands[0].get_parent(),quick]:
			panel.hide()
		stage.celebrate()
	finished.emit()
