extends "res://tests/playtest.gd"
const Rooms=Areas.Rooms

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("town-rooms-%d"%OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p:=Data.new()
	p.hero_name="Juniper"
	p.race="Elf"
	p.feminine=true
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.recruit("earth_slime")
	p.rest()
	game.enter_world(p)
	await _settle()
	var outside=game.world.area
	check(Rooms.ROOMS.size()==19,"Every building outside Town Center")
	for key in Rooms.ROOMS:
		var room:=Areas.new(key)
		check(room.walkable(Rooms.SPAWN),"Clear threshold "+key)
		check(room.walkable(room.points[key].landing),"Clear counter "+key)
		check(room.walkable(room.points.courtyard.landing),"Clear exit "+key)
		p.area=key
		check(Areas.link_to(p,"courtyard")[2].is_equal_approx(outside.points[key].landing),"Return to doorway "+key)
		p.spot=room.points[key].landing
		for id in Data.Work.lessons(key):
			check(Data.Work.can_study(p,room,id),"Lesson in shop "+id)
		p.area="gion"
	for key in ["gion_12","gion_19","gion_08","gion_04","gion_09","orchard_cottage"]:
		var door:Vector2=outside.points[key].landing
		game.world.relocate(door+Vector2(0,24))
		check(game.world.navigate(door),"Walk to threshold "+key)
		await until_still()
		await _settle()
		if not check(p.area==key and _resume().area==key,"Indoor save "+key): break
		check(game.world.hero.position.is_equal_approx(Rooms.SPAWN),"Indoor arrival "+key)
		check(game.world._at(game.world.area.points[key].hit.get_center())==key,"Select host "+key)
		if key in ["gion_12","gion_19","gion_08"]:
			await shot("inside-"+key)
		await _visit(key)
		if check(game.modal!=null,"Talk inside "+key):
			if key=="gion_04":
				press(game.modal,"Work Skills")
				press(game.modal,"Learn Farming")
				check("farming" in p.work_xp,"Learn at the indoor counter")
			game.close_modal()
		await _visit("courtyard")
		check(p.area=="gion" and game.world.hero.position.is_equal_approx(door),"Return to original doorstep "+key)
	if not shots.is_empty():
		game.world.relocate(Areas.Gion.FOUNTAIN*Areas.Gion.UNIT+Vector2(140,24))
		await _settle()
		await shot("spring")
		game.world.relocate(outside.points.gion_24.landing)
		await _settle()
		await shot("crossing")
	finish()
