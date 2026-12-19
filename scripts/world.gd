extends Node2D
signal interact(key: String)
signal encounter(species: String)
signal invalid_ground
signal found_herb
signal pet_bond(message: String)
const Data = preload("res://scripts/profile.gd")
const Areas = preload("res://scripts/areas.gd")
const Daylight = preload("res://scripts/daylight.gd")
const Landscape = preload("res://scripts/landscape.gd")
const Actor = preload("res://scripts/actor.gd")
const Prop = preload("res://scripts/props.gd")
const GionProp = preload("res://scripts/gion_prop.gd")
const S = preload("res://scripts/skin.gd")
const Navigation = preload("res://scripts/field_navigation.gd")
const CELL = Navigation.CELL
const SPEED = 212.0
const WALK_SPEED = SPEED * .56
const SERVICE_ROLES = ["mentor","guildmaster","modrey","trainer","naco","earth_sage","fire_sage","light_sage"]
const FIRST_ENCOUNTER := Vector2(135,215)
const NEXT_ENCOUNTER := Vector2(164,258)
var profile: Data
var area: Areas
var nav := Navigation.new()
var path := PackedVector2Array()
var _field_zoom := 1.0
var travel_time := 0.0
var steering := false
var hold_time := 0.0
var marker := Vector2.ZERO
var arrival := ""
var _on_arrival := Callable()
var blocked := false
var party
var following := false
var working := false
var work_tag: Label
const Badges = preload("res://scripts/badges.gd")
var _fishing_line: Node2D
var hero := Actor.new()
var camera := Camera2D.new()
var depth := Node2D.new()
var units := {}
var followers := {}
var _roam_time := 0.0
var _hover_tags := {}
var signs := {}
const QuestMark=preload("res://scripts/quest_marker.gd")
var quest_marks:Dictionary={}
var chests := {}
var large: Array[Node2D] = []
var roaming := 0.0
var picking_distance := 0.0
var picking_steps := 0
var last_species := ""
var daylight: Daylight
var _names := true
var _in_battle := false
var _cursor := ""

func _ready() -> void:
	area = Areas.new(profile.area)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var environment: Node2D
	if area.id == "gion":
		environment = preload("res://scripts/gion_ground.gd").new(area)
	elif area.id in Areas.Grasslands.HOME:
		environment = preload("res://scripts/grassland_ground.gd").new(area)
	else:
		environment = Landscape.new(area)
	environment.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(environment)
	if area.id in Areas.Temples.REGIONS:
		add_child(Areas.Temples.new(area.id))
	if area.style=="meadow": add_child(preload("res://scripts/breeze.gd").new())
	add_child(depth)
	depth.y_sort_enabled = true
	var scenery := GionProp if area.id == "gion" or area.id in Areas.Grasslands.HOME else Prop
	for s in area.scenery:
		if s.has("monument"):
			var landmark:=preload("res://scripts/grassland_landmark.gd").new(s.kind,s.pos,s.width)
			depth.add_child(landmark)
			large.append(landmark)
			continue
		if s.kind=="palisade":
			depth.add_child(preload("res://scripts/palisade.gd").new(s.pos,s.span))
			continue
		if s.kind=="bed":
			var bed := preload("res://scripts/gion_bed.gd").new(s.pos,s.width)
			bed.clinic=area.id=="gion_12"
			depth.add_child(bed)
			continue
		if s.kind=="spring":
			var fountain:=preload("res://scripts/gion_square.gd").new()
			fountain.position=s.pos
			fountain.scale = Vector2.ONE*(s.width/fountain.width)
			fountain.height *= fountain.scale.y
			fountain.width = s.width
			depth.add_child(fountain)
			large.append(fountain)
			continue
		if s.kind=="portal" and area.id=="gion":
			var ruin := preload("res://scripts/waystone.gd").new()
			ruin.position=s.pos
			ruin.scale=Vector2.ONE*s.width/208.
			depth.add_child(ruin)
			continue
		var prop: Prop = scenery.new(s.kind,s.pos,s.width,s.flip)
		if s.has("tint"): prop.sprite.self_modulate=s.tint
		depth.add_child(prop)
		if s.kind=="healer" or (area.id=="gion_12" and s.kind=="desk"):
			var sign := Sprite2D.new()
			sign.texture=preload("res://assets/vale/clinic.svg")
			sign.position=Vector2(6,-.64*prop.height) if s.kind=="healer" else Vector2(0,-36)
			sign.scale=Vector2.ONE*(.67 if s.kind=="healer" else .33)
			prop.add_child(sign)
		if prop.height > 112: large.append(prop)
	for key in area.points:
		var t: Dictionary = area.points[key]
		# Habitats are quest destinations only, never actors or clickable targets.
		if t.kind == "wild": continue
		match t.kind:
			"npc":
				if key=="tree":
					var oak:=GionProp.new("old_oak",t.pos,282)
					units[key]=oak
					depth.add_child(oak)
					large.append(oak)
				elif key=="bobo":
					var notice := GionProp.new("sign",t.pos,60)
					units[key] = notice
					depth.add_child(notice)
				else:
					var unit := Actor.new()
					depth.add_child(unit)
					units[key] = unit
					unit.position = t.pos
					unit.phase = unit.position.x
					var n: Array = Areas.npc_for(key,profile)
					unit.persona = n[4]
					unit.setup(n[5],Actor.field_height(n[5]),n[6])
					unit.step_direction(t.landing-t.pos)
			"site":
				if key==area.id:
					var host:=Actor.new()
					var details:Array=Areas.Rooms.ROOMS[key]
					host.persona=details[1]
					depth.add_child(host)
					host.position=t.pos
					host.setup(details[2],Actor.field_height(details[2]),details[3])
					host.step_direction(t.landing-t.pos)
					units[key]=host
			"chest":
				chests[key] = Prop.new("closed",t.pos,46)
				depth.add_child(chests[key])
			"work":
				var post := preload("res://scripts/work_site.gd").new(key)
				post.position = t.pos
				post.scale = Vector2.ONE*.58
				depth.add_child(post)
			"door":
				if key in ["up","stairs"]:
					var stair := Prop.new("stairs",t.pos,126)
					depth.add_child(stair)
		var above: int = {"npc":82,"chest":52,"door":55,"site":57,"work":49}[t.kind]
		if key=="tree": above=248
		elif key=="bobo": above=roundi(units[key].height)+9
		elif t.kind == "npc": above = roundi(units[key]._height) + 9
		if key==area.id: above=87
		if key == "street": above = 44
		if key.begins_with("portal_"):
			# Arrivals stand inside this portal, with their name above them.
			above = 122 if t.pos.y>=150 else -30
		if area.id=="gion" and t.has("number"): above=84 if t.number==24 else 22
		if key in ["gion_20","gion_21"] or (area.id in Areas.Grasslands.HOME and t.kind in ["door","site"] and not t.has("front")): above=108
		var label_at: Vector2 = t.get("front",t.get("sign",t.pos))
		var label := S.label(self,Rect2(label_at-Vector2(127,above+16),Vector2(254,22)),"",12,S.CREAM,true,true)
		if key in Areas.CustomNPCs.npcs: label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.z_index = 4
		label.add_theme_constant_override("outline_size",4)
		signs[key] = label
		if t.kind=="work" or t.has("front") or key in area.thresholds and area.id=="village":
			_hover_tags[key] = label
			label.hide()
	depth.add_child(hero)
	hero.facing = 0
	var name_tag := S.label(hero, Rect2(-90,-94,180,19),profile.hero_name,12,Color("#fff492"),true,true)
	name_tag.add_theme_constant_override("outline_size",4)
	name_tag.z_index = 4
	signs["hero"] = name_tag
	Badges.place(name_tag,profile)
	# This status stays visible independently of ordinary nameplates and F2.
	work_tag = S.label(hero,Rect2(-42,0,84,22),"Working",14,Color("#ffe598"),true,true)
	work_tag.add_theme_stylebox_override("normal",S.box(Color("#55311af2"),Color("#f4cb77"),10))
	work_tag.z_index = 6
	work_tag.hide()
	refresh()
	nav.setup(area)
	if area.id=="gion":
		camera.offset=Vector2(0,-48)
	elif area.id in Areas.Grasslands.HOME:
		camera.offset=Vector2(0,-85)
	elif area.id in Areas.Temples.REGIONS:
		camera.offset=Vector2(0,-190)
	elif area.id in Areas.ROOM_PARENTS:
		camera.offset=Vector2(0,-86)
	elif area.id=="town":
		camera.offset=Vector2(0,-19)
	camera.limit_left = 0
	camera.limit_top = -int(camera.offset.y)
	camera.limit_right = int(area.bounds.x)
	camera.limit_bottom = int(area.bounds.y)
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	relocate(profile.spot)
	if area.id in ["gion","village"] or area.id in Areas.Grasslands.HOME:
		daylight = Daylight.new(area)
		add_child(daylight)
		daylight.update_time(profile.minutes,0.,hero.position)
	picking_distance = 0.0
	picking_steps = 0
	roaming = _encounter_distance(true)

func set_field_zoom(value: float) -> void:
	_field_zoom = value
	_fit_camera()

func _fit_camera() -> void:
	# UI density changes logical coordinates. Keep the world framing independent.
	var view := get_viewport_rect().size
	camera.zoom = Vector2.ONE * minf(view.x / 800.0, view.y / 600.0) * _field_zoom
	if area.id in Areas.Temples.REGIONS: camera.zoom*=.76
	camera.force_update_scroll()

func _sync_pets() -> void:
	for role in ["combat","walk"]:
		var id := profile.active_pet(role)
		if role=="walk" and profile.life.get("walk_area",profile.area)!=profile.area: id=""
		var actor: Actor = followers.get(role)
		if actor and actor.get_meta("owner_pet") != id:
			actor.hide()
			actor.queue_free()
			followers.erase(role)
			actor = null
		if id.is_empty() or actor: continue
		actor = Actor.new()
		actor.set_meta("owner_pet",id)
		actor.set_meta("arriving",true)
		actor.position = hero.position
		if role=="walk":
			var center: Vector2 = profile.life.get("walk_at",profile.spot)
			if not center.is_finite() or not walkable(center): center=hero.position
			actor.set_meta("anchor",center)
			actor.position = center
		actor.visible = not _in_battle
		depth.add_child(actor)
		var species := profile.pet_species(id)
		actor.setup(species,Actor.field_height(species))
		followers[role] = actor

func _follow_pets(delta: float) -> void:
	if followers.is_empty() or _in_battle: return
	_roam_time += delta
	for role in followers:
		var actor: Actor = followers[role]
		actor.running=hero.running
		if role=="walk":
			var home: Vector2 = actor.get_meta("anchor")
			var dest: Vector2 = actor.get_meta("dest",home)
			if _roam_time >= actor.get_meta("next",0.0):
				actor.set_meta("next",_roam_time+randf_range(2.8,6.))
				for i in 10:
					var at := home+Vector2.from_angle(randf()*TAU)*randf_range(46.,148.)*Vector2(1,.68)
					if walkable(at) and clear_segment(actor.position,at):
						dest=at
						actor.set_meta("dest",at)
						break
			actor.walk=actor.position.distance_to(dest)>1
			if actor.walk:
				actor.step_direction(dest-actor.position)
				actor.position=actor.position.move_toward(dest,delta*(75. if actor.running else 41.))
			continue
		var heading := Vector2(sin(hero.facing*PI/4),cos(hero.facing*PI/4))
		var goal := hero.position
		for angle in [0.,.6,-.6,1.2,-1.2,1.8,-1.8,PI]:
			var at := hero.position-heading.rotated(angle)*Vector2(55,41)
			if walkable(at) and clear_segment(hero.position,at):
				goal=at
				break
		if actor.get_meta("arriving",false) or actor.position.distance_to(hero.position)>195 or not clear_segment(actor.position,goal):
			actor.set_meta("arriving",false)
			actor.position=goal
		actor.walk = hero.walk or actor.position.distance_to(goal)>2
		actor.facing = hero.facing
		var pace:=265. if actor.running else 150.
		actor.position=actor.position.move_toward(goal,delta*maxf(pace,actor.position.distance_to(goal)*8.))

func walk_in_sight() -> bool:
	var a: Actor = followers.get("walk")
	if not a or not a.visible: return false
	var center := a.get_global_transform_with_canvas()*Vector2(0,-a._height*.5)
	return get_viewport_rect().has_point(center)


func refresh() -> void:
	_sync_pets()
	var model := profile.race.to_lower()
	hero.setup(model,Actor.field_height(model),profile.dye,profile)
	signs["hero"].position.y = -roundi(hero.overhead_height())-22
	Badges.place(signs.hero,profile)
	work_tag.position.y = signs["hero"].position.y - 40
	for key in chests:
		chests[key].set_kind("open" if key in profile.claimed else "closed")
	var target := Areas.objective(profile)
	for key in area.points:
		var t: Dictionary = area.points[key]
		if t.kind == "wild": continue
		var label: Label = signs[key]
		if key == "head":
			var host := Areas.npc_for(key,profile)
			t.title = host[0]+" · "+host[1]
			if units[key].model != host[5]: units[key].setup(host[5],Actor.field_height(host[5]),host[6])
		var caption: String = t.title
		if t.kind=="npc":
			caption=t.title.get_slice(" · ",0)
			if key in SERVICE_ROLES and " · " in t.title and not label.has_node("Role"):
				label.position.y -= 26 if key in ["earth_sage","fire_sage","light_sage"] else 18
				var role:=S.label(label,Rect2(0,17,label.size.x,18),"("+t.title.get_slice(" · ",1).capitalize()+")",11,Color("98ffd6"),true,true)
				role.name="Role"
				role.add_theme_constant_override("outline_size",4)
		var col := Color("#f3eed6")
		if t.kind == "work": col = Color("#aaffe1")
		if t.kind == "door":
			var free := Areas.can_travel(profile,key)
			caption = ("›  " if free else "Locked  ·  ")+caption
			col = Color("#b2ffdb") if free else Color("#ffc6a4")
		if t.kind == "chest" and key in profile.claimed:
			caption = "Opened"
			col = Color("#c6d2da")
		if key == target:
			caption = "◆   "+caption
			col = Color("#ffe579")
		if key=="bluebird": caption=""
		if key in ["gion_20","gion_21","gion_22","gion_24"] or (area.id in Areas.Grasslands.HOME and t.kind!="npc") or (area.id in Areas.Temples.REGIONS and t.kind=="door"):
			caption=t.title
		label.text = caption
		label.add_theme_color_override("font_color",col)
	refresh_markers()
	queue_redraw()

func refresh_markers() -> void:
	for key in area.points:
		var point:Dictionary=area.points[key]
		if point.kind!="npc" and key!=area.id and key not in Areas.Rooms.ROOMS: continue
		var state:=Data.Quests.marker(profile,key)
		var mark:QuestMark=quest_marks.get(key)
		if not mark:
			if state=="": continue
			mark=QuestMark.new()
			signs[key].add_child(mark)
			quest_marks[key]=mark
		mark.set_state(state)

func show_tags(value: bool) -> void:
	_names = value
	for key in signs: signs[key].visible = value and not _in_battle and not _hover_tags.has(key)

func battle_view(value: bool) -> void:
	_in_battle = value
	hero.visible = not value
	for unit in units.values(): unit.visible = not value
	for unit in followers.values(): unit.visible = not value
	show_tags(_names)

func relocate(point: Vector2) -> void:
	if working: return
	var start := point
	# A new wall may cut a previously valid saved position off from all exits.
	if not point.is_finite() or not walkable(point) or nav.near_cell(point).x<0 \
			or (area.id in Areas.CustomMaps.exits and nav.route(point,Areas.HOME[area.id]).is_empty()):
		start = Areas.HOME[area.id]
	hero.position = start
	profile.spot = start
	camera.position = start
	camera.force_update_scroll()
	_fade_scenery(1.0)

func walkable(point: Vector2) -> bool:
	return area.walkable(point)

func cell(point: Vector2) -> Vector2i:
	return nav.cell(point)

func clear_segment(a: Vector2, b: Vector2) -> bool:
	return nav.clear_segment(a,b)

func navigate(point: Vector2, intent := "") -> bool:
	if blocked or following or profile.prayer_ticks>0: return false
	var route := nav.route(hero.position,point)
	if route.is_empty():
		invalid_ground.emit()
		return false
	_follow_route(route, intent)
	return true

func lock_follow(value: bool) -> void:
	if following == value: return
	following = value
	steering = false
	path.clear()
	arrival = ""
	_on_arrival = Callable()
	hero.walk = false
	queue_redraw()

func follow_to(at: Vector2, gap: float) -> void:
	if not following or blocked or profile.prayer_ticks>0: return
	if hero.position.distance_to(at) <= gap and clear_segment(hero.position,at):
		path.clear()
		return
	var route := nav.route(hero.position,at)
	while gap > 0 and not route.is_empty():
		var prev := route[-2] if route.size()>1 else hero.position
		var distance := prev.distance_to(route[-1])
		if distance > gap:
			route[-1] = route[-1].move_toward(prev,gap)
			break
		gap -= distance
		route.remove_at(route.size()-1)
	if route.is_empty(): path.clear()
	else: _follow_route(route,"")

func _follow_route(route: PackedVector2Array, intent: String) -> void:
	_on_arrival = Callable()
	if path.is_empty() or not steering: travel_time = 0.0
	path = route
	arrival = intent
	marker = path[-1]
	queue_redraw()

func approach(key: String, on_arrival := Callable()) -> bool:
	if not area.points.has(key): return false
	if not navigate(area.approach_point(key),key): return false
	_on_arrival = on_arrival
	return true

func _at(p: Vector2) -> String:
	# Clicking the mark should follow the same path as clicking its owner.
	for id in quest_marks:
		var mark:QuestMark=quest_marks[id]
		var tag:Label=signs[id]
		if mark.is_visible_in_tree() and tag.modulate.a>.5 and Rect2(tag.position+mark.position,mark.size).has_point(p): return id
	# Residents in front of a shop take precedence over its broad roof hit area.
	for id in area.points:
		var info: Dictionary=area.points[id]
		if info.kind=="npc" and info.hit.has_point(p): return id
	for key in area.points:
		if area.points[key].kind != "wild" and area.points[key].hit.has_point(p): return key
	# Only the visible text is clickable, not the entire label layout.
	for key in area.points:
		if area.points[key].kind not in ["work","npc","site"] and not key.begins_with("portal_") and key not in area.crossings and key not in ["gion_20","gion_21","north_gion","south_gion"]: continue
		var label: Label = signs[key]
		if not label.visible or label.modulate.a < .5: continue
		var size := label.get_minimum_size()
		if Rect2(label.position+(label.size-size)*.5,size).has_point(p): return key
	return ""

func _unhandled_input(event: InputEvent) -> void:
	if blocked or not visible or not (event is InputEventMouseButton and event.pressed): return
	var point: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		for actor: Actor in followers.values():
			if actor.visible and Rect2(actor.position-Vector2(actor._height*.48,actor._height),Vector2(actor._height*.96,actor._height+6)).has_point(point):
				var id: String = actor.get_meta("owner_pet")
				if profile.set_pet_role(id,"rest"):
					_sync_pets()
					pet_bond.emit("%s is resting."%profile.pet_name(id))
				get_viewport().set_input_as_handled()
				return
		hero.step_direction(point-hero.position)
		if party: party.select_at(point)
		get_viewport().set_input_as_handled()
		return
	if following or profile.prayer_ticks>0: return
	if event.button_index==MOUSE_BUTTON_LEFT:
		begin_click(point)
		get_viewport().set_input_as_handled()

func begin_click(point: Vector2) -> void:
	if blocked or following or profile.prayer_ticks>0: return
	steering = _at(point).is_empty() and walkable(point)
	hold_time = 0.0
	click_world(point)

func click_world(point: Vector2) -> void:
	var key := _at(point)
	if key.is_empty() and not walkable(point):
		for border in area.crossings:
			if area.crossings[border].has_point(point):
				key=border
				break
	if key.is_empty(): navigate(point)
	else: approach(key)

func set_working(skill: String, index := 0) -> void:
	working = not skill.is_empty()
	work_tag.visible = working
	freeze(working)
	if not working or _fishing_line: put_away_tools()
	if not working: return
	hero.work_skill = skill
	hero.work_recipe = index
	hero.work_time = 0.
	hero.z_index = 1
	# Open the work surface toward the camera instead of hiding it behind
	# the traveler when a workshop door faces south.
	hero.facing = 7
	if skill=="fishing":
		var target: Vector2 = area.points.fishing.pos + Vector2(-6,6.5)*Areas.Gion.UNIT
		if area.id=="west":
			var site:=preload("res://scripts/work_skills.gd").regional_station(profile,area,skill,index)
			target=(Vector2(490,374) if site=="fishing_2" else Vector2(426,359))*Areas.Grasslands.UNIT
		elif area.id=="valley":
			target=Vector2(243,328)*Areas.Grasslands.UNIT
		_fishing_line = preload("res://scripts/fishing_line.gd").new(hero,target-hero.position)
		hero.add_child(_fishing_line)
		hero.step_direction(target-hero.position)
	refresh()

func put_away_tools() -> void:
	if hero.work_skill.is_empty(): return
	hero.work_skill = ""
	hero.work_recipe = 0
	hero.work_time = 0.
	hero.z_index = 0
	if _fishing_line:
		_fishing_line.hide()
		_fishing_line.queue_free()
		_fishing_line = null
	refresh()

func freeze(value: bool) -> void:
	# Closing a menu must never release a work session.
	blocked = value or working
	if value:
		_on_arrival = Callable()
		steering = false
		_cursor = ""
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		path.clear()
		arrival = ""
		hero.walk = false
		queue_redraw()

func _aimed_at_door(key: String, point: Vector2) -> bool:
	var inward := SIDE_TOP if area.style=="meadow" else SIDE_BOTTOM
	return area.thresholds[key].grow_side(inward,hero._height).has_point(point)

func steer_to(ground: Vector2) -> void:
	var hit := _at(ground)
	for border in area.crossings:
		if area.crossings[border].has_point(ground) and (hit==border or not walkable(ground)):
			approach(border)
			return
	if hit in area.thresholds and _aimed_at_door(hit,ground):
		ground = area.approach_point(hit)
	elif not hit.is_empty():
		return
	if walkable(ground) and ground.distance_to(marker) > 9:
		navigate(ground)

func _physics_process(delta: float) -> void:
	hero.running=profile.preferences.run
	if following and party and party.following in party.peers:
		hero.running=party.peers[party.following].get("running",true)
	if blocked or profile.prayer_ticks>0: return
	if steering:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or get_viewport().gui_get_hovered_control():
			steering = false
		else:
			hold_time += delta
			if hold_time >= 0.27:
				hold_time = 0.18
				steer_to(get_local_mouse_position())
	camera.position = camera.position.lerp(hero.position,1.0-exp(-delta*11))
	hero.walk = not path.is_empty()
	if not hero.walk:
		return
	var previous := hero.position
	var step := (SPEED if hero.running else WALK_SPEED)*delta*(1.12 if following else 1.)
	while step>0.0 and not path.is_empty():
		var target := path[0]
		var diff := target-hero.position
		var distance := (diff/Vector2(1,0.67)).length()
		hero.position = target if distance<=step else hero.position+diff*step/distance
		step-=distance
		if hero.position == target: path.remove_at(0)
	hero.step_direction(hero.position-previous)
	profile.spot = hero.position
	var walked := hero.position.distance_to(previous)
	var message := profile.walk_pet(walked)
	if message != "":
		pet_bond.emit(message)
	travel_time += delta
	queue_redraw()
	# Tracked hunts, quests and service routes keep their destination.
	# A wilderness map pin counts just like clicking the ground.
	if following: return
	if arrival.is_empty():
		# An open trail spans the whole mouth of the road. Crossing it on
		# foot also works when steering toward the far edge of the screen.
		for key in area.crossings:
			var crossing:=area.crossings[key]
			if crossing.has_point(hero.position) and not crossing.has_point(previous):
				path.clear()
				interact.emit(key)
				return
		for key in area.thresholds:
			var door := area.thresholds[key]
			if door.has_point(hero.position) and not door.has_point(previous) and _aimed_at_door(key,marker):
				path.clear()
				interact.emit(key)
				return
	if area.wild_at(hero.position) and (arrival.is_empty() or area.points[arrival].get("overland",false)):
		if profile.specialization == "Trader" and profile.knows("picking"):
			picking_distance += walked
			while picking_distance >= CELL:
				picking_distance -= CELL
				picking_steps += 1
				var rate := Data.Formulas.picking_rate(Data.Formulas.collecting_rank(profile,"picking"),picking_steps)
				if randi_range(1,rate) == 1 and profile.add_stack("herb") > 0:
					found_herb.emit()
		if profile.charm_until > profile.minutes:
			walked *= 1.5 if profile.encounter_charm == "magnet" else 0.5
		# Scale progress, preserving the current roll when the player changes rates.
		var percent := profile.encounter_percent("dungeon_percent" if area.id=="dungeon" else "outdoor_percent")
		if profile.cart_pet != "":
			var reduction: int = profile.pet_cart(profile.cart_pet).get("encounter",0)
			walked *= maxf(0.0,1.0 - 0.01 * reduction)
		roaming -= walked * percent / 100.0
		if percent > 0 and roaming<=0:
			if area.id=="dungeon":
				_start(Areas.DUNGEON_PETS.keys().pick_random())
			elif area.id=="gion":
				_start(Data.PetStats.GION.pick_random())
			elif area.id in Areas.Grasslands.HOME:
				_start(Areas.Grasslands.pool(area.id,hero.position).pick_random())
			else:
				_start("wood_rat" if last_species=="fire_beetle" else "fire_beetle")
			return
	if path.is_empty():
		var key := arrival
		arrival = ""
		var callback := _on_arrival
		_on_arrival = Callable()
		queue_redraw()
		if key.is_empty(): return
		var info: Dictionary = area.points[key]
		if not area.in_reach(key,hero.position): return
		hero.step_direction(info.pos-hero.position)
		if info.kind=="wild": _start(key)
		elif callback.is_valid(): callback.call()
		else: interact.emit(key)

func _encounter_distance(first: bool) -> float:
	if area.id=="dungeon": return randf_range(680.,980.)
	var span := FIRST_ENCOUNTER if first else NEXT_ENCOUNTER
	return randf_range(span.x,span.y)

func _start(species: String) -> void:
	if area.id=="gion" and Areas.Gion.sheltered(hero.position): return
	last_species = species
	picking_distance = 0.0
	picking_steps = 0
	roaming = _encounter_distance(false)
	freeze(true)
	encounter.emit(species)

func _process(delta: float) -> void:
	_follow_pets(delta)
	var over := "" if blocked or _in_battle or get_viewport().gui_get_hovered_control() else _at(get_local_mouse_position())
	if _names:
		for key in _hover_tags: _hover_tags[key].visible = key==over
	if daylight: daylight.update_time(profile.minutes,delta,hero.position)
	if _names and not _in_battle:
		# Fade the entire caption before its first or last letter is clipped.
		var screen := get_viewport_rect().size
		var name_size: Vector2 = signs.hero.get_minimum_size()
		var title_bounds := Rect2(signs.hero.get_global_rect().get_center() - name_size*.5,name_size)
		if working: title_bounds = title_bounds.merge(work_tag.get_global_rect())
		for label: Label in signs.values():
			if not label.visible: continue
			var center := label.get_global_transform_with_canvas() * (label.size*.5)
			var ink := label.get_minimum_size()
			var caption := Rect2(label.get_global_rect().get_center()-ink*.5,ink)
			if working and label != signs.hero and title_bounds.intersects(caption):
				label.modulate.a = 0
				continue
			var margin := center.min(screen-center) - ink*camera.zoom*.5
			label.modulate.a = clampf(minf(margin.x,margin.y)/12.0,0.0,1.0)
	if blocked: return
	if _cursor != over:
		_cursor = over
		queue_redraw()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not over.is_empty() else Input.CURSOR_ARROW)
	_fade_scenery(delta*4)

func _fade_scenery(step: float) -> void:
	for prop in large:
		var offset := prop.position-hero.position
		if prop is GionProp: offset.x += prop.sprite.position.x
		var covers: bool = offset.y>0 and offset.y<prop.height-8 and absf(offset.x)<prop.width*0.5
		prop.modulate.a = move_toward(prop.modulate.a,0.34 if covers else 1.0,step)

func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _draw() -> void:
	if _in_battle or not area: return
	if area.id in Areas.ROOM_PARENTS:
		for i in 3:
			var y:=705+i*8
			draw_polyline(PackedVector2Array([Vector2(749,y),Vector2(768,y+5),Vector2(787,y)]),Color("82ffe6"),2.0,true)
	if area.id=="town":
		var locked := profile.quest!="complete"
		var tint := Color("#f1ad64") if locked else Color("#82ffe6")
		for i in 3:
			var p := Vector2(768,757+i*9)
			draw_polyline(PackedVector2Array([p+Vector2(-17,0),p+Vector2(0,5),p+Vector2(17,0)]),tint,2.0,true)
		if locked:
			for x in [697,839]:
				draw_line(Vector2(x,762),Vector2(x,728),Color("#8b512f"),6)
				draw_circle(Vector2(x,728),6,Color("#ffce72"))
			draw_polyline(PackedVector2Array([Vector2(697,730),Vector2(768,745),Vector2(839,730)]),Color("#ffc778"),3.5,true)
	if _cursor != "" and _names:
		var mark:Dictionary=area.points[_cursor]
		var focus: Vector2 = area.approach_point(_cursor) if _cursor in area.thresholds else mark.get("sign",mark.pos)
		draw_set_transform(focus,0,Vector2(1,0.42))
		draw_arc(Vector2.ZERO,25,0,TAU,40,Color("#4a302c98"),4,true)
		draw_arc(Vector2.ZERO,25,0,TAU,40,Color("#fff19d"),2,true)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if path.is_empty(): return
	var glow := Color("#fff195") if arrival else Color("#a2fffb")
	draw_set_transform(marker,0,Vector2(1,0.52))
	var pulse := fmod(travel_time*1.85,1.0)
	draw_arc(Vector2.ZERO,16,0,TAU,48,Color("#39202d9c"),4,true)
	draw_arc(Vector2.ZERO,16,0,TAU,48,glow,2,true)
	draw_arc(Vector2.ZERO,16+15*pulse,0,TAU,48,Color(glow,1.0-pulse),2,true)
	for i in 4:
		var outer := Vector2.from_angle(i*PI*.5+travel_time*1.8)
		draw_colored_polygon(PackedVector2Array([outer*9,outer*3+outer.orthogonal()*2.5,Vector2.ZERO,outer*3-outer.orthogonal()*2.5]),glow)
