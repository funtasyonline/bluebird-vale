extends "res://tests/playtest.gd"
## godot --resolution 1600x900 --fixed-fps 60 --script res://tests/cast.gd -- --shots=path
## The standing lineup uses one physical scale. Each row of the walking
## sheets is enlarged separately to inspect the silhouette at all headings.
const Actor = preload("res://scripts/actor.gd")
const S = preload("res://scripts/skin.gd")
const MARKET := Vector2(1344,526)
const HEADINGS := ["S","SE","E","NE","N","NW","W","SW"]

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create the cast screenshot directory")
		quit(1)
		return
	test_dir = OS.get_temp_dir().path_join("funtasy-cast-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create an isolated traveler directory")
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	seed(1649)
	var rowan := _traveler()
	if rowan:
		await _lineup(rowan)
		await _walk_sheet(rowan)
		await _equipment_sheet()
		await _market(rowan)
	finish()

func _equipment_sheet() -> void:
	var studio := _studio()
	var actors: Array[Actor] = []
	var width := studio.size.x / 4.0
	var height := minf(width * .98, studio.size.y * .70)
	for i in 4:
		var p := Data.new()
		p.dye = 1
		p.job = ["Diviner", "Diviner", "Soldier", "Journeyman"][i]
		if i != 0: p.equipment = {"weapon":"weapon"}
		var x := width * (i+.5)
		var title := p.item_name("weapon") if i != 0 else "Unequipped"
		S.label(studio, Rect2(i*width,studio.size.y*.13,width,30),title,16,S.INK,true)
		var actor := _actor(studio,"human",Vector2(x,(studio.size.y+height)*.5+15),height,p)
		_enlarge_portrait(actor,2)
		_pose(actor,1 if i<2 else 7)
		actors.append(actor)
	await _capture("08-grips",actors)
	studio.free()

func _enlarge_portrait(actor: Actor, factor: int) -> void:
	actor.portrait.size *= factor
	for sprite in [actor.art,actor.shadow]:
		sprite.offset *= factor
		sprite.scale /= factor

func _traveler() -> Data:
	var p := Data.new()
	p.local_profile = "Cast inspection"
	p.hero_name = "Rowan"
	p.race = "Human"
	p.job = "Diviner"
	p.look = 0
	p.feminine = false
	p.dye = 1
	p.starter_pool = ["fire_beetle"]
	if not check(p.accept_quest(),"Begin the traveler quest"): return null
	p.area = "dungeon"
	for chest in Data.CHESTS:
		if not check(p.claim(chest),"Collect " + chest): return null
	if not check(p.hatch() and p.equip("weapon"),"Hatch Fire Beetle and equip the staff"): return null
	for item in ["armour","gloves","boots","hat","necklace","book","ring"]:
		if not check(p.equip(item),"Equip " + item): return null
	p.area = "town"
	if not check(p.report(),"Unlock Bluebird Village"): return null
	p.area = "village"
	p.spot = MARKET
	p.minutes = 8*60+6
	p.preferences.objective = false
	p.rest()
	var loaded := Data.new()
	loaded.local_profile = p.local_profile
	if not check(p.save_profile() == OK and loaded.load_profile(0),"Reload the isolated traveler"): return null
	check(loaded.equipment.has("weapon") and loaded.item_name("weapon") == "Willow Staff","Diviner wields the staff")
	return loaded

func _studio() -> ColorRect:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#d8d5ce")
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return backdrop

func _actor(parent: Node, id: String, at: Vector2, height: float, p: Data = null) -> Actor:
	var actor := Actor.new()
	parent.add_child(actor)
	actor.position = at
	if id == "human": actor.setup(id,height,p.dye,p)
	else: actor.setup(id,height)
	check(actor.model == id and actor.figure != null and actor.portrait.transparent_bg,"Build the " + id + " portrait")
	return actor

func _pose(actor: Actor, heading: int, stride := -1.0) -> void:
	# Freeze only the inspection actors, using the game's normal walk poses.
	actor.set_process(false)
	actor.facing = heading
	actor.walk = stride >= 0.0
	actor._walk_progress = float(actor.walk)
	actor._stride = maxf(stride,0.0)
	actor._pose()

func _capture(label: String, actors: Array[Actor], measure := false) -> void:
	await process_frame
	if DisplayServer.get_name() == "headless": return
	if shots.is_empty(): await RenderingServer.frame_post_draw
	else: await shot(label)
	var nearest := 9999
	for actor in actors:
		var image := actor.portrait.get_texture().get_image()
		var pose := "%s %s %s" % [label,actor.model,HEADINGS[actor.facing]]
		if not check(image != null and not image.is_empty(),pose + " has a render target"): continue
		var bounds := image.get_used_rect()
		if not check(bounds.has_area(),pose + " has visible pixels"): continue
		var inset := bounds.position.min(image.get_size() - bounds.end)
		var margin := mini(inset.x,inset.y)
		nearest = mini(nearest,margin)
		check(margin > 0,"%s touches the portrait edge at %s of %s" % [pose,bounds,image.get_size()])
		if measure:
			var stretch := Vector2(root.size) / root.get_visible_rect().size
			var pixels := Vector2(bounds.size) * actor.art.get_global_transform_with_canvas().get_scale() * stretch
			print("%s   screen %s px   portrait %s of %s" % [pose,pixels.round(),bounds,image.get_size()])
	print("%s   smallest portrait margin %d px" % [label,nearest])

func _lineup(p: Data) -> void:
	var studio := _studio()
	var size := studio.size
	var height := minf(size.x * 0.28,size.y * 0.52)
	var factor := height / Actor.field_height("human")
	var actors: Array[Actor] = []
	for i in 4:
		var id: String = ["wood_rat","human","fire_beetle","water_spider"][i]
		var foot := Vector2(size.x * (i+0.5)/4.0, size.y * 0.5 + height * 0.44)
		var actor := _actor(studio,id,foot,Actor.field_height(id) * factor,p)
		actors.append(actor)
		_pose(actor,0)
	await _capture("01-cast-front",actors,true)
	for actor in actors: _pose(actor,1)
	await _capture("02-cast-three-quarter",actors,true)
	studio.free()

func _walk_sheet(p: Data) -> void:
	var studio := _studio()
	var cell := (studio.size - Vector2(0,28)) / Vector2(8,4)
	var actors: Array[Actor] = []
	for direction in 8:
		var x := cell.x * (direction+0.5)
		S.label(studio,Rect2(x-cell.x*0.5,3,cell.x,24),HEADINGS[direction],13,S.INK,true)
		for row in 4:
			var id: String = ["human","fire_beetle","wood_rat","water_spider"][row]
			var height := minf(cell.y * 0.72,cell.x * [0.92,0.48,0.72,0.54][row])
			var actor := _actor(studio,id,Vector2(x,28+cell.y*(row+0.79)),height,p)
			actors.append(actor)
			_pose(actor,direction,PI * 0.5)
	await _capture("03-walk-a",actors)
	for actor in actors: _pose(actor,actor.facing,PI * 1.5)
	await _capture("04-walk-b",actors)
	studio.free()

func _market(p: Data) -> void:
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.enter_world(p)
	var w = game.world
	check(w.area.id == "village" and w.hero.position == MARKET,"Stand on the market path")
	w.hero.facing = 1
	check(p.pet_species(p.active_pet("combat")) == "fire_beetle","Fire Beetle holds the Combat assignment")
	# All three pet models exist only for this photograph.
	var wood_rat := _actor(w.depth,"wood_rat",MARKET+Vector2(-37,14),Actor.field_height("wood_rat"))
	var fire_beetle := _actor(w.depth,"fire_beetle",MARKET+Vector2(51,3),Actor.field_height("fire_beetle"))
	var water_spider := _actor(w.depth,"water_spider",MARKET+Vector2(70,30),Actor.field_height("water_spider"))
	water_spider.facing = 0
	var actors: Array[Actor] = [wood_rat,w.hero,fire_beetle,water_spider]
	for actor in actors: check(w.walkable(actor.position),"Clear ground for " + actor.model)
	await _settle()
	check(game.hud.visible and w.signs.hero.visible,"Market HUD and traveler name visible")
	await _capture("05-market",actors,true)
	await tap(KEY_F2)
	check(not game.hud.visible and not w.signs.hero.visible,"Real F2 hides the interface and labels")
	await _capture("06-market-clean",actors)
	await _market_detail(actors)
	for model in [wood_rat,fire_beetle,water_spider]: model.free()
	await tap(KEY_F2)
	check(game.hud.visible and p.roster == [p.pet] and p.pet_species(p.pet) == "fire_beetle","Restore HUD and keep the original party")

func _market_detail(actors: Array[Actor]) -> void:
	var w = game.world
	var camera: Camera2D = w.camera
	var original_zoom := camera.zoom
	var positions: Array[Vector2] = []
	for actor in actors: positions.append(actor.position)
	w.freeze(true)
	# The southern lane has open paving between the pine and wildflowers.
	var point := Vector2(1709,1420)
	w.relocate(point)
	var offsets := [Vector2(-43,11),Vector2.ZERO,Vector2(55,1),Vector2(83,24)]
	for i in actors.size():
		var actor := actors[i]
		actor.position = point + offsets[i]
		check(w.walkable(actor.position),"Detail path clears " + actor.model)
		# Catch the pets looking up during their normal idle cycle. Increase
		# the render resolution without changing the actor's physical size.
		actor._age = 1.62 if actor.model in ["wood_rat","fire_beetle"] else 0.0
		_enlarge_portrait(actor,3)
		_pose(actor,actor.facing)
		if actor.model == "water_spider": actor.figure.rotation.y = -PI / 16.0
	# A standing Rowan is about 80 world pixels tall in a 143-pixel field.
	camera.position = point + Vector2(20,-13)
	camera.zoom = Vector2.ONE * root.get_visible_rect().size.y / 143.0
	camera.force_update_scroll()
	await _capture("07-market-detail",actors,true)
	camera.zoom = original_zoom
	w.relocate(MARKET)
	for i in actors.size():
		actors[i].position = positions[i]
		actors[i]._resize_portrait()
		actors[i].set_process(true)
	w.freeze(false)
