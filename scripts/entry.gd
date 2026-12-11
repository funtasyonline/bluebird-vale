extends Control
signal enter_world(traveler)
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
var draft := Data.new()
var stage := ""
var selected := 0
var pages: Array = []
var slot_buttons: Array[Button] = []
var slot_note: Label
var name_edit: LineEdit
var preview: TextureRect
var stats_labels: Array[Label] = []
var plus_buttons: Array[Button] = []
var minus_buttons: Array[Button] = []
var points_left: Label
var option_labels: Dictionary = {}
var job_note: Label
var local_profile := "Guest"

func _ready() -> void:
	size = Vector2(1152,768)
	realm()

func clean() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	slot_buttons.clear()
	stats_labels.clear()
	plus_buttons.clear()
	minus_buttons.clear()
	option_labels.clear()

func realm() -> void:
	clean()
	stage = "realm"
	S.tex(self,Rect2(0,0,1152,768),preload("res://assets/quilt.webp"),true)
	S.shade(self,0.18)
	var signboard := S.panel(self,Rect2(184,92,784,566),Color("#233e42"),Color("#e0c18b"))
	S.tex(signboard,Rect2(44,38,100,104),S.texture("crest"))
	S.label(signboard,Rect2(155,37,590,79),"Bluebird Vale",59,S.GOLD,false,true)
	S.label(signboard,Rect2(159,111,540,25),"Realm selection",19,S.PALE)
	var scene := S.panel(signboard,Rect2(35,168,714,190),S.DEEP)
	S.tex(scene,Rect2(2,2,710,186),preload("res://assets/meadow.webp"),true)
	var tag := S.panel(scene,Rect2(17,104,252,68),Color("#203d3cef"))
	S.label(tag,Rect2(15,4,222,32),"Snow White",25,S.CREAM,false,true)
	S.label(tag,Rect2(16,37,220,22),"Bluebird channel  ·  Local",14,S.PALE)
	S.label(signboard,Rect2(40,381,300,27),"Realm",15,S.PALE)
	S.label(signboard,Rect2(548,381,150,27),"Availability",15,S.PALE)
	var row := S.button(signboard,Rect2(35,415,714,54),"Snow White                                      Local playtest     ›",sign_in,true)
	row.tooltip_text = "Sign in to a local profile"
	S.label(signboard,Rect2(37,495,705,30),"Travelers and progress are saved on this computer.",15,S.PALE,true)

func sign_in() -> void:
	clean()
	stage = "login"
	S.tex(self,Rect2(0,0,1152,768),preload("res://assets/quilt.webp"),true)
	S.shade(self,0.25)
	var frame := S.panel(self,Rect2(250,176,652,409))
	S.tex(frame,Rect2(35,25,70,72),S.texture("crest"))
	S.label(frame,Rect2(119,25,490,61),"Traveler sign-in",35,S.GOLD,false,true)
	S.label(frame,Rect2(40,116,566,30),"Local profile",18,S.CREAM)
	name_edit = LineEdit.new()
	name_edit.text = local_profile
	name_edit.max_length = 32
	name_edit.select_all_on_focus = true
	name_edit.placeholder_text = "Profile name"
	S.place(frame,name_edit,Rect2(40,158,570,47))
	slot_note = S.label(frame,Rect2(41,217,565,51),"Use Guest, or enter a profile name for a separate set of three travelers.",16,S.PALE)
	slot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	S.button(frame,Rect2(40,307,151,48),"‹  Realms",realm)
	S.button(frame,Rect2(350,307,260,48),"Sign in locally  ›",accept_profile,true)
	name_edit.text_submitted.connect(func(_s): accept_profile())

func accept_profile() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a local profile name."
		return
	local_profile = chosen
	slots()

func slots() -> void:
	clean()
	stage = "slots"
	S.tex(self,Rect2(0,0,1152,768),preload("res://assets/meadow.webp"),true)
	S.shade(self,0.32)
	var frame := S.panel(self,Rect2(185,117,782,538))
	S.label(frame,Rect2(36,23,705,58),"Choose a traveler",38,S.CREAM,false,true)
	S.label(frame,Rect2(38,83,705,26),"Snow White   /   Bluebird channel",16,S.PALE)
	pages.clear()
	for i in range(3):
		var traveler := Data.new()
		traveler.local_profile = local_profile
		var exists := traveler.load_profile(i)
		pages.append(traveler if exists else null)
		var card := S.panel(frame,Rect2(35+i*241,138,225,249),S.DEEP)
		S.tex(card,Rect2(42,14,141,135),S.texture(traveler.race.to_lower() if exists else "crest")).modulate.a = 1.0 if exists else 0.36
		S.label(card,Rect2(6,153,213,37),traveler.hero_name if exists else "Blank page",21,S.GOLD,true,true)
		var action := "Continue" if exists else "Create"
		slot_buttons.append(S.button(card,Rect2(22,197,181,37),action,choose_slot.bind(i),exists))
	S.button(frame,Rect2(35,444,160,44),"‹  Profiles",sign_in)
	S.label(frame,Rect2(205,442,535,47),"%s   ·   Three local traveler slots" % local_profile,15,S.PALE,true)

func choose_slot(index: int) -> void:
	selected = index
	if pages[index] != null:
		enter_world.emit(pages[index])
		return
	draft = Data.new()
	draft.slot = index
	draft.local_profile = local_profile
	create_traveler()

func create_traveler() -> void:
	clean()
	stage = "create"
	S.tex(self,Rect2(0,0,1152,768),preload("res://assets/meadow.webp"),true)
	S.label(self,Rect2(316,25,520,67),"New traveler",41,S.CREAM,true,true).add_theme_constant_override("outline_size",6)
	var attributes := S.panel(self,Rect2(58,155,270,338))
	S.label(attributes,Rect2(19,11,232,44),"Attributes",27,S.GOLD,false,true)
	points_left = S.label(attributes,Rect2(162,19,99,31),"",13,S.PALE,true)
	var terms := ["Strength","Dexterity","Intelligence","Charisma","Luck","Constitution"]
	for i in range(6):
		var band := S.panel(attributes,Rect2(14,66+i*41,242,36),Color("#304e4c"),Color("#698478"))
		S.label(band,Rect2(10,0,107,35),terms[i],15)
		minus_buttons.append(S.button(band,Rect2(121,2,32,32),"−",spend.bind(i,-1)))
		stats_labels.append(S.label(band,Rect2(154,0,40,35),"",17,S.GOLD,true))
		plus_buttons.append(S.button(band,Rect2(198,2,32,32),"+",spend.bind(i,1)))
	var wardrobe := S.panel(self,Rect2(816,155,278,338))
	S.label(wardrobe,Rect2(20,11,240,44),"Appearance",27,S.GOLD,false,true)
	var keys := ["Race","Apprenticeship","Cloak dye"]
	for i in range(3):
		var key: String = keys[i]
		var y := 61+i*85
		S.label(wardrobe,Rect2(20,y,238,22),key,14,S.PALE)
		S.button(wardrobe,Rect2(19,y+27,42,37),"‹",cycle.bind(key,-1))
		option_labels[key] = S.label(wardrobe,Rect2(64,y+26,151,38),"",18,S.CREAM,true)
		S.button(wardrobe,Rect2(218,y+27,42,37),"›",cycle.bind(key,1))
	var pedestal := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(64):
		var a := TAU*i/64.0
		pts.append(Vector2(576+cos(a)*113,483+sin(a)*27))
	pedestal.polygon = pts
	pedestal.color = Color("#c9b780")
	add_child(pedestal)
	var rim := Line2D.new()
	rim.points = pts
	rim.closed = true
	rim.width = 4
	rim.default_color = Color("#806747")
	add_child(rim)
	preview = S.tex(self,Rect2(446,200,260,281),S.texture("human"))
	var card := S.panel(self,Rect2(238,530,676,204))
	S.label(card,Rect2(26,12,230,30),"Traveler name",17,S.GOLD)
	name_edit = LineEdit.new()
	name_edit.text = draft.hero_name
	name_edit.max_length = 16
	name_edit.select_all_on_focus = true
	name_edit.text_changed.connect(func(_s): slot_note.text = "")
	name_edit.add_theme_font_size_override("font_size",18)
	S.place(card,name_edit,Rect2(26,48,248,41))
	job_note = S.label(card,Rect2(302,15,348,83),"",16,S.PALE)
	job_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_note = S.label(card,Rect2(26,93,625,28),"",14,S.GOLD)
	S.button(card,Rect2(26,135,145,44),"‹  Travelers",slots)
	S.button(card,Rect2(410,135,240,44),"Enter Bluebird Vale  ›",confirm,true)
	name_edit.text_submitted.connect(func(_s): confirm())
	update_preview()

func cycle(key: String, direction: int) -> void:
	match key:
		"Race": draft.race = Data.RACES[posmod(Data.RACES.find(draft.race)+direction,3)]
		"Apprenticeship": draft.job = Data.JOBS[posmod(Data.JOBS.find(draft.job)+direction,3)]
		"Cloak dye": draft.dye = posmod(draft.dye+direction,3)
	update_preview()

func spend(index: int, amount: int) -> void:
	if (amount > 0 and draft.bonus.reduce(func(a,b): return a+b,0) >= 3) or draft.bonus[index] + amount < 0:
		return
	draft.bonus[index] += amount
	update_preview()

func update_preview() -> void:
	preview.texture = S.texture(draft.race.to_lower())
	preview.material = S.dye_material(draft.dye)
	option_labels["Race"].text = draft.race
	option_labels["Apprenticeship"].text = draft.job
	option_labels["Cloak dye"].text = Data.DYES[draft.dye]
	var values := draft.stats()
	var remaining := 3 - int(draft.bonus.reduce(func(a,b): return a+b,0))
	points_left.text = "%d points left" % remaining
	for i in range(stats_labels.size()):
		stats_labels[i].text = str(values[i])
		plus_buttons[i].disabled = remaining <= 0
		minus_buttons[i].disabled = draft.bonus[i] <= 0
	job_note.text = Data.DESCRIPTIONS[draft.job]

func confirm() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a name to create your traveler."
		return
	draft.hero_name = chosen
	draft.rest()
	if draft.save_profile() != OK:
		slot_note.text = "The traveler could not be saved. Check the save folder."
		return
	enter_world.emit(draft)

