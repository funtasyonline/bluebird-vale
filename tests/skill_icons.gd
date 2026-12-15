extends "res://tests/playtest.gd"
## Check all registered artwork, then exercise the actual buttons and shortcuts.
const Icons = preload("res://scripts/skill_icons.gd")
const SPELLS = {"blizzard":"Blizzard","fireball":"Fireball"}

func _check_registry() -> void:
	var designs := {}
	check(Icons.RECIPES.size() == Data.Skills.all().size(),"Icon registry matches the class catalog")
	for id: String in Data.Skills.all():
		var texture := Icons.texture(id)
		if not check(texture != null and texture == Icons.texture(id),id+" has a cached emblem"): continue
		if DisplayServer.get_name() == "headless": continue
		var image := texture.get_image()
		if not check(image != null and not image.is_empty(),id + " has artwork"): continue
		check(image.has_mipmaps(),id + " uses a mip chain")
		image.clear_mipmaps()
		image.resize(32,32,Image.INTERPOLATE_LANCZOS)
		var digest := hash(image.get_data())
		check(not designs.has(digest),id+" differs from "+str(designs.get(digest,"other icons")))
		designs[digest] = id
		var edge := image.get_size() - Vector2i.ONE
		for corner in [Vector2i.ZERO,Vector2i(edge.x,0),Vector2i(0,edge.y),edge]:
			check(image.get_pixelv(corner).a < .05,id + " leaves the button visible at " + str(corner))
		var bounds := image.get_used_rect()
		check(bounds.has_area() and bounds.has_point(image.get_size()/2),id + " has a visible central motif")

func _button(parent: Node, title: String) -> Button:
	for b in parent.find_children("*","Button",true,false):
		if b.text == title: return b
	check(false,"Missing button " + title)
	return null

func _icon(parent: Node, id: String, minimum := 0) -> TextureRect:
	for t in parent.find_children("*","TextureRect",true,false):
		if t.texture and t.texture == Icons.texture(id) and t.size.x >= minimum:
			return t
	return null

func _art(parent: Node, id: String, where: String, minimum := 20) -> TextureRect:
	var art := _icon(parent,id,minimum)
	if not check(art != null and art.is_visible_in_tree(),where + " shows " + id): return null
	check(art.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and art.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		where + " downscales cleanly and passes clicks to the button")
	return art

func _book() -> void:
	await tap(KEY_X,true)
	var book: Control = game.hud.panels.skill_book
	for id in SPELLS:
		await click_control(_button(book,"›"))
		var row := _button(book,SPELLS[id])
		var icon := _art(row,id,"Class skill row")
		check(row.tooltip_text == Data.Skills.get_skill(id).description,"Keep the row description")
		await click_control(icon if icon else row)
		_art(book,id,"Selected spell card",60)
		await shot("book-"+id)
	await click_control(_button(book,"Flame Hail"))
	check(_icon(book,"fireball",60) == null,"Switching spells replaces the selected artwork")
	await click_control(_button(book,"Diviner"))
	var prayer := _button(book,"Prayer")
	_art(prayer,"prayer","Field spell row")
	await click_control(prayer)
	_art(book,"prayer","Field spell card",60)
	await shot("book-prayer")
	await tap(KEY_ESCAPE)

func _shortcuts() -> void:
	var bar = game.hud.bar
	var slot := 0
	for id in ["blizzard","fireball","whirlpool"]:
		await click_control(bar.slots[slot])
		await click_control(_button(bar.picker,"Class skills"))
		await click_control(_button(bar.picker,"›"))
		var row := Data.Skills.get_skill(id)
		var button := _button(bar.picker,bar._name("cast:"+id))
		if slot == 1: await shot("picker-icons")
		var icon := _art(button,id,"Shortcut picker")
		await click_control(icon if icon else button)
		var key: Button = bar.slots[slot]
		var tile := _art(key,id,"Field shortcut",30)
		check(tile != null and Rect2(Vector2.ZERO,key.size).encloses(tile.get_rect()),"Art fits the slot")
		for state in ["normal","hover","pressed"]:
			check(key.get_theme_stylebox(state)==Icons.button_face(row,state),id+" has a "+state+" face")
		check(bar.slots[slot].tooltip_text.contains(row.description),"Slot describes " + id)
		slot += 1
	check(_resume().bindings[0].slice(0,3) == ["cast:blizzard","cast:fireball","cast:whirlpool"],"Icon choices persist by skill ID")

func _full_bar_and_signs(p: Data) -> void:
	var bar = game.hud.bar
	var slot := 3
	for id in ["spiritual_blade","silence","avalanche","flame_hail","prayer"]:
		bar.assign("cast:"+id,slot)
		slot += 1
	check(_resume().bindings[0] == p.bindings[0] and "" not in p.bindings[0],"All eight shortcuts survive reload")
	for i in 7:
		var key: Button = bar.slots[i]
		var gap: float = bar.slots[i+1].position.x - key.get_rect().end.x
		check(gap >= 0 and gap <= 1,"Consecutive buttons have a hairline gap")
	await shot("full-hotbar")
	p.area = "gion"
	p.spot = Areas.HOME.gion
	check(Data.Quests.accept(p,"orchard"),"Start Mika's hunt")
	for i in Data.Quests.JOBS.orchard.total:
		var fight := Combat.new(p,"wood_rat")
		fight.rng.seed = 17
		fight.enemy_hp = 1
		check(fight.resolve("attack","guard"),"Complete the hunt")
	game.enter_world(p)
	await _settle()
	var mark: Control = game.world.quest_marks.host
	check(mark.is_visible_in_tree() and mark.state == "?","Ready to report to Mika")
	check(game.world.quest_marks.stein.state == "!","Stein still offers an errand")
	await shot("gion-quest-signs")
	await floor_click(mark.get_global_rect().get_center())
	await until_still()
	await until_revealed()
	if check(game.modal != null,"Clicking the question mark walks to Mika"):
		check(press(game.modal,"Collect reward"),"Click through the marker to turn in")
		await _settle()
		check(mark.state == "!","The next offer replaces the question mark")
		game.close_modal()
	p.area = "village"
	p.spot = Areas.HOME.village
	game.enter_world(p)
	await process_frame

func _battle() -> void:
	game.encounter_size = 4
	await game.start_battle("fox")
	var arena = game.arena
	arena.use_clock(func(): return 0.)
	_art(arena.quick.slots[0],"blizzard","Battle shortcut",30)
	_art(arena.quick.slots[1],"fireball","Battle shortcut",30)
	await tap(KEY_1)
	check(arena.pending == "cast:blizzard","The numbered shortcut keeps its spell")
	await tap(KEY_ESCAPE)
	await tap(KEY_F6)
	var menu: Panel = arena.command_menu
	for id in SPELLS:
		var row := _button(menu,SPELLS[id])
		var icon := _art(row,id,"Battle spell row")
		row.grab_focus()
		await process_frame
		_art(menu,id,"Focused spell preview",60)
		check(row.accessibility_description.contains("%d MP" % Data.Skills.get_skill(id).mp),"Keep the battle cost")
		await shot("menu-"+id)
		if id == "fireball":
			await click_control(icon if icon else row)
			check(arena.pending == "cast:fireball","Clicking the artwork starts row targeting")
			await tap(KEY_ESCAPE)
			await tap(KEY_F6)
		var ordinary := _button(menu,"Whirlpool")
		ordinary.grab_focus()
		await process_frame
		check(_icon(menu,id,60) == null,"Focusing another spell clears the preview")

func _sheet() -> void:
	if shots == "" or DisplayServer.get_name() == "headless": return
	var view := CanvasLayer.new()
	view.layer = 40
	root.add_child(view)
	var frame := Icons.S.plate(view,Rect2(Vector2.ZERO,root.get_visible_rect().size),"indigo")
	var origin: Vector2 = (frame.size-Vector2(774,490))*.5
	Icons.S.label(frame,Rect2(origin,Vector2(774,40)),"FUNTASY ONLINE     •     Class skills",22,Icons.S.GOLD,true,true)
	var i := 0
	for id in Data.Skills.all():
		var button := Button.new()
		Icons.S.place(frame,button,Rect2(origin+Vector2((i%18)*43,54+floori(i/18.0)*43),Vector2(42,42)))
		Icons.mount(button,Data.Skills.get_skill(id))
		Icons.place(button,Rect2(3,3,36,36),id)
		i += 1
	await shot("skill-tiles")
	view.free()

func run() -> void:
	_check_registry()
	test_dir = OS.get_temp_dir().path_join("funtasy-icons-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Could not create a temporary save directory.")
		quit(1)
		return
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	var p := Data.new()
	p.job = "Diviner"
	p.specialization = "Mage"
	p.level = 40
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.equipment = p.starter_equipment()
	p.hatched_species = "slime"
	p.egg_roll = "slime"
	p.recruit("slime")
	p.area = "village"
	p.spot = Areas.HOME.village
	p.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	await _sheet()
	await _book()
	await _shortcuts()
	await _full_bar_and_signs(p)
	await _battle()
	finish()
