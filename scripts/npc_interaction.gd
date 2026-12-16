extends RefCounted
## Each page keeps both services available. A shop or quest visit returns to
## the line the traveler was reading, including after a purchase or hand-in.
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Journal = preload("res://scripts/quest_journal.gd")
const Store = preload("res://scripts/gion_store.gd")
const CustomNPCs = preload("res://scripts/custom_npcs.gd")

static func talk(game, key: String, page := 0, receipt := "") -> void:
	var row: Dictionary = CustomNPCs.npcs[key]
	var lines: Array = row.dialogue
	game._open_modal()
	var height := 212 if receipt.is_empty() else 245
	var panel := S.plate(game.modal,Rect2((game.modal.size.x-584)*.5,game.modal.size.y-72-height,584,height),"paper")
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var title := S.titlebar(panel,"",game.close_modal)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.text = row.name + "   ·   " + row.role
	var frame := S.plate(panel,Rect2(16,36,110,116),"pearl")
	var portrait := Actor.new()
	frame.add_child(portrait)
	portrait.position = Vector2(55,105)
	portrait.persona = row.persona
	portrait.preview = true
	portrait.setup(row.race,94,int(row.dye))
	var text := ScrollContainer.new()
	text.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	S.place(panel,text,Rect2(144,36,424,116))
	var line := S.label(text,Rect2(),lines[page],15,S.INK)
	line.name = "Dialogue"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if receipt:
		var status := S.plate(panel,Rect2(16,159,552,29),"jade")
		status.tooltip_text = receipt
		var label := S.label(status,Rect2(9,0,534,29),"",13,S.CREAM,true)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.text = receipt
	var y := height-46
	var x := 16
	if not Store.stock(key).is_empty():
		S.button(panel,Rect2(x,y,90,32),"Shop",Store.open.bind(game,"",0,key,talk.bind(game,key,page)),true)
		x += 98
	if not game.profile.Quests.for_npc(game.profile,key).is_empty():
		S.button(panel,Rect2(x,y,90,32),"Quests",_quests.bind(game,key,page),true)
	if lines.size() > 1:
		S.button(panel,Rect2(240,y,88,32),"Previous",talk.bind(game,key,page-1)).disabled = page==0
		S.label(panel,Rect2(328,y,60,32),"%d / %d" % [page+1,lines.size()],14,S.INK,true)
		S.button(panel,Rect2(388,y,80,32),"Next",talk.bind(game,key,page+1)).disabled = page+1==lines.size()
	S.button(panel,Rect2(476,y,92,32),"Close",game.close_modal)

static func _quests(game, key: String, page: int) -> void:
	var rows: Array[Dictionary] = game.profile.Quests.for_npc(game.profile,key)
	var offers := {}
	for row in rows:
		if row.state == "Active" and row.action.is_empty() and not Store.stock(key).is_empty():
			row.action = "Shop"
		offers[row.id] = row
	game._open_modal()
	var journal := Journal.new()
	journal.heading = CustomNPCs.npcs[key].name + "   ·   Quests"
	game.modal.add_child(journal)
	journal.setup(rows,_act.bind(game,key,page,offers),talk.bind(game,key,page),true)

static func _act(id: String, game, key: String, page: int, offers: Dictionary) -> void:
	var p = game.profile
	var area = game.world.area
	if key not in area.points or p.area!=area.id or p.spot.distance_to(area.points[key].landing)>15:
		game.close_modal()
		return
	var row: Dictionary = offers[id]
	var level_gains: Array[Dictionary] = []
	var receipt := ""
	if row.state == "Available":
		if p.Quests.accept(p,id,key): receipt = "Accepted   ·   " + row.title
	elif row.ready:
		if not p.Quests.turn_in(p,id,key,level_gains).is_empty(): receipt = "Received   ·   " + row.reward
	elif row.action == "Shop":
		Store.open(game,"",0,key,_quests.bind(game,key,page))
		return
	else:
		game._follow_quest(id)
		return
	if receipt.is_empty():
		game.dialog("Quest not saved",p.error_message,"Continue",_quests.bind(game,key,page))
		return
	game._changed(receipt)
	game.hud.panels.refresh()
	game.notify_level(level_gains)
	talk(game,key,page,receipt)
