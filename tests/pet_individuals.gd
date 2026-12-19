extends SceneTree

const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("pet-ids-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	for testing in [false,true]:
		_ownership(testing)
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Individual pets: %d failures" % failures)
	quit(int(failures > 0))

func _ownership(testing: bool) -> void:
	var p := Data.new(testing)
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion"
	p.job = "Journeyman"
	p.level = 10
	p.rest()
	check(p.promote("Beastmaster"),"Eligible traveler can capture")
	p.recruit("wood_rat")
	var maple := p.pet
	p.pet_progress[maple].bond = 60
	check(p.set_pet_role(maple,"rest"),"Rest the first rat")
	check(p.rename_pet(maple,"Wood Rat 2"),"Name a companion before the second capture")
	var before: Dictionary = p.pet_progress[maple].duplicate(true)
	var fight := Combat.new(p,"wood_rat")
	fight.enemy_hp = 1
	fight.rng.seed = 13
	check(fight.resolve("seal") and p.stones == 4 and p.roster.size() == 2,"Duplicate seal costs one stone")
	var oak := p.roster[1]
	check(oak != maple and oak != "wood_rat" and p.pet_progress[maple] == before,"Unique ID without changing the first rat")
	check(fight.pet_health[oak] == 138 and p.pet_progress[oak].max_hp == 138
		and p.pet_progress[oak].attributes == [11,17,16,13,13,14],"Captured level 10 rat has its own full HP and truncated attributes")
	check(p.pet_progress[oak].bond == 30 and p.pet_name(oak) != p.pet_name(maple),"New capture starts independently")
	check(p.owned_species() == ["wood_rat"] and p.pet_role(maple) == "rest","One discovery and no support changes")
	check(p.set_pet_role(maple,"magic") and p.choose_pet(oak) and p.assign_slot(1,3,oak) and p.assign_slot(1,4,maple),"Two usable shortcuts")
	check(p.pet == oak and p.active_pet("magic") == maple and p.pet_element("magic") == "Wood","Two individuals in two roles")
	var loaded := Data.new(testing)
	check(loaded.load_profile(0) and loaded.roster == p.roster and loaded.pet_progress == p.pet_progress,"IDs and records reload")
	check(loaded.bindings[1].slice(3,5) == [oak,maple] and loaded.pet == oak and loaded.pet_roles == p.pet_roles,"Shortcut and role identity survives")
	var amount := 0
	for level in range(10,13): amount += Data.PetStats.threshold(level)
	loaded.set_pet_hp(oak,7)
	check(loaded.reward_pet(oak,amount) and loaded.save_profile() == OK,"Save three earned levels")
	var trained := loaded.pet_stats(oak)
	check(trained.level == 13 and trained.xp == 0 and trained.hp == trained.max_hp and trained.hp > 138,"Level gains refill only the trained rat")
	check(loaded.load_profile(0) and loaded.pet_stats(oak) == trained and loaded.pet_progress[maple] == before,"Persist only the trained individual")
	loaded.reward_pet(oak,Data.PetStats.threshold(13))
	var ahead := loaded.pet_stats(oak)
	check(loaded.load_profile(0) and loaded.set_pet_role(oak,"rest",false) and loaded.set_pet_role(oak,"combat",false),"Reset and switch")
	Combat.new(loaded,"wood_rat")
	check(loaded.reward_pet(oak,Data.PetStats.threshold(13)) and loaded.pet_stats(oak) == ahead,"Switching, battle entry and loading cannot reroll gains")
	var current := loaded.pet_progress.duplicate(true)
	var cfg := ConfigFile.new()
	cfg.load(p.file_path())
	cfg.set_value("traveler","pet","pet_missing")
	cfg.save(p.file_path())
	check(not loaded.load_profile(0) and loaded.pet == oak and loaded.pet_progress == current,"Invalid reference cannot overwrite a live roster")
	check(p.save_profile() == OK,"Restore fixture")
