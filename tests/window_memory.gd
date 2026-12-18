extends "res://tests/playtest.gd"
const FrameArt=preload("res://scripts/skin.gd")
func run() -> void:
	test_dir=OS.get_temp_dir().path_join("window-memory-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p:=Data.new()
	p.local_profile="Tamarind"
	p.hero_name="Luna"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.recruit("dark_sheep")
	p.spot=Areas.Gion.HOME
	p.rest()
	game.enter_world(p)
	await _settle()
	var desk=game.hud.panels
	for key in ["status","book","work_skills","bag","friends"]:
		game.dispatch(key)
		await process_frame
		var window: Control=desk.get_child(-1)
		if key in ["status","book","work_skills"]:
			check(window.get_rect().get_center().distance_to(desk.size*.5)<1.1,"Default centered "+key)
		await _drag(window)
		var at:=window.position
		desk.close_all()
		FrameArt.load_layout(test_dir,"Other")
		game.dispatch(key)
		await process_frame
		check(desk.get_child(-1).position!=at,"Independent account location "+key)
		desk.close_all()
		FrameArt.load_layout(test_dir,"tamarind")
		game.dispatch(key)
		await process_frame
		check(desk.get_child(-1).position==at,"Remember "+key)
		if key=="book":
			var line=desk.windows.book
			var zoom:Control=line.find_child("Closeup_*",true,false)
			var arrow:Control=line.find_child("Functions_*",true,false)
			var plus:Control=line.find_child("Inspect_*",true,false)
			check(zoom.size==arrow.size and arrow.size==plus.size,"Equal sized pet buttons")
			await click_control(plus)
			check(line.find_child("PetNickname",true,false)!=null,"Plus opens stats")
			await shot("pet-details")
		desk.close_all()
	game.hud.books.show()
	await shot("collection-menu")
	finish()
