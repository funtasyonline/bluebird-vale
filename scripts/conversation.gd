extends Control
signal action(key: String)
signal submitted(channel: String,message: String,recipient: String)
const Art = preload("res://scripts/hud_art.gd")
const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const MENU = ["status","work","book","friends","bag","map","emotes","motions","settings"]
const TIPS = ["Attributes · Ctrl+Z","Work skills · Ctrl+X","Pets · P","Friends","Inventory · I","Map · Ctrl+N","Emotes","Motions","Settings"]
const COLORS = {"Local":"fff0ce","Party":"89f8df","Whisper":"ffb4de","Guild":"b4d0ff","System":"ffdc86"}
var profile: Data
var channel := "Local"
var edit: LineEdit
var recipient: LineEdit
var selector: Button
var badge: TextureRect
var mask: Panel
var history: RichTextLabel
var icons: Array[Button] = []

func build(p: Data) -> void:
	profile = p
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(419,161)
	mask = Panel.new()
	S.place(self,mask,Rect2(0,0,419,94))
	mask.mouse_filter = MOUSE_FILTER_IGNORE
	history = RichTextLabel.new()
	history.scroll_following = true
	history.bbcode_enabled = false
	history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history.add_theme_font_size_override("normal_font_size",12)
	history.add_theme_color_override("font_outline_color",Color("#221823"))
	history.add_theme_constant_override("outline_size",3)
	history.add_theme_constant_override("line_separation",2)
	history.mouse_filter = MOUSE_FILTER_IGNORE
	S.place(mask,history,Rect2(8,10,406,74))
	history.get_v_scroll_bar().custom_minimum_size.x = 7
	var rail := Art.plate(self,Rect2(0,94,419,67))
	Art.keycap(rail,Rect2(4,3,28,26),"chat","Chat mask and filters",action.emit.bind("mask"))
	selector = Art.keycap(rail,Rect2(34,3,80,26),"","Select channel",action.emit.bind("channel"),"glass")
	selector.add_theme_font_size_override("font_size",12)
	badge = S.tex(rail,Rect2(116,5,22,22),Art.texture("chat"))
	edit = Art.field(rail,Rect2(139,3,275,26),"Type a message…",120)
	edit.text_submitted.connect(_send)
	for i in MENU.size():
		icons.append(Art.keycap(rail,Rect2(4+i*31,32,30,31),MENU[i],TIPS[i],action.emit.bind(MENU[i])))
	recipient = Art.field(rail,Rect2(285,33,129,29),"Whisper to…",16)
	recipient.tooltip_text = "Enter a name and press Enter to start a whisper."
	recipient.text_submitted.connect(whisper)
	select(channel)

func _unhandled_input(event: InputEvent) -> void:
	# Only consume wheel events over history. Let ordinary ground clicks through.
	if not is_visible_in_tree() or not mask.visible: return
	if event is InputEventMouseButton and event.pressed and mask.get_global_rect().has_point(event.position):
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			history.get_v_scroll_bar().value += 38 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -38
			get_viewport().set_input_as_handled()

func select(value: String) -> void:
	channel = value
	selector.text = value + " ▾"
	badge.texture = Art.texture({"Local":"chat","Whisper":"mail","Party":"Party","Guild":"friends"}[channel])
	edit.placeholder_text = "Message %s…" % value.to_lower() if value!="Local" else "Type a message…"

func whisper(traveler: String) -> void:
	recipient.text = traveler
	select("Whisper")
	edit.grab_focus()

func _send(value: String) -> void:
	if value.strip_edges().is_empty():
		edit.release_focus()
		return
	submitted.emit(channel,value.strip_edges(),recipient.text.strip_edges())

func render(lines: Array) -> void:
	var shade := Color("#14203883") if profile.preferences.mask else Color.TRANSPARENT
	mask.add_theme_stylebox_override("panel",S.box(shade,Color.TRANSPARENT,3,0))
	history.clear()
	for line in lines:
		var type: String = line[0]
		if not profile.preferences[type + " chat"]: continue
		if history.get_total_character_count()>0: history.newline()
		history.push_color(Color(COLORS[type]))
		history.add_text(("◆  " if type=="System" else "[%s]  " % type)+line[1])
		history.pop()
