extends "res://tests/playtest.gd"
## Field skills through the live book, shortcuts, destination dialogs and shop.
## godot --headless --fixed-fps 60 --script res://tests/skill_field.gd
const PrayerCast = preload("res://scripts/prayer_cast.gd")

func _traveler(path: String, area := "village") -> Data:
	var p := Data.new()
	p.job = "Journeyman" if path == "Trader" else "Diviner"
	p.specialization = path
	p.level = 45
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.equipment = p.starter_equipment()
	p.hatched_species = "water_spider"
	p.egg_roll = p.hatched_species
	p.recruit(p.hatched_species)
	p.area = area
	p.spot = Areas.HOME[area]
	p.rest()
	return p

func _button(parent: Node, caption: String, index := 0) -> Button:
	if not is_instance_valid(parent): return null
	for b in parent.find_children("*","Button",true,false):
		if b.text == caption and b.is_visible_in_tree():
			if index == 0: return b
			index -= 1
	return null

func _click(parent: Node, caption: String, index := 0) -> void:
	var b := _button(parent,caption,index)
	if check(b != null and not b.disabled,"Click " + caption):
		await click_control(b)

func _choose(parent: Node, caption: String) -> void:
	for page in 6:
		if _button(parent,caption) != null: break
		var next := _button(parent,"›")
		if next == null or next.disabled: break
		await click_control(next)
	await _click(parent,caption)

func _cast(caption: String) -> void:
	game.hud.panels.close_all()
	await tap(KEY_X,true)
	var book: Control = game.hud.panels.skill_book
	if caption == "Prayer": await _click(book,"Diviner")
	await _choose(book,caption)
	await _click(book,"Use in field")

func _bind_first_slot(caption: String) -> void:
	var id := caption.get_slice(" · ",0).to_snake_case()
	await bind_from_status(id,0)

func _prayer_casts() -> Array[PrayerCast]:
	var casts: Array[PrayerCast] = []
	for child in game.world.hero.get_children():
		if child is PrayerCast: casts.append(child)
	return casts

func _prayer() -> void:
	# Advance the field clock manually so rendering cannot alter tick boundaries.
	game.set_process(false)
	var trader := _traveler("Trader")
	trader.mp = 0
	game.enter_world(trader)
	await process_frame
	game.dispatch("cast:prayer")
	check(_prayer_casts().is_empty() and trader.prayer_ticks == 0,"Other classes cannot start Prayer")
	var p := _traveler("Mage","town")
	check(p.assign_slot(0,0,"cast:prayer",false),"Bind Prayer on the traveler bar")
	game.enter_world(p)
	await process_frame
	var start := p.hp
	var minimum := int(p.stats()[2] * 2 / 15.0 * 0.88 * 2.5)
	var maximum := int(p.stats()[2] * 2 / 15.0 * 2.5)
	await tap(KEY_1)
	check(_prayer_casts().is_empty() and p.hp == start,"No animation or HP cost at full MP")
	p.mp = 0
	p.hp = p.prayer_cost()
	await tap(KEY_1)
	check(_prayer_casts().is_empty() and p.prayer_ticks == 0,"No animation when Prayer would spend the last HP")
	p.hp = start
	Data.save_root = test_dir.path_join("missing")
	await tap(KEY_1)
	Data.save_root = test_dir
	check(_prayer_casts().is_empty() and p.hp == start and p.prayer_ticks == 0,"Failed save rolls back Prayer before the animation")
	var outfit: Array = game.world.hero.appearance.duplicate(true)
	await _cast("Prayer")
	check(p.hp == start-p.prayer_cost() and p.mp == 0 and p.prayer_ticks == 6,"Pay HP once to start Prayer")
	var active := _prayer_casts()
	check(active.size() == 1 and active[0].angels.size() == 2,"Class skills starts one Prayer animation with two angels")
	check(game.hud.panels.skill_book == null and not game.hud.panels.windows.has("work"),"Prayer closes Class skills to reveal the traveler")
	check(game.world.hero.appearance != outfit and p.is_equipped("weapon") and p.is_equipped("book"),"Free the hands without changing equipment")
	await tap(KEY_1)
	check(_prayer_casts() == active and p.hp == start-p.prayer_cost(),"A repeated shortcut cannot restart the animation")
	var elapsed := 0.0
	while not _prayer_casts().is_empty() and elapsed < PrayerCast.DURATION + 1.0:
		await process_frame
		elapsed += game.get_process_delta_time()
	check(_prayer_casts()==active and game.world.hero.prayer_pose>0. and active[0].time < PrayerCast.DURATION,"The angels return for another blessing while the traveler prays")
	game._process(4.0)
	check(p.mp == 0,"No early MP tick")
	game._process(11.0)
	check(p.mp >= 3*minimum and p.mp <= 3*maximum and p.prayer_ticks == 3,"Cross three five-minute boundaries in one frame")
	check(game.hud.gauges[1].value == p.mp and game.save(),"Show and save partial recovery")
	var loaded := _resume()
	check(loaded.prayer_ticks == 3 and loaded.mp == p.mp,"Preserve Prayer progress on reload")
	game.enter_world(loaded)
	await process_frame
	game._process(0.)
	check(_prayer_casts().size()==1,"Resume the angels during the remaining recovery time")
	game._process(30.0)
	check(loaded.prayer_ticks == 0 and loaded.mp >= 6*minimum and loaded.mp <= 6*maximum and loaded.hp == p.hp,"Stop after six ticks without charging again")
	await process_frame
	check(_prayer_casts().is_empty() and is_zero_approx(game.world.hero.prayer_pose) and game.world.hero.appearance == outfit,"Restore spellbook, staff and stance after prayer")
	loaded.mp = loaded.max_mp()-1
	await _cast("Prayer")
	game._process(5.0)
	check(loaded.mp == loaded.max_mp() and loaded.prayer_ticks == 0,"Finish early at maximum MP")
	game.set_process(true)

func _bridge() -> void:
	var p := _traveler("Acolyte of Light")
	p.spot = Areas.new("village").points.market.landing
	var mark := p.spot
	var mana := p.mp
	game.enter_world(p)
	await process_frame
	await _cast("Rainbow Bridge")
	var empty := _button(game.modal,"Empty",2)
	check(empty != null and empty.disabled and game.world.blocked,"Empty destinations cannot be used")
	await _click(game.modal,"Set here",2)
	check(p.mp == mana and game.modal == null and not game.world.blocked,"Setting a mark is free and closes the dialog")
	check(p.waypoints == {"2":{"area":"village","spot":mark}},"Third slot records the exact village position")
	var loaded := _resume()
	check(loaded.waypoints == p.waypoints,"Reload the saved mark")
	game.enter_world(loaded)
	await process_frame
	await _bind_first_slot("Rainbow Bridge · 40 MP")
	check(_resume().bindings[0][0] == "cast:rainbow_bridge","Save a class spell in the first traveler slot")
	await _cast("Bridge of Light")
	check(loaded.area == "town" and loaded.spot == Areas.HOME.town and loaded.mp == mana-10,"Bridge of Light returns home")
	await tap(KEY_1)
	check(game.modal != null and loaded.mp == mana-10,"Rebuilt shortcut opens the destination picker without charging")
	await tap(KEY_ESCAPE)
	check(game.modal == null and loaded.mp == mana-10,"Cancel without spending mana")
	await tap(KEY_1)
	await _click(game.modal,"%s  (%d, %d)" % [Areas.TITLES.village,mark.x,mark.y])
	check(game.world.area.id == "village" and game.world.hero.position == mark,"Teleport to the precise saved position")
	var saved := _resume()
	check(saved.area == "village" and saved.spot == mark and saved.mp == mana-50,"Persist travel and charge each spell once")

func _town_portal() -> void:
	var p := _traveler("Mage","town")
	var mana := p.mp
	game.enter_world(p)
	await process_frame
	await _cast("Town Portal")
	for title in [Areas.TITLES.town,Areas.TITLES.gion,Areas.TITLES.village]:
		check(_button(game.modal,title) != null,"Town Portal offers " + title)
	await _click(game.modal,Areas.TITLES.village)
	check(p.area == "village" and game.world.hero.position == Areas.HOME.village and p.mp == mana-40,"Town Portal lands at village entrance")
	await _cast("Home Portal")
	check(p.area == "town" and game.world.hero.position == Areas.HOME.town and _resume().mp == mana-55,"Return via Home Portal")

func _shop(path: String, buy: int, sell: int) -> void:
	var p := _traveler(path)
	p.spot = Areas.new("village").points.market.landing + Vector2(0,48)
	p.gion_coins = buy
	game.enter_world(p)
	await process_frame
	await _visit("market")
	var purchase := "Buy  ·  %d coins" % buy
	var sale := "Sell  ·  %d coins" % sell
	await _click(game.modal,purchase)
	check(p.herbs == 4 and p.gion_coins == 0,"Buy one Wild Apple at the " + path + " price")
	await _click(game.modal,purchase)
	check(p.herbs == 4 and p.gion_coins == 0,"No overdraft")
	await _click(game.modal,"Return to Sora")
	await _click(game.modal,sale)
	check(p.herbs == 3 and p.gion_coins == sell,"Sell one Wild Apple at the " + path + " price")
	await _click(game.modal,sale)
	await _click(game.modal,"Return to Sora")
	await _click(game.modal,"Close")
	var saved := _resume()
	check(saved.herbs == 3 and saved.gion_coins == sell and not game.world.blocked,"Keep the healer’s reserve and save the sale")

func _ritual() -> void:
	var p := _traveler("Acolyte of Dark")
	var mana := p.mp
	game.encounter_size = 3
	game.enter_world(p)
	await process_frame
	await _bind_first_slot("Curse · 10 MP")
	await tap(KEY_1)
	check(p.mp == mana and game.arena == null,"Battle-only shortcut does not cast in the field")
	await _cast("Dark Ritual")
	await until_revealed()
	if not check(game.arena != null and game.arena.time_left() > 0,"Dark Ritual starts an actionable battle"): return
	var fight: Combat = game.arena.fight
	check(fight.enemies.size() == 3 and p.mp == mana-10 and _resume().mp == p.mp,"Checkpoint the mana cost before battle")
	for enemy in fight.enemies:
		check(enemy.level == p.level+5,"Ritual raises every foe by five levels")
	await tap(KEY_1)
	check(game.arena.pending == "cast:curse","Battle shortcut targets a foe")
	await tap(KEY_ESCAPE)
	check(game.arena.pending.is_empty() and p.mp == mana-10,"Cancel before committing the order")
	game.arena.pace = .08
	run_roll(fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	check(fight.outcome == "Escaped","Leave the summoned battle")
	await until_revealed()
	check(game.receipt == null and not game.world.blocked,"Escapes return directly to the field")
	check(game.arena == null and not game.world.blocked and p.mp == mana-10,"Return to the field with no second charge")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-field-skills-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Could not create disposable save directory.")
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _prayer()
	await _bridge()
	await _town_portal()
	await _shop("Mage",20,10)
	await _shop("Trader",17,13)
	await _ritual()
	finish()
