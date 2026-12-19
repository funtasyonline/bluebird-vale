extends Control
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const Post = preload("res://scripts/post.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {
	"mail":"Pigeon mail","write":"Write a letter","letter":"Read letter","album":"Cards & dolls",
	"friends":"Friends","keys":"Hotkeys",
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
var album_enlarged := false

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
	if current!="keys": remap=""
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
	var height: int = {"keys":454,"channel":207,"mask":238,"motions":285,"emotes":285,"settings":390,"mail":313,"write":298,"letter":283,"album":496,"friends":241}.get(key,210)
	var width: int = {"channel":154,"mask":171,"friends":312,"album":646}.get(key,364)
	var bounds := Vector2(width,height)
	var at := (size-bounds)*.5
	if key in ["channel","mask"]: at = Vector2(6,size.y-76-height)
	var parent: Control = self if in_battle else hud.panels
	if not in_battle and key not in ["motions","emotes","keys","settings"]:
		if previous.is_finite(): at = previous
		elif key not in ["channel","mask"]: at += Vector2(22,18)*(parent.get_child_count()%4)
	at = at.clamp(Vector2.ZERO,size-bounds)
	frame = S.plate(parent,Rect2(at.round(),bounds),"vellum" if key in ["settings","motions","emotes","friends","keys","album"] else "indigo")
	if not in_battle: frame.set_meta("close_tool",close)
	var title: String=TITLES[key]
	if key=="album": title="Doll cabinet" if album_dolls else "Card album"
	S.titlebar(frame,title,close)
	match key:
		"mail": _mail()
		"write": _write()
		"friends": _friends()
		"album": _album()
		"mask","channel","settings": _options(key)
		"emotes","motions": _expression(key)
		"keys": _hotkeys()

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
			S.tex(b,Rect2(5,2,22,22),Art.texture({"Local":"chat","Whisper":"mail","Global":"map","Market":"money"}.get(channel,channel)))
			b.tooltip_text = "Local preview only" if channel in ["Party","Guild"] else "Choose "+channel
	elif key=="settings":
		_option("names","Character names",34)
		_option("objective","Quest shortcut",66)
		_option("mask","Chat mask",98)
		S.label(frame,Rect2(22,131,136,28),"Movement",13,S.CREAM)
		for i in 2:
			var active: bool=profile.preferences.run==bool(i)
			var gait := S.button(frame,Rect2(163+92*i,131,88,28),"Run" if i else "Walk",_toggle.bind("run"),active)
			gait.name="Run" if i else "Walk"
			gait.disabled=active
			if active:
				gait.add_theme_stylebox_override("disabled",S.bevel("sky"))
				gait.add_theme_color_override("font_disabled_color",Color.WHITE)
		for i in 2:
			var group: String = ["Sound","Music"][i]
			var y := 175+i*30
			S.label(frame,Rect2(22,y,86,25),group,13,S.CREAM)
			var slider := HSlider.new()
			slider.name=group
			slider.value=Options.volume(group)
			slider.step=1
			var value:=S.label(frame,Rect2(303,y,44,25),"%d%%"%slider.value,12,S.GOLD,true)
			slider.value_changed.connect(func(v):
				Options.set_volume(group,v)
				value.text="%d%%"%v
			)
			S.place(frame,slider,Rect2(115,y,184,25))
		S.button(frame,Rect2(17,243,160,32),"Hotkeys",open.bind("keys"))
		S.button(frame,Rect2(187,243,160,32),"Display",_act.bind("display"))
		S.button(frame,Rect2(17,282,330,30),"NPC guide",_act.bind("guide"))
		S.button(frame,Rect2(17,319,330,32),"Log out",_act.bind("switch"),true)
		_line(355,"Alt + Enter toggles fullscreen")
	else:
		var channels := Data.CHANNELS+["System"]
		for i in channels.size():
			var channel: String = channels[i]
			_option(channel+" chat",channel,29+29*i)

const Options = preload("res://scripts/options.gd")
var remap := ""
func _hotkeys() -> void:
	var i := 0
	for key: String in Options.DEFAULTS:
		var x := 14+171*(i%2)
		var y := 37+29*floori(i/2.)
		S.label(frame,Rect2(x,y,105,25),key,12,S.CREAM)
		var title := OS.get_keycode_string(Options.binding(key))
		S.button(frame,Rect2(x+104,y,57,24),"…" if remap==key else title,_bind.bind(key),remap==key)
		i+=1
	_line(389,"Choose an action, then press a key. Esc cancels.")
	S.button(frame,Rect2(99,412,166,30),"Restore defaults",_reset_keys)

func _bind(key: String) -> void:
	remap=key
	open("keys")

func _reset_keys() -> void:
	remap=""
	Options.clear_keys()
	open("keys")
	hud.bar.refresh()

func _input(event: InputEvent) -> void:
	if current!="keys" or remap.is_empty() or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.keycode in [KEY_CTRL,KEY_ALT,KEY_SHIFT,KEY_META,KEY_ENTER,KEY_TAB] or event.alt_pressed or event.ctrl_pressed: return
	if event.keycode!=KEY_ESCAPE: Options.rebind(remap,event.keycode)
	remap=""
	open("keys")
	hud.bar.refresh()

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
	var tint := Color(hud.conversation.COLORS.get(caption,"fff1c7")) if compact else S.INK
	S.label(frame,Rect2(left,y,x-left-3,26),caption,13,tint)
	var enabled: bool = profile.preferences[key]
	var button := S.button(frame,Rect2(x,y,w,26),"On" if enabled else "Off",_toggle.bind(key),enabled)
	button.accessibility_name = caption+" · "+button.text
	button.add_theme_stylebox_override("normal",S.bevel("sky" if enabled else "inset"))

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

var _shelf_angles := {}
func _album() -> void:
	const ArtBook=preload("res://scripts/keepsakes.gd")
	var kind := "doll" if album_dolls else "card"
	var found := profile.album(kind)
	var ids := ArtBook.INDEX
	album_page=clampi(album_page,0,ids.size()-1)
	var first:=0 if album_page<ArtBook.GRASSLAND_START else ArtBook.GRASSLAND_START
	ArtBook.overview(frame,album_dolls,found,_pick_collectible,first,_shelf_angles)
	if album_enlarged:
		ArtBook.detail(frame,album_page,album_dolls,ids[album_page] in found,_return_to_album,_shelf_angles)
		frame.set_meta("close_tool",_return_to_album)
	for direction in [-1,1]:
		var x:=84 if album_enlarged else 30
		var y:=230 if album_enlarged else 430
		var target: int = album_page+direction
		if not album_enlarged:
			target = (0 if first else -1) if direction<0 else (ids.size() if first else ArtBook.GRASSLAND_START)
		var go:=_pick_collectible.bind(target) if album_enlarged else _flip_collection.bind(target)
		var b:=S.button(frame,Rect2(x if direction<0 else 598-x,y,48,36),"‹" if direction<0 else "›",go)
		b.add_theme_font_size_override("font_size",22)
		b.name="Previous" if direction<0 else "Next"
		b.accessibility_name=b.name+" "+(kind if album_enlarged else "page")
		b.disabled=target not in range(ids.size())

func _flip_collection(first: int) -> void:
	album_page=first
	open("album")

func _pick_collectible(index: int) -> void:
	album_page=index
	album_enlarged=true
	open("album")

func _return_to_album() -> void:
	album_enlarged=false
	open("album")

var _presence := ""
func _online(slot: int) -> bool:
	return hud.world.party != null and hud.world.party.peers.has(slot)

func _process(_delta: float) -> void:
	if current!="friends" or not is_instance_valid(frame): return
	var status := str([_online(0),_online(1),_online(2)])
	if status==_presence: return
	_presence=status
	for child in frame.get_children():
		if child.has_meta("friend"):
			var online := _online(child.get_meta("friend"))
			child.get_node("Presence").text="Online" if online else "Offline"
			child.get_node("Presence").add_theme_color_override("font_color",Color("85edc0") if online else S.PALE)

func _friends() -> void:
	_presence=""
	var contacts := post.directory()
	var y := 33
	S.label(frame,Rect2(15,y,274,22),"Friends    %d"%profile.friends.size(),13,S.GOLD,false,true)
	y+=25
	for other in contacts:
		if other.slot not in profile.friends: continue
		var slot := other.slot
		var hero := other.hero_name
		var row := S.plate(frame,Rect2(10,y,292,45),"inset")
		row.set_meta("friend",slot)
		S.label(row,Rect2(9,2,132,21),hero,14,S.CREAM,false,true).clip_text=true
		S.label(row,Rect2(9,22,193,20),"Lv. %d · %s"%[other.level,other.current_class()],12,S.PALE).clip_text=true
		S.label(row,Rect2(142,2,72,21),"",12,S.CREAM,true).name="Presence"
		row.tooltip_text="Right-click to whisper"
		row.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				if _online(slot): _tell(hero)
				else: note.text=hero+" is offline.")
		S.button(row,Rect2(216,9,69,27),"Remove",_friend.bind(slot))
		y+=48
	if y==58: S.label(frame,Rect2(12,82,288,35),"Add a traveler by name",14,S.PALE,true)
	var picker := LineEdit.new()
	picker.placeholder_text="Traveler name"
	picker.max_length=24
	picker.add_theme_stylebox_override("normal",S.edit_frame())
	S.place(frame,picker,Rect2(12,164,182,31))
	var add := func():
		for who in post.directory():
			if who.hero_name.nocasecmp_to(picker.text.strip_edges())==0:
				if who.slot in profile.friends: note.text="Already on your list."
				else: _friend(who.slot)
				return
		note.text="No matching traveler on this profile."
	picker.text_submitted.connect(func(_s): add.call())
	S.button(frame,Rect2(201,164,99,31),"Add friend",add,true)
	note=S.label(frame,Rect2(10,201,292,24),"Right-click an online friend to whisper",12,S.PALE,true)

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
