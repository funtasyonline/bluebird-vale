extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/npc_quests.gd
const Q = Data.Quests
const People = preload("res://scripts/custom_npcs.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")

func _catalog() -> Dictionary:
	var tea := Data.CustomItems.defaults("consumable")
	tea.name = "Peach Tea"
	var ring := Data.CustomItems.defaults("gear")
	ring.name = "Peach Ring"
	Data.CustomItems.items = {"item_tea":tea,"item_ring":ring}
	var map := Draft.template("Market","meadow",false)
	var problem := Areas.install_maps({"maps":{"map_market":map},"links":[
		{"a":["gion",2580,3192],"b":["map_market",288,480]}
	]})
	check(problem=="","Install market. "+problem)
	var guide := People.defaults("Kira","map_market",Vector2(456,432))
	guide.quests = ["orchard","sparks","beastlore"]
	guide.delivery = {"title":"Afternoon tea","description":"Bring me two cups of peach tea.",
		"item":"item_tea","count":2,"xp":8,"coins":30,"reward":"item_ring"}
	var shop := People.defaults("Iris","map_market",Vector2(888,432))
	shop.shop = ["item_tea"]
	shop.delivery = {"title":"Fresh supplies","description":"Bring a spare cup of tea.",
		"item":"item_tea","count":1,"xp":1,"coins":1,"reward":""}
	return JSON.parse_string(JSON.stringify({"npc_kira":guide,"npc_iris":shop}))

func _reload_profile() -> Data:
	var p := Data.new()
	check(p.load_profile(0),"Reload quest progress")
	return p

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("npc-quests-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	var catalog := _catalog()
	var problem := Areas.install_npcs(catalog)
	if not check(problem=="","Install vendors. "+problem):
		finish()
		return
	var p := Data.new()
	p.area = "map_market"
	p.spot = Areas.HOME[p.area]
	check(Q.for_npc(p,"npc_kira").is_empty() and not Q.has_offer(p,"npc_kira"),"Finish the tutorial before accepting quests")
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.rest()
	var choices := Q.for_npc(p,"npc_kira")
	if not check(choices.size()==2 and Q.has_offer(p,"npc_kira"),"One shared and one custom quest pass prerequisites"):
		finish()
		return
	var id: String = choices[1].id
	check(choices[1].objective=="Bring Peach Tea  × 2" and choices[0].objective.contains("Defeat Wood Rats"),"Preview requirements before accepting")
	check(choices[1].reward.contains("Peach Ring") and choices[1].total==2,"Journal uses display names and exact totals")
	check(not Q.accept(p,id,"npc_kira"),"Cannot accept remotely")
	p.spot = People.landing(catalog.npc_kira)
	check(not Q.accept(p,"nets","npc_kira") and not Q.accept(p,"sparks","npc_kira"),"Check assignments and prerequisites on accept")
	check(Q.accept(p,id,"npc_kira") and not Q.accept(p,id,"npc_kira"),"Accept a delivery only once")
	check(Areas.objective(p)=="npc_iris" and p.objective().contains("Peach Tea"),"Walk to a local supplier")
	check(p.add_stack("item_tea",1)==1 and Q.progress(p,id)==1 and not Q.ready(p,id),"Inventory drives progress")
	check(Q.turn_in(p,id,"npc_kira").is_empty(),"No reward for a partial delivery")
	p.add_stack("item_tea",2)
	check(Q.marker(p,"npc_kira")=="?","A ready delivery takes priority over another offer")
	check(Q.ready(p,id) and Areas.objective(p)=="npc_kira" and Q.for_npc(p,"npc_kira")[1].ready,"Return to the NPC when the goods are ready")
	p.area = "gion"
	p.spot = Areas.HOME.gion
	check(Areas.objective(p)=="portal_0" and p.objective().contains("Market"),"Route back to a custom map from Gion")
	check(Q.turn_in(p,id).is_empty() and Q.turn_in(p,id,"npc_kira").is_empty(),"Cannot turn in at another giver or remotely")
	check(Q.battle_counts(p).is_empty(),"Custom deliveries do not create monster objectives")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	game._follow_quest(id)
	await until_still()
	await _settle()
	check(p.area=="map_market" and Areas.objective(p)=="npc_kira","Follow a tracked delivery through its portal")
	game.dispatch("objective")
	await until_still()
	check(game.modal!=null and p.spot.distance_to(People.landing(catalog.npc_kira))<=15,"Walk up to the assigned NPC")
	game.free()
	game = null
	var old := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(Q.turn_in(p,id,"npc_kira").is_empty() and p._snapshot()==old,"Failed save restores delivery items, XP, coins and tracking")
	Data.save_root = test_dir
	check(not Q.turn_in(p,id,"npc_kira").is_empty(),"Deliver two cups")
	check(p.bag_count("item_tea")==1 and p.bag_count("item_ring")==1 and p.gion_coins==30 and p.xp==8,"Consume exact goods and grant a single payout")
	p = _reload_profile()
	check(Q.for_npc(p,"npc_kira")[1].state=="Completed" and Q.turn_in(p,id,"npc_kira").is_empty(),"Completed deliveries persist and cannot be repeated")
	check(Q.accept(p,"orchard","npc_kira") and Areas.objective(p)=="portal_0","Assigned hunt routes to Gion")
	p.area = "gion"
	p.spot = Areas.HOME.gion
	check(not Q.accept(p,"orchard") and Areas.objective(p)=="wood_rat","One shared quest in the journal")
	for i in 2:
		var fight := Combat.new(p,"wood_rat")
		fight.rng.seed = 17
		fight.enemy_hp = 1
		check(fight.resolve("attack","guard"),"Make progress on the assigned hunt")
	check(Areas.objective(p)=="host" and Q.ready(p,"orchard"),"The original giver still accepts the quest")
	p.area = "map_market"
	p.spot = People.landing(catalog.npc_kira)
	check(Areas.objective(p)=="npc_kira" and not Q.turn_in(p,"orchard","npc_kira").is_empty(),"The local giver honors the same contract")
	check(Q.for_npc(p,"npc_kira").size()==3 and Q.unlocked(p,"sparks"),"Turn-in unlocks a shared follow-up")
	p.area = "gion"
	check(Q.turn_in(p,"orchard").is_empty(),"Shared claim cannot be paid again in Gion")
	p.area = "map_market"
	p.spot = People.landing(catalog.npc_iris)
	var second: String = Q.for_npc(p,"npc_iris")[0].id
	check(Q.accept(p,second,"npc_iris"),"Delivery with coins and XP only")
	check(not Q.turn_in(p,second,"npc_iris").is_empty() and not p.bag_count("item_tea"),"Optional reward can be omitted")
	catalog.npc_iris.delivery = {}
	check(Areas.install_npcs(catalog)=="","Remove a finished task")
	p = _reload_profile()
	check(p.contracts.get(second)==Q.CLAIMED,"Completed ID survives temporary removal")
	var fresh := _catalog()
	fresh["npc_ivy"] = fresh.npc_iris
	fresh.erase("npc_iris")
	fresh.npc_ivy.delivery.item = "item_ring"
	fresh.npc_ivy.delivery.count = 2
	problem = Areas.install_npcs(fresh)
	if not check(problem=="","New stable NPC key. "+problem):
		finish()
		return
	var third: String = Q.for_npc(p,"npc_ivy")[0].id
	check(Q.accept(p,third,"npc_ivy"),"Accept an equipment delivery")
	p.add_stack("item_ring",2)
	check(p.equip("item_ring") and p.bag_count("item_ring")==2,"Only count spare copies in bag slots")
	check(not Q.turn_in(p,third,"npc_ivy").is_empty() and p.quantity("item_ring")==1 and p.is_equipped("item_ring"),"Consume separate gear slots without removing equipped items")
	p = _reload_profile()
	check(p.bag_count("item_ring")==0 and p.quantity("item_ring")==1,"Saved equipment and bag remain consistent")
	fresh["npc_sara"] = fresh.npc_ivy
	fresh.erase("npc_ivy")
	check(Areas.install_npcs(fresh)=="","New task before retirement")
	var last: String = Q.for_npc(p,"npc_sara")[0].id
	check(Q.accept(p,last,"npc_sara"),"Accept before a catalog update")
	check(Areas.install_npcs({})=="","Remove NPC catalog")
	p = _reload_profile()
	check(p.tracked_quest=="" and last not in p.contracts and p.contracts.orchard==Q.CLAIMED,"Retire removed active delivery without breaking shared progress")
	finish()
