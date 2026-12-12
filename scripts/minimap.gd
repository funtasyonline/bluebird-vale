extends Control
const Areas = preload("res://scripts/areas.gd")
const PAVING = preload("res://assets/vale/stonework.webp")
const GRASS = preload("res://assets/vale/surfaces.png")
signal selected(key: String)
var world
var scale_factor: float
var origin: Vector2
var overview := false

func _draw() -> void:
	if not is_instance_valid(world): return
	var area: Areas = world.area
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0b1320"))
	var bounds := Rect2(area.floor_outline[0],Vector2.ZERO)
	for p in area.floor_outline: bounds = bounds.expand(p)
	scale_factor = minf((size.x-16)/bounds.size.x,(size.y-16)/bounds.size.y)
	origin = (size-bounds.size*scale_factor)*0.5-bounds.position*scale_factor
	var poly := PackedVector2Array()
	var uv := PackedVector2Array()
	var tile := Vector2(.505 if area.id=="dungeon" else .005,.005)
	for point in area.floor_outline:
		poly.append(origin+point*scale_factor)
		uv.append(tile+(point-bounds.position)/bounds.size*.49)
	var border := poly + PackedVector2Array([poly[0]])
	draw_polyline(border,Color("#564032"),3.5,true)
	draw_colored_polygon(poly,Color({"village":"48634b","town":"885739","dungeon":"635982"}[area.id]))
	draw_colored_polygon(poly,Color(1,1,1,.64),uv,GRASS if area.id=="village" else PAVING)
	draw_polyline(border,Color("#eed8a0"),1,true)
	if area.id=="village":
		draw_rect(Rect2(origin+Areas.MEADOW.position*scale_factor,Areas.MEADOW.size*scale_factor),Color("#b59052"))
		for road in [[225,864,3000,864],[1344,364,1344,1416],[840,528,1956,528],[1344,1416,1956,1416],[1956,528,1956,1416],[840,528,840,864]]:
			draw_line(origin+Vector2(road[0],road[1])*scale_factor,origin+Vector2(road[2],road[3])*scale_factor,Color("#cac394"),maxf(2,84*scale_factor),true)
		draw_rect(Rect2(origin+Areas.POND.position*scale_factor,Areas.POND.size*scale_factor),Color("#4fbed7"))
	for rect in area.blocks:
		if rect.size.x>60: draw_rect(Rect2(origin+rect.position*scale_factor,rect.size*scale_factor),Color("#382b3d98"))
	var goal := Areas.objective(world.profile)
	for key in area.points:
		var point: Dictionary = area.points[key]
		var at: Vector2 = origin+point.pos*scale_factor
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
		draw_circle(at,radius+1,Color("#192643"),true,-1,true)
		draw_circle(at,radius,color,true,-1,true)
		if overview:
			var title: String = point.title.split(" · ")[0]
			if point.kind=="door" and not Areas.can_travel(world.profile,key): title+=" (locked)"
			var width := get_theme_default_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
			var offset := Vector2(clampf(at.x-width/2,1,size.x-width),at.y+16 if at.y<size.y-22 and key!="hall" else at.y-9)
			draw_string_outline(get_theme_default_font(),offset,title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,Color("#18202a"))
			draw_string(get_theme_default_font(),offset,title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	var hero: Vector2 = origin + world.hero.position*scale_factor
	if not world.path.is_empty():
		var route := PackedVector2Array([hero])
		for step in world.path: route.append(origin+step*scale_factor)
		draw_polyline(route,Color("#affff1"),1.65,true)
		draw_circle(route[-1],3.2,Color("#ffef97"))
	var forward := Vector2.DOWN.rotated(-world.hero.facing*PI/4)
	var side := forward.orthogonal()
	draw_circle(hero,5,Color("#343249"))
	draw_colored_polygon(PackedVector2Array([hero+forward*6,hero-forward*4+side*3.9,hero-forward*4-side*3.9]),Color.WHITE)

const S_GOLD = Color("#ffdf75")

func _gui_input(event: InputEvent) -> void:
	if not overview or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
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
