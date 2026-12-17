extends Control
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const Post = preload("res://scripts/post.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {
	"mail":"Pigeon mail","write":"Write a letter","letter":"Read letter","album":"Cards & dolls",
	"friends":"Friends",
	"mask":"Channel filter","channel":"Choose channel","emotes":"Emotes","motions":"Motions","settings":"Settings"
}
var current := ""
var in_battle := false
signal filters_changed
var party_slots: Array[int] = []
var hud
var profile: Data
var post: Post
var frame: Panel
var note: Label
var address: LineEdit
var body: TextEdit
var page := 0
var album_dolls := false
var album_page := 0

func setup(owner_hud) -> void:
	hud = owner_hud
	profile = hud.world.profile
	post = Post.new(profile)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_contain)

func _contain() -> void:
	if is_instance_valid(frame): frame.position = frame.position.clamp(Vector2.ZERO,size-frame.size)

func close() -> bool:
	if not is_instance_valid(frame): return false
	frame.hide()
	frame.get_parent().remove_child(frame)
	frame.queue_free()
	frame = null
	current = ""
	return true

func open(key: String) -> void:
	var previous: Vector2 = frame.position if is_instance_valid(frame) else Vector2.INF
	close()
	current = key
	move_to_front()
	var height: int = {"channel":148,"mask":209,"motions":285,"emotes":285,"settings":366,"mail":313,"write":298,"letter":283,"album":294,"friends":241}.get(key,210)
	var width: int = {"channel":154,"mask":171,"friends":312}.get(key,364)
	var bounds := Vector2(width,height)
	var at := (size-bounds)*.5
	if key in ["channel","mask","motions","emotes"]: at = Vector2(6,size.y-76-height)
	var parent: Control = self if in_battle else hud.panels
	if not in_battle:
		if previous.is_finite(): at = previous
		elif key not in ["channel","mask"]: at += Vector2(22,18)*(parent.get_child_count()%4)
	at = at.clamp(Vector2.ZERO,size-bounds)
	frame = S.plate(parent,Rect2(at.round(),bounds),"indigo")
	if not in_battle: frame.set_meta("close_tool",close)
	S.titlebar(frame,TITLES[key],close)
	match key:
		"mail": _mail()
		"write": _write()
		"friends": _friends()
		"album": _album()
		"mask","channel","settings": _options(key)
		"emotes","motions": _expression(key)

func _line(y: int,text: String,color := S.CREAM) -> Label:
	var l := S.label(frame,Rect2(12,y,340,24),text,12,color,true)
	l.clip_text = true
	return l

func _options(key: String) -> void:
	if key=="channel":
		for i in Data.CHANNELS.size():
			var channel: String = Data.CHANNELS[i]
			var b := S.button(frame,Rect2(7,29+i*29,frame.size.x-14,26),channel,_set_channel.bind(channel),hud.conversation.channel==channel)
			b.add_theme_color_override("font_color",Color(hud.conversation.COLORS[channel]))
			if channel in ["Guild","Party"]: S.tex(b,Rect2(5,2,22,22),Art.texture(channel))
			b.tooltip_text = "Local preview only" if channel in ["Party","Guild"] else "Choose "+channel
	elif key=="settings":
		_option("names","Character names",34)
		_option("objective","Quest shortcut",66)
		_encounter_option("outdoor_percent","Outdoor encounters",98)
		_encounter_option("dungeon_percent","Dungeon encounters",130)
		_line(161,"100% is the original rate. Off keeps quest battles.")
		S.button(frame,Rect2(17,194,330,29),"NPC guide",_act.bind("guide"))
		S.button(frame,Rect2(17,227,330,29),"Chat mask & filters",open.bind("mask"))
		S.button(frame,Rect2(17,260,330,29),"Display",_act.bind("display"),true)
		S.button(frame,Rect2(17,293,330,29),"Save and switch traveler",_act.bind("switch"))
		_line(330,"Alt+Enter toggles fullscreen. F2 hides the interface.")
	else:
		_option("mask","Chat mask",29)
		for i in 5:
			var channel: String = ["Local","Whisper","Party","Guild","System"][i]
			_option(channel+" chat",channel,61+29*i)

func _set_channel(key: String) -> void:
	close()
	hud.conversation.select(key)
	if key=="Whisper" and hud.conversation.recipient.text.is_empty(): hud.conversation.recipient.grab_focus()
	else: hud.chat.grab_focus()

func _option(key: String,caption: String,y: int) -> void:
	var compact := current=="mask"
	var w := 47 if compact else 99
	var left := 11 if compact else 22
	var x := int(frame.size.x)-w-(8 if compact else 21)
	var tint := Color(hud.conversation.COLORS.get(caption,"fff1c7"))
	S.label(frame,Rect2(left,y,x-left-3,26),caption,13,tint)
	var enabled: bool = profile.preferences[key]
	var button := S.button(frame,Rect2(x,y,w,26),"On" if enabled else "Off",_toggle.bind(key),enabled)
	button.accessibility_name = caption+" · "+button.text
	if compact: button.add_theme_stylebox_override("normal",S.frame("jade" if enabled else "inset"))

func _encounter_option(key: String, caption: String, y: int) -> void:
	var rate := profile.encounter_percent(key)
	S.label(frame,Rect2(22,y,154,28),caption,13)
	var less := S.button(frame,Rect2(176,y,30,26),"−",_set_rate.bind(key,maxi(0,rate-10)))
	less.disabled = in_battle or rate == 0
	S.label(frame,Rect2(207,y,46,26),"Off" if rate == 0 else str(rate)+"%",13,S.CREAM,true)
	var more := S.button(frame,Rect2(254,y,30,26),"+",_set_rate.bind(key,mini(Data.MAX_ENCOUNTER_PERCENT,rate+10)))
	more.disabled = in_battle or rate == Data.MAX_ENCOUNTER_PERCENT
	var reset := S.button(frame,Rect2(288,y,57,26),"Reset",_set_rate.bind(key,-1))
	reset.disabled = in_battle or not profile.preferences.has(key)

func _set_rate(key: String, percent: int) -> void:
	if in_battle: return
	hud.panels.changed.emit("" if profile.set_encounter_percent(key,percent) else profile.error_message)
	open(current)

func _toggle(key: String) -> void:
	if in_battle:
		# The pre-battle save remains intact even when chat filters change.
		profile.preferences[key] = not profile.preferences[key]
		filters_changed.emit()
	else: hud.panels.changed.emit("" if profile.toggle_preference(key) else profile.error_message)
	open(current)

func _act(key: String) -> void:
	close()
	hud.action.emit(key)

func _expression(key: String) -> void:
	var items: Array = Actor.REACTIONS if key=="emotes" else Actor.MOTIONS
	for i in items.size():
		var id: String = items[i]
		var b := S.button(frame,Rect2(12+85*(i%4),33+61*floori(i/4.),83,58),"",_act.bind("show:"+id))
		b.accessibility_name = id
		if key=="motions":
			var symbol: String = ["wing","hood","star","spiral","spark","shield","boot","plus","wave","scale","sun","leaf","dash","question","vortex","crown"][i]
			S.tex(b,Rect2(26,4,30,30),S.emblem("gold "+symbol))
		else: S.tex(b,Rect2(25,2,33,33),S.Emblems.reaction(id))
		S.label(b,Rect2(2,33,79,22),id,12,S.CREAM,true)

func _album() -> void:
	var found := profile.dolls if album_dolls else profile.owned_species()
	var ids := Data.PetStats.collection(profile)
	var pages := ceili(ids.size()/3.0)
	album_page = clampi(album_page,0,pages-1)
	for i in 2:
		var count := profile.owned_species().size() if i==0 else profile.dolls.size()
		var caption := "%s    %d / %d" % ["Cards" if i==0 else "Dolls",count,ids.size()]
		S.button(frame,Rect2(15+169*i,34,165,28),caption,_album_tab.bind(i==1),album_dolls==(i==1))
	for i in mini(3,ids.size()-3*album_page):
		var id: String = ids[3*album_page+i]
		var known := id in found
		var tile := S.plate(frame,Rect2(15+i*113,73,108,151),"paper" if known else "azure")
		var model := Actor.new()
		tile.add_child(model)
		model.preview = true
		model.position = Vector2(54,99)
		model.setup(id,{"water_spider":46,"fire_beetle":51,"metal_slug":55,"slime":50}.get(id,64))
		if not known: model.modulate = Color("#132642")
		var color := S.INK if known else S.CREAM
		S.label(tile,Rect2(0,8,108,17),"#%02d" % (3*album_page+i+1),11,color,true)
		S.label(tile,Rect2(1,103,106,18),Data.PETS[id].name if known else "Unknown",13,color,true,true)
		S.label(tile,Rect2(0,121,108,18),("Doll" if album_dolls else Data.PETS[id].element) if known else "Locked",11,color,true)
	var cards := "Hatch or seal a species to collect its card." if profile.can_capture() else "Hatch a companion to collect its card."
	_line(230,"Hatch or defeat a species to collect its doll." if album_dolls else cards)
	S.button(frame,Rect2(91,256,182,26),"View pet collection",_act.bind("collection"))

	S.button(frame,Rect2(15,256,66,26),"< Prev",_turn_album.bind(-1)).disabled = album_page==0
	S.button(frame,Rect2(283,256,66,26),"Next >",_turn_album.bind(1)).disabled = album_page==pages-1

func _turn_album(delta: int) -> void:
	album_page+=delta
	open("album")

func _album_tab(dolls: bool) -> void:
	album_dolls = dolls
	open("album")

func _friends() -> void:
	var contacts := post.directory()
	var y := 32
	for saved in [true,false]:
		var group := contacts.filter(func(t): return (t.slot in profile.friends)==saved)
		S.label(frame,Rect2(15,y,280,23),("Friends" if saved else "Other travelers")+"   ·   "+str(group.size()),13,S.GOLD,false,true)
		y += 24
		for p in group:
			var row := S.plate(frame,Rect2(10,y,292,59),"inset")
			var teamed: bool = hud.world.party != null and hud.world.party.peers.has(p.slot)
			var dot := S.label(row,Rect2(5,4,19,24),"●",12,Color("86eaac") if teamed else Color("b8a99f"),true)
			dot.mouse_filter = Control.MOUSE_FILTER_PASS
			dot.tooltip_text = "Online" if teamed else "Offline"
			S.label(row,Rect2(25,4,125,24),p.hero_name,14,S.CREAM,false,true).clip_text = true
			S.label(row,Rect2(25,28,125,22),"Lv %d · %s" % [p.level,p.current_class()],12,S.PALE).clip_text=true
			S.button(row,Rect2(150,14,74,30),"Whisper",_tell.bind(p.hero_name),true)
			S.button(row,Rect2(227,14,61,30),"Remove" if saved else "Add",_friend.bind(p.slot))
			y += 62
	if contacts.is_empty(): S.label(frame,Rect2(12,105,288,48),"Other travelers on this profile\nwill appear here.",13,S.PALE,true)
	S.label(frame,Rect2(11,211,290,21),"Whispers reach offline friends at sign-in.",12,S.PALE,true)

func _friend(slot: int) -> void:
	if not profile.toggle_friend(slot): hud.panels.changed.emit(profile.error_message)
	open("friends")

func _tell(value: String) -> void:
	close()
	hud.conversation.whisper(value)

func _mail() -> void:
	var pages := maxi(1,ceili(profile.inbox.size()/5.0))
	page = clampi(page,0,pages-1)
	S.button(frame,Rect2(13,33,145,29),"Write a letter",compose,true)
	S.button(frame,Rect2(178,33,32,29),"<",_turn.bind(-1)).disabled = page==0
	S.label(frame,Rect2(210,33,108,29),"%d / %d" % [page+1,pages],13,S.GOLD,true)
	S.button(frame,Rect2(318,33,32,29),">",_turn.bind(1)).disabled = page+1>=pages
	for i in 5:
		var index := page*5+i
		if index>=profile.inbox.size(): break
		var letter: Dictionary = profile.inbox[index]
		var b := S.button(frame,Rect2(13,72+i*39,338,37),"",_read.bind(index))
		var caption: String = ("NEW   " if letter.unread else "") + letter.kind + "   ·   " + letter.sender
		S.label(b,Rect2(10,0,318,17),caption,12,S.GOLD if letter.unread else S.CREAM).clip_text=true
		S.label(b,Rect2(10,17,318,17),letter.text.replace("\n"," "),11).clip_text=true
	if profile.inbox.is_empty():
		S.tex(frame,Rect2(139,89,86,86),Art.texture("mail"))
		_line(182,"Your pigeon has no new letters.")
	_line(273,"Local delivery to other travelers on this profile.")

func _turn(amount: int) -> void:
	page += amount
	open("mail")

func _read(index: int) -> void:
	if not profile.open_letter(index):
		hud.panels.changed.emit(profile.error_message)
		return
	hud.refresh()
	open("letter")
	var letter: Dictionary = profile.inbox[index]
	_line(32,letter.kind+"    ·    "+letter.sender,S.GOLD)
	var sheet := S.plate(frame,Rect2(13,61,338,167),"paper")
	var content := RichTextLabel.new()
	content.text = letter.text
	content.add_theme_color_override("default_color",S.INK)
	content.add_theme_font_size_override("normal_font_size",14)
	S.place(sheet,content,Rect2(14,12,310,143))
	S.button(frame,Rect2(13,239,92,29),"Inbox",open.bind("mail"))
	S.button(frame,Rect2(118,239,106,29),"Delete",_delete.bind(index))
	S.button(frame,Rect2(238,239,113,29),"Reply",compose.bind(letter.sender),true)

func _delete(index: int) -> void:
	if not profile.open_letter(index,true): hud.panels.changed.emit(profile.error_message)
	hud.refresh()
	open("mail")

func compose(to := "") -> void:
	open("write")
	address.text = to
	if to.is_empty(): address.grab_focus()
	else: body.grab_focus()

func _address() -> void:
	S.label(frame,Rect2(16,34,40,28),"To",14,S.GOLD)
	address = Art.field(frame,Rect2(54,34,294,28),"Traveler name",16)
	var contacts := post.directory()
	for i in contacts.size():
		var contact := contacts[i]
		var b := S.button(frame,Rect2(54+148*i,66,146,24),contact.hero_name,_fill.bind(contact.hero_name))
		b.clip_text = true

func _fill(value: String) -> void:
	address.text = value

func _write() -> void:
	_address()
	body = TextEdit.new()
	body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.gui_input.connect(func(event):
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			body.release_focus()
			body.accept_event()
	)
	body.placeholder_text = "Write up to 300 characters…"
	body.add_theme_font_size_override("font_size",14)
	S.place(frame,body,Rect2(16,97,332,124))
	note = _line(224,"Local delivery · Letters wait until the next sign-in.")
	S.button(frame,Rect2(16,254,130,29),"Inbox",open.bind("mail"))
	S.button(frame,Rect2(178,254,170,29),"Send pigeon",_send,true)

func party_members() -> Array[Data]:
	# Fresh snapshots keep ally damage out of their independent save slots.
	var team: Array[Data] = []
	if party_slots.is_empty(): return team
	for other in post.directory():
		if other.slot in party_slots: team.append(other)
	return team

func _send() -> void:
	var message := body.text
	if message.length()>300:
		note.text = "Shorten the message to 300 characters."
		return
	var reason := post.send(address.text,message)
	if reason!="":
		note.text = reason
		return
	hud.panels.changed.emit("Pigeon sent to "+address.text+".")
	close()
