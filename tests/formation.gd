extends "res://tests/playtest.gd"
## Exercise the largest pack, local allies, individual rings and both action phases.
var seconds := 0.

func traveler(index: int,pet: String) -> Data:
	var p := Data.new()
	p.slot=index
	p.hero_name=["Rowan","Elara","Bram"][index]
	p.race=Data.RACES[index]
	p.job=Data.JOBS[index]
	p.feminine=index==1
	p.dye=index
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="village"
	p.spot=Vector2(3396,924)
	if pet!="": p.recruit(pet)
	p.rest()
	check(p.save_profile()==OK,"Create temporary ally")
	return p

func point(at: Vector2,press_mouse := false) -> void:
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	motion.global_position=at
	root.push_input(motion,true)
	await process_frame
	if press_mouse:
		for down in [true,false]:
			var click:=InputEventMouseButton.new()
			click.position=at
			click.global_position=at
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=down
			root.push_input(click,true)
		await process_frame

func rules_for_packs(p: Data) -> void:
	var sizes := {}
	for i in 50:
		var sample := Combat.new(p,"hare",0)
		sizes[sample.enemies.size()]=true
	check(sizes.size()>1 and sizes.keys().max()<=4,"Random solo pack sizes")
	var c := Combat.new(p,"fox",3)
	var mp := p.mp
	check(not c.resolve("skill","") and p.mp==mp,"Cannot skip a pet action")
	check(not c.resolve("skill","attack",1,3) and p.mp==mp,"Bad pet target rolls back the whole plan")
	c.enemies[1].hp=1
	var stones := p.stones
	var xp:=p.xp
	check(c.resolve("seal","guard",1) and p.stones==stones-1 and c.enemies[1].sealed and c.live_count()==2,"Seal only the chosen foe")
	check(c.outcome=="" and p.xp==xp and c.events.filter(func(e):return e.actor.begins_with("foe")).size()==2,"Survivors retaliate and no early reward")
	check(not c.resolve("attack","attack",1,0),"Cannot hit a captured foe")
	c.enemies[0].hp=1
	c.enemies[2].hp=1
	check(c.resolve("attack","attack",0,0) and c.outcome=="Sealed" and c.xp_awarded==36,"Retarget after a kill and reward the cleared group")
	check(not c.resolve("attack","attack") and c.xp_awarded==36,"No duplicate rewards")
	c=Combat.new(p,"fox")
	var low := c.escape_chance()
	p.growth[4]=3
	check(c.escape_chance()>low,"Luck improves Run")
	run_roll(c,false)
	check(c.resolve("flee","attack") and c.outcome=="" and c.enemy_hp<c.enemy_max,"Failed run still plays out the pet attack")
	run_roll(c,true)
	check(c.resolve("flee","attack") and c.outcome=="Escaped","Successful run")
	var none := Data.new()
	none.rest()
	var solo := Combat.new(none,"fox")
	check(solo.resolve("attack") and solo.round_no==2,"Petless traveler acts once")
	var tired:=Combat.new(p,"fox")
	tired.pet_mana[p.pet]=0
	check(not tired.resolve("guard","magic") and tired.round_no==1,"Exhausted pet cannot cast")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("funtasy-pack-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	rules_for_packs(traveler(0,"slime"))
	var p:=traveler(0,"fox")
	p.recruit("slime")
	p.save_profile()
	var elf:=traveler(1,"hare")
	var dwarf:=traveler(2,"slime")
	elf.toggle_preference("Party")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	var h=game.hud
	h.show_tool("Party")
	h.tools._party(1)
	check(h.tools.party_members().is_empty(),"Reject flag respected for local parties")
	elf.toggle_preference("Party")
	h.tools.open("Party")
	press(h.tools.frame,"Add to party")
	press(h.tools.frame,"Add to party")
	check(h.tools.party_members().size()==2,"Both local travelers joined")
	await shot("local-party")
	h.tools.close()
	game.encounter_size=8
	game.start_battle("fox")
	await process_frame
	var a=game.arena
	var c: Combat=a.fight
	a.use_clock(func():return seconds)
	a.pace=.08
	check(a.stage.targets.size()==8 and a.actors.size()==14,"Eight foes and three traveler-pet pairs")
	check(a.actors.ally0.model=="elf" and a.actors.buddy0.model=="hare" and a.actors.buddy1.model=="slime","Actual party appearance and pet")
	check(a.timer_bar.global_position.y<a.hp_top.global_position.y and a.hp_top.global_position.y<a.mana_bar.global_position.y,"Clock above HP and MP")
	check(a.commands.size()==7 and a.commands[6].position.y>a.commands[0].position.y,"Seven vertical commands")
	check(h.conversation.is_visible_in_tree() and a.chat==h.chat,"Shared chat panel is live")
	await point(Vector2(410,99))
	await shot("formation")
	await click_control(h.conversation.selector)
	press(h.tools.frame,"Local")
	h.chat.text_submitted.emit("Ready for the next round.")
	check(game.logs.back()[0]=="Local","Battle chat uses the field channel and history")
	game.dispatch("mask")
	press(h.tools.frame,"On")
	var checkpoint:=Data.new()
	check(not p.preferences.mask and checkpoint.load_profile(0) and checkpoint.preferences.mask,"Battle filters do not overwrite the checkpoint")
	press(h.tools.frame,"Off")
	h.tools.close()
	for i in 8:
		var foot: Vector2=a.stage.global_position+a.stage.home["foe%d"%i]
		await point(foot+Vector2(29,3))
		check(a.stage.hovered==i and a.stage.rings["foe%d"%i].width>3.,"Hover ring %d"%i)
	await click_control(a.commands[0])
	check(a.pending=="attack" and a.mouse_default_cursor_shape==Control.CURSOR_CROSS,"Sword cursor")
	await point(a.stage.global_position+Vector2(420,124),true)
	check(a.pending=="" and a.hero_order=="" and a.mouse_default_cursor_shape==Control.CURSOR_ARROW,"Click ground to put the sword away")
	await point(a.stage.global_position+a.stage.home.foe1,true)
	check(a.companion=="fox" and a.hero_target==1 and c.round_no==1 and not a.busy,"First click stages traveler order")
	await point(a.stage.global_position+a.stage.home.foe2)
	await shot("pet-turn")
	await point(a.stage.global_position+a.stage.home.foe2,true)
	check(a.busy and c.events[0].target=="foe1" and c.events[1].target=="foe2","Second click attacks independently")
	check(c.events.any(func(e):return e.actor=="buddy0") and c.events.any(func(e):return e.actor=="ally1"),"Party participates")
	await until_acted()
	check(c.round_no==2 and a.companion=="","Return to traveler")
	check(a.chat.text.is_empty() and a.quick.bar==0,"Fresh traveler bar after pet turn")
	await click_control(a.commands[5])
	press(a.command_menu,"Dew Slime   ·   Call")
	check(p.pet=="fox" and a.companion=="slime" and a.actors.pet.model=="slime","Preview replacement without saving early")
	await tap(KEY_ESCAPE)
	check(p.pet=="fox" and a.actors.pet.model=="fox" and a.hero_order=="","Undo switches")
	await tap(KEY_F10)
	press(a.command_menu,"Dew Slime   ·   Call")
	await click_control(a.commands[2])
	press(a.command_menu,"Tidal Bell")
	await click_control(a.stage.targets[c.first_alive()])
	check(a.busy and p.pet=="slime" and c.pet_mana.slime==6,"Switch companion and use its spell")
	await until_acted()
	await tap(KEY_F7)
	await click_control(a.commands[3])
	press(a.command_menu,"Bounce")
	await click_control(a.stage.targets[c.first_alive()])
	check(c.pet_mana.slime==3,"Pet physical skill")
	await until_acted()
	check(a.fight.outcome=="","Pack still active")
	run_roll(c,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	check(c.outcome=="Escaped","Run with companion action")
	press(a,"Return to field")
	await process_frame
	var saved:=Data.new()
	check(saved.load_profile(0) and saved.pet=="slime" and h.conversation.get_parent()==h,"Store chosen pet and restore dock")
	check(saved.load_profile(1) and saved.hp==elf.hp and saved.load_profile(2) and saved.hp==dwarf.hp,"Ally saves untouched")
	var solo:=traveler(0,"")
	game.enter_world(solo)
	await process_frame
	game.encounter_size=1
	game.start_battle("hare")
	a=game.arena
	a.pace=.09
	await process_frame
	await click_control(a.target_button)
	check(a.busy and a.companion=="" and a.fight.round_no==2,"Only one click for a traveler without a pet")
	await until_acted()
	run_roll(a.fight,true)
	await tap(KEY_F11)
	await until_acted()
	check(a.fight.outcome=="Escaped","Petless Run acts immediately")
	press(a,"Return to field")
	await process_frame
	finish()
