extends Control
const Areas = preload("res://scripts/areas.gd")
const WorkSite = preload("res://scripts/work_site.gd")
const Scenery = preload("res://scripts/props.gd")
const Landmark = preload("res://scripts/grassland_landmark.gd")
const PAVING = preload("res://assets/vale/stonework.webp")
const GRASS = preload("res://assets/vale/surfaces.png")
signal selected(key: String)
signal grass_selected(destination: Vector2)
var world
var scale_factor: float
var origin: Vector2
var overview := false
var dungeon_rows := {}
var landmarks := {}

func _show_pin(key: String) -> bool:
	# The dungeon's numbered healer is a milestone in its own legend.
	var kind: String = world.area.points[key].kind
	if kind == "npc": return overview and world.area.id == "dungeon" and key == "naco"
	return kind != "wild"

func _draw() -> void:
	if not is_instance_valid(world): return
	var area: Areas = world.area
	draw_rect(Rect2(Vector2.ZERO,size),Color("#452b1c"))
	landmarks.clear()
	var bounds := Rect2(area.floor_outline[0],Vector2.ZERO)
	for p in area.floor_outline: bounds = bounds.expand(p)
	if area.id in Areas.Grasslands.HOME: bounds=Rect2(Vector2.ZERO,area.bounds)
	var inset:=46 if overview and area.id in Areas.Grasslands.HOME else 16
	scale_factor = minf((size.x-inset)/bounds.size.x,(size.y-inset)/bounds.size.y)
	origin = (size-bounds.size*scale_factor)*0.5-bounds.position*scale_factor
	var poly := PackedVector2Array()
	var uv := PackedVector2Array()
	var tile := Vector2(.505 if area.style=="dungeon" else .005,.005)
	for point in area.floor_outline:
		poly.append(origin+point*scale_factor)
		uv.append(tile+(point-bounds.position)/bounds.size*.49)
	# The walkable edge stops short of the shoreline. Paint the bank
	# underneath it so the space between land and water stays continuous.
	if area.id in ["north","south"]:
		var bank:=PackedVector2Array()
		var coast:=Areas.Grasslands.vertices(Areas.Grasslands.SHORE[area.id])
		if area.id=="north":
			bank.append(origin+Vector2(24,72)*Areas.Grasslands.UNIT*scale_factor)
			bank.append(origin+Vector2(797,72)*Areas.Grasslands.UNIT*scale_factor)
			bank.append(origin+coast[1]*scale_factor)
		else:
			bank.append(origin+Vector2(508,403)*Areas.Grasslands.UNIT*scale_factor)
			bank.append(origin+Vector2(525,457)*Areas.Grasslands.UNIT*scale_factor)
		for point in coast.slice(2): bank.append(origin+point*scale_factor)
		draw_colored_polygon(bank,Color("afa86a"))
	var border := poly + PackedVector2Array([poly[0]])
	draw_polyline(border,Color("#564032"),3.5,true)
	draw_colored_polygon(poly,Color("69974a" if area.id=="gion" else {"meadow":"48634b","hall":"885739","dungeon":"635982"}[area.style]))
	draw_colored_polygon(poly,Color(1,1,1,.64),uv,GRASS if area.style=="meadow" else PAVING)
	draw_polyline(border,Color("#eed8a0"),1,true)
	if area.id=="village":
		draw_rect(Rect2(origin+Areas.MEADOW.position*scale_factor,Areas.MEADOW.size*scale_factor),Color("#b59052"))
		for road in [[225,864,3000,864],[1344,364,1344,1416],[840,528,1956,528],[1344,1416,1956,1416],[1956,528,1956,1416],[840,528,840,864]]:
			draw_line(origin+Vector2(road[0],road[1])*scale_factor,origin+Vector2(road[2],road[3])*scale_factor,Color("#cac394"),maxf(2,84*scale_factor),true)
		draw_rect(Rect2(origin+Areas.POND.position*scale_factor,Areas.POND.size*scale_factor),Color("#4fbed7"))
	if area.id=="gion":
		_gion()
	elif area.id in Areas.Grasslands.HOME:
		_grassland(area)
	else:
		for rect in area.blocks:
			if rect.size.x>60 or area.id in Areas.CustomMaps.exits: draw_rect(Rect2(origin+rect.position*scale_factor,rect.size*scale_factor),Color("#382b3d98"))
	var goal := Areas.objective(world.profile)
	dungeon_rows.clear()
	if overview and area.id == "dungeon": _dungeon_key(goal)
	for key in area.points:
		var point: Dictionary = area.points[key]
		if not _show_pin(key): continue
		var at: Vector2 = origin+point.pos*scale_factor
		if overview and area.id == "dungeon":
			_dungeon_pin(at,key,key==goal)
			continue
		if point.kind=="work":
			_work_pin(point.get("trade",key),at)
			continue
		if area.id=="gion" and point.has("number"):
			var r := 6.4 if overview else 1.6
			draw_circle(at,r+1,Color("#322315"),true,-1,true)
			draw_circle(at,r,Color("#fff5d6"),true,-1,true)
			if overview:
				var font := get_theme_default_font()
				var pin := str(point.number)
				draw_string(font,at+Vector2(-7,3.2),pin,HORIZONTAL_ALIGNMENT_CENTER,14,9,Color("#28222b"))
			continue
		var illustrated: bool=overview and key in Landmark.REGIONS and area.id in Areas.Grasslands.HOME
		# Their portraits remain clickable. Keep captions for the gates and
		# buildings so nearby names never cover the route through town.
		if illustrated and key in ["shepherd_dog","vulture_king","skeleton"]:
			landmarks[key]=Rect2(at-Vector2(10,16),Vector2(20,19))
			continue
		var color := Color("#83e8ec")
		if area.id in Areas.Grasslands.HOME and point.kind=="site": color=Color("eec48b")
		if point.kind=="door": color=Color("#9de19a") if Areas.can_travel(world.profile,key) else Color("#eb7867")
		if point.kind=="chest":
			if key in world.profile.claimed: continue
			color=Color("#ebba77")
		if goal==key:
			draw_arc(at,6.5,0,TAU,20,Color("#593618"),3.5,true)
			draw_arc(at,6.5,0,TAU,20,S_GOLD,1.65,true)
		var radius := 4.0 if overview else 2.4
		if not illustrated:
			draw_circle(at,radius+1,Color("#39241a"),true,-1,true)
			draw_circle(at,radius,color,true,-1,true)
		if overview and (area.id!="gion" or key.begins_with("portal_")):
			var title: String = point.title.split(" · ")[0]
			if point.kind=="door" and not Areas.can_travel(world.profile,key): title+=" (locked)"
			var width := get_theme_default_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			var above: bool = at.y >= size.y-22 or (area.id == "village" and key in area.thresholds)
			if area.id in Areas.Grasslands.HOME and not illustrated:
				above = above or at.y < size.y*.22 or key=="pineapple"
			var offset := Vector2(clampf(at.x-width/2,1,size.x-width),at.y-9 if above else at.y+16)
			if area.id in Areas.Grasslands.HOME:
				var caption:=Rect2(offset-Vector2(4,11),Vector2(width+8,15))
				draw_style_box(preload("res://scripts/skin.gd").box(Color("372015ed"),Color("fcd78080"),4),caption)
				landmarks[key]=caption.merge(Rect2(at-Vector2(12,22 if illustrated else 7),Vector2(24,27 if illustrated else 14)))
			draw_string_outline(get_theme_default_font(),offset,title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,Color("#301c13"))
			draw_string(get_theme_default_font(),offset,title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	var hero: Vector2 = origin + world.hero.position*scale_factor
	if not world.path.is_empty():
		var route := PackedVector2Array([hero])
		for step in world.path: route.append(origin+step*scale_factor)
		draw_polyline(route,Color("#affff1"),1.65,true)
		draw_circle(route[-1],3.2,Color("#ffef97"))
	var forward := Vector2.DOWN.rotated(-world.hero.facing*PI/4)
	var side := forward.orthogonal()
	draw_circle(hero,5,Color("#402619"))
	draw_colored_polygon(PackedVector2Array([hero+forward*6,hero-forward*4+side*3.9,hero-forward*4-side*3.9]),Color.WHITE)

func _dungeon_pin(at: Vector2, key: String, goal: bool) -> void:
	var chest := key in Areas.CHESTS
	var opened: bool = key in world.profile.claimed
	draw_circle(at,11.,S_GOLD if goal else Color("#271912"),true,-1,true)
	draw_circle(at,8.5,Color("#938272" if opened else "#fff2d5"),true,-1,true)
	var number := "✓" if opened else "2" if chest else "1"
	draw_string(get_theme_default_font(),at+Vector2(-9,4),number,HORIZONTAL_ALIGNMENT_CENTER,18,12,Color("#382316"))

func _grassland(area: Areas) -> void:
	var k:=Areas.Grasslands.UNIT*scale_factor
	for polygon in Areas.Grasslands.ponds(area.id):
		var water:=PackedVector2Array()
		for p in Areas.Grasslands.vertices(polygon):
			water.append(origin+p*scale_factor)
		draw_colored_polygon(water,Color("408d9c"))
		draw_polyline(water,Color("91d9bf"),1.,true)
	if area.id=="south":
		for field in Areas.Grasslands.FLOWERS:
			var patch:=Rect2(origin+field.position*k,field.size*k)
			for i in (104 if overview else 8):
				var p:=patch.get_center()+Vector2(sin(i*2.4),cos(i*2.4))*patch.size*.52*sqrt((i+1.)/(104. if overview else 8.))
				draw_circle(p,maxf(1.,k*(6.+3.*cos(i))),Color("e8d2573b"))
				if overview: draw_circle(p,1.,Color("fff77894"))
	if area.id in ["south","west"]:
		for field in (Areas.Grasslands.FARMS if area.id=="south" else Areas.Grasslands.WEST_FARMS):
			var garden:=Rect2(origin+field.position*k,field.size*k)
			draw_rect(garden,Color("a27042"))
			for row in range(4,roundi(garden.size.y),4):
				draw_line(garden.position+Vector2(1,row),garden.position+Vector2(garden.size.x-1,row),Color("d8c97e"),2.)
	var trails: Array[PackedVector2Array]=[]
	var widths:=PackedFloat32Array()
	for road in Areas.Grasslands.ROADS[area.id]:
		var route:=PackedVector2Array()
		for v in Areas.Grasslands.vertices(road,1):
			route.append(origin+v.clamp(Vector2.ZERO,area.bounds)*scale_factor)
		var width:=maxf(1,road[0]*1.8*k)
		if overview: draw_polyline(route,Color("8b6348"),width+1.5,true)
		trails.append(route)
		widths.append(width)
	for i in trails.size():
		draw_polyline(trails[i],Color("e8bd83"),widths[i],true)
		if overview:
			for end in [trails[i][0],trails[i][-1]]:
				draw_circle(end,widths[i]*.5,Color("e8bd83"),true,-1,true)
	for prop in area.scenery:
		var pos:Vector2=origin+prop.pos*scale_factor
		if prop.kind in Areas.Grasslands.TREES or prop.kind=="sakura":
			if overview:
				_draw_prop(prop.kind,pos,prop.width*scale_factor*1.04)
			else: draw_circle(pos,1.4,Color("416435"))
		elif overview and prop.kind in ["wares","fruit","farm","dome_hut"]:
			_draw_prop(prop.kind,pos,22.)
		elif overview and prop.has("monument"):
			var rect: Rect2=Landmark.REGIONS[prop.kind]
			var w:=15. if prop.kind in ["harvest","shepherd_dog","vulture_king","skeleton","ore_cart","camp"] else 28.
			var h:=w*rect.size.y/rect.size.x
			draw_texture_rect_region(Landmark.sheet(prop.kind),Rect2(pos-Vector2(w*.5,h-3),Vector2(w,h)),rect)

func _draw_prop(key: String, at: Vector2, width: float) -> void:
	var cell: Array=Scenery.RECT[key]
	if not Scenery.sheets.has(cell[0]): return
	var sprite:=Rect2(cell[1],cell[2],cell[3],cell[4])
	var extent:=sprite.size*width/sprite.size.x
	var box:=Rect2(at-extent*Vector2(.5,.68),extent)
	draw_texture_rect_region(Scenery.sheets[cell[0]],box,sprite)

func _dungeon_key(goal: String) -> void:
	var font := get_theme_default_font()
	var labels := ["Village House","Healer Naco","Weapon","Outfit and ring","Beast Egg"]
	var keys := ["up","naco","armory","storeroom","hatchery"]
	draw_string(font,Vector2(9,45),"MILESTONES",HORIZONTAL_ALIGNMENT_CENTER,160,12,S_GOLD)
	for i in keys.size():
		var key: String = keys[i]
		var rect := Rect2(9,57+i*38,160,33)
		dungeon_rows[key] = rect
		var current := key == goal
		draw_rect(rect,Color("#624327" if current else "#38271d"))
		draw_rect(rect,S_GOLD if current else Color("#69462a"),false,1.)
		var point := rect.position+Vector2(17,16)
		_dungeon_pin(point,key,current)
		draw_string(font,point+Vector2(17,5),labels[i],HORIZONTAL_ALIGNMENT_LEFT,122,13,Color("#ffedcb"))

func _gion() -> void:
	var k := scale_factor*Areas.Gion.UNIT
	draw_texture_rect(Areas.Gion.wild_overlay,Rect2(origin,Vector2.ONE*Areas.Gion.MAP_SIZE*k),false,Color("#efbf4499"))
	for road in Areas.Gion.ROADS:
		var line := PackedVector2Array()
		for p in Areas.Gion.vertices(road,1): line.append(origin+p*scale_factor)
		draw_polyline(line,Color("#dec591"),maxf(1,road[0]*2*k),true)
	# Draw exactly the same rails and gate openings as the walkable field.
	for bay in world.area.scenery:
		if bay.kind!="palisade": continue
		var first:Vector2=origin+bay.pos*scale_factor
		var last:Vector2=first+bay.span*scale_factor
		draw_line(first,last,Color("#674024"),2.6 if overview else 1.4,true)
		if overview: draw_line(first-Vector2.DOWN,last-Vector2.DOWN,Color("#ffdb88"),.9,true)
	var pond := PackedVector2Array()
	for p in Areas.Gion.vertices(Areas.Gion.SHORE): pond.append(origin+p*scale_factor)
	draw_colored_polygon(pond,Color("#27869c"))
	for tree in Areas.Gion.CANOPIES+Areas.Gion.APPLES:
		draw_circle(origin+Vector2(tree[0],tree[1])*k,7*k,Color("#497435"))
	draw_circle(origin+Areas.Gion.FOUNTAIN*k,9*k,Color("#74edfa"))
	if overview:
		for i in Areas.Gion.PINS.size():
			var x := 6 if i<13 else int(size.x)-153
			var y := 21+(i if i<13 else i-13)*21
			draw_string(get_theme_default_font(),Vector2(x,y),"%02d   %s"%[i+1,Areas.Gion.PINS[i][2]],HORIZONTAL_ALIGNMENT_LEFT,150,11,S_GOLD if i==9 else Color.WHITE)

const S_GOLD = Color("#ffdf75")

func _work_pin(key: String, at: Vector2) -> void:
	if not overview:
		draw_circle(at,3.8,Color("#143239"),true,-1,true)
		draw_circle(at,2.7,Color("#95ffae"),true,-1,true)
		return
	WorkSite.badge(self,at,key,.27)

func _work_at(pos: Vector2) -> String:
	if not is_instance_valid(world) or scale_factor<=0: return ""
	var best:=10. if overview else 5.
	var station:=""
	for key in world.area.points:
		var point:Dictionary=world.area.points[key]
		if point.kind!="work": continue
		var distance:=pos.distance_to(origin+point.pos*scale_factor)
		if distance<best:
			best=distance
			station=key
	return station

func _get_tooltip(at: Vector2) -> String:
	var work:=_work_at(at)
	if not work.is_empty(): return "Walk to "+world.area.points[work].title
	for id in landmarks:
		if landmarks[id].has_point(at): return "Walk to "+world.area.points[id].title
	for id in dungeon_rows:
		if dungeon_rows[id].has_point(at): return "Walk to "+world.area.points[id].title
	if not is_instance_valid(world) or scale_factor<=0: return ""
	var key := ""
	var best:=10. if overview else 6.
	for id in world.area.points:
		if not _show_pin(id): continue
		var point: Dictionary=world.area.points[id]
		if point.kind=="chest" and id in world.profile.claimed: continue
		var distance:=at.distance_to(origin+point.pos*scale_factor)
		if distance<best:
			key=id
			best=distance
	if key.is_empty(): return ""
	return ("Walk to " if overview or world.area.points[key].kind=="work" else "")+world.area.points[key].title

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var work := _work_at(event.position)
	if work!="":
		accept_event()
		selected.emit(work)
		return
	for id in landmarks:
		if landmarks[id].has_point(event.position):
			accept_event()
			selected.emit(id)
			return
	for id in dungeon_rows:
		if dungeon_rows[id].has_point(event.position):
			accept_event()
			selected.emit(id)
			return
	if not overview: return
	if world.area.id=="gion" and (event.position.x<154 or event.position.x>size.x-154):
		var index := floori((event.position.y-6)/21.)
		var right: bool = event.position.x>size.x/2
		if index>=0 and index<(Areas.Gion.PINS.size()-13 if right else 13):
			accept_event()
			selected.emit(Areas.Gion.key(index+1+(13 if right else 0)))
		return
	var best := 15.0
	var key := ""
	for id in world.area.points:
		if not _show_pin(id): continue
		var distance: float = (origin+world.area.points[id].pos*scale_factor).distance_to(event.position)
		if distance<best:
			key=id
			best=distance
	if not key.is_empty():
		accept_event()
		selected.emit(key)
	elif (world.area.id == "gion" or world.area.id in Areas.Grasslands.HOME) and scale_factor > 0:
		var destination: Vector2 = (event.position-origin)/scale_factor
		if world.area.wild_at(destination) or (world.area.id in Areas.Grasslands.HOME and world.area.walkable(destination)):
			accept_event()
			grass_selected.emit(destination)
