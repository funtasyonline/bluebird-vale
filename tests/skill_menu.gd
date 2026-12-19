extends "res://tests/playtest.gd"
## Exercise the real battle dock, including target selection before a pet order.
const Arena = preload("res://scripts/arena.gd")
const Menu = preload("res://scripts/battle_menu.gd")

func _traveler(job: String, path: String) -> Data:
	var p := Data.new()
	p.job = job
	p.level = 75
	p.specialization = path
	p.advanced = path!=""
	p.quest = "complete"
	p.legacy = true
	p.area = "village"
	p.spot = Areas.HOME.village
	p.claimed.assign(Data.CHESTS)
	p.rest()
	return p

func _find(menu: Menu, title: String) -> Button:
	for button in menu.choices:
		if button.text==title: return button
	return null

func _menus() -> void:
	var menu := Menu.new()
	root.add_child(menu)
	var p := _traveler("Soldier","")
	p.level = 1
	p.rest()
	var fight := Combat.new(p,"fire_beetle")
	menu.show_list("skills",fight,"")
	check(menu.choices.size()==2 and _find(menu,"Double Combo")!=null,"Only learned active Soldier skills")
	var impact := _find(menu,"Impact")
	check(impact!=null and impact.accessibility_description.begins_with("10 MP"),"Impact lists its class cost")
	p.mp = 9
	menu.show_list("skills",fight,"")
	check(_find(menu,"Impact").disabled and _find(menu,"Impact").tooltip_text.contains("MP"),"Unavailable skills explain their cost")
	p = _traveler("Journeyman","Trader")
	fight = Combat.new(p,"wood_rat")
	menu.show_list("skills",fight,"")
	var cash := _find(menu,"CashRain")
	check(cash!=null and cash.disabled and cash.accessibility_description.contains("1000 coins"),"Affordability includes coin costs")
	check(_find(menu,"Feint")!=null and _find(menu,"Fortuna")==null,"Retain apprentice skill and hide passives")
	menu.free()

func _battle(job: String, path: String) -> Arena:
	var p := _traveler(job,path)
	# Train INT for the heal and bring a pet fit for the practice pack.
	if job=="Diviner":
		p.growth[2] = 2 * (p.level-1)
		p.growth[1] = p.unspent_points()
		p.rest()
	p.recruit("water_spider","Captured",p.level)
	p.hp -= 30
	game.enter_world(p)
	game.party_slots.append(1)
	await process_frame
	game.encounter_size = 4
	await game.start_battle("fire_beetle")
	var a: Arena = game.arena
	# A level-matched pack can knock out the caster and end the UI test
	# immediately. Use four level-ten foxes and preserve their stage IDs.
	for e in a.fight.enemies:
		e.merge(Combat.EnemyStats.sheet("fire_beetle",10),true)
		e.species = "fire_beetle"
		e.hp = e.maximum
	a.fight.rng.seed = 13
	a.use_clock(func(): return 0.)
	a.pace = .08
	await process_frame
	return a

func _leave(a: Arena) -> void:
	run_roll(a.fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	await until_revealed()
	check(game.receipt == null and not game.world.blocked,"Escapes return directly to the field")

func _spell_list() -> void:
	var a := await _battle("Diviner","Priest")
	var c := a.fight
	var menu := a.command_menu
	var mp := c.profile.mp
	await tap(KEY_F6)
	await process_frame
	check(menu.choices.size()>Menu.MAX_ROWS and menu.get_global_rect().end.y<a.quick.global_position.y,"Long spell list fits above the dock")
	check(_find(menu,"Home Portal")==null and _find(menu,"Element Control")==null,"Exclude field spells and other paths")
	check(_find(menu,"Fire Bolt").has_focus(),"Apprentice spell starts focused")
	var last: Button = menu.choices.back()
	last.grab_focus()
	await process_frame
	check(menu.get_global_rect().encloses(last.get_global_rect()),"Keyboard focus scrolls to advanced spells")
	await shot("advanced-spells")
	var heal := _find(menu,"Healing Spring")
	heal.grab_focus()
	await process_frame
	await click_control(heal)
	check(a.panel_key=="targets" and a.stage.friends.size()==2 and a.stage.friends.has_all(["hero","ally0"]),"Single heal offers wounded travelers")
	await shot("select-ally")
	await click_control(a.target_button)
	check(a.panel_key=="targets" and a.hero_order=="","Enemy click cannot change an ally spell to an attack")
	await tap(KEY_ESCAPE)
	check(a.pending=="" and not menu.visible and c.profile.mp==mp,"Escape cancels friendly targeting")
	await tap(KEY_F6)
	var state := c.rng.state
	press(menu,"Flame Blast")
	a.stage.highlight(2)
	check(a.stage.rings.foe0.width>2 and a.stage.rings.foe2.width>3 and c.rng.state==state,"Show row targets without spending a random roll")
	await tap(KEY_ESCAPE)
	check(a.stage.rings.foe0.width<2,"Cancel clears the target group")
	await tap(KEY_F6)
	press(menu,"Dryad’s Blessing")
	await click_control(a.target_button)
	check(a.hero_order=="cast:dryads_blessing" and a.hero_target==0,"Dual-side spell accepts enemy rings")
	await tap(KEY_ESCAPE)
	await tap(KEY_F6)
	press(menu,"Dryad’s Blessing")
	await click_control(a.stage.friends.hero)
	check(a.hero_order=="cast:dryads_blessing" and a.hero_target==-2,"Dual-side spell accepts traveler")
	await tap(KEY_ESCAPE)
	await tap(KEY_F6)
	press(menu,"Healing Spring")
	await click_control(a.stage.friends.ally0)
	check(a.hero_order=="cast:healing_spring" and a.hero_target==-3 and a.companion==a.fight.profile.pet and a.companion!="","Ally choice waits for pet")
	check(a.stage.rings.ally0.width>2,"Mark the queued ally during pet selection")
	check(c.profile.mp==mp and c.party[0].hp==1,"Staging spends no resources")
	await tap(KEY_F7)
	await until_acted()
	var heals := c.events.filter(func(e): return e.actor=="hero" and e.target=="ally0" and e.effect=="heal")
	check(heals.size()==1 and c.profile.mp==mp-10,"Resolve ally heal exactly once")
	check(c.party[0].hp>1 and a.stage.bars.ally0.value==c.party[0].hp,"Ally survives retaliation and the bar reflects final HP")
	await _leave(a)

func _revival() -> void:
	var a := await _battle("Diviner","Acolyte of Light")
	# Leave the wounded ally visible to the first spell. The caster and
	# active pets become targetable again when the one-turn effects expire.
	for key in ["hero","pet","buddy0"]: a.fight.grant(key,"hidden",1)
	await tap(KEY_F7)
	await tap(KEY_F7)
	await until_acted()
	var ally=a.actors.ally0
	check(ally.visible and ally.down==1. and ally.modulate.a==1. and not a.actors.buddy0.visible,"Defeated traveler remains on their back, fully visible")
	await shot("fallen-party-member")
	await tap(KEY_F6)
	press(a.command_menu,"Revive")
	check(a.stage.friends.keys()==["ally0"] and ally.visible and ally.modulate.a==1. and ally.down==1.,"Revive offers the fallen traveler on the stage")
	await tap(KEY_ESCAPE)
	check(ally.visible and ally.down==1. and ally.modulate.a==1.,"Cancel targeting without changing the fallen pose")
	await tap(KEY_F6)
	press(a.command_menu,"Revive")
	await click_control(a.stage.friends.ally0)
	await tap(KEY_F7)
	await until_acted()
	check(ally.visible and ally.down==0. and a.stage.pads.ally0.visible and a.actors.buddy0.visible,"Revival stands the traveler back up and restores the pet")
	await shot("revived-party-member")
	await _leave(a)

func _observe() -> void:
	var a := await _battle("Journeyman","Beastmaster")
	await tap(KEY_F6)
	press(a.command_menu,"Observe")
	check(a.hero_order=="cast:observe" and a.hero_target==-1 and a.companion==a.fight.profile.pet and a.companion!="","Pack effect needs no target")
	await tap(KEY_F7)
	await until_acted()
	for foe in a.fight.enemies:
		if foe.hp>0:
			check(a.stage.captions[foe.key].text=="%d / %d HP"%[foe.hp,foe.maximum],"Observed enemy has a persistent HP label")
	await _leave(a)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("funtasy-skills-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	seed(452)
	_menus()
	var ally := _traveler("Soldier","")
	ally.hero_name = "Sage"
	ally.slot = 1
	ally.recruit("wood_rat","Captured",ally.level)
	ally.rest()
	ally.hp = 1
	check(ally.save_profile()==OK,"Set up wounded ally")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _spell_list()
	await _revival()
	await _observe()
	finish()
