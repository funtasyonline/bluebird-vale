extends Control
signal action(key: String)
signal route(key: String)
const S = preload("res://scripts/skin.gd")
const Areas = preload("res://scripts/areas.gd")
const MapView = preload("res://scripts/minimap.gd")
const Panels = preload("res://scripts/panels.gd")
var world
var panels := Panels.new()
var chat: LineEdit
const Art = preload("res://scripts/hud_art.gd")
const Data = preload("res://scripts/profile.gd")
var conversation := preload("res://scripts/conversation.gd").new()
var bar := preload("res://scripts/action_bar.gd").new()
var tools := preload("res://scripts/field_tools.gd").new()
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
var meal_button: Button
var gauges: Array[ProgressBar] = []
var gauge_text: Array[Label] = []
var quest: Button
var map_panel: Panel
var map_view: MapView
var mode := 0
var coords: Label
var time_label: Label
var guide: Panel
var phase := 0.0
var title: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top()
	add_child(conversation)
	conversation.build(world.profile)
	conversation.position = Vector2(0,size.y-161)
	conversation.set_anchors_preset(PRESET_BOTTOM_LEFT)
	conversation.action.connect(action.emit)
	chat = conversation.edit
	log_text = conversation.mask
	S.place(self,bar,Rect2(size.x-368,size.y-46,368,46))
	bar.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	bar.build(world.profile)
	bar.chosen.connect(action.emit)
	bar.notice.connect(panels.changed.emit)
	_create_map()
	panels.profile = world.profile
	add_child(panels)
	add_child(tools)
	tools.setup(self)
	get_viewport().size_changed.connect(_clamp_panels)
	refresh()

func _top() -> void:
	var top := Art.plate(self,Rect2(0,0,size.x,48))
	top.set_anchors_preset(PRESET_TOP_WIDE)
	for i in 3:
		var y := 4 + 13*i
		var label: String = ["HP","MP","Food"][i]
		var name_tag := S.label(top,Rect2(2,y-2,34,16),label,10,S.CREAM,true)
		name_tag.add_theme_constant_override("outline_size",3)
		gauges.append(Art.meter(top,Rect2(36,y,103,12),["green","blue","food"][i]))
		var value := S.label(top,Rect2(36,y-2,103,16),"",10,Color.WHITE,true)
		value.add_theme_constant_override("outline_size",3)
		gauge_text.append(value)
	meal_button = S.button(top,Rect2(3,29,137,14),"",action.emit.bind("eat"))
	for state in ["normal","pressed","hover"]:
		meal_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	level_button = Art.keycap(top,Rect2(145,4,48,39),"","Attributes",action.emit.bind("status"),"glass")
	title = S.label(level_button,Rect2(0,0,48,38),"",12,S.CREAM,true,true)
	dial = Control.new()
	S.place(top,dial,Rect2(198,2,43,43))
	dial.draw.connect(func(): Art.sky(dial,day))
	dial.tooltip_text = "Daylight from 06:00 to 18:00"
	var calendar := Art.plate(top,Rect2(246,4,size.x-470,21),"paper")
	calendar.set_anchors_preset(PRESET_TOP_WIDE)
	time_label = S.label(calendar,Rect2(0,0,calendar.size.x,21),"",13,S.INK,true,true)
	time_label.set_anchors_preset(PRESET_TOP_WIDE)
	xp = Art.meter(top,Rect2(246,27,size.x-470,15),"xp")
	xp.set_anchors_preset(PRESET_TOP_WIDE)
	xp_text = S.label(top,Rect2(246,26,size.x-470,17),"",11,Color.WHITE,true)
	xp_text.set_anchors_preset(PRESET_TOP_WIDE)
	S.label(top,Rect2(252,26,32,17),"EXP",11,S.GOLD)
	for i in 5:
		var key: String = ["mail","Party","Trade","PvP","album"][i]
		var tip: String = ["Pigeon mail","Join party","Trade","PvP","Cards & dolls"][i]
		var b := Art.keycap(top,Rect2(size.x-215+i*42,4,40,39),key,tip,show_tool.bind(key))
		b.set_anchors_preset(PRESET_TOP_RIGHT)
		if i==0:
			unread = S.label(b,Rect2(20,21,20,17),"",13,S.GOLD,true,true)
			unread.add_theme_constant_override("outline_size",5)
		if key in Data.REQUESTS:
			requests[key] = b
			crosses[key] = Art.reject_mark(b)
			b.gui_input.connect(_request_input.bind(key))
	quest = S.button(self,Rect2(size.x/2-135,49,270,23),"",action.emit.bind("objective"))
	quest.set_anchors_preset(PRESET_CENTER_TOP)
	quest.add_theme_stylebox_override("normal",S.box(Color("#142749bd"),Color("#f6ce80ba"),7))
	quest.add_theme_font_size_override("font_size",11)
	quest.add_theme_color_override("font_color",Color("#ffe29b"))
	quest.tooltip_text = "Walk to the current objective"

func _request_input(event: InputEvent,key: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		requests[key].accept_event()
		if not world.profile.toggle_preference(key): panels.changed.emit(world.profile.error_message)
		refresh()
		if tools.current==key: tools.open(key)

func show_tool(key: String) -> void:
	close_guide()
	bar.close_picker()
	if mode==1: set_map(0)
	if tools.current==key: tools.close()
	else: tools.open(key)

func _clamp_panels() -> void:
	if is_instance_valid(map_panel):
		map_panel.position=map_panel.position.clamp(Vector2.ZERO,get_viewport_rect().size-map_panel.size)
	if is_instance_valid(guide): guide.position=guide.position.clamp(Vector2.ZERO,get_viewport_rect().size-guide.size)

func refresh() -> void:
	var p = world.profile
	var available: int = p.remaining_points()
	title.text = ("Lv %d\n+%d" % [p.level,available]) if available else ("Lv %d" % p.level)
	title.add_theme_color_override("font_color",S.INK if available else S.CREAM)
	title.add_theme_constant_override("outline_size",0 if available else 2)
	level_button.tooltip_text = "Attributes · %d points available" % available
	if available>0 and not glow:
		level_button.add_theme_stylebox_override("normal",Art.face("gold"))
		glow = level_button.create_tween().set_loops()
		glow.tween_property(level_button,"self_modulate",Color(1.6,1.36,.78),.42)
		glow.tween_property(level_button,"self_modulate",Color(.78,.65,.46),.42)
	elif available==0 and glow:
		glow.kill()
		glow = null
		level_button.self_modulate = Color.WHITE
		level_button.add_theme_stylebox_override("normal",Art.face("glass"))
	quest.text = "◆   "+p.objective()
	quest.visible = p.preferences.objective
	for key in requests:
		var reject: bool = not p.preferences[key]
		crosses[key].visible = reject
		requests[key].tooltip_text = "%s requests · %s\nRight-click to %s by default." % [key,"Decline" if reject else "Allow","allow" if reject else "decline"]
	var count: int = p.inbox.filter(func(letter): return letter.unread).size()
	unread.text = str(count) if count else ""
	xp.max_value = p.level*24
	xp.value = p.xp
	xp_text.text = "%d / %d   ·   %d%%" % [p.xp,p.level*24,floori(xp.ratio*100.)]
	for i in 3:
		var val: int = [p.hp,p.mp,p.satiety][i]
		var cap: int = [p.max_hp(),p.max_mp(),100][i]
		gauges[i].max_value=cap
		gauges[i].value=val
		gauge_text[i].text = "%d / %d" % [val,cap]
	meal_button.tooltip_text = "Satiety · %d meals left\nClick to eat (+30). Refill at Ivo’s fountain." % p.meals
	_update_map()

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
	if mode==1: coords.text += "     •     Select a pin to walk there     •     Gold marks your objective"
	map_view.queue_redraw()

func _create_map() -> void:
	if is_instance_valid(map_panel):
		map_panel.hide()
		map_panel.queue_free()
	var rect := Rect2(4,51,167,140) if mode!=1 else Rect2((size.x-624)/2,100,624,344)
	map_panel = S.plate(self,rect,"azure")
	S.titlebar(map_panel,"Area overview" if mode==1 else Areas.TITLES[world.area.id],set_map.bind(2))
	map_view = MapView.new()
	map_view.world=world
	map_view.overview=mode==1
	map_view.selected.connect(_route)
	S.place(map_panel,map_view,Rect2(4,25,rect.size.x-8,rect.size.y-47))
	coords = S.label(map_panel,Rect2(3,rect.size.y-22,rect.size.x-6,20),"",12,S.GOLD,true)
	map_panel.visible=mode!=2
	_update_map()

func set_map(value: int) -> void:
	mode=value
	_create_map()

func _route(key: String) -> void:
	if mode==1: set_map(0)
	close_guide()
	route.emit(key)

func toggle_guide() -> void:
	if close_guide(): return
	guide = S.plate(self,Rect2((size.x-478)/2,112,478,353),"indigo")
	S.titlebar(guide,"NPC Guide",close_guide)
	var index := 0
	for key in Areas.NPCS:
		var n: Array = Areas.NPCS[key]
		if (world.area.id=="gion") != (n[2]=="gion"): continue
		var at: Vector2i = world.cell(n[3])
		if n[2]=="gion": at=Vector2i((n[3]/Areas.Gion.TILE).round())
		var y := 32+index*31
		var here: bool = n[2]==world.area.id
		S.label(guide,Rect2(15,y,170,26),n[0]+" · "+n[1],12,S.GOLD if here else S.CREAM)
		S.label(guide,Rect2(190,y,140,26),Areas.TITLES[n[2]],12)
		S.label(guide,Rect2(319,y,77,26),"%d, %d" % [at.x,at.y],12,S.CREAM,true)
		if here: S.button(guide,Rect2(405,y,61,25),"Walk",_route.bind(key),true)
		index+=1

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
