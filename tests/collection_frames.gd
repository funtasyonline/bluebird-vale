extends "res://tests/playtest.gd"
## Exercise the two collections with a mix of owned and missing species.
const Book = preload("res://scripts/keepsakes.gd")
const EnemyStats = preload("res://scripts/enemy_stats.gd")
const Options = preload("res://scripts/options.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if DisplayServer.get_name()=="headless": root.size = Vector2i(800,600)
	test_dir = OS.get_temp_dir().path_join("vale-collections-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	Options.file_path = test_dir.path_join("preferences.cfg")
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion"
	p.spot = Areas.Gion.HOME
	p.life.cards = []
	var previous := 0
	var pictures: Dictionary={}
	for i in Book.INDEX.size():
		var id: String = Book.INDEX[i]
		var n: int = EnemyStats.TEMPLATES[id].template_id
		check(n>previous,"Unique ascending collection number for "+id)
		previous = n
		check(Book.STORIES.has(id) and not Book.STORIES[id].is_empty(),"Card story for "+id)
		if DisplayServer.get_name()!="headless":
			for kind in ["card:","doll:"]:
				var image:=Book.icon(kind+id).get_image()
				if not check(image!=null and image.get_used_rect().has_area(),"Inventory art for "+kind+id): continue
				var signature:=hash(image.get_data())
				check(not pictures.has(signature),"Unique inventory art for "+kind+id)
				pictures[signature]=true
		if i%3 != 1: p.life.cards.append(id)
		if i%3 != 2: p.dolls.append(id)
	check(Book.INDEX.size()==Data.PETS.size() and Data.PETS.has_all(Book.INDEX),"One number for every species")
	check(p.save_profile()==OK,"Save mixed collections")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	for dolls in [false,true]:
		await _collection(dolls,p.album("doll" if dolls else "card"))
	finish()

func _number(parent: Control, key: String, id: String) -> void:
	var label := parent.find_child(key,true,false) as Label
	if not check(label!=null and label.is_visible_in_tree(),"Visible "+key+" for "+id): return
	var code := "#%03d"%EnemyStats.TEMPLATES[id].template_id
	check(code in label.text,id+" uses "+code+" on "+key)
	check(root.get_visible_rect().encloses(label.get_global_rect()),"Number in view for "+id)

func _collection(dolls: bool, found: Array) -> void:
	var kind := "dolls" if dolls else "cards"
	game.hud._album(dolls)
	await _settle()
	var tools = game.hud.tools
	var first:=0
	var pages:=0
	while first<Book.INDEX.size():
		var end:=Book.next_page(first)
		if first:
			await click_control(tools.frame.get_node("Next"))
			await process_frame
		check(tools.album_page==first and not tools.album_enlarged,"Open "+kind+" page "+str(first))
		check(tools.frame.get_node("Previous").disabled==(first==0),"Previous page boundary")
		check(tools.frame.get_node("Next").disabled==(end==Book.INDEX.size()),"Next page boundary")
		await shot(kind+"-page-"+str(pages+1))
		for i in range(first,end):
			check(Book.page_start(i)==first,"Return to the right page for slot "+str(i))
			var id: String = Book.INDEX[i]
			var slot := tools.frame.find_child("Slot_"+id,true,false) as Button
			if not check(slot!=null and slot.is_visible_in_tree(),"Show "+id+" in "+kind): continue
			_number(slot,"CollectionNumber",id)
			if id not in found:
				if dolls:
					var doll := slot.get_node_or_null("Doll") as TextureRect
					check(doll!=null and doll.self_modulate==Color.BLACK,"Missing doll silhouette for "+id)
				else:
					var art := slot.find_children("*","TextureRect",true,false)
					check(art.any(func(t):return t.texture==Book.card_back()),"Card back for "+id)
			if i==0: await click_control(slot.get_node("CollectionNumber"))
			else: await click_control(slot)
			await process_frame
			if not check(tools.album_enlarged and tools.album_page==i,"Inspect "+id+" in "+kind): return
			_number(tools.frame,"DetailNumber",id)
			check(tools.frame.get_node("Previous").disabled==(i==0),"Previous detail boundary")
			check(tools.frame.get_node("Next").disabled==(i==Book.INDEX.size()-1),"Next detail boundary")
			if i==0 or i==(2 if dolls else 1): await shot(kind+("-owned" if id in found else "-missing"))
			await tap(KEY_ESCAPE)
			if not check(tools.current=="album" and not tools.album_enlarged,"Escape returns to "+kind): return
		first=end
		pages+=1
	for i in pages-1: await click_control(tools.frame.get_node("Previous"))
	check(tools.album_page==0,"Return to Gion in "+kind)
	await _move_and_reopen(tools,dolls)
	await click_control(tools.frame.get_node("Close"))
	check(tools.current.is_empty(),"Close "+kind)

func _move_and_reopen(tools, dolls: bool) -> void:
	var frame: Control = tools.frame
	check(not frame._has_point(Vector2(1,1)) and frame._has_point(frame.size*.5),"Only the painted frame catches clicks")
	var start := frame.position
	var handle := frame.find_child("DragHandle",true,false) as Control
	if not check(handle!=null and handle.is_visible_in_tree(),"A visible drag handle"): return
	var at := handle.get_global_rect().get_center()
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = at
	button.global_position = at
	button.pressed = true
	root.push_input(button,true)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(-18,12)
	motion.position = at+motion.relative
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	button.pressed = false
	button.position = motion.position
	button.global_position = motion.position
	root.push_input(button,true)
	await process_frame
	var moved := frame.position
	check(moved!=start and root.get_visible_rect().encloses(frame.get_global_rect()),"Move the collection within the viewport")
	tools.close()
	game.hud._album(dolls)
	await process_frame
	check(game.hud.tools.frame.position==moved,"Remember the collection position")
