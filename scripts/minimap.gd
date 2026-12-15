extends Control
const Areas = preload("res://scripts/areas.gd")
const WorkSite = preload("res://scripts/work_site.gd")
const PAVING = preload("res://assets/vale/stonework.webp")
const GRASS = preload("res://assets/vale/surfaces.png")
signal selected(key: String)
signal grass_selected(destination: Vector2)
var world
var scale_factor: float
var origin: Vector2
var overview := false
var work_labels := {}
var dungeon_rows := {}

func _draw() -> void:
	if not is_instance_valid(world): return
	var area: Areas = world.area
	draw_rect(Rect2(Vector2.ZERO,size),Color("#241810"))
	var bounds := Rect2(area.floor_outline[0],Vector2.ZERO)
	for p in area.floor_outline: bounds = bounds.expand(p)
	scale_factor = minf((size.x-16)/bounds.size.x,(size.y-16)/bounds.size.y)
	origin = (size-bounds.size*scale_factor)*0.5-bounds.position*scale_factor
	var poly := PackedVector2Array()
	var uv := PackedVector2Array()
	var tile := Vector2(.505 if area.style=="dungeon" else .005,.005)
	for point in area.floor_outline:
		poly.append(origin+point*scale_factor)
		uv.append(tile+(point-bounds.position)/bounds.size*.49)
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
	else:
		for rect in area.blocks:
			if rect.size.x>60 or area.id in Areas.CustomMaps.exits: draw_rect(Rect2(origin+rect.position*scale_factor,rect.size*scale_factor),Color("#382b3d98"))
	var goal := Areas.objective(world.profile)
	work_labels.clear()
	dungeon_rows.clear()
	if overview and area.id == "dungeon": _dungeon_key(goal)
	for key in area.points:
		var point: Dictionary = area.points[key]
		var at: Vector2 = origin+point.pos*scale_factor
		if overview and area.id == "dungeon":
			if point.kind == "wild":
				draw_circle(at,5.,Color("#3c1e15"))
				draw_circle(at,3.5,Color("#ff9757"))
			else:
				_dungeon_pin(at,key,key==goal)
			continue
		if point.kind=="work":
			_work_pin(key,at)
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
		var color := Color("#83e8ec")
		if point.kind=="door": color=Color("#9de19a") if Areas.can_travel(world.profile,key) else Color("#eb7867")
		if point.kind=="chest":
			if key in world.profile.claimed: continue
			color=Color("#ebba77")
		if point.kind=="wild": color=Color("#ff7e56")
		if goal==key:
			draw_arc(at,6.5,0,TAU,20,Color("#593618"),3.5,true)
			draw_arc(at,6.5,0,TAU,20,S_GOLD,1.65,true)
		var radius := 4.0 if overview else 2.4
		draw_circle(at,radius+1,Color("#39241a"),true,-1,true)
		draw_circle(at,radius,color,true,-1,true)
		if overview and (area.id!="gion" or key.begins_with("portal_")):
			var title: String = point.title.split(" · ")[0]
			if point.kind=="door" and not Areas.can_travel(world.profile,key): title+=" (locked)"
			var width := get_theme_default_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			var above: bool = at.y >= size.y-22 or (area.id == "village" and key in area.thresholds)
			var offset := Vector2(clampf(at.x-width/2,1,size.x-width),at.y-9 if above else at.y+16)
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

func _dungeon_key(goal: String) -> void:
	var font := get_theme_default_font()
	for side in 2:
		var x := 9. if side == 0 else size.x-169.
		var labels := ["Village House","Healer Naco","Weapon","Outfit and ring","Beast Egg"]
		var keys := ["up","naco","armory","storeroom","hatchery"] if side == 0 else Areas.DUNGEON_PETS.keys()
		draw_string(font,Vector2(x,45),"MILESTONES" if side == 0 else "WILD PETS    ·    LV. 1",HORIZONTAL_ALIGNMENT_CENTER,160,12,S_GOLD)
		for i in keys.size():
			var key: String = keys[i]
			var rect := Rect2(x,57+i*38,160,33)
			dungeon_rows[key] = rect
			var current := key == goal
			draw_rect(rect,Color("#624327" if current else "#38271d"))
			draw_rect(rect,S_GOLD if current else Color("#69462a"),false,1.)
			var point := rect.position+Vector2(17,16)
			var title: String
			if side == 0:
				_dungeon_pin(point,key,current)
				title = labels[i]
			else:
				draw_circle(point,4.,Color("#ff9757"))
				title = Areas.DUNGEON_PETS[key][0]
			draw_string(font,point+Vector2(17,5),title,HORIZONTAL_ALIGNMENT_LEFT,122,13,Color("#ffedcb"))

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
	WorkSite.badge(self,at,"farming" if key in ["wool","rice"] else key,.37)
	var text := key.capitalize()
	var font := get_theme_default_font()
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	var baseline := at+Vector2(-width*.5,21 if key=="fishing" else -12)
	work_labels[key] = Rect2(baseline-Vector2(0,10),Vector2(width,13))
	draw_string_outline(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,4,Color("#102436"))
	draw_string(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#c1ffbd"))

func _work_at(pos: Vector2) -> String:
	if not is_instance_valid(world) or scale_factor<=0 or world.area.id != "gion": return ""
	for key in Areas.Gion.WORK_SITES:
		var pin: Vector2 = origin+world.area.points[key].pos*scale_factor
		if pos.distance_to(pin)<(10 if overview else 5): return key
		if work_labels.has(key) and work_labels[key].has_point(pos): return key
	return ""

func _get_tooltip(at: Vector2) -> String:
	for id in dungeon_rows:
		if dungeon_rows[id].has_point(at): return "Walk to "+world.area.points[id].title
	var key := _work_at(at)
	return "" if key.is_empty() else "Walk to "+world.area.points[key].title

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	for id in dungeon_rows:
		if dungeon_rows[id].has_point(event.position):
			accept_event()
			selected.emit(id)
			return
	var work := _work_at(event.position)
	if work!="":
		accept_event()
		selected.emit(work)
		return
	if not overview: return
	if world.area.id=="gion" and (event.position.x<154 or event.position.x>size.x-154):
		var index := floori((event.position.y-6)/21.)
		var right: bool = event.position.x>size.x/2
		if index>=0 and index<(12 if right else 13):
			accept_event()
			selected.emit(Areas.Gion.key(index+1+(13 if right else 0)))
		return
	var best := 15.0
	var key := ""
	for id in world.area.points:
		var distance: float = (origin+world.area.points[id].pos*scale_factor).distance_to(event.position)
		if distance<best:
			key=id
			best=distance
	if not key.is_empty():
		accept_event()
		selected.emit(key)
	elif world.area.id == "gion" and scale_factor > 0:
		var destination: Vector2 = (event.position-origin)/scale_factor
		if world.area.wild_at(destination):
			accept_event()
			grass_selected.emit(destination)
