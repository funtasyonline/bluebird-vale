extends RefCounted
## Exercise the active navigation grid synchronously. Do not tick the field,
## send interactions or update a traveler's location on disk.
const World = preload("res://scripts/world.gd")
const Areas = preload("res://scripts/areas.gd")

func run(t) -> void:
	var w: World = t.game.world
	var position := w.hero.position
	var route := w.path.duplicate()
	var intent := w.arrival
	var marker := w.marker
	var area := w.area.id
	var starts := [Areas.HOME[area]]
	for link in Areas.LINKS.values():
		if link[1] == area and link[2] not in starts:
			starts.append(link[2])
	_boundaries(t, w)
	var rerouted := false
	for start in starts:
		t.check(w.walkable(start) and w._at(start).is_empty(), "%s lands on clear floor at %s" % [area, start])
		for key in w.area.points:
			var point: Dictionary = w.area.points[key]
			var label := "%s from %s to %s" % [area, start, key]
			w.hero.position = start
			if point.kind == "wild":
				t.check(w._at(point.hit.get_center()) == "" and key not in w.units and key not in w.signs, label + " is ordinary ground")
			else:
				t.check(w._at(point.hit.get_center()) == key, label + " can be clicked")
			if not w.approach(key) or w.path.is_empty():
				t.check(false, label + " has an approach route")
				continue
			var in_range := w.area.thresholds[key].has_point(w.path[-1]) if key in w.area.thresholds else w.path[-1].distance_to(point.landing) <= 14
			t.check(w.arrival == key and in_range, label + " ends in interaction range")
			t.check(_clear(w), label + " clears props and walls")
			if not rerouted:
				rerouted = _reroute_at_edge(t, w, start, label)
	t.check(rerouted, area + " exercised a mid-route click beside an obstacle")
	w.hero.position = position
	w.path = route
	w.arrival = intent
	w.marker = marker
	w.queue_redraw()

func _clear(w: World) -> bool:
	var previous := w.hero.position
	for target in w.path:
		if not w.walkable(target) or not w.clear_segment(previous, target):
			return false
		# Check the rectangular footprints independently of the smoother.
		# A one-pixel corner clip can strand a subsequent click.
		var span := Rect2(previous, target - previous).abs()
		var steps := ceili(previous.distance_to(target) * 2.0)
		for block in w.area.blocks:
			if span.intersects(block, true):
				for i in range(1, steps):
					if block.has_point(previous.lerp(target, float(i) / steps)):
						return false
		previous = target
	return true

func _reroute_at_edge(t, w: World, start: Vector2, label: String) -> bool:
	# Find a real point on the route which is valid, but which rounds to a
	# blocked grid node. The new click must resolve a reachable start node
	# and cancel the earlier pending interaction.
	var previous := start
	for target in w.path:
		var steps := ceili(previous.distance_to(target))
		for i in range(1, steps):
			var at := previous.lerp(target, float(i) / steps)
			if w.walkable(at) and w.nav.is_point_solid(w.cell(at)):
				w.hero.position = at
				var ok := w.navigate(start)
				t.check(ok and w.arrival.is_empty() and w.marker.distance_to(start) < 10, label + " replaces intent at %s" % at)
				t.check(ok and _clear(w), label + " reroute stays on open ground")
				return true
		previous = target
	return false

func _boundaries(t, w: World) -> void:
	var area := w.area.id
	t.check(not w.walkable(Vector2.ZERO) and not w.walkable(w.area.bounds), area + " excludes the void")
	for block in w.area.blocks:
		t.check(not w.walkable(block.get_center()), "%s blocks footprint at %s" % [area, block.get_center()])
	for key in Areas.LINKS:
		t.check(w.area.points.has(key) == (Areas.LINKS[key][0] == area), "%s has correct connection for %s" % [area, key])
	for key in Areas.NPCS:
		t.check(w.area.points.has(key) == (Areas.NPCS[key][2] == area), "%s has correct NPC for %s" % [area, key])
	match area:
		"town":
			t.check(not w.walkable(Vector2(756, 360)) and not w.walkable(Vector2(504, 600)), "Desk and table block the hall")
			t.check(not w.clear_segment(Vector2(768, 540), Vector2(936, 468)), "Smoothing cannot cut a pixel off the Head's footprint")
			t.check(w.clear_segment(Vector2(840, 492), Vector2(888, 492)), "A route can follow the open bottom edge of the Head's footprint")
		"dungeon":
			for key in Areas.CHESTS:
				t.check(w.area.points.has(key) and not w.walkable(w.area.points[key].pos), key + " coffer occupies floor")
			t.check(not w.walkable(Vector2(66,26)*12) and not w.walkable(Vector2(100,82)*12),"Crates and cutaway walls block shortcuts")
			t.check(not w.clear_segment(Vector2(138,56)*12,Vector2(104,132)*12),"No direct route through the east wall")
			t.check(w.area.points.has("naco") and not w.area.wild_at(w.area.points.naco.landing),"Naco has a safe landing")
		"village":
			t.check(w.area.points.has("fire_beetle") and w.area.points.has("wood_rat"), "Both wild pets have approach points")
			t.check(not w.walkable(Areas.POND.get_center()), "Pond excludes travelers")
			t.check(w.walkable(Vector2(2568, 864)) and not w.walkable(Vector2(2568, 744)) and not w.walkable(Vector2(2568, 990)), "Only the stone bridge crosses the river")
			t.check(not w.clear_segment(Vector2(2400, 1080), Vector2(2748, 1080)), "Cannot smooth a route through water between two banks")
