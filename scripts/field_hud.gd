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
var log_text: Label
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
	var top := S.plate(self,Rect2(0,0,size.x,44),"azure")
	top.set_anchors_preset(PRESET_TOP_WIDE)
	var status := S.button(top,Rect2(5,4,44,35),"",action.emit.bind("status"))
	status.tooltip_text = "Player Status  ·  Ctrl+Z"
	title = S.label(status,Rect2(0,0,44,35),"",13,S.GOLD,true,true)
	for i in 3:
		var y := 3+i*12
		S.label(top,Rect2(55,y-1,24,15),["HP","MP","XP"][i],10,S.CREAM,true)
		gauges.append(S.bar(top,Rect2(80,y+2,106,10),1,1,[Color("#d6524a"),Color("#398cea"),Color("#42a489")][i]))
		gauge_text.append(S.label(top,Rect2(80,y-2,106,16),"",10,S.CREAM,true))
	var local := Time.get_datetime_dict_from_system()
	S.tex(top,Rect2(195,7,29,29),S.texture("sun" if local.hour in range(6,19) else "moon"))
	time_label = S.label(top,Rect2(225,4,46,35),"",13,S.GOLD,true)
	var location := S.label(top,Rect2((top.size.x-232)/2,0,232,24),Areas.TITLES[world.area.id],16,S.CREAM,true,true)
	location.set_anchors_preset(PRESET_CENTER_TOP)
	for i in 6:
		var key: String = ["guide","map","bag","book","collection","dove"][i]
		var icon: String = ["chat","map","bag","book","egg","dove"][i]
		var tip: String = ["NPC Guide","Area map  ·  Ctrl+N","Inventory  ·  I","Pet List  ·  P","Pet Collection","Switch traveler  ·  Esc"][i]
		var b := S.icon(top,Rect2(top.size.x-228+37*i,5,33,33),icon,tip,action.emit.bind(key))
		b.set_anchors_preset(PRESET_TOP_RIGHT)
	quest = S.button(self,Rect2(size.x/2-128,21,256,21),"",action.emit.bind("objective"))
	quest.set_anchors_preset(PRESET_CENTER_TOP)
	quest.add_theme_font_size_override("font_size",11)
	quest.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	quest.tooltip_text = "Walk to your next objective"
	quest.add_theme_color_override("font_color",S.GOLD)
	chat = S.dock(self, action.emit)
	log_text = S.label(self,Rect2(9,size.y-123,size.x-18,60),"",13,Color("#fff2c2"))
	log_text.set_anchors_preset(PRESET_BOTTOM_WIDE)
	log_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	log_text.clip_text = true
	_create_map()
	panels.profile = world.profile
	add_child(panels)
	get_viewport().size_changed.connect(_clamp_panels)
	refresh()

func _clamp_panels() -> void:
	if is_instance_valid(map_panel):
		map_panel.position=map_panel.position.clamp(Vector2.ZERO,get_viewport_rect().size-map_panel.size)
	if is_instance_valid(guide): guide.position=guide.position.clamp(Vector2.ZERO,get_viewport_rect().size-guide.size)

func refresh() -> void:
	var p = world.profile
	title.text = "Lv %d" % p.level
	quest.text = "◆   "+p.objective()
	for i in 3:
		var val: int = [p.hp,p.mp,p.xp][i]
		var cap: int = [p.max_hp(),p.max_mp(),24*p.level][i]
		gauges[i].max_value=cap
		gauges[i].value=val
		gauge_text[i].text = "%d / %d" % [val,cap]
	_update_map()

func _update_map() -> void:
	time_label.text = Time.get_time_string_from_system().left(5)
	if mode==2: return
	var pos: Vector2i = world.cell(world.hero.position)
	coords.text = "%d, %d" % [pos.x,pos.y]
	if mode==1: coords.text += "     •     Select a pin to walk there     •     Gold marks your objective"
	map_view.queue_redraw()

func _create_map() -> void:
	if is_instance_valid(map_panel):
		map_panel.hide()
		map_panel.queue_free()
	var rect := Rect2(5,48,137,125) if mode!=1 else Rect2((size.x-624)/2,100,624,344)
	map_panel = S.plate(self,rect,"azure")
	S.titlebar(map_panel,"Area overview" if mode==1 else "Minimap",set_map.bind(2))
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
		var at: Vector2i = world.cell(n[3])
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
