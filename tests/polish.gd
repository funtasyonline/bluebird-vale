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
	check(signs.stein.text=="Stein" and signs.mentor.text=="Mae" and signs.mentor.get_node("Role").text=="(Class Trainer)" and not signs.stein.has_node("Role"),"Only service NPCs show a role")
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
	const GearArt=preload("res://scripts/gear_icons.gd")
	const Catalog=preload("res://scripts/item_catalog.gd")
	var seen := {}
	for skill in Data.Work.RECIPES:
		for row in Data.Work.RECIPES[skill]:
			_check_design(row[0],Goods.design(row[0]),seen)
	for trade in Data.Work.TOOLS:
		for tool in Data.Work.supplies(trade): _check_design(tool,Goods.design(tool),seen)
	for item in Goods.GOODS:
		if Data.Work.find_item(item).is_empty(): _check_design(item,Goods.design(item),seen)
	for item in Data.ShopGear.ITEMS:
		_check_design(item,GearArt.DESIGNS.get(item,""),seen)
	for visual in Catalog.GEAR_ICONS:
		_check_design(visual,Catalog.GEAR_ICONS[visual],seen)
	if DisplayServer.get_name()!="headless":
		var rendered:={}
		for design in seen:
			var icon:=Goods.Paint.icon(design).get_image()
			icon.clear_mipmaps()
			icon.resize(32,32,Image.INTERPOLATE_LANCZOS)
			var signature:=hash(icon.get_data())
			check(not rendered.has(signature),"%s duplicates %s at 32 px"%[seen[design],rendered.get(signature,"")])
			rendered[signature]=seen[design]
			check(icon.get_used_rect().get_area()>0 and icon.get_pixel(0,0).a<.01,"Visible art on transparency for "+seen[design])
		print("Verified %d rendered item icons"%rendered.size())
	var timbers := []
	for item in ["Bamboo","Rattan","Poplar"]:
		var shape := Goods.design(item).get_slice(" ",0).get_slice(".",0)
		check(shape not in timbers,"Distinct silhouette for "+item)
		timbers.append(shape)
		if DisplayServer.get_name()=="headless": continue
		var image := Goods.Paint.icon(shape).get_image()
		check(image.get_used_rect().get_area()>0 and image.get_pixel(0,0).a==0.0,"Transparent item for "+item)

func _check_design(item: String,design: String,seen: Dictionary) -> void:
	if not check(not design.is_empty(),"Icon for "+item): return
	check(not seen.has(design),"Unique icon for %s (already used by %s)"%[item,seen.get(design,"")])
	seen[design]=item
	check(design.get_slice_count(" ")<=2,"At most two layers for "+item)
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
	var card_button: Button=game.hud.books.find_children("*","Button",true,false)[0]
	var icons:=card_button.find_children("*","TextureRect",true,false)
	if check(icons.size()==1,"The card book shows one card"):
		var icon: TextureRect=icons[0]
		check(Rect2(Vector2.ZERO,card_button.size).grow(-2).encloses(icon.get_rect()),"Card fits inside the menu frame")
	check(Data.PETS.mud_eagle.name=="Earth Vulture" and preload("res://scripts/enemy_stats.gd").TEMPLATES.mud_eagle.name=="Earth Vulture","Earth Vulture on existing saves and wild encounters")
	p.life.cards=Data.PETS.keys()
	p.dolls.assign(Data.PETS.keys())
	for dolls in [false,true]:
		game.hud._album(dolls)
		await _settle()
		await shot("doll-shelf" if dolls else "card-album")
		var page:=1
		for i in Book.INDEX.size():
			var id: String=Book.INDEX[i]
			if i and Book.page_start(i)==i:
				await click_control(tools.frame.get_node("Next"))
				await _settle()
				page+=1
				check(not tools.album_enlarged and tools.album_page==i,"Open collection page "+str(page))
				await shot(("dolls" if dolls else "cards")+"-"+str(page))
			var slot: Button=tools.frame.find_child("Slot_"+id,true,false)
			if not check(slot!=null,"Miniature for "+id): continue
			if dolls:
				await _turn(slot)
				check(not tools.album_enlarged and slot.doll!=null,"Turn on the shelf without opening "+id)
			await click_control(slot)
			await _settle()
			if not check(tools.album_enlarged and Book.INDEX[tools.album_page]==id,"Inspect "+id): continue
			if not dolls:
				var story: Label=tools.frame.find_child("Story",true,false)
				if not check(story!=null,"Card caption appears for "+id): return
				check(story.size.y<=60 and story.get_line_count()<=3,"Card caption fits for "+id)
				var card:=story.get_parent() as TextureRect
				var element: Label=card.get_node("ElementName")
				var symbol: TextureRect=card.get_node("ElementIcon")
				for label in [card.get_node("CardTitle"),element]:
					check(label.get_rect().get_center().x==card.size.x/2 and label.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER,"Centered card text for "+id)
				check(story.get_rect().end.y<=element.position.y and symbol.position.y>=story.get_rect().end.y,"Element below the caption for "+id)
				if element.text=="Metal":
					check(symbol.texture==Book.S.Paint.icon("silverBars"),"Metal is shown as ingots for "+id)
				if id=="mud_eagle": await shot("vulture-card")
				if id=="earth_hedgehog": await shot("hedgehog-card")
				if id=="metal_rat": await shot("metal-rat-card")
				if id not in Data.PetStats.GION: await shot(id+"-card")
			else:
				check(tools.frame.find_child("DisplayCase",true,false)!=null,"Display case for "+id)
				var toy=tools.frame.find_child("Turntable",true,false)
				if check(toy!=null and toy.doll!=null,"3D toy in display for "+id):
					var angle: float=toy.doll.rotation.y
					await _turn(toy)
					if id=="dark_sheep": await shot("turn-sheep")
					if id=="metal_rat": await shot("turn-rat")
					if id not in Data.PetStats.GION: await shot(id+"-doll")
					check(tools.album_enlarged and absf(toy.doll.rotation.y-angle)>.25,"Drag within inspection rotates "+id)
			press(tools.frame,"Back to shelf" if dolls else "Back to album")
			await _settle()
			check(not tools.album_enlarged,"Close detail for "+id)
		for n in page-1: await click_control(tools.frame.get_node("Previous"))
		check(tools.album_page==0 and not tools.album_enlarged,"Return to the Vale collection")
		tools.close()

func _turn(slot: Button) -> void:
	var at:=slot.get_global_rect().get_center()
	var mouse:=InputEventMouseButton.new()
	mouse.position=at
	mouse.global_position=at
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_LEFT
	root.push_input(mouse,true)
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(slot.size.x*.21,0.)
	motion.position=at+motion.relative
	motion.global_position=motion.position
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	mouse.pressed=false
	mouse.position=motion.position
	mouse.global_position=motion.position
	root.push_input(mouse,true)
	await process_frame
