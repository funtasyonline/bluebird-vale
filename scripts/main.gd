extends Node
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Entry = preload("res://scripts/entry.gd")
const World = preload("res://scripts/world.gd")
const Areas = preload("res://scripts/areas.gd")
const Hud = preload("res://scripts/field_hud.gd")
const Arena = preload("res://scripts/arena.gd")
const Combat = preload("res://scripts/combat.gd")
const Actor = preload("res://scripts/actor.gd")
const FIELD_KEYS = ["bag","book","map","herb","egg","chat","smile","money"]
const CTRL_KEYS = {KEY_Z:"status",KEY_X:"work",KEY_C:"book",KEY_B:"bag",KEY_N:"map"}
var ui := CanvasLayer.new()
var display := preload("res://scripts/display_settings.gd").new()
var entry: Entry
var profile: Data
var world: World
var hud: Hud
var modal: Control
var arena: Arena
# Optional authored encounter size. Zero rolls a wild pack.
var encounter_size := 0
var party_slots: Array[int] = []
var logs: Array = []
var _clock_elapsed := 0.0
var last_saved_spot := Vector2.ZERO
var cue := preload("res://scripts/battle_sound.gd").new()
var _elapsed := 0.0
var _previous_mode := 0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	add_child(ui)
	add_child(cue)
	add_child(display)
	display.changed.connect(_apply_display)
	display.closed.connect(_display_closed)
	to_entry()

func _apply_display() -> void:
	if world: world.set_field_zoom(display.field_zoom)

func _open_display() -> void:
	if arena or modal: return
	if world: world.freeze(true)
	display.toggle_menu()

func _display_closed() -> void:
	if world and not arena and not modal: world.freeze(false)

func to_entry() -> void:
	if is_instance_valid(arena): return
	if profile and not save():
		dialog("Progress is unsaved",profile.error_message,"Try again",to_entry)
		return
	close_modal()
	_clear_area()
	profile = null
	entry = Entry.new()
	ui.add_child(entry)
	entry.enter_world.connect(enter_world)
	entry.display_requested.connect(_open_display)

func _clear_area() -> void:
	for n in [world,hud]:
		if is_instance_valid(n):
			n.hide()
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.queue_free()
	world = null
	hud = null

func enter_world(traveler: Data) -> void:
	if is_instance_valid(entry):
		entry.hide()
		entry.queue_free()
		entry = null
	profile = traveler
	party_slots.clear()
	logs.clear()
	_clock_elapsed = 0.0
	_previous_mode=0
	_build_area()
	log_line("Welcome, %s.   %s." % [profile.hero_name,profile.objective()])

func _build_area() -> void:
	_clear_area()
	if (profile.area in ["gion","village"] and profile.quest!="complete") or (profile.area=="dungeon" and profile.quest=="new"):
		profile.area="town"
		profile.spot=Data.START
	world = World.new()
	world.profile=profile
	add_child(world)
	move_child(display,-1)
	_apply_display()
	world.interact.connect(interact)
	world.encounter.connect(start_battle)
	world.invalid_ground.connect(log_line.bind("Choose open ground."))
	hud=Hud.new()
	hud.world=world
	ui.add_child(hud)
	hud.tools.party_slots = party_slots
	hud.tools.filters_changed.connect(func(): hud.conversation.render(logs))
	hud.action.connect(dispatch)
	hud.route.connect(_route)
	hud.panels.changed.connect(_changed)
	hud.conversation.submitted.connect(_say)
	world.show_tags(profile.preferences.names)
	if _previous_mode==2: hud.set_map(2)
	last_saved_spot=profile.spot
	log_line(Areas.TITLES[profile.area])

func _say(channel: String,message: String,recipient: String) -> void:
	var author := profile.hero_name
	if channel=="Whisper":
		var reason: String = hud.tools.post.send(recipient,message,"Whisper")
		if reason!="":
			log_line(reason)
			return
		author = "To "+recipient
	elif channel in ["Party","Guild"]:
		author += " (local preview)"
	log_line(author+" · "+message,channel)
	hud.chat.clear()
	hud.chat.release_focus()

func log_line(message: String,channel := "System") -> void:
	var line := [channel,message]
	if logs.is_empty() or logs[-1]!=line: logs.append(line)
	while logs.size()>80: logs.pop_front()
	if is_instance_valid(hud): hud.conversation.render(logs)

func _changed(message: String = "") -> void:
	world.refresh()
	world.show_tags(hud.visible and profile.preferences.names)
	hud.refresh()
	hud.conversation.render(logs)
	if message.contains("hatched and is following"):
		cue.cue("seal")
	if message!="": log_line(message)

func save() -> bool:
	if not profile or profile.save_profile()!=OK:
		log_line("Could not save this traveler. Check the save folder.")
		return false
	last_saved_spot = profile.spot
	return true

func _process(delta: float) -> void:
	if not world or arena: return
	if display.is_open(): return
	_clock_elapsed += delta
	if _clock_elapsed>=1.0:
		var tick := floori(_clock_elapsed)
		_clock_elapsed -= tick
		var before := profile.satiety
		profile.advance_time(tick)
		if profile.satiety!=before:
			hud.refresh()
			if profile.satiety in [20,0]: log_line("Click the Food bar for a meal.")
		if profile.minutes%60<tick: save()
	_elapsed+=delta
	if _elapsed>=0.24:
		_elapsed=0
		if world.path.is_empty() and profile.spot.distance_to(last_saved_spot)>2:
			save()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST: return
	if profile and not arena and not save():
		dialog("Progress is unsaved",profile.error_message,"Try again",_retry_close)
		return
	get_tree().quit()

func _retry_close() -> void:
	_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _route(key: String) -> void:
	if arena or modal: return
	if not world.approach(key): log_line("That route is unavailable.")

func interact(key: String) -> void:
	if arena or modal or not world.area.points.has(key): return
	var info: Dictionary=world.area.points[key]
	if world.hero.position.distance_to(info.landing)>15: return
	match info.kind:
		"site":
			if info.number==12:
				profile.rest()
				cue.cue("heal")
				_changed("Rested and restocked at the Gion healer.")
				hud.panels.refresh()
				if save(): dialog(info.title,"Health, mana and food restored. Your travel supplies have been replenished.","Thanks",close_modal)
			elif info.number>19:
				dialog(info.title,"This trail leaves Gion. The next region is not open in this build.")
			else:
				dialog(info.title,Areas.Gion.NOTES[info.number-1])
		"door":
			if key=="bluebird":
				dialog("Teleporter","The gates to Rainbow City and the Garden of Dreams are closed. The local route to Bluebird Village is open.","Visit Bluebird",_take_portal)
			else: _travel(key)
		"chest": _chest(key)
		"npc":
			world.units[key].step_direction(world.hero.position-info.pos)
			if profile.area=="gion" and Data.Errands.talk(self,key): return
			if key=="host":
				dialog(info.title,Areas.TALK[key]+"  •  %d coins, %d reputation."%[profile.gion_coins,profile.reputation],"Continue",close_modal,key)
			elif key=="head": _head()
			elif key=="keeper":
				profile.rest()
				cue.cue("heal")
				_changed("Ivo restored your HP, MP, meals, herbs and seal stones.")
				hud.panels.refresh()
				if save(): dialog(info.title,"You and your companion are ready for the road. I’ve packed meals, herbs and stones, too.","Thanks",close_modal,"keeper")
			else: dialog(info.title,Areas.TALK[key],"Continue",close_modal,key)

func _take_portal() -> void:
	close_modal()
	_travel("bluebird")

func _travel(key: String) -> void:
	if not Areas.can_travel(profile,key):
		var line := "Speak to the Village Head by the jade desk to start your first errand."
		if profile.quest=="active": line = "The street is still closed. Collect all three chests and hatch your Beast Egg, then report to the Village Head."
		if profile.quest=="ready": line="One step left. Report your hatch to the Village Head before leaving."
		dialog("Route locked",line,"Find the Head",_head_route)
		return
	var old_area := profile.area
	var old_spot := profile.spot
	var link: Array = Areas.LINKS[key]
	profile.area = link[1]
	profile.spot = link[2]
	if not save():
		profile.spot=old_spot
		profile.area=old_area
		dialog("Travel postponed",profile.error_message)
		return
	_previous_mode=hud.mode
	_build_area()

func _head_route() -> void:
	close_modal()
	_route("head")

func _head() -> void:
	var title := "Elder Nori   ·   Village Head"
	match profile.quest:
		"new":
			dialog(title,"A traveler needs a companion. Take the east stairs inside this hall. Find your gear in the first two chests, then hatch the Beast Egg from the third. Come back and show me who chose you.","Accept quest",_accept,"head")
		"active":
			var task := "Find the %s chest downstairs." % _missing()
			if profile.egg: task="Your egg is warm! Open Inventory, select the Beast Egg, then choose Hatch."
			dialog(title,task+" Bring your new companion back to me before you leave.","Continue",close_modal,"head")
		"ready":
			dialog(title,"A %s! Looks like you two already trust each other. Ready to sign the village register and take your first walk outside?" % Data.PETS[profile.hatched_species].name,"Report success",_report,"head")
		"complete":
			dialog(title,"The road is yours. The healer east of the fountain can help you rest and resupply.","Continue",close_modal,"head")

func _missing() -> String:
	for key in Data.CHESTS:
		if key not in profile.claimed: return key.capitalize()
	return "Hatchery"

func _accept() -> void:
	if not profile.accept_quest():
		dialog("Quest not saved",profile.error_message,"Try again",_accept)
		return
	close_modal()
	cue.cue("heal")
	_changed("Quest accepted. Take the east stairs to the Newbie Dungeon.")

func _report() -> void:
	if not profile.report():
		dialog("Report not saved",profile.error_message,"Try again",_report)
		return
	close_modal()
	cue.cue("seal")
	_changed("Quest complete! Take your %s outside across the red carpet." % Data.PETS[profile.hatched_species].name)

func _chest(key: String) -> void:
	if key in profile.claimed:
		log_line("This chest is already open.")
		return
	if not profile.claim(key):
		dialog(key.capitalize(),profile.error_message)
		return
	cue.cue("heal")
	var rewards := PackedStringArray()
	for item in Data.REWARDS[key]: rewards.append(profile.item_name(item))
	var message := "Received "+ "  +  ".join(rewards)
	_changed(message)
	hud.panels.refresh()
	dialog(key.capitalize()+"   ·   Chest opened",message+"\n"+profile.objective()+".","Inventory" if key=="hatchery" else "Continue",_inventory if key=="hatchery" else close_modal)
	var card := modal.get_child(0)
	var reward := card.get_node("Dialogue") as Label
	reward.position.x = 99
	reward.size.x = 376
	var items: Array = Data.REWARDS[key]
	for i in items.size():
		var width := 53 if items.size()==1 else 36
		S.tex(card, Rect2(15+i*39+(10 if width==53 else 0),76-width*0.5,width,width),hud.panels.item_icon(items[i]))

func _inventory() -> void:
	close_modal()
	hud.panels.show_item("egg")

func dialog(title: String, message: String, caption := "Continue", confirm: Callable = Callable(), npc := "") -> void:
	close_modal()
	world.camera.position=world.hero.position
	world.camera.force_update_scroll()
	world.freeze(true)
	hud.chat.release_focus()
	hud.tools.close()
	hud.bar.close_picker()
	hud.close_guide()
	if hud.mode==1: hud.set_map(0)
	modal=S.shade(ui,0.13,true)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := S.plate(modal,Rect2((modal.size.x-488)/2,modal.size.y-251,488,171),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	S.titlebar(panel,title,close_modal)
	var x := 18
	if not npc.is_empty():
		x=93
		var portrait:=Actor.new()
		var n: Array=Areas.NPCS[npc]
		panel.add_child(portrait)
		portrait.position=Vector2(51,135)
		portrait.persona=n[4]
		portrait.preview=true
		portrait.setup(n[5],90,n[6])
	var body := S.label(panel,Rect2(x,29,471-x,93),"",14,S.INK)
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.text=message
	body.size=Vector2(471-x,93)
	body.name="Dialogue"
	hud.log_text.hide()
	var callback := confirm if confirm.is_valid() else close_modal
	if caption not in ["Continue","Thanks"]:
		S.button(panel,Rect2(137,127,112,31),"Back",close_modal)
	S.button(panel,Rect2(259,127,209,31),caption,callback,true)

func close_modal() -> void:
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal=null
		if world and not arena:
			world.freeze(false)
			hud.log_text.show()

func dispatch(key: String) -> void:
	if modal: return
	if arena:
		arena.dispatch(key)
		return
	if key.begins_with("show:"):
		var expression := key.trim_prefix("show:")
		world.hero.perform(expression)
		log_line(profile.hero_name+"  ·  "+expression,"Local")
		return
	if key in ["friends","settings","motions","emotes","mail","album","mask","channel"]:
		hud.show_tool(key)
		return
	hud.tools.close()
	hud.bar.close_picker()
	match key:
		"display": _open_display()
		"eat":
			if profile.eat(): _changed("Ate a meal. Satiety is now %d%%." % profile.satiety)
			else: log_line(profile.error_message)
		"map": hud.set_map((hud.mode+1)%3)
		"quick_map": hud.set_map(0 if hud.mode==2 else 2)
		"guide": hud.toggle_guide()
		"objective":
			var next := Areas.objective(profile)
			if next.is_empty(): hud.panels.show_item("egg")
			else: _route(next)
		"bag","book","work","status","collection":
			hud.close_guide()
			hud.panels.toggle(key)
		"egg","herb","stone": hud.panels.show_item(key)
		"money": hud.panels.toggle("status")
		"smile","wave": dispatch("show:Wave")
		"strike","skill","guard": log_line("Use this command in a battle.")
		"Assist","Guard","pet_skill","pet_spell":
			log_line("Use this during your pet’s action in battle.")
		"slime","fox","hare": hud.panels.choose_pet(key)
		"chat": hud.chat.grab_focus()
		"switch": dialog("Traveler","Return to the realm and choose a different traveler?","Save and switch travelers",to_entry)

func start_battle(species: String) -> void:
	if arena or profile.area not in ["gion","village"] or profile.quest!="complete" or species not in ["fox","hare"]: return
	world.freeze(true)
	if not save():
		dialog("Encounter postponed",profile.error_message)
		return
	hud.panels.close_all()
	hud.tools.close()
	hud.bar.close_picker()
	hud.close_guide()
	hud.chat.release_focus()
	hud.hide()
	world.battle_view(true)
	arena=Arena.new()
	arena.hud=hud
	arena.message.connect(log_line)
	arena.fight=Combat.new(profile,species,encounter_size,hud.tools.party_members())
	ui.add_child(arena)
	arena.finished.connect(return_from_battle)

func return_from_battle() -> void:
	if not arena or arena.busy or arena.fight.outcome.is_empty(): return
	var fight := arena.fight
	if fight.outcome=="Defeated":
		profile.rest()
		world.relocate(Areas.HOME[profile.area])
	arena.restore_dock()
	arena.hide()
	arena.queue_free()
	arena=null
	world.battle_view(false)
	world.show_tags(profile.preferences.names)
	hud.show()
	hud.bar.bar = int(profile.preferences.pet_bar)
	hud.bar.refresh()
	_changed(fight.outcome+" · Back in the village.")
	for id in fight.captures: log_line("%s joined the Pet Collection." % Data.PETS[id].name)
	save()

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or not world or arena or display.is_open(): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	if e.keycode==KEY_ESCAPE:
		if modal: close_modal()
		elif hud.tools.close(): pass
		elif hud.bar.close_picker(): pass
		elif hud.close_guide(): pass
		elif hud.mode==1: hud.set_map(0)
		elif not hud.panels.close_top(): dispatch("switch")
	elif modal: return
	elif e.keycode>=KEY_1 and e.keycode<=KEY_8: hud.bar.activate(e.keycode-KEY_1)
	elif e.keycode==KEY_ENTER: hud.chat.grab_focus()
	elif e.ctrl_pressed and CTRL_KEYS.has(e.keycode): dispatch(CTRL_KEYS[e.keycode])
	elif e.keycode>=KEY_F5 and e.keycode<=KEY_F12:
		dispatch("quick_map" if e.keycode==KEY_F7 else FIELD_KEYS[e.keycode-KEY_F5])
	elif e.keycode==KEY_I: dispatch("bag")
	elif e.keycode==KEY_P: dispatch("book")
	elif e.keycode==KEY_M: dispatch("quick_map")
	elif e.keycode==KEY_F2:
		hud.visible=not hud.visible
		world.show_tags(hud.visible and profile.preferences.names)
	else: return
	get_viewport().set_input_as_handled()
