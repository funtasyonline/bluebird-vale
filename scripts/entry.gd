extends Control
signal enter_world(traveler)
signal display_requested
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const BASE := Vector2(800, 600)
const HILLS := preload("res://assets/creation.webp")
const NAVY := Color("#382113")
const BRASS := Color("#d8b56b")
var draft := Data.new()
var test_all_skills := false
var stage := ""
var selected := 0
var pages: Array = []
var slot_buttons: Array[Button] = []
var blocked_slots: Array[int] = []
var slot_note: Label
var name_edit: LineEdit
const Actor = preload("res://scripts/actor.gd")
var preview: Actor
var walk_toggle: Button
var skill_note: Label
var swatch: ColorRect
var turn_drag := 0.0
var nick: LineEdit
var sliders: Array[HSlider] = []
var tint_buttons := {}
var tint_key := "Suit"
var stats_labels: Array[Label] = []
var option_labels: Dictionary = {}
var local_profile := ""
var page: Control
var left_wing: Control
var right_wing: Control

var password: LineEdit
var email: LineEdit
var signup := false
var challenge := ""
var recipient := ""
var pending := false
var service := OS.get_environment("FUNTASY_VERIFY_URL").strip_edges().trim_suffix("/")
var toggle_account: Button
var cancel_entry: Button
var sign_button: Button
var working := Thread.new()
var authenticated := false
var model_keys := {}
var focus_card: Control
const Account = preload("res://scripts/local_account.gd")
const MASCOT = preload("res://assets/arrival/mascot.webp")
const WORD = preload("res://assets/arrival/word.webp")
const LANDSCAPE = preload("res://assets/arrival/kingdom.png")
const QUILT = preload("res://assets/quilt.webp")
const OCEAN := Color("#38263b")
const SUN := Color("#f3be63")
const MILK := Color("#fff9e6")
# The shipped login, realm and character pages share Open Valley.
static var layout := 0

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_viewport().size_changed.connect(_center)
	if authenticated: realm()
	else: sign_in()

func _center() -> void:
	var viewport := get_viewport_rect().size
	var factor := minf(viewport.x / BASE.x, viewport.y / BASE.y)
	if factor <= 0.0: return
	scale = Vector2.ONE * factor
	size = viewport / factor
	var extra := size - BASE
	page.position = extra * 0.5
	var spread := minf(extra.x * 0.32, 164)
	left_wing.position.x = -spread
	right_wing.position.x = spread
	queue_redraw()

func _draw() -> void:
	var center := size * .5
	if stage in ["login","realm","loading"]:
		var art: Texture2D = QUILT if stage=="realm" else LANDSCAPE
		var extent := art.get_size() * (size.y / art.get_height())
		# Keep both mascot groups visible on wider displays.
		if extent.x<size.x: extent *= size.x/extent.x
		draw_texture_rect(art,Rect2(center - extent * .5,extent),false)
		return
	var cover := maxf(size.x / BASE.x, size.y / BASE.y)
	var art_size := BASE * cover
	var y := clampf(page.position.y + 428 * (1 - cover), size.y - art_size.y, 0)
	var origin := Vector2((size.x - art_size.x) * 0.5, y)
	draw_texture_rect(HILLS, Rect2(origin, art_size), false, Color("#a69fcf") if layout==2 and stage=="slots" else Color.WHITE)
	if stage=="slots" and layout==0: return
	for side in [-1, 1]:
		_rule(page.position + Vector2(400 + 193 * side, 40), 50)

func _rule(center: Vector2, radius: float) -> void:
	for side in [-1, 1]:
		var start := center + Vector2(10 * side, 0)
		var end := center + Vector2(radius * side, 0)
		draw_line(start, end, Color(NAVY, 0.75), 3, true)
		draw_line(start, end, BRASS, 1.5, true)
	draw_set_transform(center, PI / 4)
	draw_rect(Rect2(-6, -6, 12, 12), NAVY)
	draw_rect(Rect2(-4, -4, 8, 8), BRASS)
	draw_set_transform(Vector2.ZERO, 0)

func clean() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	sliders.clear()
	tint_buttons.clear()
	slot_buttons.clear()
	stats_labels.clear()
	option_labels.clear()
	model_keys.clear()
	focus_card = null

func backdrop() -> void:
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(self, page, Rect2(Vector2.ZERO, BASE))
	left_wing = Control.new()
	right_wing = Control.new()
	for wing in [left_wing, right_wing]:
		wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		S.place(page, wing, Rect2(Vector2.ZERO, BASE))
	_center()

func _surface(parent: Node, rect: Rect2, fill: Color, edge: Color, radius := 22) -> Panel:
	var panel := Panel.new()
	var type := S.box(fill,edge,mini(13,radius),1)
	type.shadow_size = 6
	type.shadow_color = Color("#36160666")
	type.shadow_offset = Vector2(0,4)
	panel.add_theme_stylebox_override("panel",S.bevel("indigo") if radius<35 else type)
	S.place(parent,panel,rect)
	if radius<35: panel.draw.connect(S._binding.bind(panel,false))
	return panel

func _button(parent: Node, rect: Rect2, caption: String, callback: Callable, primary := false) -> Button:
	var b := S.button(parent,rect,caption,callback)
	b.focus_mode = Control.FOCUS_ALL
	var ink := OCEAN if primary else MILK
	for state in ["normal","hover","pressed","disabled"]:
		var suffix := "_hover" if state=="hover" else "_down" if state=="pressed" else ""
		var style := S.bevel(("honey" if primary else "ocean")+suffix).duplicate()
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",ink)
	b.add_theme_stylebox_override("focus",S.box(Color.TRANSPARENT,Color("#ffdf89"),8,1))
	b.add_theme_constant_override("outline_size",0)
	b.add_theme_font_size_override("font_size",16 if primary else 14)
	b.add_theme_font_override("font",S.DISPLAY_FACE)
	return b

func _logo(mascot: bool) -> void:
	var logo := TextureRect.new()
	logo.texture = MASCOT if mascot else WORD
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var extent := 220 if mascot else 260
	S.place(left_wing,logo,Rect2(24,-42 if mascot else -62,extent,extent))

func _utilities() -> void:
	_button(right_wing,Rect2(686,548,96,36),"Display",display_requested.emit)

func _field(panel: Panel, y: float, hint: String) -> LineEdit:
	var field := input_box(panel,Rect2(14,y,264,46),"",32 if hint=="Account" else 128)
	field.placeholder_text = hint
	field.accessibility_name = hint
	field.add_theme_color_override("font_placeholder_color",Color("#7e6345"))
	field.add_theme_color_override("font_color",OCEAN)
	field.add_theme_color_override("caret_color",OCEAN)
	for state in ["normal","focus"]:
		var box := S.box(MILK,SUN if state=="focus" else Color("#b57f41"),13,2)
		box.content_margin_left = 16
		box.content_margin_right = 14
		field.add_theme_stylebox_override(state,box)
	return field

func sign_in() -> void:
	clean()
	authenticated = false
	stage = "login"
	challenge = ""
	recipient = ""
	signup = false
	pending = false
	backdrop()
	S.tex(page,Rect2(272,2,256,256),MASCOT)
	var panel := _surface(page,Rect2(198,242,404,132),Color("#432718f5"),SUN,16)
	name_edit = _field(panel,14,"Account")
	name_edit.text = local_profile
	password = _field(panel,72,"Password")
	password.secret = true
	email = _field(panel,130,"Email address")
	email.max_length=254
	email.hide()
	name_edit.text_submitted.connect(func(_s): password.grab_focus())
	password.text_submitted.connect(func(_s):
		if signup: email.grab_focus()
		else: accept_profile())
	email.text_submitted.connect(func(_s): accept_profile())
	sign_button = _button(panel,Rect2(289,14,102,46),"Start",accept_profile,true)
	cancel_entry = _button(panel,Rect2(289,72,102,46),"Exit",_exit_or_back)
	toggle_account = _button(page,Rect2(290,385,220,39),"Create an account",_switch_login)
	var note := _surface(page,Rect2(198,435,404,37),Color("#351f13dc"),Color("#c7924b"),12)
	slot_note = S.label(note,Rect2(6,0,392,37),"",13,MILK,true)
	slot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.hide()
	_utilities()
	if name_edit.text.is_empty(): name_edit.grab_focus()
	else: password.grab_focus()

func _message(line: String) -> void:
	slot_note.text = line
	slot_note.get_parent().visible = not line.is_empty()

func _exit_or_back() -> void:
	if signup: _switch_login()
	else: get_tree().quit()

func _switch_login() -> void:
	if pending or working.is_started(): return
	signup = not signup
	challenge = ""
	recipient = ""
	email.clear()
	email.placeholder_text="Email address"
	email.accessibility_name=email.placeholder_text
	email.visible=signup
	name_edit.get_parent().size.y = 190 if signup else 132
	toggle_account.visible = not signup
	cancel_entry.text = "Back" if signup else "Exit"
	sign_button.text = ("Create" if service.is_empty() else "Send code") if signup else "Start"
	sign_button.add_theme_font_size_override("font_size",14 if signup else 16)
	sign_button.size.y=75 if signup else 46
	cancel_entry.position.y=101 if signup else 72
	cancel_entry.size.y=sign_button.size.y
	name_edit.editable=true
	password.editable=true
	_message("Local account only · Email will remain unverified" if signup and service.is_empty() else "")
	if signup and name_edit.text and password.text: email.grab_focus()
	else: name_edit.grab_focus()

func _busy(value: bool) -> void:
	pending = value
	email.editable = not value
	password.editable = not value and challenge.is_empty()
	name_edit.editable = password.editable
	for button in [toggle_account,sign_button,cancel_entry]: button.disabled = value

func accept_profile() -> void:
	if stage!="login" or working.is_started() or pending: return
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty() or password.text.is_empty():
		_message("Enter your account and password.")
		return
	var exists := FileAccess.file_exists(Account.location(chosen))
	if exists == signup:
		_message(Account.TAKEN if exists else Account.MISSING)
		return
	if signup:
		if challenge.is_empty():
			recipient = email.text.strip_edges()
			if not Account.valid_email(recipient):
				_message("Enter a valid email address.")
				email.grab_focus()
				return
		elif email.text.length()!=6 or not email.text.is_valid_int():
			_message("Enter the six-digit code from your email.")
			return
		if service:
			_verify()
			return
	_open_account(false)

func _verify() -> void:
	if not (service.begins_with("https://") or service.begins_with("http://127.0.0.1:")):
		_message("The verification service needs a secure connection.")
		return
	_busy(true)
	var sending := challenge.is_empty()
	_message("Sending code…" if sending else "Checking code…")
	var request := HTTPRequest.new()
	request.timeout=14
	request.max_redirects=0
	request.body_size_limit=4096
	page.add_child(request)
	request.request_completed.connect(func(result, status, _headers, body):
		request.queue_free()
		_busy(false)
		var reply = JSON.parse_string(body.get_string_from_utf8()) if result==HTTPRequest.RESULT_SUCCESS and status==200 else null
		if status!=200 or not reply is Dictionary:
			if status==429: _message("Too many attempts. Try again later.")
			elif status==400 and not sending: _message("Code incorrect or expired. Go back to request a new one.")
			else: _message("Cannot reach the mail service. Please try again.")
			return
		if sending and reply.get("challenge") is String and not reply.challenge.is_empty():
			challenge=reply.challenge
			_busy(false)
			sign_button.text="Verify"
			email.clear()
			email.placeholder_text="Email code"
			email.accessibility_name=email.placeholder_text
			email.grab_focus()
			_message("Check your email for a six-digit code.")
		elif not sending and is_same(reply.get("verified"),true):
			_open_account(true)
		else: _message("Verification failed. Try again."))
	var payload := {"email":recipient} if sending else {"challenge":challenge,"code":email.text}
	var err := request.request(service+("/send" if sending else "/check"),["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(payload))
	if err!=OK:
		request.queue_free()
		_busy(false)
		_message("Cannot contact the verification service.")

func _open_account(verified: bool) -> void:
	local_profile = name_edit.text.strip_edges()
	var err := working.start(Account.login.bind(Account.location(local_profile),password.text,recipient if signup else "",verified))
	password.clear()
	if err != OK:
		_message("Could not start sign-in. Try again.")
		return
	_message("Creating account…" if signup else "Opening account…")
	_busy(true)

var _check_in := 0.
func _refresh_count() -> void:
	var server := page.find_child("Server",true,false)
	if not server: return
	var state := preload("res://scripts/field_party.gd").occupancy(local_profile,test_all_skills)
	server.get_node("Online").text="%d online"%state[0]
	server.get_node("Sun").texture=S.texture("sun" if (state[1]/60)%24 in range(6,18) else "moon")

func _process(_dt: float) -> void:
	if stage=="realm":
		_check_in-=_dt
		if _check_in<=0.:
			_refresh_count()
			_check_in=1.0
	if not working.is_started() or working.is_alive(): return
	var result: Variant = working.wait_to_finish()
	if result is String and result.is_empty():
		authenticated = true
		realm()
	else:
		if challenge:
			challenge = ""
			email.placeholder_text = "Email address"
			email.text = recipient
			sign_button.text = "Send code"
		_busy(false)
		_message(result if result is String else "Sign-in failed. Try again.")
		password.grab_focus()

func _exit_tree() -> void:
	if working.is_started(): working.wait_to_finish()

func realm() -> void:
	if not authenticated: return
	clean()
	stage = "realm"
	backdrop()
	_logo(false)
	var desk := _surface(page,Rect2(152,195,496,193),Color("#332537f6"),Color("#ffd88b"),15)
	S.label(desk,Rect2(20,10,450,36),"Choose a server",21,S.GOLD,false,true)
	var server := _button(desk,Rect2(18,55,460,60),"Server 01",_open_server,true)
	server.name="Server"
	server.accessibility_name="Server 01"
	server.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal","hover","pressed","disabled"]:
		server.get_theme_stylebox(state).content_margin_left=21
	S.label(server,Rect2(202,12,165,36),"",15,S.INK,true,true).name="Online"
	S.tex(server,Rect2(402,10,38,38),S.texture("sun")).name="Sun"
	_refresh_count()
	S.label(desk,Rect2(22,133,278,37),local_profile,15,MILK).clip_text=true
	_button(desk,Rect2(357,132,119,38),"Sign out",sign_in)
	var test := _surface(right_wing,Rect2(481,543,195,46),OCEAN,SUN,10)
	S.label(test,Rect2(10,4,111,38),"Test all skills",14,S.CREAM,true,true)
	_button(test,Rect2(129,5,60,36),"On" if test_all_skills else "Off",_toggle_testing,test_all_skills)
	_utilities()

func _toggle_testing() -> void:
	test_all_skills = not test_all_skills
	realm()

func _open_server() -> void:
	slots("",true)

func plaque(title: String) -> void:
	var p := S.plate(page, Rect2(267, 16, 266, 49), "indigo")
	S.label(p, Rect2(3, 0, 260, 48), title, 22, S.CREAM, true, true)

func input_box(parent: Node, r: Rect2, value: String, limit: int) -> LineEdit:
	var input := LineEdit.new()
	input.text = value
	input.max_length = limit
	input.select_all_on_focus = true
	input.add_theme_font_size_override("font_size", 15)
	input.add_theme_stylebox_override("normal", S.edit_frame())
	S.place(parent, input, r)
	return input

func _focus_slot(i: int) -> void:
	selected = posmod(i,3)
	if focus_card:
		page.remove_child(focus_card)
		focus_card.queue_free()
	focus_card = Control.new()
	focus_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.place(page,focus_card,Rect2(Vector2.ZERO,BASE))
	var side := layout == 2
	var x := 529 if side else 400
	var selector := _surface(focus_card,Rect2(26,173,237,235) if side else Rect2(42,38,235,108),OCEAN,Color("#ce9659"),17)
	S.label(selector,Rect2(5,6,227,33),"Choose traveler" if not test_all_skills else "Test traveler",17,S.GOLD,true,true)
	for j in 3:
		var caption := str(j+1) if pages[j] else "?"
		var label: String = pages[j].hero_name if pages[j] else ("Unavailable" if j in blocked_slots else "Create")
		if side: caption = "%d    %s" % [j+1,label]
		var rect := Rect2(14,46+j*58,209,48) if side else Rect2(16+71*j,45,60,48)
		var tab := _button(selector,rect,caption,_focus_slot.bind(j),j==selected)
		tab.clip_text = true
		tab.tooltip_text = label
		tab.accessibility_name = "Slot %d, %s" % [j+1,label]
	var t: Data = pages[selected]
	if t:
		_slot_model(focus_card,Vector2(x,403),t,0,1.45 if side else 1.27)
	else:
		var token := _surface(focus_card,Rect2(x-45,280,90,90),Color("#452817c5"),SUN,45)
		S.label(token,Rect2(0,0,90,89),"?" if selected in blocked_slots else "+",44,MILK,true,true)
	for step in [-1,1]:
		var b := _button(focus_card,Rect2(x+step*155-22,305,44,44),"<" if step<0 else ">",_focus_slot.bind(selected+step))
		b.tooltip_text = "Previous slot" if step<0 else "Next slot"
		b.accessibility_name=b.tooltip_text
		b.name="NextSlot" if step>0 else "PreviousSlot"
		b.text=""
		b.draw.connect(_slot_arrow.bind(b,step))
	if not side:
		var info := _surface(focus_card,Rect2(254,454,292,113),Color("#412612ed"),SUN,14)
		if t:
			for row in 3:
				S.label(info,Rect2(18,10+row*31,75,30),["Name","Level","EXP"][row],15,S.GOLD,false,true)
				var value := S.label(info,Rect2(94,10+row*31,182,30),[t.hero_name,str(t.level)+"   ·   "+t.current_class(),"%d / %d"%[t.xp,t.xp_needed()]][row],14,MILK)
				value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var gauge:=S.bar(info,Rect2(94,100,174,5),t.xp,t.xp_needed(),Color("7be7c4"))
			gauge.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var remove := _button(focus_card,Rect2(44,491,135,43),"Clear" if t.test_preview else "Delete",_ask_delete.bind(selected))
			remove.tooltip_text = "Review deletion"
		else:
			S.label(info,Rect2(5,13,282,36),"Slot %d"%(selected+1),20,S.GOLD,true,true)
			S.label(info,Rect2(5,55,282,33),"Unreadable save" if selected in blocked_slots else "Create your next traveler",14,MILK,true)
		var play := _button(focus_card,Rect2(612,460,143,44),"Start" if t else "Create",choose_slot.bind(selected),true)
		if selected in blocked_slots:
			play.text = "Unavailable"
			play.disabled = true
		return
	var card := _surface(focus_card,Rect2(x-182,423,364,110),OCEAN,Color("#cf9753"),19)
	var title := "Slot %d" % (selected+1)
	var info := "Create your next character"
	if t:
		title = t.hero_name
		info = "Lv %d   ·   %s   ·   %s" % [t.level,t.race,t.current_class()]
	elif selected in blocked_slots: info = "Unreadable save"
	S.label(card,Rect2(6,3,352,27),title,18,MILK,true,true)
	S.label(card,Rect2(8,31,348,21),info,14,S.GOLD,true)
	var play := _button(card,Rect2(37 if t else 102,59,160,39),"Continue" if t else "Create",choose_slot.bind(selected),true)
	if selected in blocked_slots:
		play.text = "Unavailable"
		play.disabled = true
	elif t:
		var remove := _button(card,Rect2(208,59,119,39),"Clear" if t.test_preview else "Delete",_ask_delete.bind(selected))
		remove.add_theme_stylebox_override("normal",S.frame("ruby"))
		remove.tooltip_text = "Clear this test slot and keep the regular character." if t.test_preview else "Review deletion"

func _slot_arrow(b: Button, direction: int) -> void:
	var path:=PackedVector2Array()
	for p in [Vector2(-7,-11),Vector2(9,0),Vector2(-7,11),Vector2(-3,0)]:
		path.append(b.size*.5+Vector2(direction*p.x,p.y))
	b.draw_colored_polygon(path,Color("ffe29a"))
	b.draw_polyline(PackedVector2Array([path[0],path[1],path[2]]),Color("fffbd8"),2.,true)

func _slot_model(column: Control, at: Vector2, t: Data, direction: int, magnify := 1.0) -> void:
	var doll := Actor.new()
	column.add_child(doll)
	doll.position = at
	doll.preview = true
	doll.facing = direction
	var height := (166 if t.race != "Dwarf" else 146) * magnify
	doll.setup(t.race.to_lower(), height, t.dye, t)
	var handle := Control.new()
	handle.name="RotateTraveler"
	handle.tooltip_text="Drag to turn"
	handle.mouse_default_cursor_shape=Control.CURSOR_HSIZE
	handle.gui_input.connect(func(event):
		preview=doll
		_spin(event))
	S.place(column,handle,Rect2(at-Vector2(75,height),Vector2(150,height+8)))

func slots(notice := "", from_server := false) -> void:
	clean()
	stage = "slots"
	backdrop()
	if layout!=0: plaque("TEST TRAVELER" if test_all_skills else "SELECT CHARACTER")
	pages.clear()
	blocked_slots.clear()
	for i in range(3):
		var t := Data.new(test_all_skills)
		t.local_profile = local_profile
		var exists := t.load_slot(i)
		if not exists and not t.error_message.is_empty():
			blocked_slots.append(i)
		pages.append(t if exists else null)
		if layout != 1: continue
		var column: Control = [left_wing, page, right_wing][i]
		var x := 184 + i * 216
		var base := S.plate(column, Rect2(x - 102, 389, 204, 92), "indigo")
		var details := "Slot %d" % (i + 1)
		if exists:
			_slot_model(column, Vector2(x, 379), t, [1,0,7][i])
			details = "Lv %d  ·  %s" % [t.level, t.current_class()]
			if t.current_class() == t.job:
				details = "Lv %d  ·  %s  ·  %s" % [t.level, t.race, Data.job_title(t.job)]
		var title := t.hero_name if exists else "Empty"
		var rect := Rect2(10, 51, 103, 31) if exists else Rect2(36, 51, 132, 31)
		var button := S.button(base, rect, "Continue" if exists else "Create", choose_slot.bind(i), true)
		if exists:
			var action := "Clear" if t.test_preview else "Delete"
			var remove := S.button(base, Rect2(121, 51, 73, 31), action, _ask_delete.bind(i))
			remove.add_theme_stylebox_override("normal", S.frame("ruby"))
			remove.accessibility_name = "%s %s in slot %d" % [action, title, i + 1]
			remove.tooltip_text = "Free this test slot and keep the regular character." if t.test_preview else (
					"Delete this test copy only." if test_all_skills else "Delete this regular character.")
		if i in blocked_slots:
			title = "Unreadable save"
			button.text = "Unavailable"
			button.disabled = true
			base.tooltip_text = t.error_message
		var name_label := S.label(base, Rect2(9, 6, 186, 23), "", 16, S.CREAM, true, true)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.text = title
		if exists: button.tooltip_text = "Continue as " + title
		S.label(base, Rect2(7, 28, 190, 20), details, 12, S.GOLD, true).clip_text = true
		slot_buttons.append(button)
	if from_server:
		selected = 0
		for i in 3:
			if pages[i] != null:
				selected = i
				break
		if pages[selected] == null and blocked_slots.is_empty():
			choose_slot(0)
			return
	if layout != 1: _focus_slot(selected)
	if notice.is_empty() and not blocked_slots.is_empty():
		notice = "Unreadable saves are protected."
	if not notice.is_empty():
		var strip := S.plate(page, Rect2(122, 488 if layout==1 else 570, 556, 29), "indigo")
		S.label(strip, Rect2(5, 0, 546, 29), notice, 14, S.CREAM, true)
	_button(page, Rect2(337, 524, 126, 36) if layout==1 else Rect2(612, 514, 143, 44) if layout==0 else Rect2(16,545,99,37), "Back", realm)

func _ask_delete(index: int) -> void:
	if stage != "slots" or pages[index] == null: return
	var t: Data = pages[index]
	clean()
	stage = "delete"
	backdrop()
	plaque("Clear test slot?" if t.test_preview else "Delete character?")
	_slot_model(page, Vector2(400, 311), t, 0)
	var card := S.plate(page, Rect2(163, 324, 474, 220), "indigo")
	var mode := "Test" if test_all_skills else "Regular"
	var info := "%s slot %d   ·   Lv %d   ·   %s" % [mode, index + 1, t.level, t.current_class()]
	S.label(card, Rect2(12, 12, 450, 36), t.hero_name, 23, S.CREAM, true, true).clip_text = true
	S.label(card, Rect2(12, 48, 450, 23), info, 15, S.GOLD, true)
	var message := "Permanently delete this character, including all pets, items and progress? This cannot be undone."
	if t.test_preview:
		message = "Free this test slot for a new character? Your regular character and progress will stay saved."
	elif test_all_skills:
		message = "Permanently delete this test character and all test progress? Regular saves will stay unchanged."
	var text := S.label(card, Rect2(27, 75, 420, 72), "", 16, S.CREAM, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.text = message
	var cancel := S.button(card, Rect2(60, 162, 145, 38), "Cancel", slots, true)
	var delete_button := S.button(card, Rect2(219, 162, 195, 38), "Clear test slot" if t.test_preview else "Delete character", _delete_slot.bind(index))
	delete_button.add_theme_stylebox_override("normal", S.frame("ruby"))
	cancel.focus_mode = Control.FOCUS_ALL
	delete_button.focus_mode = Control.FOCUS_ALL
	cancel.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if stage=="login" and signup and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_switch_login()
	elif stage == "delete" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		slots()

func _delete_slot(index: int) -> void:
	if stage != "delete": return
	var t: Data = pages[index]
	if not t.delete_character():
		slots(t.error_message)
		return
	slots("Slot %d is ready for a new character." % (index + 1))

func choose_slot(index: int) -> void:
	if stage != "slots" or index in blocked_slots:
		return
	selected = index
	if pages[index] != null:
		_depart(pages[index])
		return
	draft = Data.new(test_all_skills)
	draft.begin_traveler()
	draft.slot = index
	draft.local_profile = local_profile
	tint_key = "Suit"
	create_traveler()

func create_traveler() -> void:
	clean()
	stage = "create"
	backdrop()
	plaque("New character")
	var skill_card := S.plate(page, Rect2(259, 80, 282, 72), "paper")
	skill_note = S.label(skill_card, Rect2(16, 7, 250, 58), "", 13, S.INK, true)
	skill_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stats := S.plate(left_wing, Rect2(19, 139, 230, 310), "paper")
	var looks := S.plate(right_wing, Rect2(543, 139, 238, 310), "paper")
	var head := S.plate(stats, Rect2(11, 12, 208, 39), "azure")
	S.label(head, Rect2(4, 0, 200, 34), "BASE STATS", 20, S.GOLD, true, true)
	stats_labels.resize(6)
	for i in range(6):
		var idx: int = [0, 1, 2, 3, 5, 4][i]
		var row := _strip(stats, Rect2(12, 55 + i * 40, 205, 38), i)
		S.label(row, Rect2(7, 1, 72, 34), ["STR", "DEX", "INT", "CHA", "CON", "LUK"][i], 16, S.INK, true, true)
		stats_labels[idx] = S.label(row, Rect2(112, 0, 42, 36), "", 18, S.INK, true, true)
	for i in 4:
		var key: String = ["Race", "Sex", "Looks", "Trim dye"][i]
		var row := _strip(looks, Rect2(7, 261 if i == 3 else 17 + i * 44, 224, 34), i)
		S.label(row, Rect2(5, 1, 65, 33), ["RACE", "SEX", "MODEL", "DYE"][i], 13, S.INK, true, true)
		if i in [1,2]:
			model_keys[key] = []
			var labels := ["Male","Female"] if i==1 else ["1","2","3"]
			for choice in labels.size():
				var label: String = labels[choice]
				var b := S.button(row,Rect2(74,3,47,28),label,_set_variant.bind(key,choice))
				b.accessibility_name = "Model " + label if i==2 else label
				model_keys[key].append(b)
			continue
		S.button(row, Rect2(74, 6, 24, 23), "‹", cycle.bind(key, -1))
		option_labels[key] = S.label(row, Rect2(99, 0, 97, 35), "", 14, S.INK, true)
		S.button(row, Rect2(198, 6, 24, 23), "›", cycle.bind(key, 1), true)
	var colors := S.plate(looks, Rect2(10, 151, 218, 108), "azure")
	swatch = ColorRect.new()
	S.place(colors, swatch, Rect2(187, 37, 20, 59))
	for i in range(3):
		var key: String = ["Suit", "Hair", "Skin"][i]
		tint_buttons[key] = S.button(colors, Rect2(7 + i * 69, 5, 66, 23), key.to_upper(), select_tint.bind(key))
		S.label(colors, Rect2(8, 30 + i * 24, 25, 24), ["R", "G", "B"][i], 15, [Color.SALMON, Color.GREEN_YELLOW, Color.LIGHT_BLUE][i], true, true)
		var slider := HSlider.new()
		slider.max_value = 255
		slider.step = 1
		S.place(colors, slider, Rect2(37, 34 + i * 24, 143, 16))
		sliders.append(slider)
		slider.value_changed.connect(change_tint)
	preview = Actor.new()
	preview.preview = true
	preview.facing = 0
	page.add_child(preview)
	preview.position = Vector2(400, 409)
	turn_drag = 0
	var handle := Control.new()
	S.place(page, handle, Rect2(259, 157, 282, 267))
	handle.mouse_default_cursor_shape = Control.CURSOR_DRAG
	handle.tooltip_text = "Drag to turn"
	handle.gui_input.connect(_spin)
	var left := S.button(page, Rect2(298, 425, 35, 30), "<", _turn.bind(-1))
	left.tooltip_text = "Turn left"
	walk_toggle = S.button(page, Rect2(344, 425, 112, 30), "Walk", _toggle_walk)
	var right := S.button(page, Rect2(467, 425, 35, 30), ">", _turn.bind(1))
	right.tooltip_text = "Turn right"
	var card := S.plate(page, Rect2(231, 474, 338, 98), "paper")
	for i in range(2):
		var row := _strip(card, Rect2(11, 10 + 40 * i, 315, 38), i)
		S.label(row, Rect2(5, 1, 103, 36), ["NAME", "NICKNAME"][i], 14, S.INK, true, true)
		var field := input_box(row, Rect2(109, 5, 198, 28), draft.hero_name if i == 0 else draft.nickname, 16)
		if i == 0:
			name_edit = field
		else:
			nick = field
	slot_note = S.label(page, Rect2(110, 572, 580, 24), "", 13, S.CREAM, true)
	S.button(right_wing, Rect2(594, 502, 144, 42), "START", confirm, true)
	S.button(left_wing, Rect2(62, 502, 144, 42), "EXIT", slots)
	name_edit.text_changed.connect(func(_v): slot_note.text = "")
	name_edit.text_submitted.connect(func(_s): confirm())
	update_preview()

func _strip(parent: Control, rect: Rect2, index: int) -> ColorRect:
	var row := ColorRect.new()
	row.color = Color("#b97b2020") if index % 2 == 0 else Color.TRANSPARENT
	S.place(parent, row, rect)
	return row

func _turn(step: int) -> void:
	preview.facing = posmod(preview.facing + step, 8)

func _spin(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		turn_drag = 0
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn_drag += event.relative.x
		var steps := int(turn_drag / 28.0)
		_turn(steps)
		turn_drag -= steps * 28

func _toggle_walk() -> void:
	preview.walk = not preview.walk
	walk_toggle.text = "Stand" if preview.walk else "Walk"

func select_tint(key: String) -> void:
	tint_key = key
	for name_of_tint in tint_buttons:
		tint_buttons[name_of_tint].add_theme_stylebox_override("normal", S.frame("amber" if key == name_of_tint else "azure"))
	var c: Color = draft.skin_color
	if key == "Suit":
		c = draft.suit_color if draft.suit_color.a else Actor.SUITS[draft.dye]
	if key == "Hair":
		c = draft.hair_color if draft.hair_color.a else Actor.Figure.Models.default_hair(draft.race.to_lower(),draft.feminine,draft.look)
	swatch.color = c
	for i in range(3):
		sliders[i].set_value_no_signal(c[i] * 255)

func change_tint(_v: float) -> void:
	swatch.color = Color.from_rgba8(int(sliders[0].value), int(sliders[1].value), int(sliders[2].value))
	draft.set(tint_key.to_lower() + "_color", swatch.color)
	_show_model()

func _set_variant(key: String, choice: int) -> void:
	if key=="Looks": draft.look = choice
	else: draft.feminine = choice==1
	update_preview()

func cycle(key: String, direction: int) -> void:
	match key:
		"Race": draft.race = Data.RACES[posmod(Data.RACES.find(draft.race) + direction, 3)]
		"Trim dye":
			tint_key = "Suit"
			draft.dye = posmod(draft.dye + direction, 3)
			draft.suit_color = Color.TRANSPARENT
		"Sex": draft.feminine = not draft.feminine
		"Looks": draft.look = posmod(draft.look + direction,draft.look_count())
	update_preview()

func _show_model() -> void:
	preview.setup(draft.race.to_lower(), 199 if draft.race != "Dwarf" else 176, draft.dye, draft)
	option_labels["Trim dye"].text = "Custom" if draft.suit_color.a else Data.DYES[draft.dye]

func update_preview() -> void:
	draft.look = clampi(draft.look,0,draft.look_count()-1)
	_show_model()
	select_tint(tint_key)
	option_labels["Race"].text = draft.race
	for key in model_keys:
		var active: int = draft.look if key=="Looks" else int(draft.feminine)
		var count: int = draft.look_count() if key=="Looks" else 2
		var spacing := 150.0 / count
		for j in model_keys[key].size():
			var button: Button = model_keys[key][j]
			if key=="Looks" and j<count:
				button.tooltip_text = Actor.Figure.Models.variant(draft.race.to_lower(),draft.feminine,j)[0]
			button.visible = j < count
			button.position.x = 74 + j * spacing
			button.size.x = spacing - 3
			button.add_theme_stylebox_override("normal",S.frame("amber" if j==active else "key"))
	var values := draft.stats()
	for i in range(stats_labels.size()):
		stats_labels[i].text = str(values[i])
	skill_note.text = "Test save · Start in Gion with a pet. Press Ctrl+X for all class skills." if test_all_skills else "Your adventure begins in Gion. Meet Mae outside Town Center to begin an apprenticeship."

func confirm() -> void:
	var chosen := name_edit.text.strip_edges()
	if chosen.is_empty():
		slot_note.text = "Enter a name to create your traveler."
		return
	draft.hero_name = chosen
	draft.nickname = nick.text.strip_edges()
	if test_all_skills:
		draft.rest()
		draft.stones=0
	else:
		# Race can change after the draft is created. Fill only the vitals.
		draft.hp = draft.max_hp()
		draft.mp = draft.max_mp()
	if FileAccess.file_exists(draft.file_path()):
		slot_note.text = "Slot already in use. Return to traveler selection."
		return
	if draft.save_profile() != OK:
		slot_note.text = "The traveler could not be saved. Check the save folder."
		return
	_depart(draft)

var loading: ProgressBar

func advance_loading(step: int) -> void:
	if not is_instance_valid(loading): return
	loading.value = step
	if DisplayServer.get_name()!="headless": RenderingServer.force_draw()

func loading_screen() -> ProgressBar:
	clean()
	stage = "loading"
	z_index = 10
	backdrop()
	_logo(false)
	var frame := _surface(page,Rect2(196,267,408,66),Color("#432719f7"),SUN,15)
	S.label(frame,Rect2(8,3,392,27),"Entering the valley",16,S.GOLD,true,true)
	return S.bar(frame,Rect2(14,33,380,19),1,4,Color("#34bead"))

func _depart(traveler: Data) -> void:
	loading = loading_screen()
	advance_loading(1)
	enter_world.emit(traveler)
