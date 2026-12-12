extends Node2D

signal encounter(species: String)
signal arrived_at_fountain
signal location_changed(meadow: bool)
signal invalid_ground
signal portal
const Data = preload("res://scripts/profile.gd")
const Actor = preload("res://scripts/actor.gd")
const CELL = 12
const SPEED = 188.0
const BASEMENT = [Vector2(12, 28), Vector2(260, 297), Vector2(325, 307), Vector2(516, 254), Vector2(557, 270), Vector2(670, 254), Vector2(693, 226), Vector2(799, 227), Vector2(850, 251), Vector2(968, 261), Vector2(1008, 313), Vector2(1156, 326), Vector2(1291, 435), Vector2(1345, 478), Vector2(1520, 451), Vector2(1520, 543), Vector2(1332, 547), Vector2(1330, 693), Vector2(1118, 899), Vector2(956, 952), Vector2(520, 952), Vector2(338, 902), Vector2(68, 641), Vector2(68, 506), Vector2(164, 419), Vector2(197, 360), Vector2(174, 303), Vector2(11, 143)]
const VILLAGE = [Vector2(172, 590), Vector2(432, 556), Vector2(540, 490), Vector2(670, 437), Vector2(675, 345), Vector2(741, 333), Vector2(814, 379), Vector2(972, 359), Vector2(1113, 332), Vector2(1250, 346), Vector2(1400, 270), Vector2(1510, 232), Vector2(1510, 976), Vector2(404, 976), Vector2(382, 862), Vector2(280, 776), Vector2(248, 659)]
const STORES = Vector2(615, 558)
const WILD = {"fox": Vector2(1032, 559), "hare": Vector2(1224, 669)}
var nav := AStarGrid2D.new()
var hero := Actor.new()
var ally := Actor.new()
var camera := Camera2D.new()
var depth := Node2D.new()
var path := PackedVector2Array()
var trail := PackedVector2Array()
var last_trail := Vector2.ZERO
var arrival := ""
var marker := Vector2(-100, -100)
var blocked := false
var roaming := 0.0
var in_meadow := false
var last_species := ""
var profile: Data
var wild_actors := {}
var poly: PackedVector2Array
var keeper := Actor.new()
var door: Vector2
var door_landing: Vector2
var keeper_at: Vector2
var keeper_landing: Vector2

func tag(unit: Node2D, title: String) -> void:
	var label := preload("res://scripts/skin.gd").label(unit, Rect2(-80, 1, 160, 19), title, 12, Color("#ffed9d"), true)
	label.z_index = 2

func _ready() -> void:
	var ground := Sprite2D.new()
	var outdoors := profile.area == "village"
	poly = PackedVector2Array(VILLAGE if outdoors else BASEMENT)
	door = Vector2(140, 509) if outdoors else Vector2(383, 208)
	door_landing = Vector2(210, 602) if outdoors else Vector2(385, 306)
	keeper_at = Vector2(550, 603) if outdoors else Vector2(419, 351)
	keeper_landing = keeper_at + Vector2(38, 27)
	ground.texture = preload("res://assets/village.webp") if outdoors else preload("res://assets/basement.webp")
	ground.centered = false
	add_child(ground)
	ground.z_index = -2
	add_child(depth)
	depth.y_sort_enabled = true
	var stores := Sprite2D.new()
	stores.texture = preload("res://assets/stores.png")
	stores.centered = false
	stores.position = STORES
	stores.offset = Vector2(-66, -115)
	depth.add_child(stores)
	depth.add_child(keeper)
	keeper.setup("dwarf", 79, 2)
	keeper.position = keeper_at
	tag(keeper, "Village Keeper")
	depth.add_child(hero)
	hero.setup(profile.race.to_lower(), 97 if profile.race != "Dwarf" else 84, profile.dye, profile)
	tag(hero, profile.hero_name)
	depth.add_child(ally)
	refresh_pet()
	for species in WILD:
		var animal := Actor.new()
		depth.add_child(animal)
		animal.setup(species, 61 if species == "fox" else 57)
		animal.position = WILD[species]
		animal.phase = animal.position.x
		wild_actors[species] = animal
	setup_grid()
	hero.position = profile.spot if walkable(profile.spot) else (Vector2(480, 650) if outdoors else Data.START)
	profile.spot = hero.position
	ally.position = hero.position + Vector2(-16, 4)
	last_trail = hero.position
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1536
	camera.limit_bottom = 1024
	camera.position = hero.position
	add_child(camera)
	camera.make_current()
	roaming = randf_range(140, 220)

func refresh_pet() -> void:
	ally.visible = not profile.pet.is_empty()
	if ally.visible:
		ally.setup(profile.pet, 49)

func setup_grid() -> void:
	nav.region = Rect2i(0, 0, 128, 86)
	nav.cell_size = Vector2(CELL, CELL)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(nav.region.size.y):
		for x in range(nav.region.size.x):
			var id := Vector2i(x, y)
			nav.set_point_solid(id, not walkable(Vector2(id) * CELL))

func walkable(point: Vector2) -> bool:
	var offset := (point - STORES) / Vector2(68, 30)
	return offset.length_squared() > 1 and point.distance_to(keeper_at) > 18 and Geometry2D.is_point_in_polygon(point, poly)

func cell(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).round())

func clear_segment(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / 5))
	for i in range(1, steps + 1):
		if not walkable(a.lerp(b, float(i) / steps)):
			return false
	return true

func corners(result: PackedVector2Array) -> PackedVector2Array:
	var route := PackedVector2Array()
	var anchor := hero.position
	var i := 0
	while i < result.size():
		var next := i
		while next + 1 < result.size() and clear_segment(anchor, result[next + 1]):
			next += 1
		anchor = result[next]
		route.append(anchor)
		i = next + 1
	return route

func navigate(point: Vector2, intent: String = "") -> bool:
	if blocked:
		return false
	var to := cell(point)
	if not nav.region.has_point(to) or nav.is_point_solid(to):
		invalid_ground.emit()
		return false
	var result := nav.get_point_path(cell(hero.position), to)
	if result.is_empty():
		return false
	path = corners(result)
	if path.size() > 1 and hero.position.distance_to(path[0]) < 5:
		path.remove_at(0)
	marker = path[-1]
	arrival = intent
	queue_redraw()
	return true

func _unhandled_input(event: InputEvent) -> void:
	if blocked or not visible or not (event is InputEventMouseButton and event.pressed):
		return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		if not Rect2(keeper_at - Vector2(30, 82), Vector2(60, 88)).has_point(point):
			return
	elif event.button_index != MOUSE_BUTTON_LEFT:
		return
	click_world(point)
	get_viewport().set_input_as_handled()

func click_world(point: Vector2) -> void:
	if Rect2(door - Vector2(47, 47), Vector2(94, 96)).has_point(point):
		navigate(door_landing, "door")
		return
	if Rect2(keeper_at - Vector2(30, 82), Vector2(60, 88)).has_point(point):
		navigate(keeper_landing, "spring")
		return
	for key in WILD:
		var pos: Vector2 = WILD[key]
		if Rect2(pos - Vector2(35, 60), Vector2(70, 72)).has_point(point):
			navigate(pos - Vector2(36, 0), key)
			return
	navigate(point)

func freeze(value: bool) -> void:
	blocked = value
	if value:
		path.clear()
		arrival = ""
		hero.walk = false
		ally.walk = false
		queue_redraw()

func _physics_process(delta: float) -> void:
	if blocked:
		return
	hero.walk = not path.is_empty()
	if path.is_empty():
		camera.position = camera.position.lerp(hero.position, clampf(delta * 7, 0, 1))
		ally.walk = false
		return
	var previous := hero.position
	var step := SPEED * delta
	while step > 0.0 and not path.is_empty():
		var target := path[0]
		var projected := target - hero.position
		var dist := (projected / Vector2(1, 0.64)).length()
		hero.position = target if dist <= step else hero.position + projected * step / dist
		step -= dist
		if hero.position == target:
			path.remove_at(0)
	hero.step_direction(hero.position - previous)
	camera.position = camera.position.lerp(hero.position, clampf(delta * 7.0, 0, 1))
	profile.spot = hero.position
	if hero.position.distance_to(last_trail) >= 5:
		trail.append(last_trail)
		last_trail = hero.position
	if trail.size() > 7:
		var hop := trail[0]
		trail.remove_at(0)
		ally.step_direction(hop - ally.position)
		ally.position = hop
		ally.walk = true
	var meadow := hero.position.x > 895
	if in_meadow != meadow:
		in_meadow = meadow
		location_changed.emit(meadow)
	if meadow and arrival.is_empty():
		roaming -= hero.position.distance_to(previous)
		if roaming <= 0:
			start_encounter("fox" if last_species != "fox" else "hare")
			return
	if path.is_empty():
		var intent := arrival
		arrival = ""
		queue_redraw()
		if intent == "door":
			portal.emit()
		elif intent == "spring":
			arrived_at_fountain.emit()
		elif WILD.has(intent):
			start_encounter(intent)

func start_encounter(species: String) -> void:
	last_species = species
	roaming = randf_range(155, 250)
	freeze(true)
	encounter.emit(species)

func _draw() -> void:
	if path.is_empty():
		return
	draw_set_transform(marker, 0, Vector2(1, 0.48))
	draw_arc(Vector2.ZERO, 13, 0, TAU, 40, Color("#fff3ac"), 2.7, true)
	draw_circle(Vector2.ZERO, 3, Color("#fff3ac"))
