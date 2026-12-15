extends "res://tests/playtest.gd"
## Exercise real field clicks and the map with normal, unmodified encounter rolls.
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
	p.starter_pool = ["hare"]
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
	await _visit("wood_rat")
	if check(game.arena!=null,"Visible wood_rat challenge"):
		check(w.last_species=="wood_rat","Explicit target takes priority over a random roll")
		game.arena.fight.outcome="Escaped"
		await game.return_from_battle()
	w.relocate(w.area.points.wood_rat.pos-Vector2(140,0))
	await _settle()
	var tag: Label = w.signs.wood_rat
	var caption := tag.get_rect().get_center()
	w.show_tags(false)
	check(w._at(caption).is_empty(),"Hidden nameplates do not intercept movement")
	w.show_tags(true)
	await floor_click(caption)
	check(w.arrival=="wood_rat","Click the visible nameplate")
	await until_still()
	await until_revealed()
	check(game.arena!=null and w.last_species=="wood_rat","Targeted nameplate starts the correct battle")
	finish()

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
