extends "res://tests/formation.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-pearls-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	var p:=beastmaster()
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	game.encounter_size=1
	var group:=Combat.new(p,"wood_rat",2)
	for order in Combat.CAPSULE_ORDERS:
		var item: String=Combat.CAPSULE_ORDERS[order]
		p.add_stack(item,1)
		var count:=p.bag_count(item)
		check(count>0 and group.capsule_error(order,0)=="Leave one wild pet to capture.","Only the last enemy can be sealed with "+item)
		var foe:String={"stone":"wood_rat","capsule_2":"fire_beetle","capsule_3":"water_spider"}[item]
		await game.start_battle(foe)
		var arena=game.arena
		var battle: Combat=arena.fight
		battle.enemy_hp=1
		battle.rng.seed=13
		arena.pace=1.
		await _settle()
		arena.select_action(order)
		arena.commit_target(0)
		arena.dispatch("guard")
		var seen:=false
		for i in 180:
			await process_frame
			var fx=arena.stage.get_node_or_null("CapsuleFX")
			if fx and fx.progress>=.47:
				seen=true
				check(fx.edges.size()==30 and fx.pearl==preload("res://scripts/painted.gd").icon(item),"Rotating shell and matching pearl")
				await shot("pearl-"+item)
				break
		check(seen,"Capture appears on "+foe)
		await until_acted()
		if not check(battle.outcome=="Sealed" and p.bag_count(item)==count-1,"Only a successful seal spends "+item): break
		await until_revealed()
		if not game.receipt: break
		press(game.receipt,"Continue")
		await _settle()
	finish()
