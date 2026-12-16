extends "res://tests/playtest.gd"
## Drive the merchant, inventory, timed effects and expiry through the game.
const Store = preload("res://scripts/gion_store.gd")
const Vendor = preload("res://scripts/vendor.gd")

func _buy(item: String) -> void:
	for button in game.modal.find_children("*","Button",true,false):
		if button.accessibility_name.begins_with("Buy "+item+" for "):
			check(not button.disabled and button.tooltip_text.contains(Data.Buffs.description(item)),"Describe " + item)
			await click_control(button)
			return
	check(false,"Available for purchase " + item)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("vale-tonics-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion_09"
	p.spot = Areas.new(p.area).points.gion_09.landing
	p.gion_coins = 100000
	p.rest()
	game.enter_world(p)
	await _settle()
	var original := p.stats()
	for item in Data.Buffs.ITEMS:
		check(Data.is_stock(item) and Data.stack_limit(item)==40,"Recognize inventory stock "+item)
		check(Vendor.price(item)*Store.bundle_size(item) <= Store.price(p,item),"No profitable resale of "+item)
		check(game.hud.panels.item_icon(item)!=null,"Render item "+item)
	game.interact("gion_09")
	press(game.modal,"Tonics and dolls")
	await _buy("Millennium Elixir")
	press(game.modal,"Next")
	await _buy("Life Doll")
	await _buy("Advanced Magic Doll")
	game.close_modal()
	check(p.gion_coins==71000 and p.bag_count("Life Doll")==10 and _resume().bag_count("Advanced Magic Doll")==10,
		"One tool supplies ten saved activations")
	var panels = game.hud.panels
	for item in ["Life Doll","Advanced Magic Doll","Millennium Elixir"]:
		panels.show_item(item)
		check(panels.item_action.text=="Use" and not panels.item_action.disabled,"Use at full vitals "+item)
		await click_control(panels.item_action)
	check(p.bag_count("Life Doll")==9 and p.bag_count("Advanced Magic Doll")==9 and p.bag_count("Millennium Elixir")==0,
		"Each activation takes a single charge")
	check(p.max_hp()==93 and p.max_mp()==75 and p.hp==85 and p.mp==60,"Boost maxima without refilling")
	check(p.stats()[5]==original[5]+70 and _resume().buffs==p.buffs,"Stat and pool modifiers coexist")
	panels.show_item("Life Doll")
	var before := p._snapshot()
	check(panels.item_action.disabled and not p.consume_work_item("Life Doll") and p._snapshot()==before,"Reject duplicate use without consuming a charge")
	panels.close_all()
	if not check(game.hud.effects_button.visible and game.hud.effects_button.text.contains("3 effects"),"Show field timers"):
		finish()
		return
	await click_control(game.hud.effects_button)
	check(panels.windows.has("status") and panels.effect_clocks.size()==3,"Open active effects from field")
	p.rest()
	var deadline: int = p.buffs["Millennium Elixir"]
	game._tick_effects(deadline)
	check(p.stats()==original and p.buffs.size()==2 and panels.effect_clocks.size()==2,"Only the stat tonic expires first")
	game._tick_effects(deadline+3601)
	check(p.buffs.is_empty() and not game.hud.effects_button.visible and panels.effect_clocks.is_empty(),"Remove expired timers from both views")
	check(p.hp==85 and p.mp==60 and game.hud.gauges[0].value==85 and game.hud.gauges[1].value==60,"Clamp current vitals and refresh both meters")
	check(p.save_profile()==OK and _resume().buffs.is_empty(),"Expired timers stay gone")
	check(p.consume_work_item("Life Doll") and p.consume_work_item("Advanced Magic Doll"),"Reactivate after expiry")
	p.rest()
	var fight := Combat.new(p,"wood_rat")
	for item in p.buffs: p.buffs[item] = int(Time.get_unix_time_from_system())-1
	check(fight.resolve("guard") and p.buffs.is_empty() and p.hp<=85 and p.mp==60,"Recheck expiry when submitting a battle order")
	finish()
