extends "res://tests/playtest.gd"
## godot --resolution 1600x900 --fixed-fps 60 --script res://tests/gion_smith.gd -- --shots=path
const SHOP := "gion_16"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("vale-smith-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK or (shots != "" and DirAccess.make_dir_recursive_absolute(shots) != OK):
		push_error("Cannot create isolated smithy test directories")
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name = "Rowan"
	p.job = "Diviner"
	p.look = 2
	p.starter_pool = ["fox"]
	check(p.accept_quest(1,1),"Choose the robe, INT ring and wand")
	p.area = "dungeon"
	for chest in Data.CHESTS: check(p.claim(chest),"Open " + chest)
	p.area = "town"
	check(p.hatch() and p.report(),"Report with companion")
	p.area = "gion"
	check(p.claim_wayfarer(),"Pick up Rowan's Wayfarer kit")
	for piece in Data.WAYFARER: check(p.equip(piece),"Wear " + piece)
	p.rest()
	p.add_stack("Copper Ore",10)
	game.enter_world(p)
	var w = game.world
	var site: Dictionary = w.area.points[SHOP]
	var pin: Vector2 = site.pos
	check(site.number == 16 and site.title == "Blacksmith","Keep the numbered shop")
	check(w.walkable(site.landing) and not w.area.wild_at(site.landing),"Safe doorstep")
	check(not w.walkable(pin+Vector2(0,-42)) and not w.clear_segment(pin+Vector2(0,-240),pin+Vector2(0,120)),"Workshop blocks walking through its walls")
	var shops: Array = w.large.filter(func(prop): return prop.kind == "smith")
	if not check(shops.size() == 1,"One blacksmith in Gion's fading scenery"):
		finish()
		return
	var smith = shops[0]
	check(smith.position.is_equal_approx(pin) and is_equal_approx(smith.width,390.0),"Keep the original footprint")
	check(smith.sprite.texture.resource_path == "res://assets/gion/smith.png" and smith.sprite.region_rect.size == smith.sprite.texture.get_size(),"Use the full Blender render")
	check(smith.sprite.material is ShaderMaterial and smith.height > 355 and smith.height < 380,"Fit the lit workshop to the street scale")
	check(smith.sprite.get_rect().end.y * smith.sprite.scale.y < 16,"Keep the contact shadow clear of the doorstep")
	var behind := pin + Vector2(0,-239)
	w.relocate(behind)
	check(w.hero.position.is_equal_approx(behind) and smith.modulate.a < 0.5,"Reveal Rowan behind the roof")
	await _settle()
	await shot("smith-behind")
	var path_start := pin + Vector2(220,-84)
	w.relocate(path_start)
	check(is_equal_approx(smith.modulate.a,1.0),"Restore the workshop when Rowan walks clear")
	w.hero.facing = 7
	await _settle()
	check(w.hero.position.is_equal_approx(path_start),"Walkable lane beside the blacksmith")
	await shot("smith-hud")
	await tap(KEY_F2)
	await shot("smith-street")
	# Click the door on the right gable, then follow the route to the workshop.
	await floor_click(pin + Vector2(94,-75))
	await until_still()
	await _settle()
	if not check(p.area == SHOP,"Click the shop to enter the workshop"):
		finish()
		return
	await _visit(SHOP)
	if check(game.modal != null,"Speak to the smith inside the workshop"):
		await shot("smith-dialogue")
		press(game.modal,"Work Skills")
		if check(game.modal == null and game.hud.panels.has_node("WorkSkills") and game.hud.panels.get_node("WorkSkills").get_script() == game.WorkBook,"Open the blacksmith lessons"):
			await shot("smith-lessons")
			press(game.hud.panels.get_node("WorkSkills"),"Learn Metal Working")
			check("metalworking" in p.work_xp and "metalworking" in _resume().work_xp,"Save the local lesson")
		await tap(KEY_ESCAPE)
	await _visit(Areas.Rooms.DOOR)
	w = game.world
	check(p.area == "gion" and not w.blocked and game.arena == null,"Return to a safe, playable street")
	# Keep the live field scale. Pan only for the unobstructed comparison.
	game.hud.hide()
	w.show_tags(false)
	w.relocate(pin + Vector2(31,90))
	w.hero.facing = 1
	w.camera.offset = Vector2(-31,-229)
	await _settle()
	check(w.hero.position.distance_to(site.landing)<115,"Rowan stands beside the entrance")
	await shot("smith-clean")
	finish()
