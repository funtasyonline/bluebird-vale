extends SceneTree
## godot --headless --script res://tests/foe_mastery.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const Progression = preload("res://scripts/foe_progression.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const Effects = preload("res://scripts/foe_effects.gd")
const F = preload("res://scripts/foe_formulas.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	_schools()
	_rank_gates()
	_awards()
	_casts()
	_melee()
	_automatic()
	_battle()
	_persistence()
	print("FOE mastery: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _traveler(job: String, branch: String) -> Data:
	var p := Data.new()
	p.job = job
	p.specialization = branch
	p.level = 80
	p.advanced = true
	p.mastery_seed = 1
	p.quest = "complete"
	p.rest()
	return p

func _cast(c: Combat, id: String, target := 0) -> void:
	Combat.Techniques.cast(c,Skills.get_skill(id),target)

func _rank_gates() -> void:
	# A fresh school needs an ungated, XP-earning first action.
	var starters := {
		"Mage":"timber_strike","Priest":"healing_spring",
		"Acolyte of Light":"recovery","Acolyte of Dark":"curse",
		"Trader":"cash"
	}
	for branch in starters:
		var p := _traveler("Journeyman" if branch=="Trader" else "Diviner",branch)
		var c := Combat.new(p,"fire_beetle")
		var id: String = starters[branch]
		var key := Mastery.school(id)
		p.hp = 1
		p.gion_coins = 500
		_check(p.skill_rank(id)==1 and p.knows(id),id+" is available to a fresh school")
		Mastery.cast(c,Skills.get_skill(id))
		_check(c.pending_mastery.get(key,0) > 0,id+" can train "+key)
		if branch=="Trader":
			_check(p.knows("fool"),"Fool starts Disguise training")
			Mastery.applied(c,"fool")
			_check(c.pending_mastery.get("disguise",0) > 0,"Fool earns a first Disguise award")
	# SpellTeachers.cs:150–228 and ContainedSkills/MapRelated/*.cs.
	# Every named threshold must reject one rank below even at traveler 80.
	var gates := {
		"Mage":{"fireball":12,"blizzard":24,"blood_boil":50,"ice_spike":56,"rock_spike":65},
		"Priest":{"priest_tunneling":24,"pontifex_ice_spike":47,"pontifex_wooden_skin":55},
		"Acolyte of Light":{"revive":15,"rainbow_bridge":40,"rain_of_grace":65},
		"Acolyte of Dark":{"poison":5,"dark_ritual":40,"super_burst":61},
		"Trader":{"cash_flow":15,"cash_rain":30,"innocent":15,"magnet":30}
	}
	for branch in gates:
		var p := _traveler("Journeyman" if branch=="Trader" else "Diviner",branch)
		for id in gates[branch]:
			var row := Skills.get_skill(id)
			var key := Mastery.school(id)
			var rank: int = gates[branch][id]
			_check(row.rank_school==key and row.rank==rank,id+" metadata")
			p.mastery[key] = {"rank":rank-1,"xp":0}
			_check(not p.knows(id) and p.skill_lock(id)=="Requires %s rank %d."%[key.capitalize(),rank],
				id+" requires a trained rank")
			Mastery.award(p,{key:Progression.skill_cost(rank-1)},1.0)
			_check(p.knows(id),id+" unlocks at the exact threshold")
	var mage := _traveler("Diviner","Mage")
	mage.level = 60
	mage.mastery_seed = 1
	mage.mastery.element_control = {"rank":64,"xp":0}
	_check(Data.Profession.complete_trials(mage,["rock_spike"]).is_empty(),"No premature Atlas trial")
	mage.mastery.element_control.rank = 65
	_check(mage.knows("rock_spike") and not mage.knows("atlas"),"Mastery can exceed level, and Atlas still needs a trial")
	_check(Data.Profession.complete_trials(mage,["rock_spike"])==["Atlas"] and mage.knows("atlas"),
		"Atlas is earnable before traveler 65 at rank 65")
	mage.advanced = false
	_check(not mage.knows("rock_spike"),"Rank does not bypass a class promotion")
	var beast := _traveler("Journeyman","Beastmaster")
	_check(Skills.trainer_rank(beast,"Expert Animal Training")==2 and not beast.knows("unleash"),
		"A high XP rank does not award a trainer's third grade")
	beast.trials.assign(["merge","unleash"])
	_check(Skills.trainer_rank(beast,"Expert Animal Training")==3 and beast.knows("unleash"),
		"Completing the trainer trial raises the grade")

func _schools() -> void:
	var seen := {}
	for id in Skills.all():
		var key := Mastery.school(id)
		if id in ["counter","sure_hit","crit_hit","prayer"]:
			_check(key.is_empty(),id + " has no XP school")
		else:
			_check(key in Mastery.SCHOOLS,id + " belongs to a saved school")
			seen[key] = true
	_check(seen.size() == 25 and Mastery.school("bogus").is_empty(),"All 25 trainable schools appear")
	var aliases := {
		"axe":["axe_skill","axe_rain"],"traveler_fist":["trader_fist","beastmaster_fist"],
		"accounting":["abacus"],"fist":["fist","qi_fist"],"force":["healing_force","qi_heal"],
		"fighting_will":["morale"],"trading":["bribe","bargaining"],"collecting":["picking","fortuna","looting"],
		"whip_skill":["god_of_beast_impact"],"beast_lore":["ensnare","tame","spur"],
		"animal_training":["whip","synchron","primal","merge"],"element_control":["timber_strike","ice_spike"],
		"divine_guardianship":["priest_timber_strike","pontifex_ice_spike"]
	}
	for key in aliases:
		for id in aliases[key]:
			_check(Mastery.school(id) == key,id + " uses " + key)
	var p := _traveler("Diviner","Priest")
	p.mastery = {"divine_guardianship":{"rank":19,"xp":0},"element_control":{"rank":4,"xp":2}}
	_check(F.school(p,Skills.get_skill("priest_timber_strike")).level == 19,"Priest's version uses Divine Guardianship")
	_check(F.school(p,Skills.get_skill("timber_strike")).level == 4,"Mage's version uses Element Control")
	_check(Effects.healing(p,"healing_spring",true) == int(30 + 1.2 * p.stats()[2] + 0.6 * 19),"Map healing uses mastery")

func _awards() -> void:
	var p := Data.new()
	_check(p.reward(80) and p.level == 2 and p.skill_rank("impact") == 1,"Leveling the traveler does not raise a school")
	var granted := Mastery.award(p,{"axe":6,"combo":2,"bogus":10},2.0)
	_check(granted == {"axe":12,"combo":4},"Apply one rate per school")
	_check(p.mastery == {"axe":{"rank":3,"xp":1},"combo":{"rank":1,"xp":4}},"Rollover spends 5 then 6 XP and keeps the remainder")
	_check(p.skill_rank("windy_axe") == 3 and p.skill_rank("double_combo") == 1,"Schools advance independently")
	_check(Mastery.award(p,{"combo":3},0.5) == {"combo":1} and p.mastery.combo == {"rank":2,"xp":0},"Truncate fractions at payout")
	_check(Mastery.valid(p.mastery,1) and not Mastery.valid(p.mastery,3),"A stored school cannot precede its seed")
	for invalid in [null,[],{"axe":0},{"axe":{"rank":1,"xp":5}},{"axe":{"rank":1,"xp":-1}},
			{"axe":{"rank":201,"xp":0}},{"axe":{"rank":2.0,"xp":1}},{"counter":{"rank":1,"xp":1}}]:
		_check(not Mastery.valid(invalid,1),"Reject a malformed mastery record")
	p = Data.new()
	p.level = 199
	_check(p.skill_rank("hide") == 199,"Pre-leveled travelers seed untouched schools")
	var cap := Progression.skill_cost(200)
	p.mastery.dodge = {"rank":199,"xp":Progression.skill_cost(199)-1}
	_check(Mastery.award(p,{"dodge":cap+20},1.0) == {"dodge":cap+1},"Only report XP that fits at the cap")
	_check(p.mastery.dodge == {"rank":200,"xp":cap} and Mastery.valid(p.mastery,199),"The final threshold fills without rank 201")
	_check(Mastery.award(p,{"dodge":10},7.0).is_empty(),"No further XP at a full cap")
	p = Data.new(true)
	p.level = 75
	p.mastery_seed = 1
	var c := Combat.new(p,"fire_beetle")
	_cast(c,"fireball")
	_check(p.skill_rank("fireball") == 75 and c.pending_mastery.is_empty(),"Test All Skills uses traveler level and skips training")
	_check(Mastery.award(p,{"axe":20},7.0).is_empty() and p.mastery.is_empty(),"Preview never writes mastery")

func _casts() -> void:
	var p := _traveler("Diviner","Mage")
	var c := Combat.new(p,"fire_beetle",3)
	c.rng.seed = 14
	_cast(c,"fireball")
	_check(c.events[0].effect == "miss" and c.pending_mastery == {"element_control":3},"One Fireball grant for the entire row despite a miss")
	Mastery.cast(c,Skills.get_skill("whirlpool"))
	_check(c.pending_mastery.element_control == 3,"Whirlpool skips promoted classes")
	p.advanced = false
	Mastery.cast(c,Skills.get_skill("whirlpool"))
	_check(c.pending_mastery.element_control == 6,"Mage Whirlpool grants once despite its second debit")
	c = Combat.new(_traveler("Diviner","Priest"),"fire_beetle")
	_cast(c,"priest_timber_strike")
	_check(c.pending_mastery == {"divine_guardianship":3},"Shared battle action trains the Priest's school")
	c = Combat.new(_traveler("Journeyman","Martial Artist"),"fire_beetle")
	_cast(c,"fury")
	_cast(c,"fury")
	_check(is_equal_approx(F.factor(c,"hero","attack"),1.72) and c.pending_mastery == {"fighting_will":12},"Fury uses rank 1 and trains even on a duplicate")
	c = Combat.new(_traveler("Journeyman","Trader"),"fire_beetle",2)
	_check(c.pending_mastery == {"collecting":9},"Collecting adds one half per enemy plus half per ten levels")
	_cast(c,"bribe")
	_cast(c,"bribe")
	_check(c.pending_mastery.trading == 21,"Bribe only trains when applied")
	c.grant("foe0","mirage",3)
	_cast(c,"cash")
	_check(c.pending_mastery.coin_strike == 4 and not c.pending_mastery.has("traveler_fist"),"Cash credits both fixed awards on a miss")
	Mastery.physical(c,"cash_flow",[50,172],2)
	_check(c.pending_mastery.traveler_fist == 5,"An unarmed Trader trains from the highest hit")
	c.profile.equipment.weapon = "weapon"
	Mastery.physical(c,"cash",[105],1)
	_check(c.pending_mastery.accounting == 4,"An abacus trains Accounting")

func _melee() -> void:
	var p := _traveler("Soldier","Axeman")
	p.equipment.weapon = "weapon"
	var before := Physical.rating(p)
	p.mastery.axe = {"rank":60,"xp":0}
	_check(Physical.rating(p) - before == 49,"The independent axe rank drives the weapon passive")
	var c := Combat.new(p,"wood_rat")
	c.grant("foe0","mirage",3)
	_cast(c,"impact")
	_check(c.pending_mastery.is_empty(),"Missed Impact trains neither weapon nor Impact")
	c.grant("hero","sure_hit",2)
	c.grant("hero","counter",2)
	c.grant("hero","crit_hit",2,5000)
	c.enemy_hp = 1
	c.rng.seed = 9
	_cast(c,"triple_combo")
	var rolled := int((Physical.rating(p)+5) * 1.2 * 0.8) + 5000
	var expected := Progression.damage_xp(rolled)
	_check(expected > 2 and c.pending_mastery == {"combo":expected,"axe":expected},"Overkill uses rolled damage before the 1 HP clamp")
	c = Combat.new(p,"wood_rat")
	c.grant("hero","sure_hit",2)
	c.enemy_hp = 100000
	_cast(c,"quadruple_combo")
	var first := Progression.damage_xp(100000 - c.events[0].vitals.foe0)
	_check(c.events.size() == 4 and c.pending_mastery == {"combo":first,"axe":first},"Combo and the weapon train only once")
	c.pending_mastery.clear()
	Mastery.physical(c,"axe_rain",[20,192],3)
	Mastery.physical(c,"air_blade",[20,192],3)
	Mastery.physical(c,"draco",[20,192],3)
	Mastery.physical(c,"smashing_fist",[92],2)
	Mastery.physical(c,"smashing_fist",[2],2)
	_check(c.pending_mastery == {"axe":4,"blade":5,"sword":2,"fist":3},"Average, maximum, primary and missed second slot")
	Mastery.physical(c,"merge",[],2)
	_check(c.pending_mastery.animal_training == 2,"Merge grants the zero-damage bracket even on a miss")

func _automatic() -> void:
	var c := Combat.new(_traveler("Journeyman","Beastmaster"),"fire_beetle")
	Mastery.capture(c,12,false)
	Mastery.capture(c,12,true)
	Mastery.pet_hit(c,105)
	_check(c.pending_mastery == {"beast_lore":25,"animal_training":4},"Sealing and pet melee train separate schools")
	var state := c.rng.state
	Mastery.training_rng.seed = 12
	Mastery.dodge(c,80)
	_check(c.rng.state == state and c.pending_mastery.dodge in range(8,11),"Dodge XP leaves the combat random sequence untouched")
	c.profile.mastery.dodge = {"rank":81,"xp":0}
	var previous := c.pending_mastery.duplicate()
	Mastery.dodge(c,80)
	_check(c.pending_mastery == previous,"Dodge rank above the foe level prevents training")
	c = Combat.new(_traveler("Soldier","Axeman"),"fire_beetle")
	state = c.rng.state
	Mastery.block(c,80,false,false)
	_check(c.pending_mastery == {"shield":9},"Regular shield block")
	Mastery.block(c,80,true,false)
	_check(c.rng.state == state and c.pending_mastery.shield in range(12,16),"Protective block uses its separate range")
	c.profile.mastery.shield = {"rank":101,"xp":0}
	previous = c.pending_mastery.duplicate()
	Mastery.block(c,80,false,true)
	_check(c.pending_mastery == previous,"Counter block stops training 21 ranks above the enemy")

func _battle() -> void:
	var p := _traveler("Diviner","Mage")
	p.growth[2] = 180
	var c := Combat.new(p,"fire_beetle")
	c.enemy_hp = 1
	_check(p.skill_lock("fireball")=="Requires Element Control rank 12." and not c.resolve("cast:fireball"),
		"An Archmage cannot bypass the Fireball prerequisite with traveler level")
	p.mastery.element_control = {"rank":12,"xp":0}
	p.mp = 14
	_check(not c.resolve("cast:fireball") and c.pending_mastery.is_empty(),"Rejected casts award nothing")
	p.rest()
	c.rng.seed = 13
	_check(c.resolve("cast:fireball") and c.outcome == "Victory","Fireball is playable exactly at rank 12")
	var probe := Data.new()
	probe.mastery.element_control = {"rank":12,"xp":0}
	var granted := Mastery.award(probe,{"element_control":3},Progression.skill_rate())
	_check(c.mastery_xp == granted and p.mastery == probe.mastery and not p.mastery.is_empty(),"Victory awards the configured rate once")
	_check(not c.resolve("attack") and p.mastery == probe.mastery,"A finished battle cannot award XP twice")
	c = Combat.new(p,"fire_beetle")
	_cast(c,"fireball")
	c.outcome = "Escaped"
	c._reward()
	_check(c.mastery_xp.is_empty() and p.mastery == probe.mastery,"Escape leaves pending XP unclaimed")

func _persistence() -> void:
	var folder := OS.get_temp_dir().path_join("vale-mastery-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	var created := DirAccess.make_dir_absolute(folder)
	_check(created == OK,"Create an isolated save directory")
	if created != OK: return
	var previous := Data.save_root
	Data.save_root = folder
	var p := Data.new()
	p.level = 12
	p.rest()
	Mastery.award(p,{"impact":Progression.skill_cost(12)+3,"combo":2},1.0)
	_check(p.save_profile() == OK,"Save independent ranks")
	var saved := Data.new()
	_check(saved.load_profile(0) and saved.mastery_seed == 12 and saved.mastery == p.mastery
		and saved.skill_rank("charge") == 13 and saved.skill_rank("block") == 12,"Restore both trained and untouched schools")
	var digest := FileAccess.get_sha256(p.file_path())
	p.mastery.combo.xp = -1
	_check(p.save_profile() == ERR_INVALID_DATA and FileAccess.get_sha256(p.file_path()) == digest,"Invalid XP cannot overwrite the prior save")
	DirAccess.remove_absolute(p.file_path())
	DirAccess.remove_absolute(folder)
	Data.save_root = previous
