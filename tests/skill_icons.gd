extends "res://tests/playtest.gd"
## Check all registered artwork, then exercise the actual buttons and shortcuts.
const Icons = preload("res://scripts/skill_icons.gd")
const SPELLS = {"blizzard":"Blizzard","fireball":"Fireball"}

func _check_registry() -> void:
	for id: String in Icons.ICONS:
		check(not Data.Skills.get_skill(id).is_empty(), id + " belongs to a class skill")
		if DisplayServer.get_name() == "headless": continue
		var image: Image = Icons.ICONS[id].get_image()
		if not check(image != null and not image.is_empty(),id + " has artwork"): continue
		check(image.has_mipmaps(),id + " uses an imported mip chain")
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
		if t.texture and t.texture.resource_path == "res://assets/skills/%s.png" % id and t.size.x >= minimum:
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
	check(_icon(book,"fireball",60) == null,"An ordinary spell clears the selected artwork")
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
		var button := _button(bar.picker,"%s · %d MP" % [row.name,row.mp])
		if slot == 1: await shot("picker-icons")
		if id in SPELLS:
			var icon := _art(button,id,"Shortcut picker")
			await click_control(icon if icon else button)
			_art(bar.slots[slot],id,"Field shortcut",30)
		else:
			check(button.get_child_count() == 0,"Ordinary picker row keeps its text layout")
			await click_control(button)
			var fallback: TextureRect = bar.slots[slot].get_child(0)
			check(fallback.texture == preload("res://scripts/town_icons.gd").icon("magic"),"Other spells retain the shared wand icon")
		check(bar.slots[slot].tooltip_text.contains(row.description),"Slot describes " + id)
		slot += 1
	check(_resume().bindings[0].slice(0,3) == ["cast:blizzard","cast:fireball","cast:whirlpool"],"Icon choices persist by skill ID")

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
	await _book()
	await _shortcuts()
	await _battle()
	finish()
