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
const PetTutor = preload("res://scripts/pet_tutor.gd")
const PrayerCast = preload("res://scripts/prayer_cast.gd")
const Work = preload("res://scripts/work_skills.gd")
const Technique = preload("res://scripts/technique_fx.gd")
const WorkBook = preload("res://scripts/work_book.gd")
const WorkSession = preload("res://scripts/work_session.gd")
const Store = preload("res://scripts/gion_store.gd")
const Vendor = preload("res://scripts/vendor.gd")
const Journal = preload("res://scripts/quest_journal.gd")
const NpcInteraction = preload("res://scripts/npc_interaction.gd")
const FIELD_KEYS = ["bag","book","map","bag","egg","chat","smile","money"]
const CTRL_KEYS = {KEY_Z:"status",KEY_X:"work",KEY_C:"book",KEY_B:"bag",KEY_N:"map"}
var ui := CanvasLayer.new()
var battle_fade := preload("res://scripts/battle_fade.gd").new()
var display := preload("res://scripts/display_settings.gd").new()
var entry: Entry
var signed_in_as := ""
var test_all_skills: bool = ProjectSettings.get_setting("testing/all_class_skills",false)
var profile: Data
var world: World
var hud: Hud
var modal: Control
var work_session: WorkSession
var prayer: PrayerCast
var arena: Arena
const Rewards = preload("res://scripts/battle_rewards.gd")
var receipt: Rewards
# Optional authored encounter size. Zero rolls a wild pack.
var encounter_size := 0
var party_slots: Array[int] = []
var party := preload("res://scripts/field_party.gd").new()
var logs: Array = []
var _clock_elapsed := 0.0
var _effect_second := -1
var last_saved_spot := Vector2.ZERO
var cue := preload("res://scripts/battle_sound.gd").new()
var _elapsed := 0.0
var _previous_mode := 0

const Options = preload("res://scripts/options.gd")
func _ready() -> void:
	# The project theme loads before Godot imports fonts on a clean checkout.
	# Bind the typefaces when the game starts, after the import has finished.
	var theme:=preload("res://assets/vale/valley.tres")
	var body:=FontVariation.new()
	body.base_font=preload("res://assets/fonts/Nunito.ttf")
	body.variation_opentype={2003265652:675} # wght
	theme.default_font=body
	theme.set_font("font","Button",S.DISPLAY_FACE)
	Options.load_settings()
	add_child(preload("res://scripts/music.gd").new())
	for shape in [Input.CURSOR_ARROW,Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(preload("res://assets/vale/pointer.svg"),shape,Vector2(2,2))
	add_child(party)
	get_tree().auto_accept_quit = false
	add_child(ui)
	add_child(battle_fade)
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
	party.stop()
	_clear_area()
	profile = null
	entry = Entry.new()
	entry.local_profile = signed_in_as
	entry.authenticated = not signed_in_as.is_empty()
	entry.test_all_skills = test_all_skills
	ui.add_child(entry)
	entry.enter_world.connect(enter_world)
	entry.display_requested.connect(_open_display)

func _clear_area() -> void:
	if is_instance_valid(prayer):
		cue.stop()
		prayer = null
	for n in [world,hud,work_session]:
		if is_instance_valid(n):
			n.hide()
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.queue_free()
	world = null
	hud = null
	work_session = null

func enter_world(traveler: Data) -> void:
	if is_instance_valid(entry):
		test_all_skills = entry.test_all_skills
		signed_in_as = entry.local_profile if entry.authenticated else ""
		entry.advance_loading(2)
	profile = traveler
	profile.expire_buffs()
	_effect_second = -1
	if profile.testing_skills() and profile.quest != "complete":
		profile.prepare_skill_test()
		profile.area = "gion"
		profile.spot = Areas.HOME.gion
	party_slots.clear()
	party.start(self,profile)
	logs.clear()
	_clock_elapsed = 0.0
	_previous_mode=0
	_build_area()
	if is_instance_valid(entry):
		entry.advance_loading(4)
		var arriving := entry.stage=="loading"
		entry.hide()
		entry.queue_free()
		entry = null
		if arriving:
			var curtain := ColorRect.new()
			curtain.name="ArrivalFade"
			curtain.color=Color("100e19")
			curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
			curtain.z_index=30
			ui.add_child(curtain)
			curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var reveal := curtain.create_tween()
			reveal.tween_property(curtain,"color:a",0.,.68).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			reveal.tween_callback(curtain.queue_free)
	log_line("Welcome, %s." % profile.hero_name)
	if profile.testing_skills():
		log_line("Test save · Ctrl+X for all skills. Use Dark Ritual beyond the village gates.")

func _build_area() -> void:
	_clear_area()
	if profile.area not in Areas.HOME or (profile.area not in ["town","dungeon","gion_12"] and profile.quest!="complete") or (profile.area=="dungeon" and profile.quest=="new"):
		profile.area="town"
		profile.spot=Data.START
	world = World.new()
	world.profile=profile
	add_child(world)
	if is_instance_valid(entry): entry.advance_loading(3)
	move_child(display,-1)
	_apply_display()
	world.interact.connect(interact)
	world.encounter.connect(start_battle)
	world.pet_bond.connect(func(message: String):
		log_line(message)
		hud.panels.refresh())
	world.found_herb.connect(func():
		_changed("Picking · Found an Apple.")
		hud.panels.refresh())
	world.invalid_ground.connect(log_line.bind("Choose open ground."))
	hud=Hud.new()
	hud.world=world
	ui.add_child(hud)
	hud.tools.party_slots = party_slots
	hud.panels.review_collectible.connect(_review_collectible)
	party.attach()
	hud.filters_changed.connect(func(): hud.conversation.render(logs))
	hud.action.connect(dispatch)
	hud.route.connect(_route)
	hud.panels.changed.connect(_changed)
	hud.panels.drop_egg_requested.connect(_confirm_drop_egg)
	hud.panels.field_skill.connect(_field_skill)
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
	else: party.chat(channel,message)
	log_line(author+" · "+message,channel)
	hud.chat.clear()
	hud.chat.release_focus()

func log_line(message: String,channel := "System",level_notice := false) -> void:
	var line := [channel,message]
	if level_notice: line.append("level")
	if logs.is_empty() or logs[-1]!=line: logs.append(line)
	while logs.size()>80: logs.pop_front()
	if is_instance_valid(hud): hud.conversation.render(logs)

func _changed(message: String = "") -> void:
	if hud.bar.bar == 1: hud.bar.refresh()
	world.refresh()
	world.show_tags(hud.visible and profile.preferences.names)
	hud.refresh()
	hud.conversation.render(logs)
	if message.contains("hatched and is ready"):
		cue.cue("seal")
	if message!="": log_line(message)

func save() -> bool:
	if not profile or profile.save_profile()!=OK:
		log_line("Could not save this traveler. Check the save folder.")
		return false
	last_saved_spot = profile.spot
	return true

func _tick_effects(now: int) -> void:
	if _effect_second == now: return
	_effect_second = now
	var active := profile.buffs.keys()
	if profile.expire_buffs(now):
		for id in active:
			if not profile.buffs.has(id): log_line("%s wore off." % id)
		hud.refresh()
		hud.panels.refresh()
		if arena and not arena.busy: arena.refresh_vitals()
	else:
		hud.refresh_effects(now)

func _process(delta: float) -> void:
	if not world: return
	if not profile.buffs.is_empty() or not profile.goodwill.is_empty() or hud.effects_button.visible:
		_tick_effects(int(Time.get_unix_time_from_system()))
	if arena or battle_fade.visible: return
	if display.is_open(): return
	if profile.prayer_ticks and not is_instance_valid(prayer):
		world.freeze(true)
		world.freeze(modal!=null)
		prayer = PrayerCast.new()
		prayer.looping = true
		prayer.finished.connect(world.refresh,CONNECT_ONE_SHOT)
		world.hero.add_child(prayer)
	if work_session and not modal: work_session.advance(delta)
	_clock_elapsed += delta
	if _clock_elapsed>=1.0:
		var tick := floori(_clock_elapsed)
		_clock_elapsed -= tick
		var before := profile.satiety
		var praying := profile.prayer_ticks
		var previous_hp := profile.hp
		var previous_mp := profile.mp
		var before_roles := [profile.pet,profile.pet_roles.duplicate()]
		profile.advance_time(tick)
		var walk_log := profile.walk_time(world.walk_in_sight(),tick)
		if walk_log:
			log_line(walk_log)
			hud.panels.refresh()
		if not profile.prayer_ticks and is_instance_valid(prayer) and not prayer.is_queued_for_deletion():
			prayer.finish()
			prayer = null
		var role_changed := before_roles != [profile.pet,profile.pet_roles]
		if role_changed: world.refresh()
		world.refresh_markers()
		if profile.prayer_ticks != praying or role_changed or previous_mp != profile.mp:
			hud.refresh()
			hud.panels.refresh()
			if praying and not profile.prayer_ticks: log_line("Prayer complete · %d MP" % profile.mp)
		if profile.satiety!=before or profile.hp != previous_hp:
			hud.refresh()
			if profile.satiety!=before and profile.satiety in [20,0]: log_line("Right-click food in your inventory to recover HP over time.")
		if profile.minutes%60<tick: save()
	_elapsed+=delta
	if _elapsed>=0.24:
		_elapsed=0
		if world.path.is_empty() and profile.spot.distance_to(last_saved_spot)>2:
			save()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST: return
	if receipt and not receipt.ensure_saved(): return
	if profile and not arena and not receipt and not save():
		dialog("Progress is unsaved",profile.error_message,"Try again",_retry_close)
		return
	get_tree().quit()

func _retry_close() -> void:
	_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _route(key: String) -> void:
	if arena or modal: return
	if work_session:
		log_line("Press Stop before walking.")
		return
	if not world.approach(key): log_line("That route is unavailable.")

func _work_book(skill := "", index := 0) -> void:
	if work_session or arena or battle_fade.visible or display.is_open(): return
	close_modal()
	hud.show()
	world.show_tags(profile.preferences.names)
	var desk := hud.panels
	var old := desk.get_node_or_null("WorkSkills")
	if old:
		old.get_meta("close_tool").call()
		if skill.is_empty(): return
	var book := WorkBook.new()
	book.name = "WorkSkills"
	book.item_icon = desk.item_icon
	S.place(desk,book,Rect2(30,roundf((desk.size.y-WorkBook.WINDOW.y)*.42),WorkBook.WINDOW.x,WorkBook.WINDOW.y))
	desk.resized.connect(book._contain)
	var dismiss := func():
		desk.remove_child(book)
		book.queue_free()
	book.set_meta("close_tool",dismiss)
	book.closed.connect(dismiss)
	book.walk.connect(_walk_to_work)
	book.start.connect(_start_work)
	book.setup(profile,world.area,skill,index)

func _walk_to_work(skill: String, index: int) -> void:
	if work_session or arena or (profile.area!="gion" and profile.area not in Areas.Rooms.ROOMS): return
	close_modal()
	var site := Work.station(skill,index) if index>=0 and skill in profile.work_xp else Work.teacher(skill)
	if profile.area in Areas.Rooms.ROOMS and site!=profile.area:
		_travel(Areas.Rooms.DOOR)
		if profile.area!="gion": return
	hud.panels.close_all()
	if profile.area=="gion" and site in Areas.Rooms.ROOMS:
		if not world.approach(site,_enter_workshop.bind(site,skill,index)):
			log_line("That workshop is unreachable.")
	elif not world.approach(site,_work_book.bind(skill,index)):
		log_line("That work site is unreachable.")

func _enter_workshop(site: String, skill: String, index: int) -> void:
	_travel(site)
	if profile.area==site and not world.approach(site,_work_book.bind(skill,index)):
		log_line("That counter is unreachable.")

func _start_work(skill: String, index: int) -> void:
	if work_session or arena or battle_fade.visible or display.is_open(): return
	var reason := Work.work_error(profile,world.area,skill,index)
	if reason!="":
		log_line(reason)
		return
	close_modal()
	hud.panels.close_all()
	world.set_working(skill,index)
	hud.quest.hide()
	work_session = WorkSession.new()
	ui.add_child(work_session)
	work_session.stopped.connect(_stop_work)
	work_session.updated.connect(func(message: String):
		log_line(message)
		hud.panels.refresh_inventory()
	)
	work_session.setup(world,skill,index,hud.panels.item_icon)
	log_line("Started "+Work.NAMES[skill].to_lower()+".")

func _stop_work() -> void:
	if not work_session: return
	log_line("Stopped working   ·   %s  × %d" % [work_session.item,work_session.completed])
	work_session.hide()
	work_session.queue_free()
	work_session = null
	world.set_working("")
	hud.refresh()

func interact(key: String) -> void:
	if arena or modal or work_session or not world.area.points.has(key): return
	if not world.area.in_reach(key,world.hero.position): return
	var info: Dictionary=world.area.points[key]
	if profile.area=="gion" and key in Areas.Rooms.ROOMS:
		_travel(key)
		return
	if profile.hp==0 and key!="gion_12":
		log_line("Speak to the healer before leaving.")
		return
	if profile.hp>0 and info.kind in ["npc","site","door"] and Data.Stories.talk(self,key): return
	if profile.area in Areas.Grasslands.HOME and info.has("description"):
		dialog(info.title,info.description)
		return
	match info.kind:
		"work":
			var resource: String={"rice":"Rice","wool":"Sheep Wool"}.get(key,"")
			_work_book(info.get("trade",key),0 if resource=="" else Work.find_item(resource)[1])
		"site":
			if key=="gion_13" and profile.area==key:
				_pet_lesson("Ravel")
				return
			if info.number==12:
				var fee := profile.treatment_price()
				dialog("Hospital · Healer","I can restore your health, mana and your companions.\nTreatment is free through level 10.","Heal · %d coins"%fee if fee else "Heal",_treatment)
				if profile.hp<=0: return
			elif info.number>19:
				var gate := "This trail leaves Gion. The next region is not open in this build."
				if info.number==22 and profile.level<16: gate="The swamp guard admits travelers from level 16. Frog Swamp is not open yet."
				dialog(info.title,gate)
			elif key in Data.ShopGear.STOCK:
				_equipment_shop(key,info.title)
			elif key=="gion_09":
				dialog(info.title,"The caravan has arrived. Browse our supplies or sell goods from your bag at their base price.","Close")
				var card := modal.get_child(0)
				card.get_node("Dialogue").size.y = 60
				S.button(card,Rect2(13,92,147,30),"Caravan goods",Store.open.bind(self),true)
				S.button(card,Rect2(165,92,160,30),"Tonics and dolls",Store.open.bind(self,"",0,key))
				S.button(card,Rect2(330,92,138,30),"Sell items",_vendor.bind(key))
			else:
				dialog(info.title,Areas.Gion.NOTES[info.number-1] if key!=profile.area else Areas.Rooms.greeting(key))
			var lessons := Work.lessons(key)
			if not lessons.is_empty() and modal: _instructor(lessons)
			if key=="gion_08" and profile.quest=="complete" and Data.Stories.requirement(profile,"deeca")=="" and Data.Stories.step(profile,"deeca")==0:
				S.button(modal.get_child(0),Rect2(137,127,112,31),"Meet Deeca",Data.Stories.talk.bind(self,key,true))
		"door":
			if key=="bluebird":
				dialog("Bluebird Village",_gate_notice(),"Visit Bluebird",_take_portal)
			else: _travel(key)
		"chest": _chest(key)
		"npc":
			if world.units[key] is Actor: world.units[key].step_direction(world.hero.position-info.pos)
			if key in Areas.Temples.TEACHERS:
				preload("res://scripts/temple_lessons.gd").open(self,key)
				return
			if key == "modrey":
				_pet_lesson("Modrey")
				return
			if key == "mentor":
				_mentor()
				return
			if key == "guildmaster":
				if profile.apprentice and profile.level >= 10:
					hud.panels.close_all()
					dispatch("work")
				else:
					var advice := "Your class is %s." % profile.current_class()
					if profile.job == "": advice = "Visit Mae outside Gion Town Center first."
					elif profile.apprentice: advice = "Return at level 10 to choose your class."
					dialog(info.title,advice,"Thanks",close_modal,key)
				return
			if key in Areas.CustomNPCs.npcs:
				NpcInteraction.talk(self,key)
				return
			if profile.area=="gion" and Data.Quests.talk(self,key): return
			if key == "mark":
				if profile.errands.get("angie",0) == 1:
					Data.Errands.talk(self,key)
					S.button(modal.get_child(0),Rect2(18,127,111,31),"Sell items",_vendor.bind(key))
				else:
					_vendor(key)
				return
			if profile.area=="gion" and Data.Errands.talk(self,key): return
			if key=="host":
				dialog(info.title,Areas.TALK[key]+"  •  %d coins, %d reputation."%[profile.gion_coins,profile.reputation],"Continue",close_modal,key)
			elif key=="head": _head()
			elif key=="market": _herb_shop()
			elif key=="naco":
				var previous := profile._snapshot()
				profile.hp = profile.max_hp()
				profile.mp = profile.max_mp()
				if not profile._commit(previous):
					dialog(info.title,profile.error_message)
					return
				cue.cue("heal")
				_changed("Naco restored your HP and MP.")
				hud.panels.refresh()
				dialog(info.title,"All better! Follow the upper passage east for your weapon. Come back to this fork, then head south for the other two chests.","Thanks",close_modal,"naco")
			elif key=="keeper":
				profile.rest()
				cue.cue("heal")
				_changed("Ivo restored your HP, MP and Apples.")
				hud.panels.refresh()
				if save(): dialog(info.title,"You and your companion are ready for the road. I’ve packed some Apples, too.","Thanks",close_modal,"keeper")
			else: dialog(info.title,Areas.TALK[key],"Continue",close_modal,key if world.units[key] is Actor else "")

func _pet_lesson(teacher: String) -> void:
	hud.panels.close_all()
	_open_modal()
	var tutor := PetTutor.new()
	S.place(modal,tutor,Rect2(((modal.size-PetTutor.WINDOW)*0.5).round(),PetTutor.WINDOW))
	tutor.set_anchors_preset(Control.PRESET_CENTER)
	tutor.closed.connect(close_modal)
	tutor.updated.connect(_changed)
	tutor.setup(profile,teacher)

func _mentor() -> void:
	if profile.job != "":
		dialog("Mae · Class Trainer","Your path is %s. Orin trains level 10 apprentices near Bluebird Town Center." % profile.current_class(),"Thanks",close_modal,"mentor")
		return
	dialog("Mae · Class Trainer","Choose your apprenticeship. At level 10, visit Orin in Bluebird to specialize.","Close",close_modal,"mentor")
	var card := modal.get_child(0)
	card.get_node("Dialogue").size.y = 53
	for i in Data.JOBS.size():
		var path: String = Data.JOBS[i]
		var choice := S.button(card,Rect2(91+i*127,85,124,34),Data.job_title(path),_offer_path.bind(path))
		choice.tooltip_text = Data.DESCRIPTIONS[path]

func _offer_path(path: String) -> void:
	dialog("Apprentice "+Data.job_title(path),"%s At level 10, choose from these paths.\n%s\nThis choice is permanent." % [Data.DESCRIPTIONS[path],", ".join(Data.Skills.PATHS[path].keys())],"Begin apprenticeship",_train.bind(path),"mentor")

func _train(path: String) -> void:
	if not profile.enroll(path):
		dialog("Mae · Class Trainer",profile.error_message)
		return
	close_modal()
	hud.panels.refresh()
	hud.bar.refresh()
	_changed("%s   ·   Learned %s" % [profile.current_class(),Data.Profession.apprentice_lessons(path)])

func add_local_advice(key: String) -> void:
	# The original directions and reputation balance are still available
	# while the NPC also has an open quest.
	var message: String = Areas.TALK[key]
	if key=="host": message += "  •  %d coins, %d reputation." % [profile.gion_coins,profile.reputation]
	S.button(modal.get_child(0),Rect2(18,127,111,31),"Local advice",
		dialog.bind(Areas.NPCS[key][0],message,"Continue",close_modal,key))

func _journal() -> void:
	hud.panels.close_all()
	_open_modal()
	var journal := Journal.new()
	modal.add_child(journal)
	journal.setup(Data.Quests.entries(profile),_follow_quest,close_modal)

func _follow_quest(id: String) -> void:
	if not Data.Quests.track(profile,id):
		dialog("Cannot track quest",profile.error_message)
		return
	close_modal()
	hud.show()
	_changed()
	dispatch("objective")

func notify_level(level_gains: Array[Dictionary]) -> void:
	if level_gains.is_empty(): return
	for step in level_gains:
		var attributes := PackedStringArray()
		for i in Data.ATTRIBUTES.size():
			if step.gains[i] > 0:
				attributes.append("%s +%d" % [Data.ATTRIBUTES[i],step.gains[i]])
		log_line("Level %d  ·  %s  ·  +%d HP, +%d MP" % [
			step.level,", ".join(attributes),step.hp,step.mp],"System",true)
	log_line("%d points to spend in Attributes (F12)." % (level_gains.size() * Data.FREE_POINTS_PER_LEVEL),"System",true)
	hud.panels.refresh()

func _instructor(lessons: Array, offset := 0, reply := "") -> void:
	var card := modal.get_child(0)
	var old := card.get_node_or_null("Lessons")
	if old:
		card.remove_child(old)
		old.queue_free()
	var page := lessons.slice(offset,offset+4)
	var heights := []
	var height := 86
	for skill in page:
		var h := 36*Work.supplies(skill).size()
		if skill in Work.TUITION and skill not in profile.work_xp: h = maxi(h,53)
		heights.append(h)
		height += h+4
	var top := height+5
	card.set_meta("drag_top",top)
	card.position.y = maxf(card.position.y,top)
	var panel := S.plate(card,Rect2(0,-top,488,height),"indigo")
	panel.name = "Lessons"
	S.label(panel,Rect2(15,5,183,25),"Lessons",16,S.GOLD,false,true)
	S.label(panel,Rect2(248,5,108,25),"Tools",16,S.GOLD,false,true)
	var balance := S.label(panel,Rect2(387,6,84,23),str(profile.gion_coins),13,S.CREAM)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	S.tex(panel,Rect2(444-balance.get_minimum_size().x,7,20,20),S.Paint.icon("coin"))
	var y := 33
	for i in page.size():
		var skill: String = page[i]
		var h: int = heights[i]
		var known := skill in profile.work_xp
		var name_of_trade: String = Work.NAMES[skill]
		var tuition: Array = Work.TUITION.get(skill,[]) if not known else []
		var row := S.plate(panel,Rect2(11,y,466,h+1),"inset")
		var label := ("Learned   " if known else "Learn ") + name_of_trade
		var learn := S.button(row,Rect2(5,3 if tuition else (h-29)*.5,216,30),label,_lesson.bind(lessons,offset,skill,""),not known)
		learn.disabled = known
		if learn.get_minimum_size().x>216: learn.add_theme_font_size_override("font_size",11)
		learn.clip_text = true
		if tuition:
			S.label(row,Rect2(5,33,216,17),"Bring %d × %s" % [tuition[1],tuition[0]],11,S.GOLD,true)
		var supplies := Work.supplies(skill)
		for j in supplies.size():
			var tool: String = supplies[j]
			var buy := S.button(row,Rect2(228,(h-36*supplies.size())*.5+3+j*36,233,30),"",_lesson.bind(lessons,offset,skill,tool))
			buy.accessibility_name = tool
			buy.disabled = profile.bag_count(tool)>0
			buy.tooltip_text = tool + ("   ·   Owned" if buy.disabled else "   ·   %d coins" % Work.TOOL_PRICE)
			S.tex(buy,Rect2(4,1,28,28),hud.panels.item_icon(tool))
			S.label(buy,Rect2(37,0,165 if buy.disabled else 188,30),tool,13,S.PALE if buy.disabled else S.CREAM).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			if buy.disabled: S.tex(buy,Rect2(208,5,20,20),S.Paint.icon("backpack"))
		y += h+4
	var paged := lessons.size()>4
	var footer := reply if reply else "Buy a tool for %d coins   ·   %d uses" % [Work.TOOL_PRICE,Work.DURABILITY]
	var note := S.label(panel,Rect2(14,y+1,374 if paged else 460,39),"",12,S.PALE,not paged)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = footer
	if paged:
		S.button(panel,Rect2(397,y+7,37,27),"‹",_instructor.bind(lessons,offset-4)).disabled = offset==0
		S.button(panel,Rect2(438,y+7,37,27),"›",_instructor.bind(lessons,offset+4)).disabled = offset+4>=lessons.size()

func _lesson(lessons: Array, offset: int, skill: String, tool: String) -> void:
	var success := profile.study(world.area,skill) if tool=="" else profile.buy_tool(world.area,skill,tool)
	var result := profile.error_message
	if success:
		result="Learned "+Work.NAMES[skill] if tool=="" else "Purchased "+tool
		_changed(result)
		hud.panels.refresh()
	_instructor(lessons,offset,result)

func _equipment_shop(key: String, title: String) -> void:
	var diviner := key == "gion_05" and profile.job == "Diviner"
	var styles := key == "gion_05" and profile.can_use_rowan()
	var owned := profile.has_wayfarer_kit()
	var offer := Areas.Rooms.greeting(key)
	if diviner:
		offer = "Mix your Wayfarer kit with your Starlight gear." if owned else "Take a tunic, gloves, boots and staff. Swap each separately."
		if styles: offer += "\nChoose a look or switch back here at any time."
	elif styles:
		offer += "\nYou can also change your look here."
	var back := func():
		close_modal()
		interact(key)
	dialog(title,offer,"Buy equipment",Store.open.bind(self,"",0,key,back))
	if not diviner and not styles: return
	var card := modal.get_child(0)
	card.get_node("Dialogue").size.y = 60
	if diviner:
		var caption := "View Wayfarer kit" if owned else "Claim Wayfarer kit"
		S.button(card,Rect2(20,92,221 if styles else 448,30),caption,_wayfarer_kit,true)
	if not styles: return
	var left := 259 if diviner else 20
	var width := (468-left) / float(profile.look_count())
	for i in profile.look_count():
		var style: String = Actor.Figure.Models.variant(profile.race.to_lower(),profile.feminine,i)[0]
		var button := S.button(card,Rect2(left+i*width,92,width-2,30),style,_tailor_look.bind(i))
		button.disabled = i == profile.look

func _tailor_look(choice: int) -> void:
	if not profile.change_look(choice):
		dialog("Tailor",profile.error_message)
		return
	close_modal()
	_changed()
	hud.panels.refresh()
	interact("gion_05")

func _wayfarer_kit() -> void:
	if not profile.has_wayfarer_kit():
		if not profile.claim_wayfarer():
			dialog("Tailor",profile.error_message)
			return
		log_line("Received the Wayfarer tunic, gloves, boots and staff.")
	close_modal()
	hud.show()
	world.show_tags(profile.preferences.names)
	hud.panels.refresh()
	hud.panels.show_item("wayfarer_tunic")

func _gate_notice() -> String:
	if profile.stories.get("rainbow_pass")==-1:
		var fee := 0 if profile.level<=10 else profile.level*10
		return "Rainbow pass active. Fare: %d coins when the crossing opens. The local route to Bluebird is open."%fee
	return "Speak to Moore for a Rainbow City pass. Rainbow City and the Garden of Dreams are closed. The local route to Bluebird is open."

func _take_portal() -> void:
	close_modal()
	_travel("bluebird")

func _vendor(key: String) -> void:
	if not Vendor.in_range(profile,world.area,key): return
	_open_modal()
	var shop := Vendor.new()
	S.place(modal,shop,Rect2(((modal.size - Vendor.WINDOW)*.5).round(),Vendor.WINDOW))
	shop.set_anchors_preset(Control.PRESET_CENTER)
	shop.setup(profile,world.area,key,hud.panels.item_icon)
	shop.closed.connect(close_modal)
	shop.sold.connect(func(message: String):
		hud.panels.refresh_inventory()
		_changed(message)
	)

func _herb_shop() -> void:
	dialog("Sora   ·   Apples", "%d coins    •    %d Apples\nKeep three apples for the road. I’ll buy any extras." % [profile.gion_coins,profile.herbs], "Close", close_modal)
	var card := modal.get_child(0)
	card.get_node("Dialogue").size.y = 60
	S.button(card, Rect2(25,127,212,31),"Sell items",_vendor.bind("market"))
	for buying in [true,false]:
		var label := ("Buy" if buying else "Sell") + "  ·  %d coins" % profile.herb_price(buying)
		S.button(card, Rect2(25 if buying else 251,92,212,30),label,_trade.bind(buying),buying)

func _trade(buying: bool) -> void:
	if not profile.trade_herb(buying,world.area):
		dialog("Apples",profile.error_message,"Return to Sora",_herb_shop)
		return
	_changed()
	hud.panels.refresh()
	_herb_shop()

func _field_skill(id: String) -> void:
	if modal or arena or battle_fade.visible: return
	if work_session:
		log_line("Press Stop before using a field skill.")
		return
	var reason := profile.field_error(id)
	if reason != "":
		log_line(reason)
		return
	var row := Data.Skills.get_skill(id)
	if row.effect not in ["rainbow_bridge","town_portal"]:
		_cast_field(id)
		return
	var rainbow: bool = row.effect == "rainbow_bridge"
	dialog(row.name,"","Continue",close_modal)
	var panel := modal.get_child(0)
	panel.get_node("Dialogue").hide()
	for i in 3:
		var destination: String = str(i) if rainbow else Data.Profession.HOMES[i]
		var caption: String
		if rainbow:
			var mark: Dictionary = profile.waypoints.get(destination,{})
			caption = "Empty" if mark.is_empty() else "%s  (%d, %d)" % [Areas.TITLES[mark.area],mark.spot.x,mark.spot.y]
			S.button(panel,Rect2(323,30+32*i,145,28),"Set here",_mark.bind(i))
		else:
			caption = Areas.TITLES[destination]
		var button := S.button(panel,Rect2(20,30+32*i,292 if rainbow else 448,28),caption,_cast_field.bind(id,destination),true)
		button.disabled = rainbow and not profile.waypoints.has(destination)

func _mark(index: int) -> void:
	close_modal()
	if profile.mark_waypoint(index): log_line("Rainbow Bridge · Location %d saved." % (index+1))
	else: log_line(profile.error_message)

func _cast_field(id: String, destination := "") -> void:
	if work_session: return
	close_modal()
	if arena or battle_fade.visible: return
	var row := Data.Skills.get_skill(id)
	if world.following and row.effect in ["dark_ritual","rainbow_bridge","town_portal","home_portal","bridge_of_light","chaos_gate"]: return
	if profile.prayer_ticks or profile.hp<=0: return
	if not profile.cast_field(id,destination):
		log_line(profile.error_message)
		return
	match row.effect:
		"prayer":
			if hud.panels.skill_book: hud.panels.toggle("work")
			if is_instance_valid(prayer): prayer.queue_free()
			world.freeze(true)
			world.freeze(false)
			prayer = PrayerCast.new()
			prayer.looping = true
			prayer.finished.connect(world.refresh,CONNECT_ONE_SHOT)
			world.hero.add_child(prayer)
			cue.cue("prayer")
		"rainbow_bridge","town_portal","home_portal","bridge_of_light","chaos_gate":
			_previous_mode = hud.mode
			_build_area()
		"dark_ritual":
			_field_animation(row)
			world.freeze(true)
			var pool := Data.PetStats.GION if profile.area=="gion" else ["fox","hare"]
			await battle_fade.play(_show_battle.bind(pool.pick_random(),5),.66)
			arena.start_turn()
			return
		_: cue.cue("heal")
	if row.effect!="prayer": _field_animation(row)
	_changed("%s  ·  %d HP  ·  %d MP" % [row.name,profile.hp,profile.mp])
	hud.panels.refresh()

func _field_animation(row: Dictionary) -> void:
	var actor:=world.hero
	var fx:=Technique.new()
	actor.add_child(fx)
	fx.z_index=3
	fx.setup(row,Vector2(0,-actor._height*.64),[Vector2(0,-actor._height*.46)])
	actor.channel(false,Technique.CHARGE)
	await fx.play()
	fx.queue_free()

func _treatment() -> void:
	if not profile.treat():
		dialog("Hospital",profile.error_message)
		return
	close_modal()
	cue.cue("heal")
	_changed("Your party has recovered.")
	hud.panels.refresh()
	if profile.quest!="complete":
		profile.area="town"
		profile.spot=Data.START
		save()
		_build_area()

func _travel(key: String) -> void:
	if work_session or profile.hp<=0 or profile.prayer_ticks: return
	if not Areas.can_travel(profile,key):
		var line := "Speak to the Village Head by the jade desk to start your first errand."
		if profile.quest=="active": line = "The street is still closed. Collect all three chests and hatch your Beast Egg, then report to the Village Head."
		if profile.quest=="ready": line="One step left. Report your hatch to the Village Head before leaving."
		dialog("Route locked",line,"Find the Head",_head_route)
		return
	var old_area := profile.area
	var old_spot := profile.spot
	var link: Array = Areas.link_to(profile,key)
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
	_route("up" if profile.area=="dungeon" else "head")

func _head() -> void:
	var title := "%s   ·   Village Head" % Areas.npc_for("head",profile)[0]
	match profile.quest:
		"new":
			dialog(title,"Wild pets have been coming closer to the village. Will you help us protect Gion? I have two questions to help me choose your equipment for the dungeon.","Accept quest",_quiz,"head")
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

func _quiz(trait_answer := 0) -> void:
	_open_modal()
	var second := trait_answer != 0
	var host := Areas.npc_for("head",profile)
	var box := Vector2(510,301)
	var card := S.plate(modal,Rect2(((modal.size-box)*.5).round(),box),"paper")
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.name = "VillageQuiz"
	S.titlebar(card,"%s   ·   Defend Gion" % host[0],close_modal,false)
	var portrait := Actor.new()
	card.add_child(portrait)
	portrait.position = Vector2(62,164)
	portrait.persona = host[4]
	portrait.preview = true
	portrait.setup(host[5],103,host[6])
	S.label(card,Rect2(12,171,100,22),host[0],16,S.INK,true,true)
	S.label(card,Rect2(12,194,100,20),"Village Head",12,S.INK,true)
	var step := "2   /   2      ·      Weapon" if second else "1   /   2      ·      Ring and outfit"
	S.label(card,Rect2(121,32,378,20),step,13,S.INK)
	var question := "Which weapon would you carry?" if second else "Which quality will you rely on most?"
	S.label(card,Rect2(120,53,380,27),question,17,S.INK,false,true)
	for i in 4:
		var item: String = Data.Quiz.WEAPONS[i] if second else Data.Quiz.RINGS[i]
		var reward: String = profile.item_name(item) if second else ["Robe","Armor","Leather armor","Random armor"][i]
		var title: String = ["Wand","Axe","Blade","Sword"][i] if second else ["Intelligence","Strength","Dexterity","Constitution"][i]
		var action := _accept.bind(trait_answer,i+1) if second else _quiz.bind(i+1)
		var b := S.button(card,Rect2(120,86+42*i,374,38),"",action)
		b.name = "Answer%d" % (i+1)
		b.focus_mode = Control.FOCUS_ALL
		var bonus := profile.item_note(item)
		b.accessibility_name = title+"  ·  "+bonus+"  ·  "+reward
		b.tooltip_text = profile.item_name(item)+"  ·  "+bonus
		S.tex(b,Rect2(7,4,30,30),hud.panels.item_icon(item))
		S.label(b,Rect2(45,2,133,34),title,15,S.CREAM,false,true)
		S.label(b,Rect2(174,2,68,34),bonus,12,S.GOLD,true)
		S.label(b,Rect2(240,2,126,34),reward,12,S.CREAM,true)
	S.button(card,Rect2(16,257,92,29),"Back",_quiz if second else _head)
	var note := "Your weapon will be in the upper chest." if second else "Your ring and outfit will be in the middle chest."
	S.label(card,Rect2(120,257,374,29),note,12,S.INK,true)

func _accept(trait_answer: int, weapon_answer: int) -> void:
	if not profile.accept_quest(trait_answer,weapon_answer):
		dialog("Quest not saved",profile.error_message,"Try again",_accept.bind(trait_answer,weapon_answer))
		return
	close_modal()
	cue.cue("heal")
	_changed("Take the east stairs. Open the upper chest first, then follow the south passage.")

func _confirm_drop_egg() -> void:
	dialog("Drop Beast Egg?","Dropping destroys this egg. You can collect a replacement from the Hatchery. It will hatch the same pet.","Destroy egg",_drop_egg)

func _drop_egg() -> void:
	if not profile.discard_egg():
		dialog("Egg kept",profile.error_message)
		return
	close_modal()
	hud.panels.refresh()
	_changed("Egg destroyed. Return to the Hatchery for a replacement.")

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
	var items := profile.rewards_for(key)
	var rewards := PackedStringArray()
	for item in items: rewards.append(profile.item_name(item))
	var message := "Received "+ ", ".join(rewards)
	_changed(message)
	hud.panels.refresh()
	dialog(key.capitalize()+"   ·   Chest opened",message+"\n"+profile.objective()+".","Inventory" if key=="hatchery" else "Continue",_inventory if key=="hatchery" else close_modal)
	var card := modal.get_child(0) as Panel
	var reward := card.get_node("Dialogue") as Label
	var bundle := items.size() > 2
	var step := 52 if bundle else 60
	if bundle:
		# Break between items to keep each name intact in the two text rows.
		var split := ceili(rewards.size() * .5)
		reward.text = "Received %s,\n%s." % [", ".join(rewards.slice(0,split)),", ".join(rewards.slice(split))]
		reward.position = Vector2(14,71)
		reward.size = Vector2(460,52)
		reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reward.add_theme_font_size_override("font_size",13)
		S.label(card,Rect2(16,127,231,31),profile.objective()+".",13,S.INK,true)
	else:
		reward.position.x = 26 + items.size()*step
		reward.size.x = 471-reward.position.x
	for i in items.size():
		var x := ((card.size.x-items.size()*step)*.5 if bundle else 14.0) + i*step
		var cell := S.plate(card,Rect2(x+5,29,42,42) if bundle else Rect2(x,49,52,52),"slot")
		cell.tooltip_text = rewards[i]
		cell.accessibility_name = rewards[i]
		S.tex(cell, Rect2(Vector2(2,2),cell.size-Vector2(4,4)),hud.panels.item_icon(items[i]))

func _inventory() -> void:
	close_modal()
	hud.panels.show_item("egg")

func _open_modal() -> void:
	close_modal()
	world.camera.position=world.hero.position
	world.camera.force_update_scroll()
	world.freeze(true)
	hud.chat.release_focus()
	hud.close_tools()
	hud.close_guide()
	if hud.mode==1: hud.set_map(0)
	modal=S.shade(ui,0.13,true)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.log_text.hide()

func dialog(title: String, message: String, caption := "Continue", confirm: Callable = Callable(), npc := "") -> void:
	_open_modal()
	var panel := S.plate(modal,Rect2((modal.size.x-488)/2,modal.size.y-251,488,171),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	S.titlebar(panel,title,close_modal)
	var x := 18
	if not npc.is_empty():
		x=93
		var portrait:=Actor.new()
		var n: Array=Areas.npc_for(npc,profile)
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
	var callback := confirm if confirm.is_valid() else close_modal
	if caption not in ["Continue","Thanks","Close"]:
		S.button(panel,Rect2(137,127,112,31),"Back",close_modal)
	S.button(panel,Rect2(259,127,209,31),caption,callback,true)

func close_modal() -> void:
	if is_instance_valid(modal):
		if profile: profile.end_pet_lesson()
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
	if key in profile.pet_progress:
		if not work_session: hud.panels.choose_pet(key)
		return
	if work_session and (key in ["work_skills","switch","objective","journal"] or key.begins_with("show:")):
		log_line("Press Stop to finish working first.")
		return
	if key.begins_with("pet:"):
		log_line("Use this during your pet’s action in battle.")
		return
	if key.begins_with("cast:"):
		_field_skill(key.substr(5))
		return
	if key.begins_with("show:"):
		var expression := key.trim_prefix("show:")
		world.hero.perform(expression)
		log_line(profile.hero_name+"  ·  "+expression,"Local")
		return
	if key in ["friends","settings","motions","emotes","mail","album","mask","channel"]:
		hud.show_tool(key)
		return
	match key:
		"display": _open_display()
		"work_skills": _work_book()
		"map": hud.set_map((hud.mode+1)%3)
		"quick_map": hud.set_map(0 if hud.mode==2 else 2)
		"guide": hud.toggle_guide()
		"journal": _journal()
		"objective":
			var next := Areas.objective(profile)
			if next.is_empty(): hud.panels.show_item("egg")
			else: _route(next)
		"bag","book","work","status","level","collection":
			hud.close_guide()
			hud.panels.toggle(key)
		"egg","stone","capsule_2","capsule_3": hud.panels.show_item(key)
		"money": hud.panels.toggle("status")
		"smile","wave": dispatch("show:Wave")
		"strike","skill","guard": log_line("Use this command in a battle.")
		"Assist","Guard","pet_skill","pet_spell":
			log_line("Use this during your pet’s action in battle.")
		"chat": hud.chat.grab_focus()
		"switch": _logout()

func _review_collectible(key: String) -> void:
	if arena or profile.stack_count(key)<1: return
	var id := Data.base_id(key)
	var kind := id.get_slice(":",0)
	var owned := id.get_slice(":",1) in profile.album(kind)
	_open_modal()
	var f:=S.plate(modal,Rect2((modal.size-Vector2(360,188))*.5,Vector2(360,188)),"indigo")
	f.set_anchors_preset(Control.PRESET_CENTER)
	S.titlebar(f,profile.item_name(id),close_modal,false)
	S.tex(f,Rect2(16,40,70,70),hud.panels.item_icon(id))
	var msg:="Add to your %s book? This is permanent. You cannot take it out or trade it afterward."%kind
	if owned: msg="You already own this one. Keep this copy in your inventory or trade it to a nearby traveler."
	var line:=S.label(f,Rect2(100,29,244,92),"",14,S.CREAM)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.text=msg
	var sell:=S.button(f,Rect2(11,139,102,32),"Trade",_trade_copy.bind(key))
	sell.disabled=not party.can_trade()
	S.label(f,Rect2(10,112,340,20),"Right-click a nearby player first to trade" if sell.disabled else "Trade this copy for 25 coins",12,S.PALE,true)
	S.button(f,Rect2(120,139,99,32),"Cancel",close_modal)
	S.button(f,Rect2(226,139,123,32),"Add to book",_file_copy.bind(key),true).disabled=owned

func _trade_copy(key: String) -> void:
	close_modal()
	party.offer(key)

func _file_copy(key: String) -> void:
	close_modal()
	if profile.file_collectible(key):
		hud.panels.refresh_inventory()
		_changed(profile.item_name(key)+" added to your book.")
		hud._album(key.begins_with("doll:"),Data.PETS.keys().find(Data.base_id(key).get_slice(":",1)))
	else: log_line(profile.error_message)

func _logout() -> void:
	_open_modal()
	var box := S.plate(modal,Rect2((modal.size-Vector2(300,133))*.5,Vector2(300,133)),"indigo")
	box.set_anchors_preset(Control.PRESET_CENTER)
	S.titlebar(box,"Log out",close_modal,false)
	S.label(box,Rect2(8,32,284,38),"Save and log out?",17,S.CREAM,true,true)
	S.button(box,Rect2(18,81,125,32),"Cancel",close_modal)
	S.button(box,Rect2(157,81,125,32),"Log out",_confirm_logout,true)

func _confirm_logout() -> void:
	if not save():
		dialog("Could not save",profile.error_message)
		return
	signed_in_as=""
	to_entry()

func start_battle(species: String) -> void:
	if profile.hp<=0 or profile.prayer_ticks: return
	if arena or battle_fade.visible or work_session or world.following: return
	if profile.area == "dungeon":
		if profile.quest == "new" or species not in Areas.DUNGEON_PETS: return
	elif profile.area not in ["gion","village"] or profile.quest!="complete" or species not in Data.PETS: return
	if profile.area=="gion" and Areas.Gion.sheltered(world.hero.position):
		if not modal: world.freeze(false)
		return
	world.freeze(true)
	if not save():
		dialog("Encounter postponed",profile.error_message)
		return
	await battle_fade.play(_show_battle.bind(species))
	arena.start_turn()

func _show_battle(species: String, extra_levels := 0) -> void:
	# End any field presentation before starting combat. The field clock and
	# remaining MP recovery ticks stay paused until the traveler returns.
	if is_instance_valid(prayer):
		prayer.finish()
		cue.stop()
	hud.panels.close_all()
	hud.close_tools()
	hud.close_guide()
	hud.chat.release_focus()
	hud.hide()
	world.battle_view(true)
	arena=Arena.new()
	arena.hud=hud
	arena.message.connect(log_line)
	arena.fight=Combat.new(profile,species,encounter_size,hud.tools.party_members(),extra_levels)
	ui.add_child(arena)
	arena.finished.connect(return_from_battle)

func return_from_battle() -> void:
	if battle_fade.visible or not arena or arena.busy or arena.fight.outcome.is_empty(): return
	var result:=arena.fight
	if result.outcome=="Defeated":
		await battle_fade.rescue(profile,_hospital)
		return
	var show_receipt:=arena.returning and result.outcome!="Escaped"
	await battle_fade.play(_show_field,0.,false)
	if not show_receipt:
		world.freeze(false)
		save()
		return
	_open_modal()
	receipt=Rewards.new()
	modal.add_child(receipt)
	receipt.setup(result,hud.panels.item_icon,save,_dismiss_receipt)

func _dismiss_receipt(spend: bool) -> void:
	receipt=null
	close_modal()
	if spend: dispatch("level")

func _hospital() -> void:
	arena.restore_dock()
	arena.hide()
	arena.queue_free()
	arena=null
	party.leave()
	profile.hp=0
	profile.food_ticks=0
	profile.food_healing=0
	profile.food_rate=0.
	profile.prayer_ticks=0
	profile.area="gion_12"
	profile.spot=Vector2(756,542)
	_build_area()
	log_line("Speak to the healer to recover.")
	if not save(): dialog("Could not save",profile.error_message)

func _show_field() -> void:
	var fight := arena.fight
	arena.restore_dock()
	arena.hide()
	arena.queue_free()
	arena=null
	world.battle_view(false)
	world.show_tags(profile.preferences.names)
	hud.show()
	hud.bar.bar = int(profile.preferences.pet_bar)
	hud.bar.refresh()
	_changed(fight.outcome+" · Back in the field.")
	for id in fight.captured_ids: log_line("%s joined your companions." % profile.pet_name(id))
	for line in fight.quest_updates: log_line(line)
	notify_level(fight.level_gains)
	for id in fight.pet_levels:
		log_line("%s reached level %d!"%[profile.pet_name(id),fight.pet_levels[id]],"System",true)
	world.refresh()

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or not world or arena or display.is_open(): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	var action := Options.action_for(e.keycode)
	if e.keycode==KEY_ESCAPE:
		if receipt: receipt._exit(false)
		elif modal: close_modal()
		elif hud.close_guide(): pass
		elif hud.mode==1: hud.set_map(0)
		elif not hud.panels.close_top(): dispatch("switch")
	elif modal:
		if action=="Journal" and modal.get_child(0) is Journal: close_modal()
		else: return
	elif action.begins_with("Slot ") and not e.ctrl_pressed: hud.bar.activate(action.right(1).to_int()-1)
	elif e.keycode == KEY_ENTER or action=="Chat":
		if focus is Button and hud.panels.is_ancestor_of(focus): return
		hud.chat.grab_focus()
	elif e.ctrl_pressed and CTRL_KEYS.has(e.keycode): dispatch(CTRL_KEYS[e.keycode])
	elif action in ["Inventory","Pets","Journal","Map","Friends","Work skills","Attributes"]:
		dispatch({"Inventory":"bag","Pets":"book","Journal":"journal","Map":"quick_map","Friends":"friends","Work skills":"work_skills","Attributes":"status"}[action])
	elif action in ["Attack","Techniques","Defend","Use item","Capture","Change pet","Run","Chat"]:
		var which := Options.binding(action)
		if which not in range(KEY_F5,KEY_F12+1): return
		var index: int = Options.DEFAULTS[action]-KEY_F5
		dispatch("quick_map" if index==2 else FIELD_KEYS[index])
	elif action=="Interface":
		hud.visible=not hud.visible
		world.show_tags(hud.visible and profile.preferences.names)
	else: return
	get_viewport().set_input_as_handled()
