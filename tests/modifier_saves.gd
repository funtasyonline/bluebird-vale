extends SceneTree
## godot --headless --script res://tests/modifier_saves.gd
const Data = preload("res://scripts/profile.gd")
const Growth = preload("res://scripts/foe_growth.gd")
var checks := 0
var failures := 0

func check(ok: bool, reason: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(reason)
	return ok

func _initialize() -> void:
	var root_path := OS.get_temp_dir().path_join("vale-modifiers-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(root_path) != OK:
		quit(1)
		return
	Data.save_root = root_path
	_older_versions()
	_gear_and_dolls()
	_invalid_saves()
	_rollback()
	_expire_live()
	for id in DirAccess.get_files_at(root_path):
		DirAccess.remove_absolute(root_path.path_join(id))
	DirAccess.remove_absolute(root_path)
	print("Modifier saves: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _read(p: Data) -> ConfigFile:
	var cfg := ConfigFile.new()
	check(cfg.load(p.file_path()) == OK,"Read the synthetic save for slot %d" % p.slot)
	return cfg

func _older_versions() -> void:
	var p := Data.new()
	var rolls := RandomNumberGenerator.new()
	rolls.seed = 82
	p.hero_name = "Finch"
	check(p.reward(3003,rolls) and p.level==5 and p.xp==123 and p.raise_attribute(2),"Prepare a level-five traveler")
	Data.Mastery.award(p,{"impact":7},1.0)
	p.hp -= 11
	p.mp -= 7
	check(p.save_profile()==OK,"Save non-default pools, AP and mastery")
	var expected := p._snapshot()
	var cfg := _read(p)
	cfg.set_value("traveler","version",12)
	cfg.erase_section_key("traveler","buffs")
	if cfg.has_section_key("traveler","affixes"): cfg.erase_section_key("traveler","affixes")
	check(cfg.save(p.file_path())==OK,"Construct a version 12 save without timers")
	var original := FileAccess.get_sha256(p.file_path())
	Data.Buffs.activate(p.buffs,"Life Doll",int(Time.get_unix_time_from_system()))
	check(p.load_profile(0) and p.buffs.is_empty() and p._snapshot()==expected,
		"Loading v12 clears previous effects and leaves pools, growth, mastery and current vitals intact")
	check(FileAccess.get_sha256(p.file_path())==original,"Reading v12 leaves the original file untouched")
	check(p.save_profile()==OK and p.load_profile(0) and p._snapshot()==expected,"Upgrade v12 only once")
	var current := _read(p)
	check(current.get_value("traveler","version")==Data.SAVE_VERSION and current.get_value("traveler","buffs")=={},
		"Write current save schema even for a traveler with no active effects")

	# A v11 slot must go through the older XP/pool migration exactly once.
	p.slot = 2
	cfg.set_value("traveler","version",11)
	for id in ["base_hp","base_mp","old_origin","mastery","mastery_seed"]:
		cfg.erase_section_key("traveler",id)
	cfg.set_value("traveler","xp",60) # 60 / 120 at level five.
	cfg.set_value("traveler","random_growth",[2,2,2,2,2,2])
	check(cfg.save(p.file_path())==OK and p.load_profile(2) and p.buffs.is_empty() and p.old_origin
		and p.xp==1160 and p.mastery_seed==5 and p.unspent_points()==11,"Preserve v11 migration before modifiers")
	expected = p._snapshot()
	check(p.save_profile()==OK and p.load_profile(2) and p._snapshot()==expected,"Save and reload the upgraded v11 slot")

func _gear_and_dolls() -> void:
	var p := Data.new()
	p.slot = 1
	p.job = "Diviner"
	p.race = "Elf"
	p.feminine = true
	p.rest()
	check(p.save_profile()==OK,"Create a level-one Elf")
	var cfg := _read(p)
	cfg.set_value("traveler","version",12)
	cfg.erase_section_key("traveler","buffs")
	if cfg.has_section_key("traveler","affixes"): cfg.erase_section_key("traveler","affixes")
	# Crafted pieces were wearable at level one before the shop offered
	# level-restricted versions. They used to grant only INT and LUK.
	cfg.set_value("traveler","equipment",{"offhand":"Notebook","necklace":"Amethyst Necklace"})
	if not check(cfg.save(p.file_path())==OK and p.load_profile(1),"Open v12 with low-level crafted gear"): return
	check(p.is_equipped("Notebook") and p.is_equipped("Amethyst Necklace")
		and Data.gear_item("shop_amethyst_necklace_5",p.job).equip_level==5 and not p.can_equip("shop_amethyst_necklace_5"),
		"Keep the old crafted necklace and enforce the shop version's level requirement")
	check([p.base_hp,p.base_mp,p.hp,p.mp,p.max_hp(),p.max_mp()]==[75,75,75,75,95,85]
		and p.stats()==[4,6,11,9,7,5],"Gear increases effective maxima without healing or changing permanent pools")
	var now := int(Time.get_unix_time_from_system())
	for id in ["Life Doll","Magic Doll","Strength Booster"]:
		Data.Buffs.activate(p.buffs,id,now)
	var timers := p.buffs.duplicate()
	p.rest()
	check(p.hp==104 and p.mp==93 and p.stats()[0]==14,"Apply each doll after flat gear and preserve the STR effect")
	for i in 2:
		check(p.save_profile()==OK and p.load_profile(1) and p.buffs==timers
			and [p.base_hp,p.base_mp,p.hp,p.mp,p.stats()[0]]==[75,75,104,93,14],
			"Reload active modifiers without stacking them or restarting their clocks")

	var rolls := RandomNumberGenerator.new()
	rolls.seed = 57
	var next := Growth.advance(p.race,p.feminine,1,p.stats(),rolls)
	rolls.seed = 57
	check(p.reward(80,rolls) and p.base_hp==75+next.hp and p.base_mp==75+next.mp
		and p.hp==int((p.base_hp+20)*1.1) and p.mp==int((p.base_mp+10)*1.1),
		"Level up with gear and dolls without permanently banking their extra HP and MP")
	check(p.save_profile()==OK,"Save a buffed level-up")
	var hash_before := FileAccess.get_sha256(p.file_path())
	var copy := Data.new(true)
	check(copy.load_slot(1) and copy.test_preview and copy.buffs==timers,"Preview the same timers in Test All Skills")
	copy.buffs.clear()
	copy.rest()
	check(copy.save_profile()==OK and FileAccess.get_sha256(p.file_path())==hash_before
		and p.load_profile(1) and p.buffs==timers,"Clearing a test copy leaves the regular slot alone")

	# Move the two saved deadlines behind the clock. No sleep or system
	# clock changes, and the still-active potion must retain its expiry.
	cfg = _read(p)
	timers["Life Doll"] = now-1
	timers["Magic Doll"] = now
	cfg.set_value("traveler","buffs",timers)
	check(cfg.save(p.file_path())==OK and p.load_profile(1) and p.buffs=={"Strength Booster":now+600},
		"Drop expired timers on load and preserve timers that are still active")
	check(p.hp==75+next.hp+20 and p.mp==75+next.mp+10 and p.max_hp()==p.hp and p.max_mp()==p.mp,
		"Clamp vitals to the geared maxima after offline expiration")
	check(p.unequip("Amethyst Necklace") and p.unequip("Notebook") and p.load_profile(1)
		and p.hp==75+next.hp and p.mp==75+next.mp,"Removing gear leaves the original permanent gains")

func _invalid_saves() -> void:
	var p := Data.new()
	var other := Data.new()
	if not check(p.load_profile(1) and other.load_profile(2),"Open source and destination fixtures"): return
	var old := p._snapshot()
	var cfg := _read(other)
	var until := int(Time.get_unix_time_from_system())+300
	cfg.erase_section_key("traveler","buffs")
	check(cfg.save(other.file_path())==OK and not p.load_profile(2) and p.slot==1 and p._snapshot()==old,
		"Require the timers field on current saves and retain the active slot")
	for invalid in [[],false,{"Unknown":until},{13:until},{"Life Doll":"123"},{"Life Doll":true},
			{"Accelerator":until,"Enhanced Accelerator":until},
			{"Life Doll":0},{"Life Doll":-1},{"Life Doll":float(until)},{"Life Doll":until,"Magic Doll":-1}]:
		cfg.set_value("traveler","buffs",invalid)
		check(cfg.save(other.file_path())==OK and not p.load_profile(2) and p.slot==1 and p._snapshot()==old,
			"Reject malformed buff data and restore the active traveler: "+str(invalid))
	var hash_before := FileAccess.get_sha256(other.file_path())
	check(p.save_profile()==OK and FileAccess.get_sha256(other.file_path())==hash_before,
		"The next save cannot overwrite the rejected slot")
	hash_before = FileAccess.get_sha256(p.file_path())
	p.buffs["Unknown"] = until
	check(p.save_profile()==ERR_INVALID_DATA and FileAccess.get_sha256(p.file_path())==hash_before,
		"Reject invalid in-memory timers before replacing a good save")

func _rollback() -> void:
	var p := Data.new()
	if not check(p.load_profile(1) and p.add_stack("Accelerator")==1 and p.save_profile()==OK,
			"Prepare a consumable and active timer for rollback"): return
	var old := p._snapshot()
	var root_path := Data.save_root
	Data.save_root = root_path.path_join("missing")
	check(not p.consume_work_item("Accelerator") and p._snapshot()==old,"Failed save keeps the potion and original effects")
	var before := p._snapshot()
	p.buffs.clear()
	p.reward(p.xp_needed())
	check(not p._commit(before) and p._snapshot()==old,"Rollback restores the timers, XP, rolls and permanent pools")
	Data.save_root = root_path
	check(p.load_profile(1) and p._snapshot()==old,"The persisted traveler also survives both failed saves")
	check(p.consume_work_item("Accelerator") and p.load_profile(1) and p.bag_count("Accelerator")==0
		and p.buffs.has_all(["Accelerator","Strength Booster"]),"A successful retry consumes exactly one potion")

func _expire_live() -> void:
	# Exercise the level-one fallback before any permanent maxima are on file.
	var p := Data.new()
	p.local_profile = "Fresh traveler"
	var now := int(Time.get_unix_time_from_system())
	for id in ["Advanced Life Doll","Magic Doll","Millennium Elixir","Enchantress Ration"]:
		check(Data.Buffs.activate(p.buffs,id,now),"Activate "+id)
	p.rest()
	check(p.save_profile()==OK and p.load_profile(0) and [p.base_hp,p.base_mp,p.hp,p.mp]==[85,60,106,66],
		"The first save writes innate pools separately from active doll effects")
	check([p.stats()[5],p.stats()[2]]==[77,77],"Restore timed CON and INT from the save")
	var rng := RandomNumberGenerator.new()
	rng.seed = 831
	var next := Growth.advance(p.race,p.feminine,1,p.stats(),rng)
	rng.seed = 831
	check(p.reward(80,rng) and p.expire_buffs(now+900) and p.buffs.size()==2
		and p.base_hp==85+next.hp and p.base_mp==60+next.mp,"Keep gains rolled with temporary CON and INT")
	check(p.expire_buffs(now+3600) and p.buffs.is_empty() and p.hp==p.base_hp and p.mp==p.base_mp,
		"Pruning dolls at the deadline clamps both current amounts")
	check(p.save_profile()==OK and p.load_profile(0) and p.buffs.is_empty()
		and p.max_hp()==85+next.hp and p.max_mp()==60+next.mp,"Expired timers stay gone after reload")
