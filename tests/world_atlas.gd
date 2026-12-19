extends "res://tests/playtest.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("funtasy-atlas-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	var profile := Data.new()
	profile.quest = "complete"
	profile.area = "gion"
	profile.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(profile)
	await process_frame
	var hud = game.hud
	check(hud.mode==0 and hud.atlas_window==null,"Minimap starts unchanged")
	await tap(KEY_N,true)
	await process_frame
	var map: Panel = hud.map_panel
	var footer := map.find_child("MapFooter",true,false) as Panel
	var launch := map.find_child("OpenWorldAtlas",true,false) as Button
	check(hud.mode==1 and hud.atlas_window==null,"Ctrl+N opens only the area map")
	check(footer.position.y>=hud.map_view.position.y+hud.map_view.size.y,"Footer sits entirely below the area map")
	check(is_equal_approx(launch.get_rect().get_center().x,footer.size.x*.5) and launch.icon==null and launch.text=="World Atlas","Atlas button is centered and text-only")
	check(hud.map_view.size.y==314 and hud.map_view.overview,"Local overview retains height and behavior")
	await click_control(launch)
	await process_frame
	var atlas = hud.atlas_view
	check(is_instance_valid(atlas) and atlas.current=="gion" and atlas.selected=="gion","World Atlas opens at the current area")
	check(hud.atlas_window.get_parent()==hud and map.visible and not map.is_ancestor_of(atlas),"Atlas and area map are separate windows")
	check(hud.atlas_window.get_index()>map.get_index(),"Atlas opens in front of the area map")
	check(root.get_visible_rect().encloses(hud.atlas_window.get_global_rect()),"Atlas fits the screen")

	await click_control(atlas.markers.north)
	check(atlas.selected=="north","Click a landmark to inspect it")
	check(atlas.data.wildlife.north.size()>0 and atlas.details.get_child_count()>6,"North shows wildlife and exits")
	check(press(atlas.details,"Find a route here"),"Find a route from the current area")
	check(atlas.steps==["gion","north"],"Route highlights the Gion to North crossing")
	check(atlas.route_between("gion","village")==["gion","village"],"Gion has a one-way portal to Bluebird")
	check(atlas.route_between("village","gion")==["village","town","gion"],"Reverse route uses Town Center")
	check(atlas.route_between("gion","maze").is_empty(),"Closed crossings are not routable")
	check(atlas.route_between("light_temple","guard_house")==["light_temple","west","south","valley","guard_house"],"Shortest route between the new interiors")
	check(atlas.route_between("north","west")==["north","west"] and atlas.route_between("west","north")==["west","north"],"Western crossing is open both ways")
	check(atlas.route_between("valley","rat_cavern").is_empty(),"Rat Cavern stays closed")
	check(atlas.data.directions.valley==["North","Middle","South"] and atlas.data.directions.west==["West","East"],"Wildlife follows the terrain")
	for id in atlas.markers:
		var rect:Rect2=atlas.markers[id].get_rect()
		check(Rect2(Vector2.ZERO,atlas.board.size).encloses(rect),"Marker inside the map "+id)
		for other in atlas.markers:
			if id<other: check(not rect.intersects(atlas.markers[other].get_rect()),"Separate markers "+id+" and "+other)
	await click_control(atlas.markers.valley)
	check(atlas.steps==["gion","south","valley"],"Valley route goes through Southern Grassland")
	await shot("world-valley")
	await click_control(atlas.markers.maze)
	check(atlas.selected=="maze" and atlas.origin.is_empty(),"Closed landmark shows notes without directions")
	await click_control(atlas.show_closed)
	check(not atlas.markers.maze.visible and atlas.selected=="gion","Closed-road filter hides closed landmarks")
	atlas.select("gion_12")
	check(atlas.route_between("gion","gion_12")==["gion","gion_12"],"Interior uses its front door")
	await tap(KEY_ESCAPE)
	check(hud.mode==1 and hud.atlas_window==null and map.visible,"Escape closes the atlas without closing the map")
	await click_control(launch)
	await process_frame
	var atlas_close: Button
	for button in hud.atlas_window.find_children("*","Button",true,false):
		if button.accessibility_name=="Close":
			atlas_close = button
			break
	check(is_instance_valid(atlas_close),"Atlas has its own close button")
	await click_control(atlas_close)
	check(hud.atlas_window==null and map.visible,"Atlas close button leaves area map open")
	await tap(KEY_ESCAPE)
	check(hud.mode==0 and hud.coords.visible and hud.map_panel.find_child("OpenWorldAtlas",true,false)==null,"Escape returns to the unchanged minimap")
	finish()
