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

func beastmaster() -> Data:
	var p := traveler(2,"dark_sheep")
	p.level = 10
	check(p.promote("Beastmaster") and p.knows("ensnare"),"Promote the Journeyman before wild captures")
	p.rest()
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

func stage_point(a,local: Vector2) -> Vector2:
	return a.stage.get_global_transform_with_canvas()*local

func check_layout(a) -> void:
	var canvas: Vector2 = a.size
	var fit := minf(canvas.x/800.,canvas.y/600.)
	var bounds: Rect2 = a.stage.get_global_rect()
	check(bounds.get_center().is_equal_approx(canvas*.5) and bounds.size.is_equal_approx(Vector2(800,600)*fit),"Centered, uniformly scaled formation")
	check(a.quick.get_global_rect().end.is_equal_approx(canvas-Vector2(6,6)),"Battle bar keeps the field dock's bottom-right margin")
	for i in a.stage.targets.size():
		var key := "foe%d"%i
		var foot := stage_point(a,a.stage.home[key])
		check(a.stage.targets[i].get_global_rect().has_point(foot) and a.actors[key].global_position.is_equal_approx(foot),"Actor and hit area align at ring %d"%i)

func rules_for_packs(p: Data) -> void:
	var sizes := {}
	var rolls := RandomNumberGenerator.new()
	rolls.seed=83
	for i in 50:
		var sample := Combat.new(p,"wood_rat",0,[],0,rolls)
		sizes[sample.enemies.size()]=true
	check(sizes.size()==4 and sizes.keys().min()==1 and sizes.keys().max()==4,"All four solo pack sizes")
	rolls.seed=14
	var c := Combat.new(p,"fire_beetle",3,[],0,rolls)
	check(c.enemies.map(func(e):return e.species)==["fire_beetle","fire_beetle","water_spider"],"Two Fire Beetles and a Dark Sheep")
	var mp := p.mp
	check(not c.resolve("skill","") and p.mp==mp,"Cannot skip a pet action")
	check(not c.resolve("skill","attack",1,3) and p.mp==mp,"Bad pet target rolls back the whole plan")
	c.enemies[1].hp=1
	var stones := p.stones
	var xp:=p.xp
	check(not c.resolve("seal","guard",1) and p.stones==stones and c.live_count()==3,"Capsules require a lone survivor")
	check(c.outcome=="" and p.xp==xp and c.events.is_empty(),"Rejected capture cannot trigger retaliation or rewards")
	c.enemies[0].hp=1
	c.enemies[2].hp=1
	c.rng.seed=17
	c.grant("pet","sure_hit",1)
	check(c.resolve("attack","attack",0,0) and c.live_count()==1,"Retarget the pet after a kill")
	var remaining := c.first_alive()
	check(not c.resolve("attack","attack",0,0),"Cannot hit a defeated foe")
	c.rng.seed=13
	var expected_pet := p.pet_battle_xp(p.pet,c.enemies.filter(func(e): return e.hp == 0),p.level)
	check(c.resolve("seal","guard",remaining) and c.enemies[remaining].sealed and p.stones == stones-1,"Seal the final opponent")
	var expected: int = Combat.Rewards.calculate(c,Combat.Progression.character_rate(),0).xp
	check(c.outcome=="Sealed" and c.xp_awarded==expected and p.xp==xp+expected
		and c.pet_xp.get(p.pet)==expected_pet,"Only defeated foes add individual XP")
	check(not c.resolve("attack","attack") and p.xp==xp+expected,"No duplicate rewards")
	# Start the independent Run and seal cases at full HP. Preserve the
	# stone inventory so each attempt has to spend its own stone.
	p.hp=p.max_hp()
	c=Combat.new(p,"fire_beetle")
	var low := c.escape_chance()
	p.growth[1]=3
	check(c.escape_chance()>low,"DEX improves Run")
	run_roll(c,false)
	check(c.resolve("flee","attack") and c.outcome=="" and c.enemy_hp<c.enemy_max,"Failed run still plays out the pet attack")
	run_roll(c,true)
	check(c.resolve("flee","attack") and c.outcome=="Escaped","Successful run")
	var none := Data.new()
	none.rest()
	var solo := Combat.new(none,"fire_beetle")
	check(solo.resolve("attack") and solo.round_no==2,"Petless traveler acts once")
	var tired:=Combat.new(p,"fire_beetle")
	var mana := p.mp
	p.mp=0
	check(Combat.PetActions.teach(p,p.pet,1051,"Corea") == "","Dark Sheep can learn Mischief")
	check(not tired.resolve("guard","pet:1051") and tired.round_no==1,"Exhausted owner cannot pay for a pet spell")
	p.mp=mana
	p.hp=p.max_hp()
	var duplicate:=Combat.new(p,p.pet_species(p.pet))
	duplicate.enemy_hp=1
	duplicate.rng.seed=13
	var old := p.pet
	check(duplicate.resolve("seal","guard") and duplicate.enemies[0].sealed and p.mp==mana
		and p.roster.back()!=old and duplicate.outcome=="Sealed","Capturing a known species preserves MP and creates a separate individual")
	p.hp=p.max_hp()
	var resisted:=Combat.new(p,"fire_beetle")
	resisted.enemy_hp=int(resisted.enemy_max/2.0)
	resisted.rng.seed=14 # First roll 0.996, above the chance at the HP limit.
	stones=p.stones
	check(resisted.resolve("seal","guard") and resisted.captured_ids.is_empty() and resisted.enemy_hp>0
		and p.stones==stones and resisted.round_no==2,"A resisted catch only spends a turn")

func capture_in_pack() -> void:
	var p:=beastmaster()
	game.enter_world(p)
	await process_frame
	game.encounter_size=3
	await game.start_battle("fire_beetle")
	var a=game.arena
	var c: Combat=a.fight
	a.use_clock(func():return seconds)
	a.pace=.08
	await process_frame
	await click_control(a.quick.tabs[1])
	await click_control(a.quick.slots[0])
	check(a.quick.get_child_count()==3,"No shortcuts popup")
	a.quick.assign("book",0)
	await tap(KEY_1)
	check(a.panel_key=="pets" and a.hero_order=="","Pet bar list shortcut opens Change pet during traveler choice")
	await tap(KEY_ESCAPE)
	await tap(KEY_F12)
	await point(stage_point(a,a.stage.home.foe1))
	check(a.chat.has_focus(),"Passive inspection does not steal chat focus")
	var hovered := c.enemies[1]
	check(a.inspect.visible and "Lv. 10" in a.details.text and hovered.element in a.details.text
		and ("%d / %d HP" % [hovered.hp,hovered.maximum]) in a.details.text,"Inspection shows the selected foe's level, element and HP")
	await tap(KEY_ENTER)
	check(not a.chat.has_focus(),"Submitting an empty chat releases input")
	await point(stage_point(a,Vector2(420,124)))
	c.enemies[0].hp=1
	c.enemies[1].hp=1
	await tap(KEY_F9)
	check(a.pending=="" and a.hero_order=="","Group capture is unavailable")
	await tap(KEY_F5)
	check(not a.stage.targets[0].has_focus(),"No automatic highlight")
	await point(stage_point(a,a.stage.home.foe1))
	check(a.stage.hovered==1 and not a.stage.targets[1].has_focus(),"Gold ring follows the pointer")
	await tap(KEY_ENTER)
	check(a.hero_order=="attack" and a.hero_target==1 and not a.chat.has_focus(),"Enter queues the highlighted enemy without opening chat")
	await tap(KEY_ESCAPE)
	for i in [1,2]:
		c.enemies[i].hp=0
		a.stage.targets[i].hide()
	await tap(KEY_F9)
	await tap(KEY_ENTER)
	check(a.hero_target==0 and not a.chat.has_focus(),"Enter on a single eligible target leaves pet controls active")
	c.rng.seed=13
	await tap(KEY_F7)
	await until_acted()
	var fire_beetle := p.first_pet("fire_beetle")
	check(c.captured_ids==[fire_beetle] and c.pet_health[fire_beetle]==p.pet_stats(fire_beetle).max_hp and p.pet_stats(fire_beetle).level==10,"Last enemy joins at its wild level with full HP")
	await until_revealed()
	press(game.receipt,"Continue")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("funtasy-pack-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	rules_for_packs(beastmaster())
	var p:=traveler(0,"fire_beetle")
	p.recruit("dark_sheep","Captured",5)
	var fire_beetle := p.first_pet("fire_beetle")
	var dark_sheep := p.first_pet("dark_sheep")
	check(Combat.PetActions.teach(p,dark_sheep,1261,"Tifan")=="" and Combat.PetActions.teach(p,dark_sheep,1051,"Corea")=="","Teach the reserve pet a spell and skill")
	p.save_profile()
	var elf:=traveler(1,"wood_rat")
	var dwarf:=traveler(2,"dark_sheep")
	elf.toggle_preference("Party")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	var h=game.hud
	h.show_tool("Party")
	check(h.tools.party_members().is_empty() and not h.tools.frame,"No remote invitations")
	elf.toggle_preference("Party")
	# Inject an established roster for the combat formation exercise.
	game.party_slots.assign([1,2])
	check(h.tools.party_members().size()==2,"Both local travelers joined")
	var chat_index: int = h.conversation.get_index()
	game.encounter_size=8
	await game.start_battle("fire_beetle")
	await process_frame
	var a=game.arena
	var c: Combat=a.fight
	a.use_clock(func():return seconds)
	a.pace=.08
	check(a.stage.targets.size()==8 and a.actors.size()==14,"Eight foes and three traveler-pet pairs")
	check(a.actors.ally0.model=="elf" and a.actors.buddy0.model=="wood_rat" and a.actors.buddy1.model=="dark_sheep","Actual party appearance and pet")
	check(a.timer_bar.global_position.y<a.hp_top.global_position.y and a.hp_top.global_position.y<a.mana_bar.global_position.y,"Clock above HP and MP")
	check(a.commands.size()==7 and a.commands[6].position.y>a.commands[0].position.y,"Seven vertical commands")
	check(h.conversation.is_visible_in_tree() and a.chat==h.chat,"Shared chat panel is live")
	check_layout(a)
	if DisplayServer.get_name()=="headless":
		# Exercise logical canvas sizes even with the fixed dummy window.
		var original: Vector2=a.size
		for logical in [Vector2(1500,840),Vector2(800,840)]:
			a.size=logical
			await process_frame
			check_layout(a)
			await point(stage_point(a,a.stage.home.foe1+Vector2(29,3)))
			check(a.stage.hovered==1,"Resized ring hit at %s"%logical)
		a.size=original
		await process_frame
	await point(stage_point(a,Vector2(410,99)))
	await shot("formation")
	await click_control(h.conversation.selector)
	press(h.tools.frame,"Local")
	h.chat.text_submitted.emit("Ready for the next round.")
	check(game.logs.back()[0]=="Local","Battle chat uses the field channel and history")
	game.dispatch("mask")
	press(h.tools.frame,"On")
	var checkpoint:=Data.new()
	check(not p.preferences["Local chat"] and checkpoint.load_profile(0) and checkpoint.preferences["Local chat"],"Battle filters do not overwrite the checkpoint")
	press(h.tools.frame,"Off")
	h.tools.close()
	for i in 8:
		await point(stage_point(a,a.stage.home["foe%d"%i]+Vector2(29,3)))
		check(a.stage.hovered==i and a.stage.rings["foe%d"%i].width>3.,"Hover ring %d"%i)
	await click_control(a.commands[0])
	check(a.pending=="attack" and a.mouse_default_cursor_shape==Control.CURSOR_CROSS,"Sword cursor")
	check(a.stage.hovered==-1 and a.stage.rings.foe0.width<3. and a.actors.foe0.modulate==Color.WHITE,"Attack waits for hover")
	await point(stage_point(a,a.stage.home.foe2+Vector2(29,3)))
	check(a.stage.hovered==2 and a.stage.rings.foe2.width>3. and a.actors.foe0.modulate==Color.WHITE,"Attack follows the pointer to the next enemy")
	await point(stage_point(a,Vector2(420,124)),true)
	check(a.pending=="" and a.hero_order=="" and a.mouse_default_cursor_shape==Control.CURSOR_ARROW,"Click ground to put the sword away")
	await point(stage_point(a,a.stage.home.foe1),true)
	check(a.companion==fire_beetle and a.hero_target==1 and c.round_no==1 and not a.busy,"First click stages traveler order")
	await point(stage_point(a,a.stage.home.foe2))
	await shot("pet-turn")
	await point(stage_point(a,a.stage.home.foe2),true)
	check(a.busy and c.events[0].target=="foe1" and c.events[1].target=="foe2","Second click attacks independently")
	check(c.events.any(func(e):return e.actor=="buddy0") and c.events.any(func(e):return e.actor=="ally1"),"Party participates")
	await until_acted()
	check(c.round_no==2 and a.companion=="","Return to traveler")
	check(a.chat.text.is_empty() and a.quick.bar==0,"Fresh traveler bar after pet turn")
	await click_control(a.commands[5])
	press(a.command_menu,"Dark Sheep   ·   5 MP")
	check(p.pet==fire_beetle and a.companion==dark_sheep and a.actors.pet.model=="dark_sheep","Preview replacement without saving early")
	await tap(KEY_ESCAPE)
	check(p.pet==fire_beetle and a.actors.pet.model=="fire_beetle" and a.hero_order=="","Undo switches")
	await tap(KEY_F10)
	press(a.command_menu,"Dark Sheep   ·   5 MP")
	await click_control(a.commands[2])
	var initial_mp := p.mp
	press(a.command_menu,"Curse    ·    10 MP")
	await click_control(a.stage.targets[c.first_alive()])
	check(a.busy and p.pet==dark_sheep and p.mp==initial_mp-15,"Switch companion and use its spell")
	await until_acted()
	await tap(KEY_F7)
	await click_control(a.commands[3])
	press(a.command_menu,"Mischief    ·    15 MP")
	await click_control(a.stage.targets[c.first_alive()])
	check(p.mp==initial_mp-30,"Pet physical skill")
	await until_acted()
	check(a.fight.outcome=="","Pack still active")
	a.pace = .45
	var start_hero: Vector2 = a.actors.hero.position
	var start_pet: Vector2 = a.actors.pet.position
	run_roll(c,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	for frame in 8: await process_frame
	check(a.actors.hero.walk and a.actors.pet.walk and a.actors.hero.position.x>start_hero.x and a.actors.pet.position.x>start_pet.x,"Traveler and companion turn and run together")
	await shot("escape")
	await until_acted()
	check(a.actors.hero.modulate.a==0. and a.actors.pet.modulate.a==0.,"Both runners disappear before the fade")
	check(c.outcome=="Escaped","Run with companion action")
	await until_revealed()
	check(game.receipt==null and not game.world.blocked,"Skip rewards after escape")
	var saved:=Data.new()
	check(saved.load_profile(0) and saved.pet==dark_sheep and h.conversation.get_parent()==h,"Store chosen pet and restore dock")
	check(h.conversation.get_index()==chat_index and h.conversation.get_index()<h.panels.get_index(),"Returning chat is behind field windows")
	check(saved.load_profile(1) and saved.hp==elf.hp and saved.load_profile(2) and saved.hp==dwarf.hp,"Ally saves untouched")
	var solo:=traveler(0,"")
	game.enter_world(solo)
	await process_frame
	game.encounter_size=1
	await game.start_battle("wood_rat")
	a=game.arena
	a.pace=.09
	await process_frame
	await click_control(a.target_button)
	check(a.busy and a.companion=="" and a.fight.round_no==2,"Only one click for a traveler without a pet")
	await until_acted()
	var home: Vector2 = a.actors.hero.position
	var heading: int = a.actors.hero.facing
	a.pace = .65
	run_roll(a.fight,false)
	await tap(KEY_F11)
	for frame in 60:
		if a.actors.hero.trip > .96: break
		await process_frame
	check(a.actors.hero.trip > .96 and a.actors.hero.position.x>home.x,"Trip mid-stride on failed Run")
	await shot("stumble")
	await until_acted()
	check(a.actors.hero.trip==0. and a.actors.hero.facing==heading and a.actors.hero.position==home and a.stage.pads.hero.visible,"Recover the fighting stance and ring")
	run_roll(a.fight,true)
	await tap(KEY_F11)
	await until_acted()
	check(a.fight.outcome=="Escaped","Petless Run acts immediately")
	await until_revealed()
	check(game.receipt==null and not game.world.blocked,"Skip rewards after escape")
	await capture_in_pack()
	finish()
