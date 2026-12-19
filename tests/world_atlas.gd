extends "res://tests/playtest.gd"

func run() -> void:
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
	check(hud.mode==0 and hud.overview_scroll==null,"Minimap starts unchanged")
	await tap(KEY_N,true)
	await process_frame
	check(hud.mode==1 and is_instance_valid(hud.overview_scroll),"Ctrl+N opens expanded map")
	var atlas = hud.get_node_atlas()
	check(atlas.current=="gion" and atlas.selected=="gion","Current area selected by default")
	check(atlas.position.y >= hud.map_view.position.y+hud.map_view.size.y,"Atlas is below the local overview")
	check(hud.map_view.size.y==314 and hud.map_view.overview,"Local overview retains height and behavior")
	await click_control(hud.map_panel.find_child("JumpToAtlas",true,false))
	check(hud.overview_scroll.scroll_vertical>0,"Atlas shortcut scrolls within the enlarged map")
	await click_control(atlas.markers.north)
	check(atlas.selected=="north","Click a landmark to inspect it")
	check(atlas.data.wildlife.north.size()>0 and atlas.details.get_child_count()>6,"North shows wildlife and exits")
	check(press(atlas.details,"Find a route here"),"Find a route from the current area")
	check(atlas.steps==["gion","north"],"Route highlights the Gion to North crossing")
	check(atlas.route_between("gion","village")==["gion","village"],"Gion has a one-way portal to Bluebird")
	check(atlas.route_between("village","gion")==["village","town","gion"],"Reverse route uses Town Center")
	check(atlas.route_between("gion","maze").is_empty(),"Closed crossings are not routable")
	await click_control(atlas.markers.maze)
	check(atlas.selected=="maze" and atlas.origin.is_empty(),"Closed landmark shows notes without directions")
	await click_control(atlas.show_closed)
	check(not atlas.markers.maze.visible and atlas.selected=="gion","Closed-road filter hides closed landmarks")
	atlas.select("gion_12")
	check(atlas.route_between("gion","gion_12")==["gion","gion_12"],"Interior uses its front door")
	await tap(KEY_ESCAPE)
	check(hud.mode==0 and hud.overview_scroll==null and hud.coords.visible,"Escape returns to the minimap")
	finish()
