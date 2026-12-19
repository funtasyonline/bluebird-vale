extends Control
signal action(key: String)
signal player_action(key: String)
signal filters_changed
signal route(key: String)
const S = preload("res://scripts/skin.gd")
const Areas = preload("res://scripts/areas.gd")
const MapView = preload("res://scripts/minimap.gd")
const AtlasView = preload("res://scripts/world_atlas.gd")
const Panels = preload("res://scripts/panels.gd")
var world
var panels := Panels.new()
var chat: LineEdit
const Art = preload("res://scripts/hud_art.gd")
const Data = preload("res://scripts/profile.gd")
var conversation := preload("res://scripts/conversation.gd").new()
var bar := preload("res://scripts/action_bar.gd").new()
const Tools = preload("res://scripts/field_tools.gd")
var tools := Tools.new()
var books: Panel
var _tools: Array[Tools] = []
var log_text: Panel
var level_button: Button
var glow: Tween
var dial: Control
var day := true
var xp: ProgressBar
var xp_text: Label
var requests := {}
var crosses := {}
var unread: Label
var satiety_hint: Control
var effects_button: Button
var class_hint := ""
var level_phase := 0
var gauges: Array[ProgressBar] = []
var gauge_text: Array[Label] = []
var quest: Button
var map_panel: Panel
var map_view: MapView
var mode := 0
var overview_scroll: ScrollContainer
var coords: Label
var time_label: Label
var guide: Panel
var phase := 0.0
var title: Label
var portrait := preload("res://scripts/actor.gd").new()
var ribbon: Panel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top()
	add_child(conversation)
	conversation.build(world.profile)
	conversation.position = Vector2(6,size.y-conversation.size.y-6)
	conversation.set_anchors_preset(PRESET_BOTTOM_LEFT)
	conversation.action.connect(action.emit)
	chat = conversation.edit
	log_text = conversation.mask
	S.place(self,bar,Rect2(size.x-374,size.y-52,368,46))
	bar.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	bar.build(world.profile)
	bar.chosen.connect(action.emit)
	bar.notice.connect(panels.changed.emit)
	_create_map()
	panels.profile = world.profile
	add_child(panels)
	panels.child_order_changed.connect(_fit_history,CONNECT_DEFERRED)
	_register_tool(tools)
	get_viewport().size_changed.connect(_clamp_panels)
	_fit_history()
	refresh()

func _top() -> void:
	# Three independent instruments leave the skyline visible on wide displays.
	var top := Art.plate(self,Rect2(7,7,224,63))
	var face := Art.keycap(top,Rect2(6,6,51,51),"","Attributes",action.emit.bind("status"),"glass")
	var crop := Control.new()
	crop.mouse_filter = MOUSE_FILTER_IGNORE
	crop.clip_contents = true
	S.place(face,crop,Rect2(2,2,47,47))
	crop.add_child(portrait)
	portrait.preview = true
	portrait.facing = 0
	ribbon = S.plate(face,Rect2(0,33,51,18),"key")
	ribbon.mouse_filter = MOUSE_FILTER_IGNORE
	title = S.label(ribbon,Rect2(0,0,51,18),"",11,S.GOLD,true,true)
	for i in 3:
		var y := 6 + 18*i
		var caption: String = ["HP","MP","Food"][i]
		S.label(top,Rect2(58,y-1,39,17),caption,11,S.CREAM,true)
		gauges.append(Art.meter(top,Rect2(98,y,119,15),["green","blue","food"][i]))
		var value := S.label(top,Rect2(98,y-2,119,18),"",11,Color.WHITE,true)
		value.add_theme_constant_override("outline_size",3)
		gauge_text.append(value)
	satiety_hint = Control.new()
	S.place(top,satiety_hint,Rect2(59,40,160,19))
	level_button = Art.keycap(top,Rect2(227,5,51,51),"","Level Up",action.emit.bind("level"),"gold")
	level_button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	level_button.accessibility_name = "Level Up"
	level_button.draw.connect(_draw_level)
	level_button.hide()
	effects_button = S.button(self,Rect2(0,98,139,25),"",action.emit.bind("status"))
	effects_button.add_theme_font_size_override("font_size",12)
	effects_button.hide()
	var clock := Art.plate(self,Rect2(roundf(size.x*.5)-109,7,235,56))
	clock.set_anchors_preset(PRESET_CENTER_TOP)
	dial = Control.new()
	S.place(clock,dial,Rect2(7,6,44,44))
	dial.draw.connect(func(): Art.sky(dial,day))
	dial.tooltip_text = "Daylight from 06:00 to 18:00"
	time_label = S.label(clock,Rect2(51,4,180,23),"",12,S.CREAM,true,true)
	S.label(clock,Rect2(53,27,35,20),"EXP",11,S.GOLD,true)
	xp = Art.meter(clock,Rect2(91,30,135,15),"xp")
	xp_text = S.label(clock,Rect2(91,28,135,18),"",11,Color.WHITE,true)
	xp_text.add_theme_constant_override("outline_size",3)
	var social := Art.plate(self,Rect2(size.x-268,7,261,52))
	social.set_anchors_preset(PRESET_TOP_RIGHT)
	for i in 6:
		var key: String = ["mail","journal","Party","Trade","PvP","album"][i]
		var tip: String = ["Pigeon mail","Quest journal · J","Join party","Trade","PvP","Cards & dolls"][i]
		var b := Art.keycap(social,Rect2(6+i*42,6,40,40),key,tip,action.emit.bind(key) if key=="journal" else show_tool.bind(key))
		if key=="album":
			b.pressed.disconnect(show_tool.bind("album"))
			b.pressed.connect(func(): books.visible=not books.visible)
			books=Art.plate(social,Rect2(212,51,48,94),"rim")
			books.z_index=5
			books.hide()
			for j in 2:
				var pick := Art.keycap(books,Rect2(4,4+43*j,40,40),"",["Card book","Doll book"][j],_album.bind(j==1))
				preload("res://scripts/keepsakes.gd").menu_icon(pick,j==1)
		if key=="journal": b.name="Journal"
		if i==0:
			unread = S.label(b,Rect2(20,21,20,17),"",13,S.GOLD,true,true)
			unread.add_theme_constant_override("outline_size",5)
		if key in Data.REQUESTS:
			requests[key] = b
			crosses[key] = Art.reject_mark(b)
			b.gui_input.connect(_request_input.bind(key))
	quest = S.button(self,Rect2(size.x*.5-156,67,312,26),"",action.emit.bind("objective"))
	quest.set_anchors_preset(PRESET_CENTER_TOP)
	quest.add_theme_stylebox_override("normal",S.box(Color("#4d2d1cec"),Color("#bc9d68d0"),5))
	quest.add_theme_font_size_override("font_size",12)
	quest.add_theme_color_override("font_color",Color("#ffdc94"))
	quest.clip_text=true
	quest.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	quest.tooltip_text = "Walk to the current objective"

func _draw_level() -> void:
	var b := level_button

	var shine := Color("fff6bc") if level_phase%2==0 else Color("f4bf56")
	b.draw_texture_rect(S.Paint.icon("medal"),Rect2(5,-1,41,36),false,shine)
	b.draw_string(S.DISPLAY_FACE,Vector2(2,45),"LV UP",HORIZONTAL_ALIGNMENT_CENTER,47,12,Color("fff3bf"))

func _request_input(event: InputEvent,key: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		requests[key].accept_event()
		if not world.profile.toggle_preference(key): panels.changed.emit(world.profile.error_message)
		refresh()

func _album(dolls: bool, page := -1) -> void:
	books.hide()
	for tool in _tools:
		if tool.current=="album": tool.close()
	show_tool("album",dolls,page)

func show_tool(key: String, dolls := false, page := -1) -> void:
	if is_instance_valid(books): books.hide()
	if key in requests:
		player_action.emit(key)
		return
	close_guide()
	if mode==1: set_map(0)
	var available: Tools
	for window in _tools:
		if window.current == key or (key=="mail" and window.current in ["letter","write"]):
			window.close()
			return
		if key in ["channel","mask"] and window.current in ["channel","mask"]:
			window.close()
		if window.current.is_empty(): available = window
	if not available:
		available = Tools.new()
		_register_tool(available)
		available.party_slots = tools.party_slots
		available.post = tools.post
	tools = available
	if key=="album":
		tools.album_dolls=dolls
		tools.album_page=maxi(0,page)
		tools.album_enlarged=page>=0
	tools.open(key)

func _register_tool(window: Tools) -> void:
	_tools.append(window)
	add_child(window)
	window.setup(self)
	window.filters_changed.connect(func(): filters_changed.emit())

func reading_letter() -> bool:
	return _tools.any(func(window): return window.current == "letter")

func refresh_inbox() -> void:
	for window in _tools:
		if window.current == "mail": window.open("mail")
	refresh()

func close_tools() -> void:
	for window in _tools: window.close()

func _clamp_panels() -> void:
	_fit_history()
	if mode==0 and map_panel.size.x!=_map_width():
		var at := map_panel.position
		_create_map()
		map_panel.position = at
	if is_instance_valid(map_panel):
		if mode==1:
			var extent := _overview_extent()
			if map_panel.size != extent:
				var previous := map_panel.position
				var scroll := overview_scroll.scroll_vertical
				var selected := get_node_atlas().selected
				var origin := get_node_atlas().origin
				_create_map()
				map_panel.position = previous
				get_node_atlas().origin = origin
				get_node_atlas().select(selected)
				overview_scroll.set_deferred("scroll_vertical",scroll)
		map_panel.position=map_panel.position.clamp(Vector2.ZERO,(get_viewport_rect().size-map_panel.size).max(Vector2.ZERO))
	if is_instance_valid(guide): guide.position=guide.position.clamp(Vector2.ZERO,get_viewport_rect().size-guide.size)

func _fit_history() -> void:
	if not is_inside_tree(): return
	var bottom := 0.0
	for key in panels.windows:
		if key != "bag": bottom = maxf(bottom,panels.windows[key].get_rect().end.y)
	conversation.fit_history(get_viewport_rect().size,bottom)

func _map_width() -> float:
	return 174.0 if get_viewport_rect().size.x < 900 else 182.0

func refresh() -> void:
	var p = world.profile
	# Only the first 31 pixels of the crop are above the level ribbon.
	var framed_height := 56 if p.equipment.has("head") else 64
	portrait.position = Vector2(24,framed_height)
	portrait.setup(p.race.to_lower(),framed_height,p.dye,p)
	var available: int = p.unspent_points()
	title.text = ("+%d" % available) if available else ("Lv %d" % p.level)
	ribbon.add_theme_stylebox_override("panel",S.frame("amber" if available else "key"))
	title.add_theme_color_override("font_color",Color.WHITE if available else S.GOLD)
	title.add_theme_constant_override("outline_size",0 if available else 2)
	var next_classes: Dictionary = p.class_options()
	var can_advance: bool = not next_classes.is_empty() and p.level >= next_classes.values()[0]
	class_hint = "Class change available · Ctrl+X" if can_advance else "Class skills · Ctrl+X"
	level_button.visible = available > 0
	level_button.tooltip_text = "Level up · %d points available"%available
	if can_advance: level_button.tooltip_text+="\n"+class_hint
	if available>0 and not glow:
		glow = level_button.create_tween().set_loops()
		glow.tween_callback(func():
			level_phase = (level_phase+1)%6
			level_button.queue_redraw())
		glow.tween_interval(.38)
	elif available==0 and glow:
		glow.kill()
		glow = null
	quest.text = "◆   "+p.objective()
	quest.tooltip_text = p.objective()+"\nWalk to the current objective"
	quest.visible = p.preferences.objective and not world.working and p.Quests.active(p)!=""
	for key in requests:
		var reject: bool = not p.preferences[key]
		crosses[key].visible = reject
		requests[key].tooltip_text = "%s requests · %s\nRight-click a nearby player first.\nRight-click this icon to %s requests." % [key,"Decline" if reject else "Allow","allow" if reject else "decline"]
	var count: int = p.inbox.filter(func(letter): return letter.unread).size()
	unread.text = str(count) if count else ""
	xp.max_value = p.xp_needed()
	xp.value = p.xp
	var progress := "%d / %d" % [p.xp,p.xp_needed()]
	var percent := "%d%%" % floori(xp.ratio*100.)
	xp_text.text = progress+"   ·   "+percent if progress.length() <= 13 else "XP   "+percent
	xp.tooltip_text = progress+" XP"
	if p.level >= Data.Progression.MAX_LEVEL: xp_text.text = "Maximum level"
	for i in 3:
		var val: int = [p.hp,p.mp,p.satiety][i]
		var cap: int = [p.max_hp(),p.max_mp(),100][i]
		gauges[i].max_value=cap
		gauges[i].value=val
		gauge_text[i].text = "%d / %d" % [val,cap]
	satiety_hint.tooltip_text = "Full" if p.satiety == 100 else "Right-click food in your inventory to recover HP."
	if p.food_ticks > 0: satiety_hint.tooltip_text += "\nRecovering %d HP over %d seconds" % [p.food_healing,p.food_ticks*5-p.minutes%5]
	panels.refresh_pet_upkeep()
	refresh_effects(int(Time.get_unix_time_from_system()))
	_update_map()

func refresh_effects(now: int) -> void:
	var active: Dictionary = world.profile.buffs
	effects_button.visible = not active.is_empty()
	if active.is_empty(): return
	var first: int = active.values().min() - now
	var tips := PackedStringArray()
	for id in active:
		var seconds := Data.Buffs.remaining(active,id,now)
		tips.append("%s  ·  %s  ·  %d:%02d left" % [id,Data.Buffs.description(id),floori(seconds/60.),seconds%60])
	first = maxi(first,0)
	effects_button.text = "%d %s  ·  %d:%02d" % [active.size(),"effect" if active.size()==1 else "effects",floori(first/60.),first%60]
	effects_button.tooltip_text = "\n".join(tips)
	panels.refresh_timers(now)

func _update_map() -> void:
	var minutes: int = world.profile.minutes
	var hour := floori(minutes/60.)%24
	var days := floori(minutes/1440.)
	var season: String = ["Spring","Summer","Autumn","Winter"][floori(days/30.)%4]
	time_label.text = "Year %d   ·   %s %02d   ·   %02d:%02d" % [1+floori(days/120.),season,days%30+1,hour,minutes%60]
	var daylight := hour>=6 and hour<18
	if day!=daylight:
		day=daylight
		dial.queue_redraw()
	if mode==2: return
	var pos: Vector2i = world.cell(world.hero.position)
	if world.area.id=="gion": pos=Vector2i((world.hero.position/Areas.Gion.TILE).round())
	coords.text = "%d, %d" % [pos.x,pos.y]
	if mode==0 and world.area.id=="gion" and world.area.wild_at(world.hero.position): coords.text = "Wild grass  ·  "+coords.text
	map_view.queue_redraw()

func _overview_extent() -> Vector2:
	var viewport := get_viewport_rect().size
	return Vector2(minf(754,viewport.x-16),minf(792,viewport.y-78))

func get_node_atlas() -> AtlasView:
	return overview_scroll.get_node("MapContent/WorldAtlas") as AtlasView

func _create_map() -> void:
	effects_button.position.x = 13 + _map_width()
	if is_instance_valid(map_panel):
		map_panel.hide()
		map_panel.queue_free()
	var extent := _overview_extent()
	var rect := Rect2(7,76,_map_width(),132) if mode!=1 else Rect2((size.x-extent.x)/2,58,extent.x,extent.y)
	map_panel = S.plate(self,rect,"azure")
	if mode == 0 and panels.is_inside_tree(): move_child(map_panel,panels.get_index())
	map_panel.set_meta("layout_key","overview" if mode==1 else "minimap")
	var map_title := S.titlebar(map_panel,"",set_map.bind(2))
	map_title.clip_text = true
	map_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	map_title.text = "Area overview" if mode==1 else Areas.TITLES[world.area.id]
	if mode==0:
		map_title.position.x=7
		map_title.size.x=rect.size.x-45
		map_title.add_theme_font_size_override("font_size",12 if map_title.text.length()>16 else 13)
	if world.area.id in Areas.CustomMaps.exits: map_title.get_parent().tooltip_text = Areas.TITLES[world.area.id]
	map_view = MapView.new()
	map_view.clip_contents=true
	map_view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	map_view.world=world
	map_view.overview=mode==1
	map_view.selected.connect(_route)
	map_view.grass_selected.connect(_walk_to_grass)
	if mode==1:
		overview_scroll = ScrollContainer.new()
		overview_scroll.name = "OverviewScroll"
		overview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		overview_scroll.follow_focus = true
		S.place(map_panel,overview_scroll,Rect2(6,28,rect.size.x-12,rect.size.y-34))
		var content := VBoxContainer.new()
		content.name = "MapContent"
		content.size_flags_horizontal = SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation",8)
		overview_scroll.add_child(content)
		map_view.custom_minimum_size.y = 314
		content.add_child(map_view)
		var atlas := AtlasView.new()
		content.add_child(atlas)
		atlas.setup(world.area.id)
		var jump_atlas := S.button(map_title.get_parent(),Rect2(4,1,104,20),"World atlas ↓",func():
			overview_scroll.scroll_vertical = roundi(atlas.position.y)
		)
		jump_atlas.name = "JumpToAtlas"
		jump_atlas.focus_mode = FOCUS_ALL
		jump_atlas.tooltip_text = "Scroll to the interactive world atlas"
	else:
		overview_scroll = null
		S.place(map_panel,map_view,Rect2(4,25,rect.size.x-8,rect.size.y-47))
	coords = S.label(map_panel,Rect2(3,rect.size.y-22,rect.size.x-6,20),"",12,S.GOLD,true)
	coords.visible = mode==0
	map_panel.visible=mode!=2
	_update_map()

func set_map(value: int) -> void:
	mode=value
	_create_map()

func _route(key: String) -> void:
	if mode==1: set_map(0)
	close_guide()
	route.emit(key)

func _walk_to_grass(destination: Vector2) -> void:
	if world.navigate(destination):
		set_map(0)
		close_guide()

func toggle_guide() -> void:
	if close_guide(): return
	guide = S.plate(self,Rect2((size.x-478)/2,112,478,353),"indigo")
	S.titlebar(guide,"NPC Guide",close_guide)
	var scroll:=ScrollContainer.new()
	S.place(guide,scroll,Rect2(6,34,466,308))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var list:=Control.new()
	scroll.add_child(list)
	var index := 0
	for key in Areas.NPCS:
		var n: Array = Areas.npc_for(key,world.profile)
		if (world.area.id=="gion" or world.area.id in Areas.Rooms.ROOMS) != (n[2]=="gion"): continue
		var at: Vector2i = world.cell(n[3])
		if n[2]=="gion": at=Vector2i((n[3]/Areas.Gion.TILE).round())
		var y := index*31
		var here: bool = n[2]==world.area.id
		var who := S.label(list,Rect2(15,y,170,26),"",12,S.GOLD if here else S.CREAM)
		var where := S.label(list,Rect2(190,y,115,26),"",12)
		for field in [who,where]:
			field.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			field.mouse_filter = Control.MOUSE_FILTER_PASS
		who.text = n[0]+" · "+n[1]
		who.tooltip_text = who.text
		where.text = Areas.TITLES[n[2]]
		where.tooltip_text = where.text
		S.label(list,Rect2(307,y,77,26),"%d, %d" % [at.x,at.y],12,S.CREAM,true)
		if here: S.button(list,Rect2(391,y,55,25),"Walk",_route.bind(key),true)
		index+=1
	list.custom_minimum_size=Vector2(448,index*31)

func close_guide() -> bool:
	if not is_instance_valid(guide): return false
	guide.hide()
	guide.queue_free()
	guide=null
	return true

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	phase += delta
	if phase>0.14:
		phase=0.0
		_update_map()
