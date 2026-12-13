extends SceneTree
## godot --headless --script res://tests/level_growth.gd
const Data = preload("res://scripts/profile.gd")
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
	p.bonus[5] = 3
	check(p.accept_quest(),"Start a fresh profile")
	p.area = "dungeon"
	check(p.claim("storeroom") and p.equip("armour"),"Wear a stat item")
	var base := p.stats()
	check(not p.reward(23) and p.stats()==base and p.unspent_points()==0,"No points before level two")
	check(p.reward(1) and p.level==2 and p.xp==0,"Reach the exact threshold")
	check(p.random_growth.count(1)==3 and p.random_growth.count(0)==3,"Three distinct automatic gains")
	check(p.unspent_points()==3 and p.growth.max()==0,"Automatic rolls do not spend manual points")
	check(p.hp==p.max_hp() and p.mp==p.max_mp(),"Refill vitals after automatic gains")
	var rolled := p.random_growth.duplicate()
	for i in Data.ATTRIBUTES.size():
		check(p.stats()[i]==base[i]+rolled[i],"Apply automatic "+Data.ATTRIBUTES[i])
	for i in 3: check(p.raise_attribute(1),"Allocate repeatedly to DEX")
	check(p.unspent_points()==0 and not p.raise_attribute(0),"Block overspending")
	check(p.bonus[5]==3 and p.stats()[1]==base[1]+rolled[1]+3 and p.random_growth==rolled,
		"Preserve the creation bonus, equipment and random points")
	check(p.reward(48+72+5) and p.level==4 and p.xp==5,"Two levels from one reward")
	check(_total(p.random_growth)==9 and p.unspent_points()==6,"Award both sets of points for every level")
	for i in Data.ATTRIBUTES.size():
		check(p.random_growth[i]-rolled[i] in [0,1,2],"At most one point in each stat per roll")
	check(p.save_profile()==OK,"Save gains")
	var restored := Data.new()
	check(restored.load_profile(0) and restored.stats()==p.stats() and restored.random_growth==p.random_growth
		and restored.unspent_points()==6,"Reload allocations and automatic gains")
	var folder := Data.save_root
	Data.save_root = folder.path_join("missing")
	check(not p.raise_attribute(2) and p.growth==restored.growth and p.mp==restored.mp,"Roll back a failed allocation")
	var before := p._snapshot()
	p.reward(500)
	check(not p._commit(before) and p.random_growth==restored.random_growth and p.unspent_points()==6
		and p.stats()==restored.stats() and p.level==restored.level,"Roll back quest level gains on save failure")
	Data.save_root = folder

func _migration() -> void:
	var p := Data.new()
	var cfg := ConfigFile.new()
	check(cfg.load(p.file_path())==OK,"Open a level four character")
	cfg.erase_section_key("traveler","random_growth")
	check(cfg.save(p.file_path())==OK,"Make a previous-version save")
	var source := FileAccess.get_sha256(p.file_path())
	var preview := Data.new(true)
	check(preview.load_slot(0) and preview.test_preview and p.load_profile(0),"Load in regular and skill preview modes")
	check(FileAccess.get_sha256(p.file_path())==source,"Reading an old slot does not write the save")
	check(_total(p.random_growth)==9 and p.unspent_points()==6 and p.growth[1]==3,
		"Retroactive random gains leave previous allocations intact")
	check(p.random_growth==preview.random_growth and p.load_profile(0) and p.random_growth==preview.random_growth,
		"Previews and reloads cannot reroll migration")
	check(p.save_profile()==OK and cfg.load(p.file_path())==OK and cfg.get_value("traveler","random_growth")==p.random_growth,
		"Persist migration on the next normal save")
	for invalid in [false,[],[3,3,3],[-1,1,3,3,3,0],[4,1,1,1,1,1],[1,1,1,1,1,1],[3.0,3,3,0,0,0]]:
		cfg.set_value("traveler","random_growth",invalid)
		cfg.save(p.file_path())
		check(not p.load_profile(0) and p.random_growth==preview.random_growth,"Reject malformed automatic gains")

func _cap() -> void:
	var p := Data.new()
	check(p.reward(12*998*999) and p.level==999 and p.xp==0,"Reach the level cap")
	check(_total(p.random_growth)==2994 and p.random_growth.max()<=998 and p.unspent_points()==2994,"All 998 gains awarded")
	var maximum := p.stats()
	check(not p.reward(100000) and p.stats()==maximum and p.unspent_points()==2994,"No extra points at the cap")
