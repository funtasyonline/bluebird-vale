extends "res://tests/playtest.gd"

const ROOMS = ["north_cottage", "south_cottage", "west_inn", "east_inn",
	"bridge_cottage", "pottery", "pond_cottage"]

func _walk_through(key: String, destination: String) -> bool:
	var area = game.world.area
	if not check(key in area.thresholds and area.points[key].kind == "door", "Walk-in door " + key): return false
	# Ground movement has no pending interaction to trigger on arrival.
	var steps: Vector2 = area.thresholds[key].get_center()
	if not check(game.world.navigate(steps + Vector2(15,-6)), "Walk to " + key): return false
	await until_still()
	await _settle()
	return check(game.profile.area == destination, "Walk through %s to %s" % [key, destination])

func _pass_door(key: String) -> void:
	var steps: Rect2 = game.world.area.thresholds[key]
	var across := Vector2(steps.size.x * 0.5 + 18, 0)
	var start := steps.get_center() - across
	var end := steps.get_center() + across
	game.world.relocate(start)
	check(game.world.clear_segment(start, end) and game.world.navigate(end), "Walk across " + key)
	await until_still()
	check(game.profile.area == "village" and game.profile.spot.is_equal_approx(end), "Walk past " + key)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("village-rooms-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name = "Juniper"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "village"
	p.spot = Areas.HOME.village
	p.recruit("earth_slime")
	p.rest()
	game.enter_world(p)
	await _settle()

	var village = game.world.area
	for key in ROOMS:
		check(Areas.route_to("village", key) == key, "Follow a leader inside " + key)
		check(Areas.route_to(key, "village") == Areas.Rooms.DOOR, "Follow a leader outside " + key)
		if not await _walk_through(key, key): break
		check(_resume().area == key, "Reload inside " + key)
		check(Areas.objective(p) == Areas.Rooms.DOOR, "Directions lead outside " + key)
		if not await _walk_through(Areas.Rooms.DOOR, "village"): break
		var landing: Vector2 = village.points[key].landing
		check(p.spot.is_equal_approx(landing) and village.walkable(landing)
			and not village.thresholds[key].has_point(landing), "Return clear of the steps at " + key)

	if p.area == "village" and check("hall" in village.thresholds, "Town Center entrance"):
		for key in ROOMS + ["hall"]:
			if p.area != "village": break
			await _pass_door(key)
		# Held movement aimed at the door above the steps must steer into the hall.
		game.world.steer_to(village.points.hall.pos - Vector2(0,25))
		await until_still()
		if check(p.area == "town", "Steer into Town Center"):
			if await _walk_through("street", "gion"):
				check(p.spot == Areas.Gion.HOME, "Town Center still opens onto Gion")
	finish()
