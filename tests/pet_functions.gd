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
	check(saved.load_profile(0) and saved.pet_role(hare)=="arms" and Combat.new(saved,"fox").active_support(saved,"arms")=="","Pause while unequipped")
	check(p.equip("weapon") and Combat.new(p,"fox").active_support(p,"arms")==hare,"Resume with equipment")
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
	var physical := c.basic_power(p)
	var armed := int(physical * 1.2) # Fire against Wood.
	c.grant("foe0","stun",6)
	check(c.active_support(p,"arms")==fox and c.resolve("attack") and c.enemy_max-c.enemy_hp==armed,"Arms sets attack element once")
	var before := p.mp
	check(c.resolve("call:"+fox,"guard") and p.pet_roles.is_empty() and p.pet==fox and p.mp==before-1,"Battle call ends support and charges the owner's MP once")
	check(c.resolve("attack","guard") and c.events[0].vitals.foe0==c.enemy_max-armed-physical,"No double benefit after a call")
	p.set_pet_role(fox,"armor")
	p.set_pet_role(slime,"soul")
	p.rest()
	c = Combat.new(p,"fox")
	var intel: int = p.pet_stats(slime).attributes[2]
	check(is_equal_approx(Combat.F.soul_resistance(p,"Fire"),intel*0.0002)
		and is_equal_approx(Combat.F.soul_resistance(p,"Water"),intel*0.0005),"Resistance favors matching elements")
	check(p.unequip("armour") and c.active_support(p,"armor")=="" and p.pet_role(fox)=="armor","Removing chest armour pauses an existing Armor bond")
	check(p.equip("armour") and c.active_support(p,"armor")==fox and Combat.F.defense_element(p)=="Fire","Restore Armor support on the same pet")
	p.rest()
	var defense: int = 2*p.stats()[5]
	defense += int(defense * p.pet_stats(fox).attributes[5] * 0.005)
	check(Combat.EnemyCombat.defense_rating(p)==defense,"Armor uses the pet's CON")
	c.grant("foe0","sure_hit",8)
	c.rng.seed = 42
	var probe := RandomNumberGenerator.new()
	probe.seed = 42
	for turn in 4:
		var hp := p.hp
		var expected := 8 # A fox's 10 spell power, capped 12% resistance.
		if turn%2==0: expected = int(10 - (5 + defense) * (probe.randi_range(1000,2000)*0.0001))
		check(p.soul_seconds_left(slime)==3600,"Soul clock follows field time at round %d" % (turn+1))
		check(c.resolve("timeout") and hp-p.hp==expected,"Physical and magical mitigation on round %d" % (turn+1))
		check((c.events.back().effect=="magic")==bool(turn%2),"Staggered enemy spells")
	c = Combat.new(p,"slime")
	p.minutes += 5
	check(p.soul_seconds_left(slime)==3595 and c.active_support(p,"soul")==slime,"Soul carries to the next encounter")
	check(p.set_pet_role(slime,"rest") and p.soul_cooldown(slime)==3,"Five seconds of Soul costs three seconds of cooldown")
	check(p.recruit("slime","Captured",60),"Capture a high-INT pet to exercise Magic scaling")
	slime = p.roster.back()
	p.pet_progress[slime].bond = 80
	p.set_pet_role(slime,"magic",false)
	intel = p.pet_stats(slime).attributes[2]
	var pet_hp: int = p.pet_stats(slime).hp
	for job in Data.JOBS:
		p.job = job
		p.rest()
		c = Combat.new(p,"fox")
		c.grant("foe0","stun",2)
		var action := "skill" if job=="Diviner" else "magic"
		var power := (12+int(p.stats()[2]/4.0) if job=="Diviner" else 7+int(p.stats()[2]/3.0))+p.level
		if job=="Diviner": power = roundi(power*Data.Profession.spell_multiplier(p,"Fire"))
		var expected := int(power * (1.0 + 0.0025 * intel * (1.0 if job=="Diviner" else 1.0 + 0.000625 * intel)))
		p.mp = 2
		check(not c.resolve(action) and c.enemy_hp==c.enemy_max,"Reject an unaffordable cast")
		p.mp = 3
		check(c.resolve(action) and c.enemy_max-c.enemy_hp==expected and p.mp==0 and p.pet_stats(slime).hp==pet_hp,"Magic uses traveler MP with " + job)
	p.set_pet_role(slime,"rest")
	check(not Combat.new(p,"fox").resolve("magic"),"No borrowed spell after resting")

func _same_species() -> void:
	var p := _traveler()
	var first := p.first_pet("wood_rat")
	check(p.recruit("wood_rat"),"Recruit another Wood Rat")
	var second: String = p.roster.back()
	check(p.set_pet_role(first,"arms") and p.choose_pet(second),"Use two Wood Rats together")
	var c := Combat.new(p,"fox")
	c.grant("foe0","stun",4)
	check(c.resolve("guard","guard") and c.following("call:"+first)==first
		and p.pet==second and p.active_pet("arms")==first,"Preview the first rat without moving either")
	c.enemy_hp = 1
	c.rng.seed = 0
	check(c.resolve("call:"+first,"attack") and c.outcome=="Victory"
		and p.pet==first and p.pet_role(second)=="rest","Switch between individuals of the same species")
	var earned := p.pet_battle_xp(first,c.enemies,c.start_level)
	check(earned>0 and c.pet_xp=={first:earned} and p.pet_progress[first].bond==80
		and p.pet_progress[first].bond_fraction>0 and p.pet_progress[second].xp==0
		and p.pet_progress[second].bond==30 and p.pet_progress[second].bond_fraction==0,
		"Only active pets train on victory, even after switching between two Wood Rats")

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
	# A single point from the next pet level before the three-way XP split.
	p.reward_pet(slime,Data.PetStats.threshold(1)-1)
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
	check(panels.inspected_pet==slime and p.active_pet("combat")==slime and _field_has_pet(),"Pet stats open on the active Combat pet with a field model")
	await shot("pet-stats")
	await click_control(book.find_child("Inspect_"+fox,true,false))
	check(panels.inspected_pet==fox and p.pet==slime,"Inspecting keeps the Combat pet selected")
	await click_control(book.find_child("Inspect_"+slime,true,false))
	check(panels.inspected_pet==slime,"Select the original pet")
	await click_control(book.find_child("Inspect_"+slime,true,false).get_parent().get_node("Functions_"+slime))
	check(panels.showing_functions,"Open Functions")
	await shot("pet-functions")
	await click_control(_button(book,"Magic"))
	check(p.pet=="" and p.active_pet("magic")==slime and not game.world.hero.magic_orb,"Magic stays active without a field orb")
	await tap(KEY_ESCAPE)
	game.encounter_size = 1
	await game.start_battle("fox")
	var a = game.arena
	a.pace=.09
	check(not a.actors.has("pet") and a.support_text.text.contains("%ds"%p.soul_seconds_left(fox)),"Show Soul without a Combat pet")
	await click_control(a.commands[2])
	await shot("pet-magic")
	await click_control(_button(a.command_menu,"Tidal Bell"))
	await click_control(a.target_button)
	await until_acted()
	check(a.fight.round_no==2 and a.support_text.text.contains("%ds"%p.soul_seconds_left(fox)),"Cast from the traveler turn and show the field clock")
	await tap(KEY_F10)
	await click_control(_button(a.command_menu,"Cinder Fox   ·   1 MP"))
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
	check(saved.load_profile(0) and saved.pet=="" and saved.pet_roles==p.pet_roles and saved.pet_progress[slime].level==2,"Progress and functions save on return")
	await tap(KEY_P)
	await click_control(panels.windows.book.find_child("Inspect_"+slime,true,false).get_parent().get_node("Role_combat"))
	check(p.active_pet("combat")==slime and p.pet_for_role("magic")=="" and _field_has_pet(),"Combat restores the field follower")
	await click_control(panels.windows.book.find_child("Inspect_"+slime,true,false).get_parent().get_node("Role_combat"))
	check(p.pet=="" and game.world.followers.is_empty(),"Second click removes the combat follower")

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
