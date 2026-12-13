extends SceneTree
## Cross-round behavior, class trials and compatibility with pre-class saves.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func player(job: String, path := "", level := 80) -> Data:
	var p := Data.new()
	p.job = job
	p.specialization = path
	p.level = level
	p.advanced = level >= 60 and path != ""
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.rest()
	return p

func _initialize() -> void:
	var previous := Data.save_root
	var root_path := OS.get_temp_dir().path_join("funtasy-classes-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(root_path) != OK:
		quit(1)
		return
	Data.save_root = root_path
	_paths()
	_crafted_gear()
	_migration(root_path)
	_soldier()
	_journeyman()
	_diviner()
	_trials()
	_all_trials()
	Data.save_root = previous
	for file in DirAccess.get_files_at(root_path): DirAccess.remove_absolute(root_path.path_join(file))
	DirAccess.remove_absolute(root_path)
	print("Class rules: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _paths() -> void:
	for base in Data.Skills.PATHS:
		var paths: Dictionary = Data.Skills.PATHS[base]
		for path in paths:
			var p := player(base,"",9)
			check(not p.promote(path) and not p.promote(paths[path]),"No early promotion to "+path)
			p.level = 10
			check(p.promote(path) and p.current_class() == path,"Specialize in "+path)
			check(not p.promote(paths[path]),"No early promotion to "+paths[path])
			p.level = 60
			check(p.promote(paths[path]) and p.class_options().is_empty(),"Advance to "+paths[path])
			var loaded := Data.new()
			check(loaded.load_profile(0) and loaded.current_class() == paths[path] and loaded.job == base,"Reload "+paths[path])
			check(not loaded.promote(path) and loaded.quantity("weapon") == 1,"No duplicate gear or class change")
			for row in loaded.skill_book():
				check(row.job in [base,path,paths[path]],"No cross-path entries")

func _crafted_gear() -> void:
	var p := player("Soldier","Axeman")
	p.equipment.offhand = Data.Work.RECIPES.shieldmaking[0][0]
	p.equipment.weapon = Data.Work.RECIPES.blade[0][0]
	check(p.equipment_error("protection") == "", "Crafted shield enables Protection")
	check(p.equipment_error("windy_axe") != "", "A crafted blade cannot perform axe skills")
	p.equipment.weapon = Data.Work.RECIPES.axe[0][0]
	check(p.equipment_error("windy_axe") == "", "Crafted axe enables Windy Axe")
	p = player("Journeyman","Trader")
	p.equipment.weapon = Data.Work.RECIPES.abacus[0][0]
	check(p.equipment_error("abacus") == "", "A crafted abacus boosts CashRain")

func _migration(folder: String) -> void:
	var p := player("Diviner","",61)
	p.mp = 50
	check(p.save_profile() == OK,"Prepare save")
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	for key in Data.CLASS_FIELDS: cfg.erase_section_key("traveler",key)
	cfg.set_value("traveler","version",5)
	cfg.erase_section("work")
	for key in ["stacks","bag_size"]: cfg.erase_section_key("traveler",key)
	cfg.save(p.file_path())
	var loaded := player("Soldier","Axeman")
	check(loaded.load_profile(0) and loaded.current_class()=="Diviner" and loaded.mp==50,"v5 resets class fields but keeps progress")
	Data.save_root = folder.path_join("missing")
	check(not loaded.promote("Mage") and loaded.specialization == "" and loaded.quantity("weapon")==0,"Failed save rolls back class and gear")
	Data.save_root = folder
	check(loaded.promote("Mage") and loaded.promote("Archmage"),"Advance eligible existing traveler")
	check(loaded.assign_slot(0,2,"cast:blizzard") and not loaded.assign_slot(0,3,"cast:ares"),"Shortcut validates quest lock")
	check(not loaded.assign_slot(1,0,"cast:blizzard") and not loaded.assign_slot(0,0,"cast:element_control"),"Reject pet and passive bindings")
	check(p.load_profile(0) and p.bindings[0][2]=="cast:blizzard","Saved spell binding")
	cfg.load(p.file_path())
	for bad in [{"specialization":"Axeman"},{"level":59},{"trials":["merge"]},{"trials":["ares","ares"]},{"waypoints":{"0":{}}}]:
		var key: String = bad.keys()[0]
		var original = cfg.get_value("traveler",key)
		cfg.set_value("traveler",key,bad[key])
		cfg.save(p.file_path())
		check(not p.load_profile(0) and p.current_class()=="Archmage","Reject invalid "+key+" without mutating traveler")
		cfg.set_value("traveler",key,original)

func _soldier() -> void:
	var p := player("Soldier","",1)
	var c := Combat.new(p,"fox")
	var mp := p.mp
	check(c.resolve("cast:double_combo") and p.mp == mp-10 and c.events[1].actor=="hero","Two hits for one cost")
	check(c.events[0].vitals.foe0>c.events[1].vitals.foe0,"Per-hit health snapshots")
	check(not c.resolve("skill") and p.mp == mp-10,"Impact shortcut cannot bypass its cost")
	p = player("Soldier","Axeman")
	c = Combat.new(p,"fox")
	check(not c.allowed("cast:axe_rain") and not c.allowed("cast:protection"),"Require axe and shield")
	p.equipment = p.starter_equipment()
	check(c.allowed("cast:axe_rain") and c.allowed("cast:protection"),"Class weapon and shield enable moves")
	var shield := Combat.new(p,"hare")
	for value in 1000:
		shield.rng.seed = value
		if shield.rng.randi_range(1,100) <= 25:
			shield.rng.seed = value
			break
	var hp := p.hp
	check(shield.resolve("guard") and shield.enemy_hp<shield.enemy_max and hp==p.hp,"Shield Strike follows a successful block")
	p.equipment.erase("offhand")
	c.grant("hero","blinded",4,100)
	check(c.resolve("cast:sure_hit") and c.enemy_hp==c.enemy_max,"Sure Hit prepares")
	check(c.resolve("attack") and c.enemy_hp<c.enemy_max and not c.status("hero","sure_hit"),"Next attack bypasses evasion")
	check(c.resolve("attack") and c.events[0].effect=="miss","Accuracy expires")
	p = player("Soldier","Bladesman")
	# Exclude automatic Shield Strike damage to attackers outside the row.
	p.equipment.weapon = "weapon"
	c = Combat.new(p,"hare",7)
	c.grant("hero","accuracy",1,100)
	check(c.resolve("cast:lightning_blade","",4),"Hit back row")
	for e in c.enemies: check((e.hp < e.maximum) == (e.id>=4),"Row matches visible formation")
	var hits := Combat.Techniques.enemy_targets(c,Data.Skills.get_skill("draco"),1)
	check(hits == [1,0,2,5],"Cross covers the selected seat, its neighbors and opposite rank")

func _journeyman() -> void:
	var p := player("Journeyman","Beastmaster")
	var c := Combat.new(p,"fox")
	check(not c.allowed("cast:synchron"),"Joint attack needs a companion")
	check(c.seal_limit()>floori(c.enemy_max*.5),"Ensnare improves capture")
	check(c.resolve("cast:tame") and c.seal_limit()==c.enemy_max,"Tame makes a healthy target capturable")
	check(c.resolve("seal") and p.sealed_count==1 and p.pet=="fox","Seal a tamed fox")
	p = player("Journeyman","Martial Artist")
	c = Combat.new(p,"fox",2)
	var hp := p.hp
	check(c.resolve("cast:mirage") and c.events[1].amount=="Mirage" and p.hp<hp,"Mirage blocks only the first hit")
	hp = p.hp
	check(c.resolve("cast:hide") and c.resolve("guard") and p.hp==hp,"Hidden for two turns")
	check(c.resolve("guard") and p.hp<hp,"Targetable again")
	p = player("Journeyman","Trader")
	c = Combat.new(p,"fox")
	p.gion_coins = 500
	check(not c.allowed("cast:cash_flow") and c.resolve("cast:cash") and p.gion_coins==0,"Coin payment once")
	c.enemy_hp = 1
	c.grant("hero","accuracy",1,100)
	check(c.resolve("attack") and p.gion_coins==80*18,"Fortuna increases reward")
	check(p.herb_price(true)<20 and p.herb_price(false)>10,"Bargaining works both ways")

func _diviner() -> void:
	var p := player("Diviner","Acolyte of Dark")
	var c := Combat.new(p,"fox")
	var hp := p.hp
	check(c.resolve("cast:paralyzing"),"Paralyze")
	for i in 4: c.resolve("guard")
	check(p.hp==hp and not c.status("foe0","stun"),"Exactly five skipped turns")
	check(c.resolve("cast:death_toll") and c.resolve("guard") and c.living(0),"Doom waits")
	check(c.resolve("guard") and c.outcome=="Victory","Doom finishes after three turns")
	c = Combat.new(p,"fox")
	c.enemies[0].boss = true
	check(not c.allowed("cast:paralyzing") and not c.allowed("cast:death_toll"),"Boss restrictions")
	check(c.resolve("cast:life_altar") and c.enemy_hp==c.enemy_max-floori(c.enemy_max*.2),"Boss takes 20 percent")
	p.rest()
	p.hp -= 200
	c = Combat.new(p,"hare")
	hp = p.hp
	check(c.resolve("cast:life_draw") and p.hp>hp,"Drain restores HP")
	c = Combat.new(p,"hare")
	check(c.resolve("cast:fear") and c.xp_awarded==0,"A fleeing creature pays no reward")
	p = player("Diviner","Priest")
	c = Combat.new(p,"fox",4)
	check(c.resolve("cast:priest_silence") and not c.wild_casts(0),"Silence suppresses next spell")
	check(c.resolve("cast:dryads_blessing","",0) and c.status_text("foe0")=="","Dispel foe")
	p.hp -= 140
	hp = p.hp
	check(c.resolve("cast:regeneratex","",-2) and p.hp>hp,"Regenerate after counterattacks")
	check(c.resolve("cast:dryads_blessing","",-2) and not c.status("hero","regen"),"Dispel self")
	p = player("Diviner","Mage")
	c = Combat.new(p,"hare",8)
	check(c.resolve("cast:flame_hail"),"Cast on whole pack")
	for e in c.enemies: check(e.hp<e.maximum,"All targets damaged")
	check(c.resolve("cast:tunneling") and c.outcome=="Escaped" and c.xp_awarded==0,"Guaranteed escape")

func _trials() -> void:
	var p := player("Diviner","Mage")
	var c := Combat.new(p,"hare")
	# Even high INT growth should leave a second turn for the trial.
	c.enemies[0].maximum = 10000
	c.enemy_hp = 10000
	check(not c.allowed("cast:ares"),"Quest spell starts locked")
	check(c.resolve("cast:metal_crush") and not p.knows("ares"),"A cast alone is insufficient")
	c.enemy_hp = 1
	check(c.resolve("skill") and p.knows("ares") and not p.knows("atlas"),"Victory grants only the relevant quest")
	check(p.save_profile()==OK and p.load_profile(0) and p.knows("ares"),"Quest unlock persists")
	c = Combat.new(p,"fox")
	check(c.resolve("cast:ares") and c.outcome=="Victory","Use earned knockout spell")
	p = player("Diviner","Acolyte of Dark")
	p.sealed_count = 9
	check(not p.knows("chaos_gate"),"A dark caster can still learn Chaos Gate through a trial")
	c = Combat.new(p,"hare")
	c.rng.seed = 17
	c.enemy_hp = 1
	check(not c.resolve("seal") and p.sealed_count == 9,"A dark caster cannot make a tenth capture")
	check(c.resolve("cast:nightmare") and c.resolve("attack") and p.knows("chaos_gate"),"Win with Nightmare to earn Chaos Gate")
	p.trials.clear()
	p.sealed_count = 10
	check(p.knows("chaos_gate"),"Retain the old Chaos Gate unlock")
	for row in Data.Skills.all().values():
		if row.quest and row.captures == 0:
			check(row.id in Data.Profession.TRIALS and Data.Profession.TRIALS[row.id] in Data.Skills.all(),"Reachable class trial "+row.id)

func _all_trials() -> void:
	# Earn every trial through battle, without populating the unlock list.
	for base in Data.Skills.PATHS:
		for path in Data.Skills.PATHS[base]:
			var p := player(base,path)
			p.equipment = p.starter_equipment()
			if path == "Martial Artist": p.equipment.erase("weapon")
			if path == "Beastmaster": p.recruit("slime")
			for id in Data.Profession.TRIALS:
				if Data.Skills.get_skill(id).job != p.current_class(): continue
				var move: String = Data.Profession.TRIALS[id]
				var row := Data.Skills.get_skill(move)
				check(not p.knows(id) and p.knows(move),"Eligible for "+id)
				p.rest()
				var c := Combat.new(p,"fox")
				c.enemy_hp = 1
				c.grant("hero","accuracy",2,100)
				var target := -2 if row.target == "ally" else 0
				check(c.resolve("cast:"+move,"guard",target),"Demonstrate "+move)
				if c.living(0): c.resolve("attack","guard")
				check(c.outcome=="Victory" and p.knows(id),"Earn "+id)
