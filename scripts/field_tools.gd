extends Control
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const Post = preload("res://scripts/post.gd")
const Actor = preload("res://scripts/actor.gd")
const TITLES = {
	"mail":"Pigeon mail","write":"Write a letter","letter":"Read letter","album":"Cards & dolls",
	"Party":"Join party","Trade":"Trade","PvP":"PvP duel","friends":"Friends",
	"mask":"Chat mask","channel":"Choose channel","emotes":"Emotes","motions":"Motions","settings":"Settings"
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
	frame.queue_free()
	frame = null
	current = ""
	return true

func open(key: String) -> void:
	close()
	current = key
	move_to_front()
	var height: int = {"channel":176,"mask":260,"motions":145,"emotes":145,"Party":360,"settings":278,"mail":313,"write":298,"letter":283,"album":294,"friends":241}.get(key,210)
	var at := Vector2((size.x-364)*.5,(size.y-height)*.5)
	if key in ["channel","mask","motions","emotes"]: at = Vector2(6,size.y-72-height)
	frame = S.plate(self,Rect2(at.round(),Vector2(364,height)),"indigo")
	S.titlebar(frame,TITLES[key],close)
	match key:
		"mail": _mail()
		"write": _write()
		"friends": _friends()
		"Party","Trade","PvP": _invite(key)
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
			var b := S.button(frame,Rect2(15,33+i*33,334,29),channel,_set_channel.bind(channel),hud.conversation.channel==channel)
			b.tooltip_text = "Local preview only" if channel in ["Party","Guild"] else "Choose "+channel
	elif key=="settings":
		_option("names","Character names",34)
		_option("objective","Quest shortcut",66)
		S.button(frame,Rect2(17,106,330,29),"NPC guide",_act.bind("guide"))
		S.button(frame,Rect2(17,139,330,29),"Chat mask & filters",open.bind("mask"))
		S.button(frame,Rect2(17,172,330,29),"Display",_act.bind("display"),true)
		S.button(frame,Rect2(17,205,330,29),"Save and switch traveler",_act.bind("switch"))
		_line(242,"Alt+Enter toggles fullscreen. F2 hides the interface.")
	else:
		_option("mask","Shaded background",32)
		for i in 5:
			var channel: String = ["Local","Whisper","Party","Guild","System"][i]
			_option(channel+" chat",channel,64+31*i)
		_line(224,"Choose the messages shown in your log.")

func _set_channel(key: String) -> void:
	close()
	hud.conversation.select(key)
	if key=="Whisper" and hud.conversation.recipient.text.is_empty(): hud.conversation.recipient.grab_focus()
	else: hud.chat.grab_focus()

func _option(key: String,caption: String,y: int) -> void:
	S.label(frame,Rect2(22,y,200,28),caption,13)
	var enabled: bool = profile.preferences[key]
	S.button(frame,Rect2(244,y,99,26),"On" if enabled else "Off",_toggle.bind(key),enabled)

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
	var items := ["Joy","Heart","Surprise","Sad"] if key=="emotes" else ["Wave","Bow","Cheer","Spin"]
	for i in items.size():
		var id: String = items[i]
		var b := S.button(frame,Rect2(13+85*i,42,82,81),"",_act.bind("show:"+id))
		if key=="motions": S.tex(b,Rect2(25,7,33,33),Art.texture("motions"))
		else: S.label(b,Rect2(2,4,78,39),["^‿^","♥","!","T_T"][i],23,S.GOLD,true)
		S.label(b,Rect2(2,46,78,22),id,13,S.CREAM,true)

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
	_line(32,"Travelers on this local profile",S.GOLD)
	for i in contacts.size():
		var p := contacts[i]
		var row := S.plate(frame,Rect2(11,62+54*i,342,51),"inset")
		S.label(row,Rect2(9,2,148,23),p.hero_name,14,S.CREAM,false,true).clip_text = true
		S.label(row,Rect2(9,24,148,20),"Lv %d · %s" % [p.level,p.current_class()],11,S.GOLD).clip_text=true
		S.button(row,Rect2(157,10,72,30),"Remove" if p.slot in profile.friends else "Add",_friend.bind(p.slot),p.slot in profile.friends)
		S.button(row,Rect2(233,10,49,30),"Mail",compose.bind(p.hero_name))
		S.button(row,Rect2(285,10,52,30),"Tell",_tell.bind(p.hero_name))
	if contacts.is_empty(): _line(88,"Create a second traveler to try mail and whispers.")
	_line(178,"Friends are saved per traveler. Mail waits for sign-in.")
	S.button(frame,Rect2(103,206,158,25),"Pigeon mail",open.bind("mail"))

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
	S.button(frame,Rect2(178,254,170,29),"Send pigeon",_send.bind("Mail"),true)

func _invite(key: String) -> void:
	_address()
	_line(94,"Incoming requests",S.GOLD)
	var enabled: bool = profile.preferences[key]
	S.button(frame,Rect2(99,119,166,26),"Allow" if enabled else "Decline",_toggle.bind(key),enabled)
	note = _line(149,"Local invites only. Online play is pending.")
	S.button(frame,Rect2(86,174,192,26),"Send invitation",_send.bind(key),true)

	if key=="Party":
		_line(207,"Local battle party   ·   This session",S.GOLD)
		var contacts := post.directory()
		if contacts.is_empty(): _line(251,"Create a second traveler to fight together.")
		for i in contacts.size():
			var other := contacts[i]
			var row := S.plate(frame,Rect2(12,235+43*i,340,41),"inset")
			var active := other.slot in party_slots
			S.label(row,Rect2(8,1,202,20),other.hero_name,13,S.GOLD).clip_text=true
			var detail: String = other.current_class() + (" · "+other.pet_name(other.pet) if other.pet!="" else "")
			S.label(row,Rect2(8,19,202,18),detail,11,S.CREAM).clip_text=true
			var b := S.button(row,Rect2(211,6,122,29),"Remove" if active else "Add to party",_party.bind(other.slot),active)
			if not active and not other.preferences.Party:
				b.text="Declined"
				b.disabled=true
		_line(325,"Allies and pets fight automatically.")

func _party(slot: int) -> void:
	if slot in party_slots: party_slots.erase(slot)
	else:
		for other in post.directory():
			if other.slot==slot and other.preferences.Party: party_slots.append(slot)
	open("Party")

func party_members() -> Array[Data]:
	# Fresh snapshots keep ally damage out of their independent save slots.
	var team: Array[Data] = []
	if party_slots.is_empty(): return team
	for other in post.directory():
		if other.slot in party_slots and other.preferences.Party: team.append(other)
	return team

func _send(kind: String) -> void:
	var message := body.text if kind=="Mail" else "%s sent you a %s invitation. Reply by pigeon mail." % [profile.hero_name,kind]
	if message.length()>300:
		note.text = "Shorten the message to 300 characters."
		return
	var reason := post.send(address.text,message,kind)
	if reason!="":
		note.text = reason
		return
	hud.panels.changed.emit("Pigeon sent to "+address.text+".")
	close()
