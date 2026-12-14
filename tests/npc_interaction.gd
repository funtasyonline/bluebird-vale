extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/npc_interaction.gd
## Run without --headless and append -- --shots=path for visual checks.
const Items = Data.CustomItems
const Store = preload("res://scripts/gion_store.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")
const NPC := "npc_sella"
const QUEST := "Lanterns for the night market in the fog"

func _install() -> bool:
	var map := Draft.template("Lantern Grove","meadow",true)
	var problem := Areas.install_maps({"maps":{"map_grove":map},
		"links":[{"a":["town",612,516],"b":["map_grove",1008,576]}]})
	if not check(problem.is_empty(),"Playable map. " + problem): return false
	var npc := Areas.CustomNPCs.defaults("Sella","map_grove",Vector2(660,528))
	npc.race = "elf"
	npc.dialogue = ["Our night market starts at sunset. Will you help light the path for the first visitors?",
		"The wind scattered last year's lanterns among the trees. We found one in the river this spring, still tied to its post. With your help we can hang new ones all the way from the old bridge to the market square."]
	npc.quests = ["orchard","nets"]
	npc.shop = ["item_lantern","item_retired"]
	npc.delivery = {"title":QUEST,"description":"Bring me a lantern for the bridge. I have some for sale if you need one.",
		"item":"item_lantern","count":1,"coins":29,"xp":5,"reward":"item_ring"}
	Items.items = {"item_lantern":Items.defaults("material"),"item_ring":Items.defaults("gear"),
		"item_retired":Items.defaults("gear")}
	Items.items.item_lantern.merge({"name":"Sunlit Lantern","icon":"sun","price":17},true)
	Items.items.item_ring.name = "Dusk Ring"
	Items.items.item_retired.archived = true
	for i in 12:
		var id := "item_tea%d" % i
		var tea := Items.defaults("consumable")
		tea.name = "Orchard tea %d" % (i+1)
		tea.price = 20+i
		Items.items[id] = tea
		npc.shop.append(id)
	problem = Areas.install_npcs(JSON.parse_string(JSON.stringify({NPC:npc})))
	return check(problem.is_empty(),"Install assigned services. " + problem)

func _click(caption: String) -> void:
	await process_frame
	if game.modal:
		for node in game.modal.find_children("*","Button",true,false):
			if node.text == caption and node.is_visible_in_tree() and not node.disabled:
				await click_control(node)
				return
	check(false,"Cannot click " + caption)

func _speech() -> String:
	var label: Label = game.modal.find_child("Dialogue",true,false) if game.modal else null
	return label.text if label else ""

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("npc-shop-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir)!=OK or (shots and DirAccess.make_dir_recursive_absolute(shots)!=OK):
		quit(1)
		return
	Data.save_root = test_dir
	if not _install():
		finish()
		return
	root.size = Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "map_grove"
	p.spot = Areas.HOME.map_grove
	p.gion_coins = 100
	p.rest()
	game.enter_world(p)
	var area: Areas = game.world.area
	var lines: Array = Areas.CustomNPCs.npcs[NPC].dialogue
	check(not Store.purchase(p,area,"item_lantern",NPC),"Remote purchases fail")
	await _visit(NPC,true)
	if not check(_speech()==lines[0],"Click the actor and walk to the assigned dialogue"):
		finish()
		return
	await _click("Next")
	check(_speech()==lines[1],"Next line")
	await shot("npc-dialogue")
	await _click("Previous")
	check(_speech()==lines[0],"Previous line")
	await _click("Next")
	check(Store.stock(NPC).size()==13,"Only active stock")
	for item in ["item_retired","item_unknown","item_ring","Honey"]:
		check(not Store.purchase(p,area,item,NPC),"Cannot purchase " + item)
	p.gion_coins = 16
	check(not Store.purchase(p,area,"item_lantern",NPC) and p.gion_coins==16 and not p.bag_count("item_lantern"),"Insufficient coins")
	p.gion_coins = 100
	var before := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not Store.purchase(p,area,"item_lantern",NPC) and before==p._snapshot(),"Save failure refunds coins and removes the purchase")
	Data.save_root = test_dir
	await _click("Shop")
	await shot("npc-shop")
	await _click("Next")
	await _click("31 coins")
	check(p.bag_count("item_tea11")==1 and _resume().gion_coins==69,"Second page purchase persists")
	await _click("Previous")
	await _click("Back")
	check(_speech()==lines[1],"Shop returns to the same dialogue page")
	await _click("Quests")
	await _click(QUEST)
	await shot("npc-quests")
	await _click("Accept quest")
	check(_speech()==lines[1] and _resume().contracts.size()==1,"Accept selected delivery")
	await _click("Quests")
	await _click("Shop")
	await _click("17 coins")
	await _click("Back")
	await _click("Collect reward")
	var loaded := _resume()
	check(loaded.bag_count("item_lantern")==0 and loaded.bag_count("item_ring")==1 and loaded.gion_coins==81,"Shop purchase and hand-in survive reload")
	await shot("npc-receipt")
	await _click("Quests")
	await _click("Available")
	await _click("Trouble in the Orchard")
	await _click("Accept quest")
	check(_resume().contracts.has("orchard"),"Accept an assigned Gion quest")
	await _click("Close")
	check(game.modal==null and not game.world.blocked,"Return to the field")
	finish()
