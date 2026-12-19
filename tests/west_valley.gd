extends "res://tests/playtest.gd"
## Walk through all six crossings and both interiors, then reload in each.
const Plan=Areas.Grasslands
const DOORS:={"west":"light_temple","valley":"guard_house"}
const GATES:={"north_west":"west","west_south":"south","south_valley":"valley",
	"valley_south":"south","south_west":"west","west_north":"north"}

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("trail-check-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	var p:=Data.new()
	p.hero_name="River"
	p.level=16
	p.job="Diviner"
	p.specialization="Acolyte of Light"
	p.mastery_seed=4
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="north"
	p.spot=Areas.HOME.north
	p.rest()
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	for i in 44: await process_frame
	var visited:=[]
	for key in GATES:
		var field=game.world
		var source:=p.area
		var target:String=GATES[key]
		if not check(key in field.area.crossings and Areas.route_to(source,target)==key,"Direct road "+key): break
		var border:Rect2=field.area.crossings[key]
		# Cross a strip of open ground without clicking the post.
		var point:Vector2=field.area.points[key].landing
		check(border.has_point(point) and field.walkable(point) and field._at(point)=="","Open road at "+key)
		field.roaming=1.e6
		field.click_world(point)
		await until_still()
		await until_revealed()
		await _settle()
		if not check(p.area==target and _resume().area==target,"Walk into "+target+" from "+source): break
		check(game.world.hero.position==Plan.arrival(target,source),"Correct entrance at "+target)
		check(game.world.hero.facing==0 and game.world._at(p.spot)=="","Face forward, clear of the post")
		for rect in game.world.area.crossings.values():
			check(not rect.has_point(p.spot),"No immediate return through the gate")
		if target in DOORS and target not in visited:
			await _field(p)
			visited.append(target)
	check(visited==["west","valley"],"Both new areas visited")
	finish()

func _field(p: Data) -> void:
	var region:=p.area
	var field=game.world
	var area:Areas=field.area
	var door:String=DOORS[region]
	await shot(region+"-arrival")
	_check_work_map(area)
	game.hud.set_map(1)
	await _settle()
	await shot(region+"-overview")
	_check_work_map(area)
	game.hud.set_map(0)
	for key in area.points:
		var info:Dictionary=area.points[key]
		check(not area.wild_at(info.landing),"No encounters at "+key)
		check(not field.nav.route(p.spot,info.landing).is_empty(),"Reach "+key)
		check(field._at(info.hit.get_center())==key,"Click "+key)
		check(Areas.can_travel(p,key)==(key==door or key in GATES),"Travel status at "+key)
		if info.kind=="npc": check(key in Areas.TALK,"Greeting at "+key)
	for polygon in Plan.ponds(region):
		var center:=Rect2(Plan.vertices(polygon)[0],Vector2.ZERO)
		for v in Plan.vertices(polygon): center=center.expand(v)
		check(not area.walkable(center.get_center()),"Walk around the pond")
	for road in Plan.ROADS[region]:
		for at in Plan.vertices(road,1): check(not area.wild_at(at),"Keep trails safe")
	var sites:Array=["shepherd_dog","vulture_king","fishing_2","rice"] if region=="west" else ["rat_cavern","mining","skeleton","fishing"]
	field.roaming=1.e6
	if not shots.is_empty():
		game.hud.hide()
		field.set_field_zoom(.77)
		for key in sites:
			field.relocate(area.points[key].landing)
			await _settle()
			await shot(region+"-"+key)
		game.hud.show()
	field.set_field_zoom(.77)
	field.relocate(area.points[door].landing)
	await _settle()
	await shot(region+"-door")
	field.set_field_zoom(1.)
	await _visit(door,true)
	if not check(p.area==door and _resume().area==door,"Enter "+door): return
	await shot(region+"-hall")
	var resident:="light_sage" if region=="west" else "maur"
	await _visit(resident,true)
	if not check(game.modal!=null,"Talk to "+resident): return
	if region=="west":
		await shot(region+"-lessons")
		check(not p.study_spell("light_sage","fireball"),"Only Light Magic")
		var lesson:=game.modal.find_child("bless",true,false) as Button
		if check(lesson!=null,"Light Magic lessons available"):
			await click_control(lesson)
			var saved:=_resume()
			check("bless" in saved.temple_lessons and saved.knows("bless"),"Learn Bless and save")
	game.close_modal()
	await _visit(Areas.Rooms.DOOR)
	check(p.area==region and _resume().area==region,"Return from "+door)
	check(p.spot.distance_to(area.points[door].landing)<.1,"Return beside "+door)

func _check_work_map(area:Areas) -> void:
	if DisplayServer.get_name()=="headless": return
	var map=game.hud.map_view
	for key in Plan.WORK[area.id]:
		var point:Dictionary=area.points[key]
		var pin:Vector2=map.origin+point.pos*map.scale_factor
		check(map._work_at(pin)==key,"Select regional work marker "+key)
		check(map._get_tooltip(pin)=="Walk to "+point.title,"Identify resources at "+key)
