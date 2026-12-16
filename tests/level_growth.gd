extends SceneTree
## godot --headless --script res://tests/level_growth.gd
const Data = preload("res://scripts/profile.gd")
const Growth = preload("res://scripts/foe_growth.gd")
var checks := 0
var errors := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	var directory := OS.get_temp_dir().path_join("vale-growth-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(directory) != OK:
		quit(1)
		return
	Data.save_root = directory
	_progression()
	_migration()
	_allocations()
	_cap()
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
	print("Level growth: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

func _total(points: Array) -> int:
	var result := 0
	for n in points: result += n
	return result

func _progression() -> void:
	var p := Data.new()
	p.feminine = true
	p.bonus[5] = 3
	check(p.accept_quest(),"Start a fresh profile")
	var initial := [p.max_hp(),p.max_mp()]
	check(initial==[95,60],"Creation bonus contributes to starting HP")
	p.area = "dungeon"
	check(p.claim("storeroom") and p.equip("armour"),"Wear a stat item")
	var base := p.stats()
	check(base[5]==11 and [p.max_hp(),p.max_mp()]==initial,"Gear adds CON without changing current maxima")
	var rng := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	rng.seed = 9153
	reference.seed = rng.seed
	var expected := Growth.advance(p.race,p.feminine,1,base,reference)
	var gains: Array[Dictionary] = []
	check(p.xp_needed()==80 and not p.reward(79,rng,gains) and p.xp==79 and p.stats()==base
		and p.unspent_points()==0,"No points before level two")
	check(gains.is_empty(),"XP below the threshold has no level announcement")
	p.hp = 1
	p.mp = 0
	check(p.reward(1,rng,gains) and p.level==2 and p.xp==0 and p.xp_needed()==400,"Reach the exact threshold")
	expected.level = 2
	check(gains == [expected],"Report the rolled stat and pool gains without counting a refill")
	check(p.random_growth==expected.gains and _total(p.random_growth)==3,"Three independent racial rolls")
	check(p.base_hp==initial[0]+expected.hp and p.base_mp==initial[1]+expected.mp,
		"Apply the permanent level gain with gear, creation bonuses and post-roll stats")
	check(p.unspent_points()==3 and p.growth.max()==0,"Automatic rolls do not spend manual points")
	check(p.hp==p.max_hp() and p.mp==p.max_mp(),"Refill vitals after automatic gains")
	var rolled := p.random_growth.duplicate()
	for i in Data.ATTRIBUTES.size():
		check(p.stats()[i]==base[i]+rolled[i],"Apply automatic "+Data.ATTRIBUTES[i])
	for i in 3: check(p.raise_attribute(1),"Allocate repeatedly to DEX")
	check(p.unspent_points()==0 and not p.raise_attribute(0),"Block overspending")
	check(p.bonus[5]==3 and p.stats()[1]==base[1]+rolled[1]+3 and p.random_growth==rolled,
		"Preserve the creation bonus, equipment and random points")
	var next_stats := p.stats()
	var expected_hp := p.base_hp
	var expected_mp := p.base_mp
	var steps: Array[Dictionary] = []
	for old in [2,3]:
		expected = Growth.advance(p.race,p.feminine,old,next_stats,reference)
		expected.level = old + 1
		steps.append(expected)
		for i in Data.ATTRIBUTES.size(): next_stats[i] += expected.gains[i]
		expected_hp += expected.hp
		expected_mp += expected.mp
	gains.clear()
	check(p.reward(400+880+5,rng,gains) and p.level==4 and p.xp==5 and p.xp_needed()==1520,"Two levels from one reward")
	check(gains == steps,"Each new level reports its own rolls in order, with the previous level's stats")
	check(_total(p.random_growth)==9 and p.unspent_points()==6,"Award both sets of points for every level")
	check(p.stats()==next_stats and p.base_hp==expected_hp and p.base_mp==expected_mp,
		"Each successive level rolls with the previous level's gains")
	check(p.save_profile()==OK,"Save gains")
	var restored := Data.new()
	check(restored.load_profile(0) and restored.stats()==p.stats() and restored.random_growth==p.random_growth
		and restored.base_hp==expected_hp and restored.base_mp==expected_mp and restored.xp==5
		and restored.unspent_points()==6,"Reload allocations, permanent maxima and automatic gains")
	var folder := Data.save_root
	Data.save_root = folder.path_join("missing")
	check(not p.raise_attribute(2) and p.growth==restored.growth and p.mp==restored.mp,"Roll back a failed allocation")
	var before := p._snapshot()
	check(p.reward(p.xp_needed(),rng),"Grant a level before the simulated save failure")
	check(not p._commit(before) and p.random_growth==restored.random_growth and p.unspent_points()==6
		and p.stats()==restored.stats() and p.level==restored.level and p.xp==restored.xp
		and p.base_hp==expected_hp and p.base_mp==expected_mp,"Roll back quest level gains on save failure")
	Data.save_root = folder

func _as_version_11(cfg: ConfigFile) -> void:
	cfg.set_value("traveler","version",11)
	for key in ["base_hp","base_mp","old_origin","mastery","mastery_seed","buffs"]:
		cfg.erase_section_key("traveler",key)

func _migration() -> void:
	var p := Data.new()
	var cfg := ConfigFile.new()
	check(cfg.load(p.file_path())==OK,"Open a level four character")
	_as_version_11(cfg)
	var distinct := [3,3,3,0,0,0]
	cfg.set_value("traveler","random_growth",distinct)
	cfg.set_value("traveler","hp",33) # 33 of 66
	cfg.set_value("traveler","mp",7)  # 7 of 21
	cfg.set_value("traveler","xp",48) # 48 of 96
	check(cfg.save(p.file_path())==OK and p.load_profile(0) and p.random_growth==distinct,
		"Preserve version 11 rolls made before permanent maxima")
	check(p.stats()==[12,13,10,7,7,12] and p.hp==roundi(p.max_hp()/2.0)
		and p.mp==roundi(p.max_mp()/3.0) and p.xp==760,"Preserve old stats and rescale all three bars")
	var migrated := [p.base_hp,p.base_mp]
	check(p.load_profile(0) and [p.base_hp,p.base_mp]==migrated and p.level==4 and p.growth[1]==3,
		"Reconstruct missing permanent maxima consistently")
	cfg.set_value("traveler","random_growth",[4,1,1,1,1,1])
	check(cfg.save(p.file_path())==OK and not p.load_profile(0) and p.random_growth==distinct,
		"Version 11 still requires three distinct stats per level")
	cfg.erase_section_key("traveler","random_growth")
	check(cfg.save(p.file_path())==OK,"Make a previous-version save")
	var source := FileAccess.get_sha256(p.file_path())
	var preview := Data.new(true)
	check(preview.load_slot(0) and preview.test_preview and p.load_profile(0),"Load in regular and skill preview modes")
	check(FileAccess.get_sha256(p.file_path())==source,"Reading an old slot does not write the save")
	check(_total(p.random_growth)==9 and p.unspent_points()==6 and p.growth[1]==3,
		"Retroactive random gains leave previous allocations intact")
	check(p.random_growth==preview.random_growth and p.load_profile(0) and p.random_growth==preview.random_growth
		and p.base_hp==preview.base_hp and p.base_mp==preview.base_mp,
		"Previews and reloads cannot reroll migration")
	check(p.save_profile()==OK and cfg.load(p.file_path())==OK and cfg.get_value("traveler","version")==Data.SAVE_VERSION
		and cfg.get_value("traveler","base_hp")==p.base_hp and cfg.get_value("traveler","base_mp")==p.base_mp
		and cfg.get_value("traveler","random_growth")==p.random_growth,
		"Persist migration on the next normal save")
	cfg.erase_section_key("traveler","random_growth")
	check(cfg.save(p.file_path())==OK and not p.load_profile(0),"Current saves must provide the actual rolls")
	for invalid in [false,[],[3,3,3],[-1,1,3,3,3,0],[10,0,0,0,0,0],[1,1,1,1,1,1],[3.0,3,3,0,0,0]]:
		cfg.set_value("traveler","random_growth",invalid)
		cfg.save(p.file_path())
		check(not p.load_profile(0) and p.random_growth==preview.random_growth,"Reject malformed automatic gains")
	cfg.set_value("traveler","random_growth",[9,0,0,0,0,0])
	check(cfg.save(p.file_path())==OK and p.load_profile(0) and p.random_growth[0]==9,
		"Current saves allow all three rolls on the same stat every level")
	for key in ["base_hp","base_mp","xp"]:
		var valid = cfg.get_value("traveler",key)
		cfg.set_value("traveler",key,p.xp_needed() if key=="xp" else 0)
		check(cfg.save(p.file_path())==OK and not p.load_profile(0) and p.base_hp==preview.base_hp
			and p.base_mp==preview.base_mp and p.xp==preview.xp,"Reject and roll back invalid "+key)
		cfg.set_value("traveler",key,valid)

func _allocations() -> void:
	var p := Data.new()
	p.slot = 1
	p.race = "Elf"
	p.feminine = true
	p.begin_traveler()
	check(p.stats()==[4,6,10,9,6,5] and p.max_hp()==75 and p.max_mp()==75,
		"Untrained travelers receive FOE starting stats and maxima")
	var rng := RandomNumberGenerator.new()
	rng.seed = 451
	check(p.reward(80,rng),"Reach level two as an untrained traveler")
	var hp := p.base_hp
	var mp := p.base_mp
	check(p.raise_attribute(5) and p.raise_attribute(2) and p.raise_attribute(5),
		"Allocate points to CON and INT")
	check(p.max_hp()==hp and p.max_mp()==mp and p.hp==hp and p.mp==mp,
		"Buying CON and INT leaves existing HP and MP untouched")
	var reference := RandomNumberGenerator.new()
	reference.state = rng.state
	var next := Growth.advance(p.race,p.feminine,2,p.stats(),reference)
	check(p.reward(400,rng) and p.base_hp==hp+next.hp and p.base_mp==mp+next.mp,
		"Purchased stats contribute on the next level")

func _cap() -> void:
	var p := Data.new()
	p.slot = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 998
	check(p.reward(77_093_305_283,rng) and p.level==199 and p.xp==1_188_029_999,"One XP from the level cap")
	check(p.reward(1,rng) and p.level==200 and p.xp==0 and p.xp_needed()==1_200_000_000,"Reach the level cap")
	check(_total(p.random_growth)==597 and p.unspent_points()==597,"All 199 gains awarded")
	var maximum := p.stats()
	check(not p.reward(1_200_000_001,rng) and p.xp==1_200_000_000 and p.stats()==maximum
		and p.unspent_points()==597,"Keep at most one full XP bar without extra points at the cap")
	check(p.save_profile()==OK and p.load_profile(2) and p.level==200 and p.xp==1_200_000_000,
		"Reload a capped traveler with a full bar")
	var cfg := ConfigFile.new()
	check(cfg.load(p.file_path())==OK,"Open the max-level save")
	_as_version_11(cfg)
	cfg.set_value("traveler","level",201)
	cfg.set_value("traveler","xp",1200)
	cfg.set_value("traveler","random_growth",[100,100,100,100,100,100])
	check(cfg.save(p.file_path())==OK and p.load_profile(2) and p.level==201
		and p.unspent_points()==600 and _total(p.random_growth)==600,"Preserve a traveler above the new cap")
	check(not p.reward(1_200_000_000,rng) and p.level==201 and p.unspent_points()==600
		and p.save_profile()==OK and p.load_profile(2) and p.level==201,"Grandfathered levels cannot increase")
