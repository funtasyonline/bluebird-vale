extends SceneTree
## godot --headless --script res://tests/foe_progression.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const P = preload("res://scripts/foe_progression.gd")
var checks := 0
var failures := 0
var settings := {}

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_tables()
	_rates()
	_persistence()
	for key in settings: ProjectSettings.set_setting(key,settings[key])
	print("FOE progression: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _tables() -> void:
	var costs := FileAccess.open("res://docs/foe-formulas/progression-xp.csv",FileAccess.READ)
	costs.get_csv_line()
	for level in range(1,201):
		var row := costs.get_csv_line()
		check(int(row[0]) == level and P.character_cost(level) == int(row[1]),"char_tnl at %d" % level)
		check(P.skill_cost(level) == int(row[2]),"skill_tnl at %d" % level)
	var damage := FileAccess.open("res://docs/foe-formulas/damage-xp.csv",FileAccess.READ)
	damage.get_csv_line()
	while not damage.eof_reached():
		var row := damage.get_csv_line()
		if row.size() < 3: break
		check(P.damage_xp(int(row[0])) == int(row[2]),"Damage threshold %s" % row[0])
		if row[1] != "":
			check(P.damage_xp(int(row[1])-1) == int(row[2]),"Damage below %s" % row[1])

func _set_rate(key: String, value: Variant) -> void:
	var path := "progression/"+key+"_multiplier"
	if path not in settings: settings[path] = ProjectSettings.get_setting(path)
	ProjectSettings.set_setting(path,value)

func _fight() -> Combat:
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.recruit("wood_rat")
	p.rest()
	var c := Combat.new(p,"wood_rat")
	c.enemy_hp = 1
	c.rng.seed = 13
	c.grant("hero","sure_hit",2)
	check(c.resolve("cast:impact","guard") and c.outcome == "Victory","Finish a real battle")
	return c

func _rates() -> void:
	check(P.character_rate() == 5.0 and P.skill_rate() == 5.0 and P.pet_rate() == 5.0 and P.coin_rate() == 5.0,
		"Four independent battle rates default to 5x")
	check(P.quest_xp(100) == 100,"Quest payouts stay at face value")
	_set_rate("character_xp",1.5)
	_set_rate("skill_xp",2.5)
	_set_rate("pet_xp",0.5)
	_set_rate("quest_xp",3.0)
	_set_rate("battle_coin",0.0)
	var c := _fight()
	# int(int(51 × 1.5) × 0.9) + 5
	check(c.player_xp == 73 and c.profile.xp == 73 and c.coins_awarded == 0,"One character multiplier and independent coins")
	check(c.pet_xp[c.profile.pet] == 27 and P.quest_xp(25) == 75,"Pet XP floors 51 × .9 × .5 and adds 5, independently of quest XP")
	check(c.mastery_xp.impact == int(c.pending_mastery.impact * 2.5),"Skill XP scales once")
	check(Data.Errands.reward_text(Data.Errands.JOBS.katz) == "+1500 XP, +100 coins","Errand scales XP independently of coins")
	check(Data.Stories.reward(c.profile,"supper").contains("1500 XP") and Data.Stories.payout(c.profile,"supper")[0] == 1500,"Story preview and payout agree")
	_set_rate("quest_xp",0)
	check(Data.Stories.payout(c.profile,"supper")[0] == 0 and Data.Stories.ROUTES.supper[3] == 500,"Zero quest rate leaves the original reward intact")
	_set_rate("character_xp",0)
	_set_rate("skill_xp",0)
	_set_rate("pet_xp",1)
	_set_rate("battle_coin",1)
	c = _fight()
	check(c.player_xp == 0 and c.coins_awarded > 0 and c.pet_xp[c.profile.pet] == 50,"Zero character rate preserves other rewards")
	check(c.mastery_xp.is_empty() and c.profile.mastery.is_empty(),"Zero skill rate")
	_set_rate("pet_xp",0)
	c = _fight()
	var pet: Dictionary = c.profile.pet_progress[c.profile.pet]
	check(c.pet_xp.is_empty() and pet.bond == 30 and pet.bond_fraction >= .2 and pet.bond_fraction <= .24,"Disabling pet XP preserves victory Bond")
	for invalid in [-1,INF,NAN,"bad"]:
		_set_rate("skill_xp",invalid)
		check(P.skill_rate() == 5.0,"Invalid multiplier falls back to the project rate")
		_set_rate("pet_xp",invalid)
		check(P.pet_rate() == 5.0,"Invalid pet rate uses the project rate")

func _persistence() -> void:
	var previous := Data.save_root
	var folder := OS.get_temp_dir().path_join("vale-progression-%s-%s" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		check(false,"Create disposable slots")
		return
	Data.save_root = folder
	var p := Data.new()
	check(p.reward(25_680) and p.level == 10 and p.skill_rank("impact") == 1,"Level-ups cannot train unused skills")
	Data.Mastery.award(p,{"impact":7},1.0)
	check(p.skill_rank("impact")==2 and p.skill_rank("double_combo")==1,"Independent schools")
	p.level = 11
	p.rest()
	check(p.save_profile()==OK,"Persist partial progress after authoring a higher level")
	var q := Data.new()
	check(q.load_profile(0) and q.mastery.impact == {"rank":2,"xp":2} and q.mastery_seed == 1,"Reload exact mastery and seed")
	var source := FileAccess.get_sha256(p.file_path())
	q.mastery.impact.xp = P.skill_cost(2)
	check(q.save_profile()==ERR_INVALID_DATA and FileAccess.get_sha256(p.file_path()) == source,"Reject broken records before overwriting")
	var damaged := ConfigFile.new()
	damaged.load(p.file_path())
	damaged.set_value("traveler","mastery",{"impact":{"rank":0,"xp":2}})
	q.slot = 1
	var other := q.file_path()
	damaged.save(other)
	var before := p._snapshot()
	check(not p.load_profile(1) and p.slot == 0 and p._snapshot() == before,"Failed load restores slot and character")
	check(not p.load_profile(2) and p.slot == 0,"An empty slot cannot redirect later saves")
	DirAccess.remove_absolute(p.file_path())
	DirAccess.remove_absolute(other)
	DirAccess.remove_absolute(folder)
	Data.save_root = previous
