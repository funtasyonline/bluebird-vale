extends "res://tests/playtest.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("gion-check-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name="Rowan"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.recruit("water_spider")
	p.rest()
	game.enter_world(p)
	await _settle()
	var w=game.world
	check(is_equal_approx(w.hero._height,w.units.host._height),"Guide and human traveler share the same field scale")
	check(w.units.katz._height < w.hero._height,"Dwarf stands shorter than a human")
	check(w.units.bobo.kind=="sign" and w._at(w.area.points.bobo.pos)=="bobo","The missing puppy notice keeps its quest interaction")
	_check_sheepfold(w)
	for species in Data.PetStats.GION:
		check(w.area.wild_at(w.area.points[species].pos),"Wild habitat "+species)
		check(species not in w.units and species not in w.signs,"No pet or nameplate in "+species+" habitat")
	check(p.pet_species(p.pet)=="water_spider" and not w.hero.magic_orb,"Combat pet stays assigned off the field")
	w.relocate(Areas.Gion.HOME)
	NavigationCases.new().run(self)
	const Plan = Areas.Gion
	for vertical in [true,false]:
		for side in ([Plan.WEST,Plan.EAST] if vertical else [Plan.NORTH,Plan.SOUTH]):
			var gate:=Plan.GATE_Y if vertical else Plan.GATE_X
			var at:=Vector2(side,gate) if vertical else Vector2(gate,side)
			var normal:=Vector2.RIGHT if vertical else Vector2.DOWN
			var across:=normal*Plan.UNIT*3.
			check(w.clear_segment(at*Plan.UNIT-across,at*Plan.UNIT+across),"Open gate "+str(at))
			for distance in [-60.,60.]:
				var edge:Vector2=(at+normal.orthogonal()*distance)*Plan.UNIT
				check(not w.walkable(edge) and not w.clear_segment(edge-across,edge+across),"Solid rails "+str(edge))
	for x in range(100,391,7):
		for y in range(95,387,7):
			check(not w.area.wild_at(Vector2(x,y)*Plan.UNIT),"No encounters inside the fence")
	w._start("wood_rat")
	check(not w.blocked and not game.arena,"No challenge or movement lock inside the fence")
	await game.start_battle("wood_rat")
	check(game.arena==null and not w.blocked,"Town refuses a direct encounter")
	check(not w.walkable(Vector2(340,360)*Areas.Gion.UNIT),"Lake collision")
	check(not w.clear_segment(Vector2(280,363)*Areas.Gion.UNIT,Vector2(384,363)*Areas.Gion.UNIT),"No path across pond")
	check(Areas.Gion.PINS.size()==24 and not w.area.points.has("gion_25"),"24 locations after retiring Lovely Skies")
	for i in Areas.Gion.PINS.size():
		var point: Dictionary=w.area.points[Areas.Gion.key(i+1)]
		var pin: Array=Areas.Gion.PINS[i]
		check(point.pos.distance_to(Vector2(pin[0],pin[1])*Areas.Gion.UNIT)<.01,"Pin %d" % (i+1))
		if pin.size()>5:
			check(point.landing.distance_to(Vector2(pin[5],pin[6])*Areas.Gion.TILE)<.01,"Landing %d" % (i+1))
		if i<19:
			check(Areas.Gion.on_road(point.landing/Areas.Gion.UNIT,0),"Paved arrival at "+point.title)
			check(not w.walkable(point.front) and w._at(point.front)==Areas.Gion.key(i+1),"Solid, clickable entrance at "+point.title)
	_check_planting(w.area)
	if DisplayServer.get_name() != "headless":
		_check_ground_contact(w)
	await shot("gion")
	if shots!="" and DisplayServer.get_name()!="headless":
		var im:=root.get_texture().get_image()
		check(im.save_webp(shots.path_join("Gion-street.webp"),true,.92)==OK,"Street review")
	game.hud.set_map(1)
	await shot("guide")
	if shots!="" and DisplayServer.get_name()!="headless":
		var im:=root.get_texture().get_image()
		check(im.save_webp(shots.path_join("Gion-guide.webp"),true,.91)==OK,"Map guide")
	var overview=game.hud.map_view
	check(not overview._show_pin("host") and overview._show_pin("gion_12"),"Hide NPC dots but keep numbered building routes")
	for i in Areas.Gion.PINS.size():
		var click:=InputEventMouseButton.new()
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(40 if i<13 else overview.size.x-40,16+(i%13)*21)
		overview._gui_input(click)
		check(w.arrival==Areas.Gion.key(i+1),"Map legend "+str(i+1))
		w.freeze(true)
		w.freeze(false)
		game.hud.set_map(1)
		overview=game.hud.map_view
	game.hud.set_map(0)
	if shots!="" and DisplayServer.get_name()!="headless":
		for view in [["square",245,247],["shop",322,239],["pond",315,348],["farm",315,151],["pasture",138,116]]:
			var target := Vector2(view[1],view[2])*Areas.Gion.UNIT
			w.relocate(target)
			check(w.hero.position.is_equal_approx(target),"Review position is walkable at "+view[0])
			await _settle()
			await shot(view[0])
		game.hud.hide()
		w.show_tags(false)
		var original_offset: Vector2=w.camera.offset
		var original_top: int=w.camera.limit_top
		w.relocate(Vector2(245,247)*Areas.Gion.UNIT)
		await _settle()
		w.freeze(true)
		w.camera.limit_top=0
		w.camera.offset=Vector2.ZERO
		w.camera.position=w.area.bounds*.5
		w.camera.zoom=Vector2.ONE*(root.get_visible_rect().size.y/w.area.bounds.y)
		w.camera.force_update_scroll()
		await process_frame
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		var side:=im.get_height()
		im=im.get_region(Rect2i(int((im.get_width()-side)*0.5),0,side,side))
		check(im.save_png(shots.path_join("overhead.png"))==OK,"Orthographic review")
		var pins:=Node2D.new()
		pins.z_index=8
		w.add_child(pins)
		pins.draw.connect(func():
			for i in Areas.Gion.PINS.size():
				var pin: Vector2=w.area.points[Areas.Gion.key(i+1)].pos
				pins.draw_set_transform(pin,0,Vector2.ONE/w.camera.zoom)
				pins.draw_circle(Vector2.ZERO,13,Color("#251a1d"),true,-1,true)
				pins.draw_circle(Vector2.ZERO,11.5,Color("#fff8e4"),true,-1,true)
				pins.draw_string(ThemeDB.fallback_font,Vector2(-12,5),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,24,14,Color("#241920"))
		)
		await process_frame
		await RenderingServer.frame_post_draw
		var marked:=root.get_texture().get_image()
		marked=marked.get_region(Rect2i(int((marked.get_width()-side)*0.5),0,side,side))
		check(marked.save_webp(shots.path_join("Gion-map.webp"),true,.94)==OK,"Numbered review")
		pins.queue_free()
		w.camera.offset=original_offset
		w.camera.limit_top=original_top
		w.set_field_zoom(game.display.field_zoom)
		w.freeze(false)
		game.hud.show()
		w.show_tags(true)
	w.relocate(Areas.Gion.HOME)
	p.hp=1
	await _visit("gion_12")
	check(p.area=="gion_12" and game.modal==null,"Enter directly")
	await _visit("gion_12")
	press(game.modal,"Heal")
	check(p.hp==p.max_hp() and game.modal==null,"Healer works")
	game.close_modal()
	await _visit("courtyard")
	var starter := _resume()
	check(starter.area=="gion" and starter.spot==p.spot,"Gion save and reload")
	for source in Data.Errands.JOBS:
		var job: Dictionary=Data.Errands.JOBS[source]
		for step in 3:
			await _visit(job.to if step==1 else source)
			if not check(game.modal!=null,"Quest dialog"): break
			press(game.modal,["Accept quest","Deliver","Collect reward"][step])
			check(_resume().errands.get(source)==step+1,"Saved step "+source)
		if source == "stein": _check_errand_levels(starter,_resume())
		var before:=p.xp
		Data.Errands.advance(game,source,2)
		check(p.xp==before,"Reward paid once")
	check(_resume().reputation==20 and _resume().gion_coins==100 and p.level==3 and p.xp==820,"All rewards persist")
	await _visit("wood_rat")
	if check(game.arena!=null,"Gion wild encounter"):
		game.arena.fight.outcome="Defeated"
		await game.return_from_battle()
		check(p.hp==0 and p.area=="gion_12" and _resume().hp==0 and not game.receipt,"Hospital checkpoint")
		await _visit("gion_12")
		press(game.modal,"Heal")
		await _visit("courtyard")
	await _visit("center")
	check(p.area=="town","Town Center entrance")
	await _visit("street")
	check(p.area=="gion" and p.spot==Areas.Gion.HOME,"Town Center exit")
	game.free()
	game=preload("res://scenes/Gion.tscn").instantiate()
	var preview_dir := test_dir.path_join("preview")
	game.preview_folder=preview_dir
	root.add_child(game)
	await _settle()
	check(Data.save_root==preview_dir and game.profile.area=="gion","Preview starts in its own folder")
	var preview_file: String=game.profile.file_path()
	game.dispatch("switch")
	press(game.modal,"Log out")
	await process_frame
	check(FileAccess.file_exists(preview_file),"Switch saves the preview traveler")
	check(Data.save_root==test_dir and game.entry!=null,"Normal slots visible after leaving preview")
	DirAccess.remove_absolute(preview_file)
	DirAccess.remove_absolute(preview_dir)
	finish()

func _check_errand_levels(before: Data, after: Data) -> void:
	# Stein awards 500 XP. The first two levels cost 80 and 400 XP.
	check(before.level == 1 and before.xp == 0 and after.level == 3 and after.xp == 20,"Stein's reward earns two levels")
	var history: RichTextLabel = game.hud.conversation.history
	var level_line := RegEx.create_from_string(r"Level\s+(\d+)\s*·\s*([^·\n]+)\s*·\s*\+(\d+)\s*HP\s*,\s*\+(\d+)\s*MP")
	var levels := level_line.search_all(history.get_parsed_text())
	check(history.is_visible_in_tree(),"Show chat when the quest dialog closes")
	if not check(levels.size() == 2,"Expected both quest level gains in chat, found %d" % levels.size()): return
	var stats := before.stats()
	var hp := before.max_hp()
	var mp := before.max_mp()
	var attribute := RegEx.create_from_string(r"^\s*([A-Z]+)\s*\+(\d+)\s*$")
	for i in 2:
		var line := levels[i]
		check(int(line.get_string(1)) == i+2,"Chat reports each level in order")
		var points := 0
		for item in line.get_string(2).split(","):
			var gain := attribute.search(item)
			if not check(gain != null and gain.get_string(1) in Data.ATTRIBUTES,"Named attribute gain in chat for "+item): return
			var amount := int(gain.get_string(2))
			check(amount > 0,"Show only increased attributes")
			stats[Data.ATTRIBUTES.find(gain.get_string(1))] += amount
			points += amount
		var health := int(line.get_string(3))
		var mana := int(line.get_string(4))
		check(points == 3 and health > 0 and mana > 0,"Level %d reports three stat points and both pool gains" % (i+2))
		hp += health
		mp += mana
	check(stats == after.stats() and hp == after.max_hp() and mp == after.max_mp(),"Chat gains match the saved attributes, HP and MP")

func _check_sheepfold(w) -> void:
	const Plan = Areas.Gion
	const Work = preload("res://scripts/work_skills.gd")
	var livestock := {"cow":0,"sheep":0}
	for prop in w.area.scenery:
		if prop.kind not in livestock: continue
		livestock[prop.kind]+=1
		check(Plan.SHEEPFOLD.has_point(prop.pos/Plan.UNIT) and not w.walkable(prop.pos),"Livestock stays in its own space inside the pen")
	check(livestock=={"cow":2,"sheep":3},"Two cows and three sheep")
	for at in [Vector2(138,94),Vector2(138,105),Vector2(138,125),Vector2(138,129),Vector2(124,129),Vector2(99,129)]:
		check(not w.walkable(at*Plan.UNIT),"Solid pasture rail at "+str(at))
	check(w.clear_segment(Vector2(102,112)*Plan.UNIT,Vector2(111,112)*Plan.UNIT),"No extra west fence")
	check(w.clear_segment(Vector2(118,101)*Plan.UNIT,Vector2(118,109)*Plan.UNIT),"No extra north fence")
	var wool: Dictionary=w.area.points.wool
	check(Plan.SHEEPFOLD.has_point(wool.pos/Plan.UNIT) and Plan.SHEEPFOLD.has_point(wool.landing/Plan.UNIT),"Sheep Wool and approach inside the pen")
	check(w.clear_segment(Vector2(147,116)*Plan.UNIT,wool.landing),"Walk in through the east opening")
	var worker := Data.new()
	worker.area="gion"
	worker.spot=wool.landing
	var recipe := Work.find_item("Sheep Wool")
	check(Work.at_station(worker,w.area,recipe[0],recipe[1]),"Gather sheep wool from the new landing")
	worker.spot=Vector2(144,120)*Plan.UNIT
	check(not Work.at_station(worker,w.area,recipe[0],recipe[1]),"No wool gathering outside the pen")

func _check_planting(area: Areas) -> void:
	var pond := Areas.Gion.vertices(Areas.Gion.SHORE)
	var misplaced: Array[String] = []
	for prop in area.scenery:
		var tree: bool = prop.kind in preload("res://scripts/gion_prop.gd").TRUNK
		if not tree and prop.kind not in Areas.Gion.SHRUBS: continue
		var at: Vector2 = prop.pos / Areas.Gion.UNIT
		if Areas.Gion.on_road(at, 2.0 if tree else 1.0) or Geometry2D.is_point_in_polygon(prop.pos,pond):
			misplaced.append("%s at %s" % [prop.kind,at])
	check(misplaced.is_empty(),"Trees and shrubs clear of paving and water %s" % [misplaced])

# Measure the actual imported silhouettes. Transparent padding can otherwise
# leave a gap above the collision point even when the map coordinates agree.
func _check_ground_contact(w) -> void:
	const Prop = preload("res://scripts/gion_prop.gd")
	var images := {}
	var seen := {}
	for prop in w.depth.get_children():
		if not prop is Prop or seen.has(prop.kind): continue
		var sheet: String = Prop.RECT[prop.kind][0]
		if sheet not in Prop.GION_BUILDINGS and sheet != "woodland": continue
		seen[prop.kind] = true
		var sprite: Sprite2D = prop.sprite
		if not images.has(sheet): images[sheet] = sprite.texture.get_image()
		var rect := Rect2i(sprite.region_rect)
		var art: Rect2i = images[sheet].get_region(rect).get_used_rect()
		var padding := rect.size - art.end
		check(art.has_area() and art.position.x > 0 and art.position.y > 0 and padding.x > 0 and padding.y > 0,
			"Unclipped edges on " + prop.kind)
		var floor_y := sprite.get_rect().end.y - padding.y
		check(floor_y >= -4 and floor_y <= 14, "Ground contact on %s (%s px)" % [prop.kind,floor_y])
