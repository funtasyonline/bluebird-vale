extends SceneTree
## godot --headless --script res://tests/npc_inspector.gd
const Inspector = preload("res://scripts/editor/npc_inspector.gd")
const Items = Inspector.Items
const UI = Inspector.UI
var inspector := Inspector.new()
var edits := 0
var failed := false
var shots := ""

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func _shot(title: String) -> void:
	for i in 4: await process_frame
	check(inspector.size.x<=root.size.x and inspector.size.y<=root.size.y,"Fits the inspector at "+title)
	for node in inspector.find_children("*","Control",true,false):
		if node.is_visible_in_tree() and node.get_parent() is Container:
			check(node.get_global_rect().end.x<=root.size.x,"%s overflows at %s" % [node.name,title])
	if shots:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots.path_join(title+".png"))

func _press(text: String) -> void:
	for b in inspector.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==text and not b.disabled:
			if b is CheckBox: b.button_pressed = not b.button_pressed
			else: b.pressed.emit()
			return
	check(false,"Button available: "+text)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(344,530)
	var panel := UI.panel(inspector,14)
	panel.theme = UI.theme()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	inspector.changed.connect(func(): edits += 1)
	await _shot("no-npc")
	var npc := {"name":"Mona","role":"Herbalist","race":"elf","dye":1,"persona":"merchant",
		"dialogue":["The oldest moss grows on the north side of the river. Bring some if you visit!"],
		"quests":[], "delivery":{}, "shop":[]}
	inspector.edit(npc,{})
	_press("Shop")
	await _shot("no-stock")
	_press("Quests")
	check(inspector._body.get_child(0).disabled,"No quest without a saved item")
	var items := {"item_tea":Items.defaults("consumable"),"item_ring":Items.defaults("gear"),
		"item_bark":Items.defaults("material")}
	items.item_tea.name = "Lucent Tea"
	items.item_ring.name = "Roaming Ring of the Summer Isles"
	items.item_ring.price = 9999
	items.item_bark.archived = true
	inspector.edit(npc,items)
	_press("Looks")
	check(edits==0,"Opening inspector does not edit data")
	inspector._name.text_changed.emit("  Ana  ")
	inspector._role.text_changed.emit("Herb seller")
	check(npc.name=="Ana" and npc.role=="Herb seller" and edits==2,"Change name and role")
	_press("Blue")
	check(npc.dye==0 and inspector._portrait.persona=="merchant","Change dye")
	inspector.edit(npc,items)
	await _shot("looks")
	var choices := inspector.find_children("*","OptionButton",true,false)
	choices[0].item_selected.emit(2)
	choices = inspector.find_children("*","OptionButton",true,false)
	choices[1].item_selected.emit(2)
	check(npc.race=="dwarf" and inspector._portrait.model=="dwarf" and npc.persona=="guide","Change race and outfit")
	_press("Dialogue")
	_press("+  Add page")
	var pages := inspector._body.find_children("*","TextEdit",false,false)
	pages.back().text = "I'll trade you some seeds."
	pages.back().text_changed.emit()
	check(npc.dialogue[1]=="I'll trade you some seeds.","Edit dialogue")
	_press("Later")
	check(npc.dialogue[0]=="I'll trade you some seeds.","Reorder pages")
	await _shot("dialogue")
	_press("Remove")
	check(npc.dialogue.size()==1,"Remove page")
	for i in 7: _press("+  Add page")
	await _shot("eight-pages")
	check(inspector._scroll.scroll_vertical>0,"Reveal the most recent page")
	check(npc.dialogue.size()==8 and inspector._body.get_child(0).get_child(1).disabled,"Limit dialogue to eight pages")
	_press("Shop")
	_press("Lucent Tea")
	check(npc.shop==["item_tea"],"Assign item by ID")
	await _shot("stock")
	_press("Quests")
	_press("Trouble in the Orchard")
	_press("Thread for the Nets")
	check(npc.quests==["orchard","nets"],"Assign two Gion quests")
	await _shot("gion")
	_press("Offer a delivery quest")
	choices = inspector._body.find_children("*","OptionButton",true,false)
	choices[1].item_selected.emit(2)
	var amounts := inspector._body.find_children("*","SpinBox",true,false)
	amounts[0].value = 4
	amounts[1].value = 35
	amounts[2].value = 12
	check(npc.delivery.reward=="item_ring" and npc.delivery.item=="item_tea","Select delivery and reward")
	check(npc.delivery.count==4 and npc.delivery.xp==35 and npc.delivery.coins==12,"Delivery quantity and payout")
	await _shot("delivery")
	items.item_tea.archived = true
	inspector.edit(npc,items)
	_press("Shop")
	_press("Lucent Tea")
	check(npc.shop.is_empty(),"Remove an unavailable item")
	_press("Quests")
	_press("Offer a delivery quest")
	check(npc.delivery.is_empty() and npc.quests.size()==2,"Remove custom delivery independently")
	inspector.edit({},items)
	check(not inspector._identity.visible,"No stale inspector")
	panel.free()
	if not failed: print("NPC inspector checks passed.")
	quit(int(failed))
