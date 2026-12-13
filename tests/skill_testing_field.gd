extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/skill_testing_field.gd
## Exercise the skill testing switch on a level-one Soldier without promotion.

func _soldier(testing := true) -> Data:
	var p := Data.new(testing)
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.equipment = p.starter_equipment()
	p.egg_roll = "slime"
	p.hatched_species = p.egg_roll
	p.recruit(p.hatched_species)
	p.area = "village"
	p.spot = Areas.HOME.village
	p.rest()
	p.mp = 0
	return p

func _catalog() -> void:
	var p := Data.new(true)
	check(p.skill_book().size() == Data.Skills.all().size(),"List every class and rank")
	check(not p.knows("nonexistent") and p.equipment_error("nonexistent") != ""
		and not p.cast_field("nonexistent"),"Reject unknown techniques")
	for row in Data.Skills.all().values():
		check(p.knows(row.id) and p.equipment_error(row.id).is_empty(),"No class, rank, quest or gear gate for " + row.id)
		check(p.can_bind(0,"cast:" + row.id) == (row.kind != "passive"),"Shortcut eligibility for " + row.id)
		if row.use not in ["field","both"]:
			check(not p.cast_field(row.id),"No field action for " + row.id)
			continue
		var caster := _soldier()
		var destination := "town"
		if row.effect == "rainbow_bridge":
			destination = "0"
			caster.waypoints[destination] = {"area":"town","spot":Areas.HOME.town}
		check(caster.cast_field(row.id,destination),"Field cast at full HP and zero MP for " + row.id)
		check(caster.mp == 0 and caster.hp == caster.max_hp() and caster.gion_coins == 0,"Free cast for " + row.id)
		if row.effect in Data.Profession.HEALS:
			caster.hp = 1
			check(caster.cast_field(row.id) and caster.hp > 1 and caster.hp <= caster.max_hp(),"Actual healing for " + row.id)
		elif row.effect in ["rainbow_bridge","bridge_of_light","home_portal","town_portal"]:
			check(caster.area == "town" and caster.spot == Areas.HOME.town,"Travel for " + row.id)
		elif row.effect in ["magnet","innocent"]:
			check(caster.encounter_charm == row.effect and caster.charm_until > caster.minutes,"Apply " + row.id)
		elif row.effect == "chaos_gate":
			check(caster.area in ["town","gion"] and caster.spot == Areas.HOME[caster.area],"Random legal settlement")

func _destinations() -> void:
	var p := _soldier()
	p.mp = p.max_mp()
	check(not p.cast_field("town_portal","dungeon") and not p.cast_field("rainbow_bridge","1")
		and p.area == "village" and p.spot == Areas.HOME.village,"No invalid destinations or empty waypoints")
	check(p.mark_waypoint(1) and p.cast_field("home_portal"),"Set a mark and travel home")
	check(not p.cast_field("dark_ritual"),"Cannot summon enemies in Town Center")
	check(p.cast_field("rainbow_bridge","1") and p.area == "village" and p.spot == Areas.HOME.village,"Use a valid mark")
	check(p.mp == p.max_mp(),"Travel does not consume existing MP")

func _repeat_prayer() -> void:
	var p := _soldier()
	p.hp = 1
	p.mp = p.max_mp()
	check(p.equipment_error("fist").is_empty(),"Allow unarmed skills with a weapon equipped")
	check(p.prayer_cost() == 0 and p.assign_slot(0,0,"cast:prayer",false),"Bind free Prayer on a Soldier")
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	await tap(KEY_1)
	var first = game.prayer
	check(is_instance_valid(first) and p.prayer_ticks == 6,"Start Prayer at full MP and one HP")
	await tap(KEY_1)
	check(not is_instance_valid(first) and is_instance_valid(game.prayer),"A repeat shortcut replaces the previous animation")
	check(p.prayer_ticks == 6 and p.hp == 1 and p.mp == p.max_mp(),"Repeat Prayer without costs or stacked ticks")
	var fight := Combat.new(p,"slime")
	check(not fight.resolve("cast:prayer","guard",0) and fight.round_no == 1,"Prayer remains field-only")

func _normal_mode() -> void:
	var p := _soldier(false)
	check(not p.knows("prayer") and not p.knows("haymaker") and p.equipment_error("fist") != "","Restore class and gear gates")
	var diviner := Data.new()
	diviner.job = "Diviner"
	diviner.rest()
	check(diviner.prayer_cost() > 0 and not diviner.cast_field("prayer"),"Full MP prevents Prayer again")
	diviner.mp = 0
	var hp := diviner.hp
	check(diviner.cast_field("prayer") and diviner.hp == hp-diviner.prayer_cost()
		and not diviner.cast_field("prayer"),"Restore normal Prayer cost and cooldown")
	var test_copy := Data.new(true)
	check(test_copy.load_profile(diviner.slot) and test_copy.job == "Soldier" and test_copy.knows("prayer")
		and test_copy.bindings[0][0] == "cast:prayer","A normal save leaves the test character and its bindings intact")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-skill-testing-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create temporary test save folder.")
		quit(1)
		return
	Data.save_root = test_dir
	_catalog()
	_destinations()
	await _repeat_prayer()
	_normal_mode()
	finish()
