extends "res://tests/playtest.gd"
const Plans = preload("res://scripts/grasslands.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("grassland-check-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p:=Data.new()
	p.hero_name="Reed"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.rest()
	game.enter_world(p)
	await _settle()
	for i in 44: await process_frame
	for id in ["north","south"]:
		await _visit_region(p,id)
	finish()

func _visit_region(p: Data,id: String) -> void:
	var exit_key:=Areas.route_to("gion",id)
	var back:=Areas.route_to(id,"gion")
	var other: String="south" if id=="north" else "north"
	check(exit_key==("gion_21" if id=="north" else "gion_20") and Areas.route_to(id,other)==back,"Directions from and through Gion")
	var sign: Dictionary=game.world.area.points[exit_key]
	game.world.roaming=1.e6
	game.world.relocate(sign.landing)
	await _settle()
	await shot(id+"-entrance")
	await _visit(exit_key,true)
	if not check(p.area==id and _resume().area==id,"Arrive and save in "+id): return
	var w=game.world
	var a:Areas=w.area
	check(w.daylight!=null and a.style=="meadow","Outdoor lights and seasons")
	check(w.walkable(w.hero.position) and w.hero.position.distance_to(Plans.HOME[id])<.1,"Restore landing point")
	check(w._at(p.spot).is_empty() and a.in_reach(back,a.approach_point(back)),"Arrive clear of the return post")
	check(Areas.objective(p)==back and not p.objective().is_empty(),"Directions to Gion")
	for key in a.points:
		var point:Dictionary=a.points[key]
		check(point.kind!="wild" and not a.wild_at(point.landing),"No encounters at "+key)
		check(w.walkable(point.landing) and not w.nav.route(w.hero.position,point.landing).is_empty(),"Reach "+key)
		check(w._at(point.hit.get_center())==key,"Click "+key)
		check(Areas.can_travel(p,key)==(key==back),"Only the Gion road is open at "+key)
	for road in Plans.ROADS[id]:
		for at in Plans.vertices(road,1):
			check(not a.wild_at(at),"Safe path in "+id)
	game.hud.set_map(1)
	await _settle()
	await shot(id+"-overview")
	var map=game.hud.map_view
	var temple: String="earth_temple" if id=="north" else "fire_temple"
	var click:=InputEventMouseButton.new()
	click.position=map.origin+a.points[temple].pos*map.scale_factor
	if DisplayServer.get_name()!="headless":
		click.position.x+=23
		click.position.y+=11
		check(map._get_tooltip(click.position).begins_with("Walk to"),"The temple label is clickable")
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	w.roaming=0.
	map._gui_input(click)
	check(w.arrival==temple,"Navigate to "+temple+" from the overview")
	for i in 4800:
		if w.path.is_empty() or game.battle_fade.visible: break
		w._physics_process(1./60.)
	check(game.modal!=null and game.arena==null and p.area==id and w.roaming==0.,"Reach the temple without rolling an encounter")
	game.close_modal()
	await _settle()
	await shot(id+"-temple")
	game.hud.hide()
	if shots!="":
		var views: Array=[["maze",73,190],["crossroads",469,214],["bank",445,53],["market",122,367]] if id=="north" else [["farm",568,99],["crossroads",272,257],["flowers",425,343],["water",573,414]]
		for view in views:
			w.relocate(Vector2(view[1],view[2])*Plans.UNIT)
			await _settle()
			await shot(id+"-"+view[0])
	game.hud.show()
	w.relocate(Plans.HOME[id])
	await _visit(back,true)
	check(p.area=="gion" and _resume().area=="gion","Walk back from "+id)
	check(game.world.hero.position.distance_to(sign.landing)<.1,"Return beside same sign")
