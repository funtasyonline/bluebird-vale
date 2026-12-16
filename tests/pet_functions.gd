extends "res://tests/playtest.gd"
## Run against disposable saves. Include -- --shots=<directory> for a visual check.
const Actor = preload("res://scripts/actor.gd")

func _traveler() -> Data:
	var p := Data.new()
	p.hero_name = "Rowan"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "village"
	p.spot = Areas.HOME.village
	p.equipment = {"weapon":"weapon","chest":"armour"}
	for id in Data.PETS:
		p.recruit(id)
		p.pet_progress[p.roster.back()].bond = 80
	p.rest()
	return p

func _assignments() -> void:
	var p := _traveler()
	var slime := p.first_pet("slime")
	var fox := p.first_pet("fox")
	var hare := p.first_pet("hare")
	var unlocks := {"arms":30,"armor":50,"magic":60,"soul":80}
	for role in unlocks:
		var minimum: int = unlocks[role]
		p.pet_progress[slime].bond = minimum - 1
		check(not p.set_pet_role(slime,role) and p.pet==slime,"Reject below " + role)
		p.pet_progress[slime].bond = minimum
		check(p.set_pet_role(slime,role) and p.pet=="" and p.pet_for_role(role)==slime,"Unlock exactly at %d" % minimum)
		check(p.choose_pet(slime) and p.pet_roles.is_empty(),"Calling ends " + role)
	check(not p.set_pet_role("other","rest") and not p.set_pet_role(slime,"bad"),"Validate both pet and role")
	check(p.set_pet_role(fox,"arms") and p.set_pet_role(hare,"arms") and p.pet_role(fox)=="rest","Replace the previous holder")
	check(p.set_pet_role(slime,"soul") and p.pet=="" and p.pet_roles.size()==2,"Support can leave Combat empty")
	check(p.recruit("hare") and p.pet=="" and p.pet_for_role("arms")==hare,"A repeat capture keeps support assignments")
	var second_hare: String = p.roster.back()
	check(second_hare != hare and p.pet_species(second_hare)=="hare" and p.pet_role(second_hare)=="rest","The second hare rests independently")
	Data.save_root = test_dir.path_join("missing")
	check(not p.choose_pet(slime) and p.pet=="" and p.pet_role(slime)=="soul","Failed call restores support")
	Data.save_root = test_dir
	var saved := Data.new()
	check(saved.load_profile(0) and saved.pet=="" and saved.pet_roles==p.pet_roles,"Restore an intentionally empty combat slot")
	check(p.unequip("weapon") and not p.set_pet_role(fox,"arms"),"Arms requires a weapon")
	check(saved.load_profile(0) and saved.pet_role(hare)=="arms" and Combat.new(saved,"fox").support_bonus(saved,"arms",0)==0,"Pause while unequipped")
	check(p.equip("weapon") and Combat.new(p,"fox").support_bonus(p,"arms",0)>0,"Resume with equipment")
	check(p.unequip("armour") and not p.set_pet_role(fox,"armor"),"Armor requires equipment")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	for invalid in [{"soul":slime,"arms":slime},{"unknown":fox},{"combat":hare},{"magic":"other"},{"armor":7}]:
		cfg.set_value("traveler","pet_roles",invalid)
		cfg.save(p.file_path())
		check(not saved.load_profile(0) and saved.pet_roles==p.pet_roles,"Reject malformed support assignments")
	cfg.set_value("traveler","pet_roles",{"soul":slime})
	cfg.set_value("traveler","pet",slime)
	cfg.save(p.file_path())
	check(not saved.load_profile(0),"Reject a pet in both Combat and Soul")
	cfg.set_value("traveler","pet",fox)
	var progress := p.pet_progress.duplicate(true)
	progress[slime].bond = 79
	cfg.set_value("traveler","pet_progress",progress)
	cfg.save(p.file_path())
	check(not saved.load_profile(0),"Reject an unearned function in a save")

func _battle_rules() -> void:
	var p := _traveler()
	var slime := p.first_pet("slime")
	var fox := p.first_pet("fox")
	p.set_pet_role(slime,"rest")
	p.set_pet_role(fox,"arms")
	var c := Combat.new(p,"hare")
	var physical := 4 + int(p.stats()[0]/3.0) + p.level
	var armed := int(physical * 1.2) + 3 # Fire against Wood, plus the fox's flat STR bonus.
	check(c.support_bonus(p,"arms",0)==3 and c.resolve("attack") and c.enemy_max-c.enemy_hp==armed,"Arms sets attack element once")
	check(c.resolve("call:"+fox,"guard") and p.pet_roles.is_empty() and p.pet==fox,"Battle call ends support on commit")
	check(c.resolve("attack","guard") and c.events[0].vitals.foe0==c.enemy_max-armed-physical,"No double benefit after a call")
	p.set_pet_role(fox,"armor")
	p.set_pet_role(slime,"soul")
	p.rest()
	c = Combat.new(p,"fox")
	check(c.support_bonus(p,"armor",0)==2 and c.support_bonus(p,"soul",0)==2,"Resistance favors matching elements")
	check(p.unequip("armour") and c.support_bonus(p,"armor",0)==0 and p.pet_role(fox)=="armor","Removing chest armour pauses an existing Armor bond")
	check(p.equip("armour") and c.support_bonus(p,"armor",0)==2,"Restore Armor support on the same pet")
	p.rest()
	# Both physical attacks land for int(12 - 23 * roll), using 0.1485
	# and 0.1048. The fox's two spells deal int(10 * 0.88) before Soul.
	c.rng.seed = 42
	for turn in 4:
		var hp := p.hp
		var expected: int = [8,8,9,8][turn] - [2,2,2,0][turn]
		check(c.soul_rounds_left()==maxi(0,3-turn),"Soul clock at round %d" % (turn+1))
		check(c.resolve("timeout") and hp-p.hp==expected,"Physical and magical mitigation on round %d" % (turn+1))
		check((c.events.back().effect=="magic")==bool(turn%2),"Staggered enemy spells")
	c = Combat.new(p,"slime")
	check(c.soul_rounds_left()==3 and c.support_bonus(p,"soul",0)==3,"Soul resets next encounter and matches Water")
	p.set_pet_role(slime,"magic")
	for job in Data.JOBS:
		p.job = job
		p.rest()
		c = Combat.new(p,"fox")
		var action := "skill" if job=="Diviner" else "magic"
		var power := (12+int(p.stats()[2]/4.0) if job=="Diviner" else 7+int(p.stats()[2]/3.0))+p.level
		p.mp = 2
		check(not c.resolve(action) and c.enemy_hp==c.enemy_max,"Reject an unaffordable cast")
		p.mp = 3
		check(c.resolve(action) and c.enemy_max-c.enemy_hp==power+5 and p.mp==0 and c.pet_mana[slime]==9,"Magic uses traveler MP with " + job)
	p.set_pet_role(slime,"rest")
	check(not Combat.new(p,"fox").resolve("magic"),"No borrowed spell after resting")

func _same_species() -> void:
	var p := _traveler()
	var first := p.first_pet("wood_rat")
	check(p.recruit("wood_rat"),"Recruit another Wood Rat")
	var second: String = p.roster.back()
	check(p.set_pet_role(first,"arms") and p.choose_pet(second),"Use two Wood Rats together")
	var c := Combat.new(p,"fox")
	check(c.resolve("guard","guard") and c.following("call:"+first)==first
		and p.pet==second and p.active_pet("arms")==first,"Preview the first rat without moving either")
	c.enemy_hp = 1
	check(c.resolve("call:"+first,"attack") and c.outcome=="Victory"
		and p.pet==first and p.pet_role(second)=="rest","Switch between individuals of the same species")
	check(p.pet_progress[first].xp==12 and p.pet_progress[first].bond==83
		and p.pet_progress[second].xp==12 and p.pet_progress[second].bond==3,
		"Support and Combat earn one share each even when the support also fights")

func _button(panel: Node, title: String) -> Button:
	for b in panel.find_children("*","Button",true,false):
		if b.text==title and not b.disabled: return b
	check(false,"Missing button " + title)
	return null

func _field_has_pet() -> bool:
	var w = game.world
	for node in w.depth.get_children():
		if node is Actor and node.model in Data.PETS and node not in w.units.values(): return true
	return false

func _windows() -> void:
	var p := _traveler()
	var slime := p.first_pet("slime")
	var fox := p.first_pet("fox")
	# Exercise the same progression used in play, one win short of level six.
	for id in p.roster:
		p.pet_progress[id].bond = 0
		for i in 29: p.reward_pet(id,12)
	p.reward(29*12)
	var hare := p.first_pet("hare")
	p.set_pet_role(fox,"soul")
	p.set_pet_role(hare,"armor")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	await tap(KEY_P)
	var panels = game.hud.panels
	var book: Panel = panels.windows.book
	check(panels.inspected_pet==slime and p.active_pet("combat")==slime and not _field_has_pet(),"Pet stats open on the active Combat pet without a field model")
	await shot("pet-stats")
	await click_control(_button(book.find_child("Inspect_"+fox,true,false).get_parent(),"Stats"))
	check(panels.inspected_pet==fox and p.pet==slime,"Inspecting keeps the Combat pet selected")
	await click_control(_button(book,"Stats"))
	check(panels.inspected_pet==slime,"Select the original pet")
	await click_control(_button(book,"Functions"))
	check(panels.showing_functions,"Open Functions")
	await shot("pet-functions")
	await click_control(_button(book,"Magic"))
	check(p.pet=="" and p.active_pet("magic")==slime and not game.world.hero.magic_orb,"Magic stays active without a field orb")
	await tap(KEY_ESCAPE)
	game.encounter_size = 1
	await game.start_battle("fox")
	var a = game.arena
	a.pace=.09
	check(not a.actors.has("pet") and a.support_text.text.contains("3 left"),"Show Soul without a Combat pet")
	await click_control(a.commands[2])
	await shot("pet-magic")
	await click_control(_button(a.command_menu,"Tidal Bell"))
	await click_control(a.target_button)
	await until_acted()
	check(a.fight.round_no==2 and a.support_text.text.contains("2 left"),"Cast from the traveler turn and count down")
	await tap(KEY_F10)
	await click_control(_button(a.command_menu,"Cinder Fox   ·   Call"))
	check(not a.support_text.text.contains("Soul") and p.pet=="","Preview hides the outgoing support function")
	await tap(KEY_ESCAPE)
	check(a.support_text.text.contains("Soul") and p.pet_role(fox)=="soul","Undo a call")
	a.fight.enemy_hp=1
	await click_control(a.target_button)
	await until_acted()
	check(a.fight.outcome=="Victory" and a.fight.pet_rewards.size()==3,"All enabled functions train together")
	await until_revealed()
	await shot("pet-rewards")
	press(game.receipt,"Continue")
	await process_frame
	var saved := Data.new()
	check(saved.load_profile(0) and saved.pet=="" and saved.pet_roles==p.pet_roles and saved.pet_progress[slime].level==6,"Progress and functions save on return")
	await tap(KEY_P)
	await click_control(_button(panels.windows.book,"Call"))
	check(p.active_pet("combat")==slime and p.pet_for_role("magic")=="" and not _field_has_pet(),"Call restores Combat without adding a field model")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-pets-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	_assignments()
	_battle_rules()
	_same_species()
	await _windows()
	finish()
