extends "res://tests/playtest.gd"
## Exercise rate controls, field clicks, and overview navigation with real rolls.
const UNIT = Areas.Gion.UNIT

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("gion-encounters-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Could not create a temporary save folder")
		quit(1)
		return
	Data.save_root = test_dir
	seed(376)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name = "Rowan"
	p.starter_pool = ["wood_rat"]
	check(p.accept_quest(),"Accept the first quest")
	p.area = "dungeon"
	for chest in Data.CHESTS: check(p.claim(chest),"Open "+chest)
	check(p.hatch(),"Hatch the starter")
	p.area = "town"
	check(p.report(),"Report to Elder Nori")
	p.area = "gion"
	p.spot = Vector2(3185,2365)
	p.rest()
	game.enter_world(p)
	await _settle()
	var w = game.world
	check(not w.area.wild_at(p.spot),"Saved central street position is safe")
	for point: Dictionary in w.area.points.values():
		if point.kind=="wild":
			check(w.area.wild_at(point.landing),"Wild target in battle territory")
		else:
			check(not w.area.wild_at(point.landing) and not w.area.wild_at(point.pos),point.title+" has a safe approach")
	for road in Areas.Gion.ROADS:
		var line := Areas.Gion.vertices(road,1)
		for i in range(1,line.size()):
			var clear := true
			var count := ceili(line[i-1].distance_to(line[i])/UNIT)
			for j in count+1:
				if w.area.wild_at(line[i-1].lerp(line[i],float(j)/count)): clear = false
			check(clear,"Road centerline stays safe")
	await _rates(p)
	await tap(KEY_N,true)
	await shot("overview")
	var map = game.hud.map_view
	var destination := Vector2(415,211)*UNIT
	await _pointer(map.global_position+map.origin+destination*map.scale_factor)
	check(game.hud.mode==0 and w.marker.distance_to(destination)<1,"Click golden grass from central Gion")
	await until_still()
	await until_revealed()
	if check(game.arena!=null,"Walk from town to a new encounter via the overview"):
		check(w.area.wild_at(w.hero.position) and w.hero.position.x>391*UNIT,"No fight until the eastern outskirts")
		await shot("walking-battle")
		game.arena.fight.outcome="Escaped"
		await game.return_from_battle()
	await _safe("Central street",Vector2(240,175),Vector2(240,196))
	await _safe("Northern road",Vector2(248,44),Vector2(232,30))
	await _safe("Shop row",Vector2(301,238),Vector2(322,238))
	await _safe("Pond meadow",Vector2(282,357),Vector2(261,370))
	await _safe("South road",Vector2(240,356),Vector2(242,379))
	for row in [
		["west",38,343,63,343],["north",266,57,291,57],["east",400,211,425,211],
		["south",385,430,410,430],["meadow",120,423,145,423]
	]:
		var start := Vector2(row[1],row[2])*UNIT
		var target := Vector2(row[3],row[4])*UNIT
		w.relocate(start)
		await _settle()
		check(w.hero.position.is_equal_approx(start) and w.walkable(target),row[0]+" test route is open")
		check(w.area.wild_at(start) and game.hud.coords.text.contains("Wild grass"),row[0]+" shows a wild area")
		var roll: float = w.roaming
		if row[0]=="east": await shot("eastern-grass")
		await floor_click(target)
		await until_still()
		await until_revealed()
		print("CASE ",row[0]," roll ",roll," distance ",start.distance_to(w.hero.position))
		await _verify_fight(row[0],start,roll)

	w.relocate(w.area.points.ranger.landing)
	await _settle()
	await tap(KEY_N,true)
	check(game.hud.mode==1,"Open Gion overview")
	await shot("southwest")
	var overview = game.hud.map_view
	var at: Vector2 = overview.global_position+Vector2(overview.size.x-56,16+6*21)
	var before: Vector2 = w.hero.position
	var remaining: float = w.roaming
	await _pointer(at)
	check(w.arrival=="gion_20","Select Southern Grassland from legend")
	await until_still()
	await until_revealed()
	print("CASE Southern Grassland roll ",remaining," distance ",before.distance_to(w.hero.position))
	var protection := Areas.Gion.LANDING_RADIUS*UNIT
	check(before.distance_to(w.hero.position)>remaining+protection-UNIT,"Taro's landing grants safe passage")
	await _verify_fight("Southern Grassland",before,remaining,protection+UNIT)
	await _visit("ranger")
	check(game.modal!=null and not game.arena,"Direct trainer route is safe")
	game.close_modal()
	var den: Vector2 = w.area.points.wood_rat.pos
	w.relocate(den-Vector2(140,0))
	await _settle()
	check(p.set_encounter_percent("outdoor_percent",0),"Turn off outdoor encounters")
	w.roaming = 0
	check("wood_rat" not in w.signs and "wood_rat" not in w.units and w._at(den).is_empty(),"Habitat has no sprite, label or hidden target")
	await floor_click(den)
	check(w.arrival=="","Clicking a habitat walks on ordinary ground")
	await until_still()
	check(w.hero.position.distance_to(den)<1 and not game.arena and w.roaming==0,"Off suppresses a due random fight")
	await _visit("wood_rat")
	check(game.arena!=null and w.last_species=="wood_rat","Deliberate quest hunt still works with encounters off")
	finish()

func _rates(p: Data) -> void:
	var w = game.world
	var initial: Vector2 = w.hero.position
	var start := Vector2(400,211)*UNIT
	w.relocate(start)
	var roll: float = w.roaming
	check(p.encounter_percent("outdoor_percent")==10 and p.encounter_percent("dungeon_percent")==100,"Old saves use slower outdoor and unchanged dungeon defaults")
	check(w.navigate(start+Vector2(250,0)),"Walk in the eastern grass")
	await until_still()
	check(not game.arena and is_equal_approx(w.roaming,roll-25),"Walking 250 pixels consumes only 25 at 10 percent")
	w.relocate(initial)
	w.roaming = roll
	game.dispatch("settings")
	var tools = game.hud.tools
	await process_frame
	await shot("settings")
	check(not tools.frame.find_children("*","Label",true,false).any(func(label): return label.text.contains("encounters")),"Settings no longer offer encounter controls")
	p.set_encounter_percent("outdoor_percent",20)
	check(_resume().encounter_percent("outdoor_percent")==20,"Double the project rate")
	p.set_encounter_percent("outdoor_percent",10)
	check(_resume().encounter_percent("outdoor_percent")==10,"Minus saves the lower rate")
	p.set_encounter_percent("outdoor_percent",0)
	check(_resume().encounter_percent("outdoor_percent")==0 and p.encounter_percent("dungeon_percent")==100,"Off persists independently of dungeon rate")
	p.set_encounter_percent("outdoor_percent",-1)
	check(not _resume().preferences.has("outdoor_percent") and p.encounter_percent("outdoor_percent")==10,"Reset follows the project default")
	p.set_encounter_percent("outdoor_percent",20)
	check(_resume().encounter_percent("outdoor_percent")==20,"Plus saves the higher rate")
	tools.close()
	Data.save_root = test_dir.path_join("missing")
	check(not p.set_encounter_percent("outdoor_percent",80) and p.encounter_percent("outdoor_percent")==20,"A failed save restores the previous rate")
	Data.save_root = test_dir
	check(not p.set_encounter_percent("outdoor_percent",201) and not p.toggle_preference("outdoor_percent"),"Protect numeric settings")
	check(p.set_encounter_percent("outdoor_percent",100),"Restore original pace for distance checks")
	check(is_equal_approx(w.roaming,roll),"Rate changes keep the current roll")

func _pointer(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.pressed = down
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		root.push_input(event,true)
	await process_frame

func _safe(label: String, start: Vector2, end: Vector2) -> void:
	var w = game.world
	w.relocate(start*UNIT)
	await _settle()
	var roll: float = w.roaming
	check(w.navigate(end*UNIT),label+" is walkable")
	await until_still()
	await until_revealed()
	check(w.hero.position.distance_to(end*UNIT)<1 and not game.arena,label+" stays safe")
	check(is_equal_approx(w.roaming,roll),label+" does not consume encounter distance")

func _verify_fight(label: String, start: Vector2, roll: float, approach := 0.0) -> void:
	if not check(game.arena!=null,label+" triggers a walking battle"):
		if game.modal: game.close_modal()
		return
	check(game.world.blocked and game.world.path.is_empty(),label+" stops movement")
	for enemy in game.arena.fight.enemies:
		check(enemy.species in Data.PetStats.GION,label+" draws only Gion pets")
	check(game.arena.time_left()>0,label+" starts the timer")
	var traveled := start.distance_to(game.world.hero.position)
	check(traveled>=roll-1 and traveled<=roll+approach+5,label+" respects the rolled distance")
	check(_resume().spot.distance_to(game.world.hero.position)<.1,label+" saved the battle checkpoint")
	game.arena.fight.outcome="Escaped"
	await game.return_from_battle()
	check(not game.world.blocked and not game.arena,label+" releases movement")
