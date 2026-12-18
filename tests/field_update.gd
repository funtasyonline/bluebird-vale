extends "res://tests/playtest.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-update-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	for path in ["Soldier","Journeyman","Diviner"]:
		var apprentice := Data.new()
		apprentice.job = path
		apprentice.apprentice = true
		var expected: Array = {"Soldier":["impact","block"],"Journeyman":["acceleration","play_dead","hide"],
			"Diviner":["prayer","timber_strike","enchant_blade"]}[path]
		var ids := apprentice.skill_book().map(func(row):return row.id)
		check(ids.size()==expected.size() and expected.all(func(id):return id in ids),"First lessons for "+path)
		check(not apprentice.can_bind(0,"skill"),"Legacy shortcut retired for "+path)
		if path=="Diviner":
			check(not apprentice.knows("fireball") and Data.Skills.PATHS.Diviner.get("Priest")=="Pontifex","Keep the Priest path")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.entry.loading_screen()
	await shot("loading")
	var p := Data.new()
	p.hero_name="Rowan"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.job="Diviner"
	p.apprentice=true
	p.recruit("dark_sheep")
	var sheep := p.roster[0]
	p.pet_progress[sheep].skills = [1051]
	p.rest()
	p.add_stack("Fish Fillet",88)
	p._take_stack("Fish Fillet",12)
	p._take_stack("Fish Fillet#1",28)
	game.enter_world(p)
	var curtain: ColorRect=game.ui.get_node("ArrivalFade")
	check(curtain.color.a>.95,"The field begins behind an opaque curtain")
	for tick in 22: await process_frame
	check(curtain.color.a>.1 and curtain.color.a<.9,"Fade smoothly into the world")
	await shot("fade-in")
	for tick in 27: await process_frame
	check(not is_instance_valid(curtain),"No transition layer remains")
	await _settle()
	var w = game.world
	var panels = game.hud.panels
	check(game.logs.size()==2 and not game.logs[1][1].contains(p.objective()),"No sign-in quest text")
	check(not w.signs.center.visible and not w.signs.wool.visible,"Hide building and workplace captions at rest")
	check(w.followers.has("combat") and w.followers.combat.position.distance_to(w.hero.position)>40,"Leave room for both traveler and pet")
	var mini=game.hud.map_view
	if DisplayServer.get_name()!="headless":
		for place in ["gion_03","gion_12","gion_20","bluebird"]:
			var point: Dictionary=w.area.points[place]
			check(point.title in mini._get_tooltip(mini.origin+point.pos*mini.scale_factor),"Location tooltip for "+place)
	game.dispatch("bag")
	await process_frame
	var grid: Control = panels.bag_grid
	await drag_item(grid.get_child(p.bag_slots["Fish Fillet#1"]),grid.get_child(p.bag_slots["Fish Fillet"]))
	check(p.stack_count("Fish Fillet")==40 and p.bag_count("Fish Fillet")==48 and p.stack_count("Fish Fillet#1")==8,"Stack compatible items and preserve the third stack")
	var held: int = p.bag_slots["Fish Fillet#1"]
	await drag_item(grid.get_child(p.bag_slots["Fish Fillet"]),grid.get_child(held))
	check(p.stack_count("Fish Fillet#1")==40 and p.stack_count("Fish Fillet")==8,"Overflow stays at source")
	check(_resume().bag_slots==p.bag_slots and _resume().split_counts==p.split_counts,"Stack layout survives a reload")
	var at: Vector2 = panels.windows.bag.global_position+Vector2(panels.windows.bag.size.x*.5,97)
	var facing: int = panels._preview_facing
	var turn := InputEventMouseMotion.new()
	turn.position=at
	turn.relative=Vector2(34,0)
	turn.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(turn,true)
	check(panels._preview_facing!=facing,"Horizontal drag turns the traveler")
	game.dispatch("status")
	await _settle()
	await shot("attributes")
	var status: Panel = panels.windows.status
	for i in [1,2]:
		await click_control(status.find_child("StatusTab%d"%i,true,false))
		await _settle()
		await shot("normal" if i==1 else "spells")
		check(status.find_child("Skill_prayer" if i==1 else "Skill_timber_strike",true,false)!=null,"Correct skill category")
		if i==1:
			var prayer:=status.find_child("Skill_prayer",true,false) as Control
			check(prayer.get_node("Progress").tooltip_text=="%d XP remaining"%(p.xp_needed()-p.xp),"Prayer tracks character XP")
			check(prayer.tooltip_text.is_empty() and "Prayer" in prayer.get_node("SkillButton").tooltip_text,"Prayer details belong on the icon")
			check(prayer.mouse_default_cursor_shape==Control.CURSOR_ARROW,"Standard cursor before a drag")
		else:
			var strike:=status.find_child("Skill_timber_strike",true,false) as Control
			var tile:=strike.get_node("SkillButton") as Control
			check(strike.get_node("Cost").text.begins_with("MP") and "Lv." in tile.tooltip_text,"Apprentice spells show only MP under their name")
			await drag_item(tile,game.hud.bar.slots[4])
			check(p.bindings[0][4]=="cast:timber_strike","Drag can start on the button itself")
	panels.close_all()
	await bind_from_status("timber_strike",2)
	game.dispatch("book")
	var book: Panel = panels.windows.book
	await click_control(book.find_child("Closeup_"+sheep,true,false))
	await shot("pet")
	check(book.find_children("*","Label",true,false).filter(func(l):return l.text.contains("Dark Sheep")).size()==1,"Name appears once")
	game.hud.bar.switch(1)
	await drag_item(book.find_child("PetSkill0",true,false),game.hud.bar.slots[0])
	check(p.bindings[1][0]=="pet:1051","Bind a learned pet action")
	await tap(KEY_ESCAPE)
	var icon := func(role): return book.find_child("Inspect_"+sheep,true,false).get_parent().get_node("Role_"+role)
	if p.pet!=sheep: await click_control(icon.call("combat"))
	check(w.followers.has("combat"),"Combat pet follows")
	await click_control(icon.call("combat"))
	check(not w.followers.has("combat"),"Second press dismisses")
	await click_control(icon.call("walk"))
	var before: float = p.pet_progress[sheep].bond_fraction
	p.walk_pet(Data.PetStats.WALK_DISTANCE*10)
	p.walk_time(w.walk_in_sight(),2)
	check(p.pet_progress[sheep].bond_fraction!=before,"Walking builds Bond")
	check(p.pet_battle_xp(sheep,[],1)==0 and _resume().active_pet("walk")==sheep,"Persist Walk without a combat role")
	panels.close_all()
	game.dispatch("work_skills")
	await shot("work-empty")
	panels.close_all()
	game.hud.set_map(1)
	check(not game.hud.coords.visible,"No expanded footer")
	await shot("map")
	game.hud.set_map(2)
	game.hud.hide()
	w.show_tags(false)
	for key in ["wool","gion_09","center","gion_03","gion_11","gion_14","gion_08"]:
		var spot: Vector2 = w.area.points[key].landing
		if key=="wool": spot=Vector2(122,133)*Areas.Gion.UNIT
		w.relocate(spot)
		await _settle()
		await shot(key)
	finish()
