extends "res://tests/playtest.gd"
## godot --resolution 1280x720 --fixed-fps 60 --script res://tests/milestone2.gd -- --shots=path
const Journal = Data.Quests

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("vale-journal-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK or (shots!="" and DirAccess.make_dir_recursive_absolute(shots)!=OK):
		push_error("Cannot create an isolated test directory")
		quit(1)
		return
	Data.save_root = test_dir
	if DisplayServer.get_name() == "headless": root.size = Vector2i(800,600)
	_rules()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _journey()
	finish()

func _traveler(job: String, slot: int) -> Data:
	var p := Data.new()
	p.slot = slot
	p.look = 2
	p.hero_name = "Rowan"
	p.job = job
	p.starter_pool = ["light_bull"]
	check(Journal.entries(p).is_empty() and not Journal.accept(p,"orchard"),"Tutorial gates Gion")
	check(p.accept_quest(),"Accept tutorial")
	p.area = "dungeon"
	for chest in Data.CHESTS: check(p.claim(chest),"Open "+chest)
	p.area = "town"
	check(p.hatch() and p.report(),"Hatch and report")
	p.area = "gion"
	p.spot = Areas.HOME.gion
	p.rest()
	return p

func _rules() -> void:
	var p := _traveler("Journeyman",1)
	check(not Journal.accept(p,"sparks") and not Journal.accept(p,"lantern"),"Prerequisites hold")
	check(Journal.accept(p,"nets") and not Journal.accept(p,"nets"),"Accept once")
	check(not Journal.ready(p,"nets") and Areas.objective(p)=="water_spider","Walk to the drop source")
	for i in 2:
		var fight := Combat.new(p,"water_spider")
		fight.rng.seed = 17
		fight.enemy_hp = 1
		check(fight.resolve("attack","guard") and fight.quest_updates.size()==1,"Silk comes from battle")
		check(Journal.progress(p,"nets")==i+1,"Inventory quantity drives progress")
	check(Journal.ready(p,"nets") and Areas.objective(p)=="angler","Ready to deliver")
	check(Journal.marker(p,"angler")=="?","Delivery is ready")
	p._take_stack("Silk Cocoon",1)
	check(Journal.marker(p,"angler")!="?","Delivery marker follows inventory")
	check(not Journal.ready(p,"nets") and Journal.turn_in(p,"nets").is_empty(),"Spent items cannot be delivered")
	Data.Loot.grant(p,"Silk Cocoon")
	var backup := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(Journal.turn_in(p,"nets").is_empty() and p._snapshot()==backup,"Restore quest, loot and levels on failed write")
	Data.save_root = test_dir
	# Water Spiders can also drop this reward before the turn-in.
	var charms := p.quantity("tide_charm")
	check(not Journal.turn_in(p,"nets").is_empty() and p.quantity("Silk Cocoon")==0,"Consume exact objective")
	check(p.quantity("tide_charm")==charms+1,"One Tide Charm for completing the quest")
	check(Journal.turn_in(p,"nets").is_empty() and p.quantity("tide_charm")==charms+1,"No duplicate claim")
	check(Journal.accept(p,"companion"),"Training open to every class")
	var battle := Combat.new(p,"earth_slime")
	# The later delivery expects just the Coal from the Fire Beetle hunt.
	battle.rng.seed = 17
	battle.enemy_hp = 1
	check(battle.allowed("seal") and battle.resolve("attack","guard"),"Apprentice can choose to attack or capture")
	check(not Journal.turn_in(p,"companion").is_empty() and not Journal.unlocked(p,"beastlore"),"Training stands alone")
	p.reward(1100)
	check(p.promote("Beastmaster") and Journal.accept(p,"beastlore"),"Beastmaster unlocks capture quest")
	check(Journal.accept(p,"orchard"),"Track parallel hunt")
	battle = Combat.new(p,"wood_rat")
	battle.enemy_hp = 1
	battle.rng.seed = 13
	check(battle.resolve("seal","guard") and Journal.ready(p,"beastlore"),"Capture quest")
	check(Journal.progress(p,"orchard")==0 and battle.drops.is_empty(),"A seal is not a kill")
	check(Journal.track(p,"beastlore") and Areas.objective(p)=="ranger","Track ready contract")
	var loaded := Data.new()
	check(loaded.load_profile(1) and loaded.contracts==p.contracts and loaded.tracked_quest=="beastlore","Independent saved journal")
	for id in ["orchard","sparks"]:
		if id=="sparks": check(Journal.accept(p,id),"Follow-up unlocked")
		for i in Journal.JOBS[id].total:
			battle = Combat.new(p,Journal.JOBS[id].species)
			battle.rng.seed = 17
			battle.enemy_hp = 1
			check(battle.resolve("attack","guard"),"Make hunt progress")
		check(not Journal.turn_in(p,id).is_empty(),"Return to Mika for "+id)
	check(Journal.accept(p,"lantern") and Journal.ready(p,"lantern"),"Use Coal from previous hunt")
	check(not Journal.turn_in(p,"lantern").is_empty() and p.quantity("Coal")==1,"Leave extra Coal")
	check(loaded.load_profile(1) and Journal.entries(loaded).size()==1+loaded.contracts.size(),"Save and restore final story")
	var rank := Data.PetStats.MAX_LEVEL - 1
	p.pet_progress[p.pet].level = rank
	p.pet_progress[p.pet].xp = Data.PetStats.threshold(rank) - 1
	battle = Combat.new(p,"wood_rat")
	battle.rng.seed = 17
	battle.enemy_hp = 1
	check(battle.resolve("attack","guard") and not battle.pet_rewards.is_empty() and "+1 XP" in battle.pet_rewards[0],"Only show earned pet XP at the cap")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	cfg.set_value("journal","contracts",{"sparks":9})
	cfg.save(p.file_path())
	check(not loaded.load_profile(1),"Reject corrupted progress")
	cfg.erase_section("journal")
	cfg.save(p.file_path())
	check(loaded.load_profile(1) and loaded.contracts.is_empty() and loaded.tracked_quest=="","Pre-journal saves still work")

func _journey() -> void:
	var p := _traveler("Diviner",0)
	p.xp = 12
	check(p.contracts.is_empty() and Journal.has_offer(p,"host"),"Per-character journal and first quest marker")
	game.enter_world(p)
	game.encounter_size = 1
	await _settle()
	await tap(KEY_J)
	if not check(game.modal!=null,"J opens the journal"): return
	await shot("available")
	check(Journal.active(p)=="" and Journal.entries(p).size()==1,"No available quests in journal")
	game.close_modal()
	check(game.world.quest_marks.host.state=="!","Mika has a new assignment")
	await _visit("host")
	await until_still()
	await _settle()
	if not check(game.modal!=null,"Walk to Mika"): return
	await shot("mika")
	press(game.modal,"Accept quest")
	check(Areas.objective(p)=="wood_rat" and not Journal.has_offer(p,"host"),"Accept and set HUD target")
	game.world.relocate(game.world.area.points.ranger.landing)
	game.interact("ranger")
	press(game.modal,"Accept quest")
	check(Journal.track(p,"orchard"),"Follow the hunt")
	game._changed()
	await click_control(game.hud.find_child("Journal",true,false))
	if not check(game.modal!=null,"HUD book opens the journal"): return
	await shot("journal")
	press(game.modal,"Track & walk")
	await until_still()
	await until_revealed()
	if not check(game.arena and game.arena.fight.species=="wood_rat","Journal leads to the right encounter"): return
	var arena = game.arena
	var fight: Combat = arena.fight
	arena.pace = .025
	fight.enemy_hp = 1
	# Exercise the equipment row as well as the guaranteed material.
	for roll in 100:
		fight.rng.seed = roll
		if fight.rng.randi_range(1,100) <= Data.Loot.TABLE.wood_rat.chance:
			fight.rng.seed = roll
			break
	arena.dispatch("stone")
	check(p.stones==5 and arena.pending=="seal","Shortcut queues the capsule")
	await tap(KEY_F5)
	await click_control(arena.target_button)
	await tap(KEY_F7)
	await until_acted()
	check(game.receipt==null,"No panel during the return fade")
	await until_revealed()
	if not check(game.arena==null and game.receipt!=null and game.world.hero.visible and game.world.blocked,"Open results over the field"): return
	await shot("rewards")
	check(fight.player_xp==12 and fight.coins_awarded==12 and fight.drops.size()>=2 and p.quantity("orchard_ring")==1,"Show real gear, materials, coins and XP")
	check(p.level==2 and fight.growth_awarded.size()==3 and fight.free_awarded==3,"Show level gains")
	check(fight.quest_updates.size()==2 and Journal.progress(p,"orchard")==1,"Both active objectives advanced")
	var saved := _resume()
	check(saved.contracts==p.contracts and saved.random_growth==p.random_growth and saved.quantity("Apple")==1,"Saved while popup is open")
	var old := p._snapshot()
	await game.return_from_battle()
	fight._reward()
	check(old==p._snapshot() and game.modal.find_children("BattleRewards","Panel",true,false).size()==1,"Repeated callback pays once")
	press(game.receipt,"Spend attribute points")
	await until_revealed()
	await _settle()
	if not check(game.hud.panels.windows.has("status"),"Spend shortcut opens the sheet"): return
	await shot("attributes")
	for i in 3:
		game.hud.panels.increases[2].pressed.emit()
		await process_frame
	check(p.growth[2]==3 and _resume().unspent_points()==0,"Put all free points into INT")
	game.hud.panels.close_all()
	await tap(KEY_J)
	await shot("progress")
	await tap(KEY_J)
	await game.start_battle("wood_rat")
	arena = game.arena
	arena.pace = .025
	arena.fight.enemy_hp = 1
	# Keep a random regional Apple from masking a duplicate payout on retry.
	arena.fight.rng.seed = 17
	Data.save_root = test_dir.path_join("missing")
	await tap(KEY_F5)
	await click_control(arena.target_button)
	await tap(KEY_F7)
	await until_acted()
	await until_revealed()
	check(not game.receipt.ensure_saved(),"Pending rewards block close while saving fails")
	check(press(game.receipt,"Retry save"),"Failure keeps a retryable receipt")
	await shot("retry")
	Data.save_root = test_dir
	press(game.receipt,"Retry save")
	check(_resume().quantity("Apple")==2,"Retry saves drops once")
	press(game.receipt,"Continue")
	await until_revealed()
	game.world.relocate(game.world.area.points.host.landing)
	await _settle()
	check(game.world.quest_marks.host.is_visible_in_tree() and game.world.quest_marks.host.state=="?","Mika shows a completed hunt")
	await shot("ready-to-report")
	game.interact("host")
	await shot("report")
	var rings := p.quantity("orchard_ring")
	var coins := p.gion_coins
	press(game.modal,"Collect reward")
	check(_resume().contracts.get("orchard")==Journal.CLAIMED and p.quantity("orchard_ring")==rings+1 and p.gion_coins==coins+45,"Collect a second ring without selling it")
	await tap(KEY_J)
	press(game.modal,"Completed")
	await _settle()
	press(game.modal,"Trouble in the Orchard")
	await shot("completed")
