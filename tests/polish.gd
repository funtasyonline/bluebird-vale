extends "res://tests/playtest.gd"

const Options=preload("res://scripts/options.gd")

const Book=preload("res://scripts/keepsakes.gd")
const Goods=preload("res://scripts/goods_art.gd")
const Badges=preload("res://scripts/badges.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-presentation-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	Options.file_path=test_dir.path_join("preferences.cfg")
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
	p.job="Diviner"
	p.apprentice=true
	p.recruit("dark_sheep")
	p.rest()
	p.stones=0
	p.gion_coins=200
	_check_goods()
	game.enter_world(p)
	await _settle()
	_check_names(p)
	await _check_pace(p)
	game.dispatch("status")
	await _settle()
	var graph: Button=game.hud.panels.windows.status.find_child("Allocate",true,false)
	if check(graph!=null and graph.text.is_empty(),"Graph opens level up without overlapping point text"):
		await click_control(graph)
		check(game.hud.panels.windows.has("level"),"The graph is clickable")
	game.hud.panels.close_all()
	await _check_collections(p)
	finish()

func _check_names(p: Data) -> void:
	var signs: Dictionary=game.world.signs
	check(signs.stein.text=="Stein" and signs.mentor.text=="Mae\nClass trainer","Only service NPCs show a role")
	var label: Label=signs.hero
	for title in Badges.MARKS.keys()+["Apprentice Diviner"]:
		for level in [1,9,99,200]:
			Badges.update(label,title,level)
			var tag: Label=label.get_node("Rank")
			var badge: TextureRect=tag.get_child(0)
			var end:=badge.position.x+badge.size.x
			check(badge.texture!=null and badge.position.x>tag.size.x and absf(tag.position.x+(end-label.size.x)*.5)<=.51,"Centered level followed by badge for "+title+" "+str(level))
	Badges.place(label,p)

func _check_goods() -> void:
	for skill in Data.Work.RECIPES:
		for row in Data.Work.RECIPES[skill]:
			_check_design(row[0])
	for trade in Data.Work.TOOLS:
		for tool in Data.Work.supplies(trade): _check_design(tool)

func _check_design(item: String) -> void:
	var design:=Goods.design(item)
	if not check(not design.is_empty(),"Icon for "+item): return
	for token in design.split(" "):
		check(token.get_slice(".",0) in Goods.Paint.REGIONS and ("." not in token or token.get_slice(".",1) in Goods.Paint.INLAYS),"Valid art for "+item+" · "+token)

func _check_pace(p: Data) -> void:
	var w=game.world
	var tools=game.hud.tools
	check(p.preferences.run,"Default movement keeps original speed")
	for run_mode in [false,true]:
		game.dispatch("settings")
		await _settle()
		await click_control(tools.frame.get_node("Run" if run_mode else "Walk"))
		await _settle()
		check(_resume().preferences.run==run_mode,"Save selected pace")
		if not run_mode:
			var sound: HSlider=tools.frame.get_node("Sound")
			check(sound.get_theme_icon("grabber").get_width()==18,"Custom settings theme reaches the HUD")
			check(sound.get_theme_default_font() is FontVariation and tools.frame.get_node("Walk").get_theme_font("font")==Book.S.DISPLAY_FACE,"Display font reaches the HUD")
			await shot("movement")
		tools.close()
		await _settle()
		var here: Vector2=w.hero.position
		w.path.append(here+Vector2(50,0))
		w._physics_process(.05)
		w._follow_pets(.05)
		check(absf(w.hero.position.distance_to(here)-212.*(.05 if run_mode else .028))<.002,"Travel at selected pace")
		check(w.hero.running==run_mode and w.followers.combat.running==run_mode,"Combat companion follows selected pace")
		w.path.clear()

func _check_collections(p: Data) -> void:
	var tools=game.hud.tools
	p.life.cards=Data.PETS.keys()
	p.dolls.assign(Data.PETS.keys())
	for dolls in [false,true]:
		game.hud._album(dolls)
		await _settle()
		await shot("doll-shelf" if dolls else "card-album")
		for id in Book.INDEX:
			var slot: Button=tools.frame.find_child("Slot_"+id,true,false)
			if not check(slot!=null,"Miniature for "+id): continue
			await click_control(slot)
			await _settle()
			if not check(tools.album_enlarged and Book.INDEX[tools.album_page]==id,"Inspect "+id): continue
			if not dolls:
				var story: Label=tools.frame.find_child("Story",true,false)
				check(story!=null and story.size.y<=60 and story.get_line_count()<=3,"Card caption fits for "+id)
			else: check(tools.frame.find_child("DisplayCase",true,false)!=null,"Display case for "+id)
			press(tools.frame,"Back to shelf" if dolls else "Back to album")
			await _settle()
			check(not tools.album_enlarged,"Close detail for "+id)
		tools.close()
