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
const Sword = preload("res://assets/vale/attack_cursor.svg")
const SHORTCUTS = ["strike","skill","guard","herb","stone","pets","flee","chat"]
const COMMANDS = [
	["strike","strike","Attack  ·  F5"],
	["guard","guard","Defend  ·  F7"],
	["magic","magic","Spell"],
	["skills","skills","Skill"],
	["bag","bag","Item  ·  Herb F8  /  Seal F9"],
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
var reward_panel: Panel
var chat: LineEdit
var round_text: Label
var time_label: Label
var timer_bar: ProgressBar
var hp_top: ProgressBar
var mana_bar: ProgressBar
var hp_text: Label
var mp_text: Label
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
	_build_vitals()
	_build_commands()
	_build_dock()
	add_child(command_menu)
	command_menu.selected.connect(_on_choice)
	command_menu.dismissed.connect(close_panel)
	message.emit("Encounter · "+fight.name_of(0) if fight.enemies.size()==1 else "%d wild creatures appeared."%fight.enemies.size())
	_begin_turn()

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
	var banner := S.plate(self,Rect2(size.x*.5-141,5,282,52),"azure")
	banner.set_anchors_preset(PRESET_CENTER_TOP)
	banner.add_child(portrait)
	portrait.position=Vector2(28,43)
	portrait.facing=1
	turn_name=S.label(banner,Rect2(49,4,225,22),"",14,S.GOLD,true,true)
	prompt=S.label(banner,Rect2(48,25,226,21),"",12,S.CREAM,true)
	turn_name.clip_text=true
	prompt.clip_text=true
	inspect=S.plate(self,Rect2(size.x-319,size.y-142,310,49),"paper")
	inspect.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	inspect.mouse_filter=MOUSE_FILTER_IGNORE
	details=S.label(inspect,Rect2(5,3,300,43),"",13,S.INK,true)
	inspect.hide()

func _build_commands() -> void:
	var strip := Art.plate(self,Rect2(size.x-50,4,48,301))
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	for i in COMMANDS.size():
		var data: Array = COMMANDS[i]
		var b := Art.keycap(strip,Rect2(4,4+i*42,40,40),data[1],data[2],dispatch.bind(data[0]),"gold")
		var inset := ColorRect.new()
		inset.color=Color("#08132a")
		inset.mouse_filter=MOUSE_FILTER_IGNORE
		S.place(b,inset,Rect2(2,2,36,36))
		b.move_child(inset,0)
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
		prompt.text=["Attack   ·   Choose a target","Defend   ·   Skip your attack","Spell   ·   Use magic","Skill   ·   Use a technique","Item   ·   Heal or capture","Pet   ·   Switch companion"][index]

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
	match key:
		"Assist": dispatch("strike")
		"Guard": dispatch("guard")
		"pet_skill": select_action("skill")
		"pet_spell": select_action("magic")
		"skill": select_action("skill")
		"eat","wave","map","fox","hare","slime": message.emit("Use that shortcut in the field.")
		_: dispatch(key)

func _on_impact(event: Dictionary) -> void:
	message.emit(event.text)
	_vitals(event.hp,event.max_hp,event.mp,event.max_mp)

func _vitals(hp: int,maximum: int,mp: int,capacity: int) -> void:
	hp_top.max_value=maximum
	hp_top.value=hp
	mana_bar.max_value=capacity
	mana_bar.value=mp
	hp_text.text="%d / %d"%[hp,maximum]
	mp_text.text="%d / %d"%[mp,capacity]

func _inspect(id: int) -> void:
	inspect.visible=id>=0
	if id<0: return
	var e := fight.enemies[id]
	var hint := "Capture at %d HP or less"%fight.seal_limit(id)
	if e.hp<=fight.seal_limit(id):
		hint=fight.unavailable("seal",id)
		if hint=="": hint="Ready to capture   ·   Item → Seal stone"
	details.text="%s   ·   %s   ·   %d / %d HP\n%s" % [fight.name_of(id),Data.PETS[e.species].element,e.hp,e.maximum,hint]

func _cursor(sword: bool) -> void:
	if DisplayServer.get_name()!="headless":
		Input.set_custom_mouse_cursor(Sword if sword else null,Input.CURSOR_CROSS,Vector2(2,2) if sword else Vector2.ZERO)
	mouse_default_cursor_shape=CURSOR_CROSS if sword else CURSOR_ARROW
	for b in stage.targets: b.mouse_default_cursor_shape=CURSOR_CROSS if sword else CURSOR_POINTING_HAND

func _set_controls(enabled: bool) -> void:
	quick.locked=not enabled
	if not enabled: quick.close_picker()
	for b in quick.slots+quick.tabs: b.disabled=not enabled
	for i in commands.size():
		var b := commands[i]
		b.disabled=not enabled or (companion!="" and i>=4)
		b.modulate.a=.52 if b.disabled else 1.

func _show_plan() -> void:
	var pet := companion!=""
	var name_of_actor: String = Data.PETS[companion].name if pet else fight.profile.hero_name
	var step := "2 / 2" if pet else ("1 / 2" if fight.profile.pet!="" else "1 / 1")
	turn_name.text="%s   ·   %s"%[name_of_actor,step]
	if pet: portrait.setup(companion,27 if companion=="slime" else 31)
	else: portrait.setup(fight.profile.race.to_lower(),38,fight.profile.dye,fight.profile)
	var move := "Attack"
	if pending=="seal": move="Seal"
	elif pending in ["skill","magic"]:
		move=Combat.PET_MOVES[companion][int(pending=="magic")] if pet else Data.SKILL[fight.profile.job]
	prompt.text="%s   ·   Click an enemy"%move
	if pet:
		turn_name.text+="   ·   %d MP"%fight.pet_mana[companion]
		if pending=="":
			prompt.text="Click to attack   ·   Esc to undo"
			if hero_order=="flee": prompt.text="Run queued   ·   Pick a pet action"
			elif hero_order=="seal": prompt.text="Seal queued   ·   Pick a pet action"
	for i in commands.size():
		var selected: bool = (i==0 and pending=="attack") or panel_key==COMMANDS[i][0]
		commands[i].add_theme_stylebox_override("normal",Art.face("pearl" if selected else "gold"))

func _plan(id: String) -> void:
	companion=id
	pending=""
	_cursor(false)
	_set_controls(true)
	quick.close_picker()
	quick.bar=int(id!="")
	quick.refresh()
	stage.preview_pet(id if id!="" else fight.profile.pet)
	stage.choose("pet" if id!="" else "hero",hero_target)
	_show_plan()

func _begin_turn() -> void:
	var p := fight.profile
	_round=fight.round_no
	_submitted=false
	current_action=""
	hero_order=""
	hero_target=-1
	_vitals(p.hp,p.max_hp(),p.mp,p.max_mp())
	_plan("")
	_deadline=_now()+decision_seconds
	_update_clock(decision_seconds)

func _now() -> float:
	return float(_clock.call()) if _clock.is_valid() else Time.get_ticks_usec()*.000001

func use_clock(source: Callable) -> void:
	_clock=source
	if not _submitted:
		_deadline=_now()+decision_seconds
		_update_clock(decision_seconds)

func time_left() -> float:
	return 0. if _submitted else maxf(0.,_deadline-_now())

func _update_clock(left: float) -> void:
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
	if _submitted: return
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
	quick.close_picker()
	hud.tools.close()
	if companion!="" and key in ["bag","herb","stone","pets","book","flee"]:
		message.emit("Choose a pet action or press Esc to change your own.")
		return
	match key:
		"strike": select_action("attack")
		"guard","herb","flee": select_action(key)
		"stone": select_action("seal")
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
	command_menu.show_list(key,fight,companion)
	_show_plan()

func close_panel() -> void:
	panel_key=""
	command_menu.hide()
	if not _submitted: _show_plan()

func _on_choice(action: String, expected: int, pet: bool) -> void:
	if expected==_round and pet==(companion!="") and panel_key!="": select_action(action)

func select_action(action: String) -> void:
	if not _accepts_input(): return
	close_panel()
	_cancel_target()
	var reason := fight.unavailable(action) if companion=="" else fight.pet_error(companion,action)
	if reason!="":
		message.emit(reason)
		return
	if action in ["attack","skill","magic","seal"]:
		pending=action
		_cursor(action=="attack")
		var focus := fight.first_alive()
		if action=="seal":
			for e in fight.enemies:
				if fight.living(e.id) and e.hp<=fight.seal_limit(e.id):
					focus=e.id
					break
		stage.targets[focus].grab_focus()
		_show_plan()
	else: _order(action,-1)

func _cancel_target() -> void:
	if pending=="": return
	pending=""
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
			quick.close_picker()
			hud.tools.close()

func _back() -> void:
	if not _accepts_input(): return
	if hud.tools.close() or quick.close_picker(): return
	if panel_key!="": close_panel()
	elif pending!="": _cancel_target()
	elif companion!="":
		hero_order=""
		hero_target=-1
		_plan("")

func commit_target(id: int) -> void:
	if not _accepts_input() or not fight.living(id): return
	var action := pending if pending!="" else "attack"
	if action=="seal":
		var reason := fight.unavailable(action,id)
		if reason!="":
			message.emit(reason)
			return
	close_panel()
	quick.close_picker()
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
			dispatch("chat")

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	if e.keycode>=KEY_1 and e.keycode<=KEY_8:
		if _accepts_input(): quick.activate(e.keycode-KEY_1)
	elif e.keycode>=KEY_F5 and e.keycode<=KEY_F12: dispatch(SHORTCUTS[e.keycode-KEY_F5])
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
	for event in fight.events:
		await stage.play_event(event,speed)
	busy=false
	if fight.outcome=="": _begin_turn()
	else: result()

func result() -> void:
	var p := fight.profile
	turn_name.text=fight.outcome
	prompt.text="Round %02d"%_round
	hud.tools.close()
	var dim := S.shade(self,.24,true)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reward_panel=S.plate(dim,Rect2((size.x-296)*.5,86,296,169),"paper")
	reward_panel.set_anchors_preset(PRESET_CENTER_TOP)
	var cap := S.plate(reward_panel,Rect2(7,7,282,32),"azure")
	S.label(cap,Rect2(0,0,282,32),fight.outcome,18,S.GOLD,true,true)
	var msg := "Gained %d XP."%fight.xp_awarded
	match fight.outcome:
		"Sealed": msg = "%d captured   ·   +%d XP"%[fight.captures.size(),fight.xp_awarded]
		"Defeated": msg = "The Keeper will help you recover."
		"Escaped": msg = "You escaped safely."
	S.label(reward_panel,Rect2(9,42,278,30),msg,14,S.INK,true)
	S.label(reward_panel,Rect2(9,73,278,24),"Lv. %d    ·    %d / %d XP"%[p.level,p.xp,p.level*24],13,S.INK,true)
	var back := S.button(reward_panel,Rect2(71,115,154,33),"Return to field",finished.emit,true)
	back.focus_mode=Control.FOCUS_ALL
	back.grab_focus()
