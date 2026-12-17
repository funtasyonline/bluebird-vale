extends "res://tests/playtest.gd"
const Rooms=Areas.Rooms

func _hold_to_smith() -> void:
	var w=game.world
	var steps:Vector2=w.area.points.gion_16.front+Vector2(100,22)
	w.relocate(steps+Vector2(0,96))
	await _settle()
	await floor_click(steps+Vector2(0,46))
	w.steer_to(steps-Vector2(0,47))
	await until_still()
	if check(game.profile.area=="gion_16","Steer onto the smithy steps without clicking the door"):
		await _visit(Rooms.DOOR)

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
		check(outside.thresholds.has(key),"Walk-in entrance "+key)
		check(not outside.thresholds[key].has_point(outside.points[key].landing),"Clear return "+key)
		check(room.walkable(Rooms.SPAWN),"Clear threshold "+key)
		check(room.walkable(room.points[key].landing),"Clear counter "+key)
		check(room.walkable(room.points.courtyard.landing),"Clear exit "+key)
		p.area=key
		check(Areas.link_to(p,"courtyard")[2].is_equal_approx(outside.points[key].landing),"Return to doorway "+key)
		p.spot=room.points[key].landing
		for id in Data.Work.lessons(key):
			check(Data.Work.can_study(p,room,id),"Lesson in shop "+id)
		p.area="gion"
	var steps:Vector2=outside.thresholds.gion_09.get_center()
	game.world.relocate(steps-Vector2(72,0))
	check(game.world.navigate(steps+Vector2(72,0)),"Walk across the shop front")
	await until_still()
	check(p.area=="gion" and p.spot.is_equal_approx(steps+Vector2(72,0)),"Passing a doorway keeps the route")
	await _hold_to_smith()
	for key in Rooms.ROOMS.keys()+["center"]:
		var door:Vector2=outside.thresholds[key].get_center()+Vector2(20,-6)
		game.world.relocate(door+Vector2(0,60))
		await _settle()
		var field=game.world
		field.interact.connect(func(_id):
			check(field.hero.position.distance_to(door)>5,"Cross the threshold before reaching the ground target "+key)
		,CONNECT_ONE_SHOT)
		await floor_click(door)
		await until_still()
		await _settle()
		if key=="center":
			if check(p.area=="town","Walk into Town Center"):
				check(game.world.navigate(Vector2(775,780)),"Walk through Town Center's south exit")
				await until_still()
				check(p.area=="gion" and p.spot==Areas.Gion.HOME,"Step outside Town Center")
			break
		if not check(p.area==key and _resume().area==key,"Indoor save "+key): break
		check(game.world.hero.position.is_equal_approx(Rooms.SPAWN),"Indoor arrival "+key)
		check(game.world._at(game.world.area.points[key].hit.get_center())==key,"Select host "+key)
		if key in ["gion_12","gion_19","gion_08"]:
			await shot("inside-"+key)
		await _visit(key)
		if check(game.modal!=null,"Talk inside "+key):
			if key=="gion_04":
				press(game.modal,"Work Skills")
				press(game.hud.panels.get_node("WorkSkills"),"Learn Farming")
				check("farming" in p.work_xp,"Learn at the indoor counter")
			game.close_modal()
		check(game.world.navigate(Vector2(779,722)),"Walk through the south exit "+key)
		await until_still()
		await _settle()
		check(p.area=="gion" and game.world.hero.position.is_equal_approx(outside.points[key].landing),"Return to original doorstep "+key)
	if not shots.is_empty():
		game.world.relocate(Areas.Gion.FOUNTAIN*Areas.Gion.UNIT+Vector2(140,24))
		await _settle()
		await shot("spring")
		game.world.relocate(outside.points.gion_24.landing)
		await _settle()
		await shot("crossing")
	finish()
