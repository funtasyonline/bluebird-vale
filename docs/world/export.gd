extends SceneTree
## Run from the imported project. All route data, artwork and fonts live
## in one portable file. Preserve the hand-authored layout and field notes.
const Areas = preload("res://scripts/areas.gd")
const Landmarks = preload("res://scripts/grassland_landmark.gd")
const Props = preload("res://scripts/props.gd")
const Paint = preload("res://scripts/painted.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const Enemies = preload("res://scripts/enemy_stats.gd")
const FILE := "res://docs/world/index.html"
const START := '<script id="atlas-data" type="application/json">'
const END := "</script>"
const LAYOUT := '<script id="atlas-layout" type="application/json">'
const NATIVE := "res://assets/vale/world_atlas.tres"

func _initialize() -> void:
	var html := FileAccess.get_file_as_string(FILE)
	var data := html.find(START)
	var end := html.find(END,data)
	if data < 0 or end < 0:
		push_error("Missing data block in " + FILE)
		quit(1)
		return
	var layout_start := html.find(LAYOUT)
	var layout_end := html.find(END,layout_start)
	if layout_start < 0 or layout_end < 0:
		push_error("Missing layout block in " + FILE)
		quit(1)
		return
	layout_start += LAYOUT.length()
	var layout: Variant = JSON.parse_string(html.substr(layout_start,layout_end-layout_start))
	if not layout is Dictionary or not layout.has_all(["layout","notes","tips"]):
		push_error("Invalid layout block in " + FILE)
		quit(1)
		return
	var routes := {}
	var places := {}
	var closed := {}
	var doors := {}
	var bands := {}
	var directions := {}
	var previews := {}
	var fonts := {}
	var licenses := {}
	var art := {}
	var regions := Areas.Grasslands
	for region in Areas.TITLES:
		var area := Areas.new(region)
		var traveler := {"area":region,"quest":"complete"}
		places[region] = area.TITLES[region]
		routes[region] = {}
		for point in area.points:
			if not Areas.can_travel(traveler,point): continue
			var target: String = Areas.link_to(traveler,point)[1]
			routes[region][target] = point
			if area.points[point].has("number"):
				doors[target] = area.points[point].number
		if region in regions.HOME:
			for post in regions.POSTS[region]:
				if not Areas.can_travel(traveler,post[0]):
					_sign(closed,places,region,post[0],post[1])
			bands[region] = []
			for group in regions.PACKS[region]:
				var wildlife := []
				for species in group:
					var levels: Vector2i = Enemies.TEMPLATES[species].levels
					wildlife.append([Pets.SPECIES[species].name,levels.x,levels.y])
				bands[region].append(wildlife)
			directions[region] = ["West","East"] if bands[region].size()==2 else ["West","Middle","East"]
			if region=="valley": directions[region] = ["North","Middle","South"]
		for cave in ["maze","rat_cavern"]:
			if area.points.has(cave) and not Areas.can_travel(traveler,cave):
				_sign(closed,places,region,cave,area.points[cave].title)
		if region=="gion":
			for i in Areas.Gion.PINS.size():
				var key := Areas.Gion.key(i+1)
				if i+1>19 and not Areas.can_travel(traveler,key):
					_sign(closed,places,region,key,area.points[key].title)
					doors[key]=i+1
	# An interior destination and its return door must both be usable.
	for room in Areas.ROOM_PARENTS:
		var outside: String = Areas.ROOM_PARENTS[room]
		if room not in routes[outside] or outside not in routes[room]:
			push_error("Broken pair of doors at " + room)
			quit(1)
			return
		if room not in Areas.Temples.REGIONS:
			if room in Areas.VILLAGE_ROOMS:
				previews[room]=Areas.VILLAGE_ROOMS[room].model
			elif room in Areas.Rooms.ROOMS:
				previews[room]="rose" if room=="orchard_cottage" else Areas.Gion.PINS[doors[room]-1][3]
	var symbols := {}
	for row in layout.layout.values(): symbols[row[4]]=true
	for key in ["old_oak","fir","stones","daisy","azalea","sign"] + symbols.keys() + previews.values():
		if art.has(key): continue
		if key=="fountain": continue
		if key in Landmarks.REGIONS:
			var texture: Texture2D = Landmarks.sheet(key)
			art[key] = _icon(texture.get_image().get_region(Rect2i(Landmarks.REGIONS[key])),232)
			continue
		var prop := Props.new(key,Vector2.ZERO,120)
		art[key] = _icon(prop.sprite.texture.get_image().get_region(Rect2i(prop.sprite.region_rect)),220 if key in symbols else 100)
		prop.free()
	art["map"] = _icon(Paint.icon("map").get_image(),110)
	art["fountain"] = _icon(preload("res://assets/gion/fountain.png").get_image(),200)
	for family in ["BreeSerif","Nunito"]:
		var file: String = "res://assets/fonts/"+family
		fonts[family]=Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(file+".ttf"))
		licenses[family]=FileAccess.get_file_as_string(file+"-OFL.txt")
	var world := {"places":places,"routes":routes,"closed":closed,"parents":Areas.ROOM_PARENTS,
		"numbers":doors,"wildlife":bands,"directions":directions,"art":art,"icons":previews,"fonts":fonts,"licenses":licenses}
	var serialized := JSON.stringify(world,"",true).replace("<","\\u003c")
	var result := FileAccess.open(FILE,FileAccess.WRITE)
	if not result:
		push_error("Cannot write " + FILE)
		quit(1)
		return
	result.store_string(html.left(data+START.length()) + serialized + html.substr(end))
	result.close()
	world.erase("fonts")
	world.erase("licenses")
	world.merge(layout)
	var atlas := Resource.new()
	atlas.set_meta("atlas",world)
	if ResourceSaver.save(atlas,NATIVE) != OK:
		push_error("Cannot write " + NATIVE)
		quit(1)
		return
	print("World atlas • %d areas, %d signed destinations" % [routes.size(),closed.size()])
	quit()

func _sign(sites: Dictionary, places: Dictionary, region: String, key: String, title: String) -> void:
	if key not in sites: sites[key] = []
	sites[key].append(region)
	places[key] = title

func _icon(image: Image, width: int) -> String:
	image.clear_mipmaps()
	image = image.get_region(image.get_used_rect())
	var side := maxi(image.get_width(),image.get_height())
	if side>width:
		image.resize(roundi(float(image.get_width())*width/side),roundi(float(image.get_height())*width/side),Image.INTERPOLATE_LANCZOS)
	return "data:image/webp;base64,"+Marshalls.raw_to_base64(image.save_webp_to_buffer(true,.91))
