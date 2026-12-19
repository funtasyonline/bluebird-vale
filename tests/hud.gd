extends "res://tests/playtest.gd"
## Exercise the field UI through real viewport input and disposable save slots.
const Post = preload("res://scripts/post.gd")

func _legacy() -> void:
	var older := Data.new()
	older.slot = 2
	older.level = 4
	older.bonus[1] = 2
	older.rest()
	check(older.save_profile()==OK,"Create migration fixture")
	var cfg := ConfigFile.new()
	cfg.load(older.file_path())
	var old_bar := older.bindings.duplicate(true)
	old_bar[0][0] = "eat"
	old_bar[0][1] = "herb"
	old_bar[0][2] = "guard"
	cfg.set_value("traveler","bindings",old_bar)
	check(cfg.save(older.file_path())==OK,"Write retired shortcuts")
	var restored := Data.new()
	check(restored.load_profile(2) and restored.bindings[0].slice(0,3)==["","","guard"],"Clear retired food actions without losing other shortcuts")
	check(restored.item_name("herb")=="Apple" and restored.bag_slots==older.bag_slots,"Keep old supply positions as edible apples")
	cfg.set_value("traveler","version",2)
	cfg.erase_section_key("traveler","random_growth")
	cfg.erase_section("work")
	for key in Data.FIELDS:
		if key not in Data.BASE_FIELDS: cfg.erase_section_key("traveler",key)
	cfg.save(older.file_path())
	var migrated := Data.new()
	check(migrated.load_profile(2) and migrated.bonus==older.bonus,"Keep version 2 creation stats")
	check(migrated.remaining_points()==9 and migrated.inbox.is_empty(),"Award points for existing levels")
	DirAccess.remove_absolute(older.file_path())

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("funtasy-ui-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	_legacy()
	var p := Data.new()
	p.hero_name = "Rowan"
	p.rest()
	check(p.save_profile()==OK,"Create first traveler")
	var other := Data.new()
	other.slot = 1
	other.hero_name = "Mira"
	other.rest()
	check(other.save_profile()==OK,"Create second traveler")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	var h = game.hud
	check(h.day and h.glow==null and h.gauges.size()==3,"Morning HUD")
	await tap(KEY_ESCAPE)
	check(is_instance_valid(game.modal) and h.conversation.history.is_visible_in_tree() and h.chat.is_visible_in_tree(),"Escape opens logout without hiding chat")
	var logout_prompt := false
	for label in game.modal.find_children("*","Label",true,false):
		if label.text=="Do you want to log out?": logout_prompt = true
	check(logout_prompt,"Logout uses the requested prompt")
	await tap(KEY_ESCAPE)
	check(game.modal==null and h.conversation.history.is_visible_in_tree(),"Escape dismisses logout and leaves chat visible")
	check(p.bindings[0].count("")==8 and p.bindings[1].count("")==8,"Both bars start empty")
	for key in Data.REQUESTS:
		await click_control(h.requests[key],MOUSE_BUTTON_RIGHT)
		check(not p.preferences[key] and h.crosses[key].visible,"Red X for "+key)
		check(Post.new(other).send("Rowan","Request",key).contains("declines"),"Reject "+key)
	await click_control(h.requests.Party,MOUSE_BUTTON_RIGHT)
	check(p.preferences.Party and not h.crosses.Party.visible,"Allow party again")
	p.advance_time(660)
	check(not p.reward(79) and p.reward(1) and not p.reward(12),"Reach level 2 with 12 XP")
	h.refresh()
	check(not h.day and p.satiety==89 and h.gauges[2].value==89,"Moon and eleven hours of satiety")
	check(p.remaining_points()==3 and h.glow!=null and h.xp.value==12,"Level pulse and experience")
	await click_control(h.level_button)
	check(h.panels.increases.size()==6,"Six attribute controls")
	await shot("level-up")
	h.panels.toggle("status")
	await click_control(h.panels.windows.status.find_child("StatusTab3",true,false))
	check(p.front_row() and _resume().front_row(),"Swap the saved battle row from Attributes")
	h.panels.toggle("status")
	var hp := p.max_hp()
	for stat in [4,2,2]: await click_control(h.panels.increases[stat])
	check(p.growth==[0,0,2,0,0,1] and p.max_hp()==hp and p.hp==hp,"Spend individual points")
	check(not p.raise_attribute(0) and h.glow==null and h.panels.increases[0].disabled,"Prevent overspend and stop pulse")
	h.panels.close_all()
	await click_control(h.satiety_hint)
	check(not h.level_button.visible and p.satiety==89 and p.herbs==3,"Bar cannot consume a meal")
	p.hp -= 16
	var before_meal := p.hp
	check(p.consume_work_item("herb") and p.hp==before_meal and p.satiety==100 and not p.consume_work_item("herb") and p.herbs==2,"Full blocks a second meal")
	p.advance_time(5)
	check(p.hp > before_meal and p.hp < p.max_hp(),"Meal heals in pulses")
	await click_control(h.conversation.icons[3])
	check(h.tools.current=="friends","Friends button")
	h.tools.frame.find_children("*","LineEdit",true,false)[0].text="Mira"
	press(h.tools.frame,"Add friend")
	await shot("friends")
	check(1 in p.friends and not h.tools._online(1),"Friend listed while offline")
	h.tools.close()
	game.dispatch("mail")
	press(h.tools.frame,"Write a letter")
	press(h.tools.frame,"Mira")
	check(h.tools.address.text=="Mira" and 1 in p.friends,"Compose from inbox")
	h.tools.body.text = "Meet me at the fountain in Bluebird Village."
	await shot("pigeon")
	press(h.tools.frame,"Send pigeon")
	check(h.tools.current.is_empty(),"Send letter")
	await click_control(h.conversation.selector)
	check(h.tools.frame.size.x<=160 and h.tools.frame.get_global_rect().end.y<h.chat.global_position.y,"Slim channel picker stays above chat")
	check(h.conversation.mask.size.y>=140 and h.conversation.history.size.y==h.conversation.mask.size.y-13,"History fills the taller chat mask")
	await shot("channel")
	press(h.tools.frame,"Whisper")
	h.conversation.recipient.text_submitted.emit("Mira")
	h.chat.text_submitted.emit("See you there!")
	check(h.conversation.channel=="Whisper" and other.load_profile(1) and other.inbox.size()==1 and other.inbox[0].kind=="Mail","Only mail reaches offline travelers")
	game.dispatch("mask")
	check(h.tools.frame.size.x<=180,"Channel filter stays narrow")
	await shot("channels")
	press(h.tools.frame,"On")
	check(not p.preferences["Local chat"],"Toggle local filter")
	h.tools.close()
	game.dispatch("settings")
	h.tools._toggle("mask")
	check(not p.preferences.mask,"Toggle chat shade")
	h.tools.close()
	for tool in ["motions","emotes"]:
		game.dispatch(tool)
		check(h.tools.frame.find_children("*","Button",true,false).size()==17,"Sixteen "+tool)
		await shot(tool)
		h.tools.close()
	for reaction in h.tools.Actor.REACTIONS:
		game.dispatch("show:"+reaction)
		check(game.world.hero._bubble.texture!=null,"Show "+reaction)
	for motion in h.tools.Actor.MOTIONS:
		game.dispatch("show:"+motion)
		await process_frame
		check(game.world.hero._gesture==motion,"Perform "+motion)
	game.dispatch("show:Cheer")
	check(game.world.hero._gesture=="Cheer","Play a field motion")
	await click_control(h.bar.slots[0])
	check(h.bar.get_child_count()==3 and p.bindings[0][0]=="","Empty slots ignore a left click")
	h.bar.assign("skill",0)
	await click_control(h.bar.tabs[1])
	await click_control(h.bar.slots[0])
	check(h.bar.get_child_count()==3,"No popup on the pet bar")
	h.bar.assign("Guard",0)
	check(p.bindings[0][0]=="skill" and p.bindings[1][0]=="Guard","Independent saved bars")
	await click_control(h.bar.slots[0],MOUSE_BUTTON_RIGHT)
	check(h.bar.get_child_count()==3 and p.bindings[1][0]=="" and p.bindings[0][0]=="skill","Right-click clears only the selected shortcut without a picker")
	await click_control(h.bar.slots[0],MOUSE_BUTTON_RIGHT)
	check(h.bar.get_child_count()==3 and p.bindings[1][0]=="","Right-click on an empty slot does nothing")
	await click_control(h.bar.tabs[0])
	var saved := Data.new()
	check(saved.load_profile(0) and saved.bindings==p.bindings and saved.growth==p.growth,"Reload bars and points")
	check(saved.friends==[1] and not saved.preferences.mask and not saved.preferences.Trade,"Reload friend and filters")
	game.enter_world(other)
	await process_frame
	h = game.hud
	check(h.unread.text=="1","Pigeon shows unread count")
	game.dispatch("mail")
	h.tools._read(0)
	check(int(h.unread.text)==0 and other.inbox[0].kind=="Mail","Read pigeon")
	press(h.tools.frame,"Reply")
	check(h.tools.address.text=="Rowan","Address reply")
	h.tools.close()
	var reloaded := Data.new()
	check(reloaded.load_profile(1) and not reloaded.inbox[0].unread,"Reload read state")
	check(Post.new(other).send("Rowan","Join us","Party")=="" and p.load_profile(0) and p.inbox.size()==1,"Deliver allowed invite")
	check(p.accept_quest(),"Begin companion quest")
	p.area = "dungeon"
	p.starter_pool = ["water_spider"]
	for chest in Data.CHESTS: check(p.claim(chest),"Collect "+chest)
	check(p.hatch() and p.dolls.is_empty() and "water_spider" in p.owned_species(),"Hatching does not bypass the collectible drops")
	p.area = "town"
	check(p.report(),"Unlock village")
	p.area = "village"
	p.spot = Areas.HOME.village
	game.enter_world(p)
	await process_frame
	game.hud._album(true)
	check(game.hud.tools.album_dolls,"Doll tab")
	await shot("album")
	game.hud.tools.close()
	game.encounter_size=1
	await game.start_battle("fire_beetle")
	await process_frame
	await tap(KEY_1)
	check(game.arena.pending=="skill","Class shortcut targets in battle")
	await tap(KEY_ESCAPE)
	await click_control(game.arena.quick.tabs[1])
	await click_control(game.arena.quick.slots[0])
	check(game.arena.quick.get_child_count()==3,"No popup in battle")
	game.arena.quick.assign("Guard",0)
	await tap(KEY_F7)
	await tap(KEY_1)
	check(game.arena.busy and game.arena.fight.events[1].effect=="guard","Pet shortcut guards in battle")
	await until_acted()
	check(saved.load_profile(0) and saved.bindings[1][0]=="","Keep pre-combat checkpoint")
	run_roll(game.arena.fight,true)
	game.arena.dispatch("flee")
	await tap(KEY_F7)
	await until_acted()
	await until_revealed()
	check(game.receipt==null and not game.world.blocked,"Skip rewards after escape")
	await process_frame
	check(saved.load_profile(0) and saved.bindings[1][0]=="Guard" and game.hud.bar.bar==1,"Save shortcut on safe return")
	finish()
