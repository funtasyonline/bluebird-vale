extends Node2D

signal encounter(species: String)
signal arrived_at_fountain
signal location_changed(meadow: bool)
signal invalid_ground
const Data = preload("res://scripts/profile.gd")
const Actor = preload("res://scripts/actor.gd")
const CELL = 12
const SPEED = 188.0
const FOUNTAIN = Vector2(582,534)
const BRINK = [Vector2(173,480),Vector2(361,476),Vector2(377,444),Vector2(458,420),Vector2(548,372),Vector2(637,375),Vector2(757,410),Vector2(820,408),Vector2(1032,356),Vector2(1086,297),Vector2(1114,212),Vector2(1174,244),Vector2(1232,288),Vector2(1507,311),Vector2(1507,806),Vector2(1383,800),Vector2(1287,908),Vector2(1087,915),Vector2(890,875),Vector2(807,808),Vector2(708,775),Vector2(641,834),Vector2(525,873),Vector2(488,933),Vector2(371,874),Vector2(252,827),Vector2(224,806),Vector2(362,747),Vector2(359,679),Vector2(293,680),Vector2(297,586)]
const WILD = {"fox":Vector2(1032,559),"hare":Vector2(1315,689)}
var nav := AStarGrid2D.new()
var hero := Actor.new()
var ally := Actor.new()
var camera := Camera2D.new()
var depth := Node2D.new()
var path := PackedVector2Array()
var trail := PackedVector2Array()
var last_trail := Vector2.ZERO
var arrival := ""
var marker := Vector2(-100,-100)
var blocked := false
var roaming := 0.0
var in_meadow := false
var last_species := ""
var profile: Data
var wild_actors := {}
var poly := PackedVector2Array(BRINK)

func _ready() -> void:
	var ground := Sprite2D.new()
	ground.texture = preload("res://assets/bluebird.webp")
	ground.centered = false
	add_child(ground)
	ground.z_index = -2
	add_child(depth)
	depth.y_sort_enabled = true
	var fountain := Sprite2D.new()
	fountain.texture = preload("res://assets/fountain.png")
	fountain.centered = false
	fountain.position = Vector2(505,561)
	fountain.offset = Vector2(0,-122)
	depth.add_child(fountain)
	depth.add_child(hero)
	hero.setup(profile.race.to_lower(),72 if profile.race != "Dwarf" else 61,profile.dye)
	depth.add_child(ally)
	refresh_pet()
	for species in WILD:
		var animal := Actor.new()
		animal.setup(species,53 if species == "fox" else 48)
		animal.position = WILD[species]
		animal.phase = animal.position.x
		depth.add_child(animal)
		wild_actors[species] = animal
	setup_grid()
	hero.position = profile.spot if walkable(profile.spot) else Data.START
	ally.position = hero.position + Vector2(-16,4)
	last_trail = hero.position
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1536
	camera.limit_bottom = 1024
	camera.position = hero.position
	add_child(camera)
	camera.make_current()
	roaming = randf_range(140,220)

func refresh_pet() -> void:
	ally.visible = not profile.pet.is_empty()
	if ally.visible:
		ally.setup(profile.pet,43)

func setup_grid() -> void:
	nav.region = Rect2i(0,0,128,86)
	nav.cell_size = Vector2(CELL,CELL)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(nav.region.size.y):
		for x in range(nav.region.size.x):
			var id := Vector2i(x,y)
			nav.set_point_solid(id,not walkable(Vector2(id)*CELL))

func walkable(point: Vector2) -> bool:
	var offset := (point - FOUNTAIN) / Vector2(96,47)
	return offset.length_squared() > 1 and Geometry2D.is_point_in_polygon(point,poly)

func cell(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).round())

func navigate(point: Vector2, intent: String = "") -> bool:
	if blocked:
		return false
	var to := cell(point)
	if not nav.region.has_point(to) or nav.is_point_solid(to):
		invalid_ground.emit()
		return false
	var result := nav.get_point_path(cell(hero.position),to)
	if result.is_empty():
		return false
	path = result
	if path.size() > 1 and hero.position.distance_to(path[0]) < 5:
		path.remove_at(0)
	marker = path[-1]
	arrival = intent
	queue_redraw()
	return true

func _unhandled_input(event: InputEvent) -> void:
	if blocked or not visible or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	click_world(get_global_transform_with_canvas().affine_inverse() * event.position)
	get_viewport().set_input_as_handled()

func click_world(point: Vector2) -> void:
	if Rect2(502,439,166,130).has_point(point):
		navigate(Vector2(588,600),"spring")
		return
	for key in WILD:
		var pos: Vector2 = WILD[key]
		if Rect2(pos-Vector2(35,60),Vector2(70,72)).has_point(point):
			navigate(pos - Vector2(36,0),key)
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
		ally.walk = false
		return
	var previous := hero.position
	var step := SPEED * delta
	while step > 0.0 and not path.is_empty():
		var target := path[0]
		var dist := hero.position.distance_to(target)
		hero.position = hero.position.move_toward(target,step)
		step -= dist
		if hero.position == target:
			path.remove_at(0)
	hero.step_direction(hero.position-previous)
	camera.position = camera.position.lerp(hero.position, clampf(delta * 7.0,0,1))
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
		if intent == "spring":
			arrived_at_fountain.emit()
		elif WILD.has(intent):
			start_encounter(intent)

func start_encounter(species: String) -> void:
	last_species = species
	roaming = randf_range(155,250)
	freeze(true)
	encounter.emit(species)

func _draw() -> void:
	if path.is_empty():
		return
	draw_set_transform(marker,0,Vector2(1,0.48))
	draw_arc(Vector2.ZERO,13,0,TAU,40,Color("#fff3ac"),2.7,true)
	draw_circle(Vector2.ZERO,3,Color("#fff3ac"))

