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
	p.level=11
	p.job="Diviner"
	p.specialization="Mage"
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
		await _cross_roads(p,id)
	_priest_lessons()
	finish()

func _priest_lessons() -> void:
	var p:=Data.new()
	p.hero_name="Lena"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="fire_temple"
	p.spot=Areas.Temples.ALTAR+Vector2(0,48)
	p.level=60
	p.job="Diviner"
	p.specialization="Priest"
	p.mastery_seed=4
	p.rest()
	check(not p.knows("burning_blade") and not p.study_spell("fire_sage","fireball"),"Priest cannot learn Mage spells")
	check(not p.study_spell("earth_sage","priest_regeneration"),"Must meet the teacher in the correct temple")
	check(not p.study_spell("fire_sage","flame_shield"),"Pontifex promotion check")
	Data.save_root=test_dir.path_join("missing")
	check(not p.study_spell("fire_sage","burning_blade") and not p.knows("burning_blade") and p.temple_lessons.is_empty(),"Failed save rolls back lesson and school XP")
	Data.save_root=test_dir
	check(p.study_spell("fire_sage","burning_blade") and p.skill_rank("divine_guardianship")==5,"Fire lesson raises the correct Priest school")
	check(p.knows("priest_regeneration"),"Other spells still unlock naturally at the earned rank")
	check(p.study_spell("fire_sage","priest_combustion") and p.mastery.divine_guardianship.xp>0,"Known Priest variant can be practiced")
	var saved:=_resume()
	check(saved.knows("burning_blade") and saved.temple_lessons==p.temple_lessons and saved.mastery==p.mastery,"Priest saves retain both lesson types")
	check(not saved.study_spell("fire_sage","priest_combustion"),"Practice bonus cannot be repeated after reloading")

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
	var temple: String="earth_temple" if id=="north" else "fire_temple"
	var sage: String="earth_sage" if id=="north" else "fire_sage"
	check(w.daylight!=null and a.style=="meadow","Outdoor lights and seasons")
	check(w.walkable(w.hero.position) and w.hero.position.distance_to(Plans.HOME[id])<.1,"Restore landing point")
	check(w.hero.facing == 0,"Face straight ahead after entering "+id)
	await shot(id+"-arrival")
	check(w._at(p.spot).is_empty() and a.in_reach(back,a.approach_point(back)),"Arrive clear of the return post")
	check(Areas.objective(p)==back and not p.objective().is_empty(),"Directions to Gion")
	for key in a.points:
		var point:Dictionary=a.points[key]
		check(point.kind!="wild" and not a.wild_at(point.landing),"No encounters at "+key)
		check(w.walkable(point.landing) and not w.nav.route(w.hero.position,point.landing).is_empty(),"Reach "+key)
		check(w._at(point.hit.get_center())==key,"Click "+key)
		check(Areas.can_travel(p,key)==(key in [back,temple] or key in Plans.CONNECTIONS),"Only connected gates and the temple are open at "+key)
	for road in Plans.ROADS[id]:
		for at in Plans.vertices(road,1):
			check(not a.wild_at(at),"Safe path in "+id)
	game.hud.set_map(1)
	await _settle()
	await shot(id+"-overview")
	var map=game.hud.map_view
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
	if not check(game.modal==null and game.arena==null and p.area==temple and w.roaming==0.,"Enter the temple without rolling an encounter"): return
	await _settle()
	check(_resume().area==temple and Areas.route_to(temple,"gion")==Areas.Rooms.DOOR,"Return route from "+temple)
	check(Areas.route_to("gion",temple)==exit_key and Areas.route_to(id,temple)==temple,"Wayfinding to "+temple)
	await shot(id+"-hall")
	await _visit(sage,true)
	await shot(id+"-lessons")
	if check(game.modal!=null,"Open the spell lessons"):
		var spell: String="avalanche" if id=="north" else "fireball"
		var wrong: String="combustion" if id=="north" else "home_portal"
		check(not p.study_spell(sage,wrong),"The teacher offers only her own element")
		check(not p.study_spell(sage,"inferno"),"Advanced spells require rank")
		var lesson:=game.modal.find_child(spell,true,false) as Button
		if check(lesson!=null,"Class lesson "+spell):
			await click_control(lesson)
			var saved:=_resume()
			check(spell in saved.temple_lessons and saved.knows(spell),"Retain "+spell)
			check(not p.study_spell(sage,spell),"One lesson per spell")
			var battle:=Combat.new(saved,"fire_beetle")
			check(battle.resolve("cast:"+spell),"Cast "+spell+" after reloading")
		game.close_modal()
	await _visit(Areas.Rooms.DOOR)
	if not check(p.area==id and _resume().area==id,"Leave "+temple): return
	w=game.world
	check(w.hero.position.distance_to(a.points[temple].landing)<.1,"Step outside temple")
	check(not p.study_spell(sage,"combustion"),"No remote lessons")
	w.set_field_zoom(.72)
	w.relocate(a.points[temple].landing)
	await _settle()
	await shot(id+"-temple")
	w.set_field_zoom(1.)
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

func _cross_roads(p: Data,id: String) -> void:
	var north:=id=="north"
	var road:=Areas.route_to("gion",id)
	var back:=Areas.route_to(id,"gion")
	for entry in [[road,Vector2(370,357) if north else Vector2(1920,6094),id],
			[back,Vector2(5955,2745) if north else Vector2(4528,1802),"gion"]]:
		var field=game.world
		field.roaming=1.e6
		var point:Vector2=entry[1]
		var crossing:Rect2=field.area.crossings[entry[0]]
		check(not crossing.has_point(field.hero.position),"Return point clear of crossing")
		check(field._at(point)=="" and field.walkable(point) and crossing.has_point(point),"Reach open ground away from the sign")
		field.click_world(point)
		check(field.arrival.is_empty(),"Walk without clicking a sign")
		await until_still()
		await _settle()
		check(p.area==entry[2] and _resume().area==entry[2] and game.modal==null,"Automatic road crossing to "+entry[2])
