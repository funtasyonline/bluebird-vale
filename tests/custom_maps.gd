extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/custom_maps.gd
const Maps = preload("res://scripts/custom_maps.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")

func _draft() -> Dictionary:
	var grove := {
		"name":"Willow Grove","style":"meadow","width":1200,"height":900,"spawn":[264,396],
		"props":[{"kind":"oak","x":384,"y":288,"width":220,"solid":true,"flip":false}],
		"blocks":[[540,204,84,384]]
	}
	var cellar := {
		"name":"Cellar","style":"dungeon","width":1200,"height":900,"spawn":[696,396],
		"props":[{"kind":"lamp","x":192,"y":240,"width":40,"solid":false,"flip":true}],
		"blocks":[]
	}
	return {"maps":{"map_grove":grove,"map_cellar":cellar},"links":[
		{"a":["town",612,516],"b":["map_grove",216,396]},
		{"a":["map_cellar",780,396],"b":["map_grove",960,396]}
	]}

func _validation() -> void:
	for record in [{},{"maps":[],"links":[]},{"maps":{},"links":[null]}]:
		check(not Maps.validate(record).is_empty(),"Malformed map data is rejected")
	var bad := _draft()
	bad.maps.map_cellar.name = " willow GROVE "
	check(not Maps.validate(bad).is_empty(),"Duplicate names cannot disguise a portal destination")
	bad.maps.map_cellar.name = "TOWN Center"
	check(not Maps.validate(bad).is_empty(),"Names of original maps are reserved")
	bad = _draft()
	bad.links.remove_at(0)
	check(not Maps.validate(bad).is_empty(),"Detached islands are rejected")
	bad = _draft()
	bad.links[1].b[0] = "map_missing"
	check(not Maps.validate(bad).is_empty(),"Dangling destination")
	bad = _draft()
	bad.links[1].b = ["map_grove",216,396]
	check(not Maps.validate(bad).is_empty(),"Portals cannot overlap")
	bad = _draft()
	bad.links[0].a = ["town",744,410]
	check(not Maps.validate(bad).is_empty(),"Built-in scenery can block an entrance")
	bad = _draft()
	bad.maps.map_grove.spawn = [384,288]
	check(not Maps.validate(bad).is_empty(),"Tree blocks spawn")
	bad = _draft()
	bad.maps.map_grove.blocks = [[540,0,84,900]]
	check(not Maps.validate(bad).is_empty(),"Walkable point cut off by a wall")
	bad.maps.map_grove.blocks = [[543,204,2,384]]
	check(Maps.validate(bad).is_empty(),"A narrow barrier between grid lines still permits a detour")
	bad = _draft()
	bad.maps.map_grove.props[0].kind = "missing"
	check(not Maps.validate(bad).is_empty(),"Invalid scenery")
	bad = _draft()
	bad.maps.map_cellar.width = 1100.5
	check(not Maps.validate(bad).is_empty(),"Fractional size")
	bad = _draft()
	bad.maps.map_cellar.style = "hall"
	# Orin now stands beside the original portal location. Use the editor's
	# placement rule so new portals leave the class master accessible.
	var village := Areas.new("village",false)
	var landing := Draft.free_position(village,bad)
	check(landing.is_finite() and landing.distance_to(village.points.guildmaster.pos) >= 84,"Village portal clears the class master")
	bad.links.append({"a":["gion",2580,3192],"b":Draft.endpoint("village",landing)})
	bad.links.append({"a":["dungeon",672,396],"b":["map_cellar",240,396]})
	var problem := Maps.validate(bad)
	check(problem=="","All four original maps support portals. "+problem)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("map-check-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	_validation()
	var source: Dictionary = JSON.parse_string(JSON.stringify(_draft()))
	var problem := Areas.install_maps(source)
	if not check(problem=="","Install JSON maps. "+problem):
		finish()
		return
	check(not Areas.install_maps({}).is_empty() and Areas.TITLES.map_grove=="Willow Grove","Bad data preserves current content")
	check(not Areas.new("town",false).points.has("portal_0"),"Editor can view the underlying map")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.job = "Diviner"
	p.specialization = "Acolyte of Light"
	p.level = 45
	check(not Areas.can_travel(p,"portal_0"),"Portal cannot bypass the tutorial")
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.equipment = p.starter_equipment()
	p.hatched_species = "water_spider"
	p.egg_roll = p.hatched_species
	p.recruit(p.hatched_species)
	p.rest()
	game.enter_world(p)
	await process_frame
	check(Areas.can_travel(p,"portal_0") and not Areas.can_travel(p,"portal_1"),"Only local doors can be used")
	await _visit("portal_0",true)
	check(p.area=="map_grove" and p.spot==Vector2(216,396),"Walk through a custom entrance from Town Center")
	check(not game.world.walkable(Vector2(384,288)) and not game.world.walkable(Vector2(576,396)),"Scenery and hand-drawn collision")
	game.world.relocate(Vector2(384,288))
	check(p.spot==Areas.HOME.map_grove,"A blocked saved position falls back to the map spawn")
	game.hud.set_map(1)
	await process_frame
	game.hud.set_map(0)
	await _visit("portal_1")
	check(p.area=="map_cellar" and p.spot==Vector2(780,396),"Walk around a wall and enter a second new map")
	check(Areas.objective(p)=="portal_1" and p.objective().contains("Willow Grove"),"Return route to the existing world")
	check(p.mark_waypoint(1),"Mark a custom map")
	var loaded := _resume()
	check(loaded.area==p.area and loaded.spot==p.spot and loaded.waypoints==p.waypoints,"Reload custom map and waypoint")
	game.dispatch("objective")
	await until_still()
	check(p.area=="map_grove" and p.spot==Vector2(960,396),"Follow objective through the return portal")
	await _visit("portal_0")
	check(p.area=="town" and p.spot==Vector2(612,516),"Return to Town Center")
	check(p.cast_field("rainbow_bridge","1") and p.area=="map_cellar","Teleport to a custom map")
	check(Areas.install_maps({"maps":{},"links":[]})=="","Remove the saved map")
	loaded = _resume()
	check(loaded.area=="town" and loaded.spot==Data.START and loaded.waypoints.is_empty(),"Deleted maps cannot strand a save")
	finish()
