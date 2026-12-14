extends SceneTree

const Data = preload("res://scripts/profile.gd")
const Pets = Data.PetStats
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var folder := OS.get_temp_dir().path_join("pet-care-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	var p := Data.new()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.recruit("wood_rat")
	p.recruit("wood_rat")
	var a := p.pet
	var b := p.roster[1]
	check(p.add_stack("Fish Fillet",41) == 41 and p.pet_foods().size() == 3,"Offer meals and both food stacks")
	check(not p.feed_pet(a,"herb") and not p.feed_pet(a,"Mutton Steak") and not p.feed_pet("missing","meal"),"Reject medicine, empty stock and absent pets")
	check(p.feed_pet(a,"Fish Fillet") and p.stack_count("Fish Fillet") == 39 and p.stack_count("Fish Fillet#1") == 1,"Use exactly one from selected stack")
	check(p.pet_stats(a).bond == 3 and p.pet_stats(b).bond == 0 and not p.feed_pet(a,"meal"),"Individual gain and meal limit")
	p.advance_time(1440)
	for i in 3:
		p.set_pet_role(a,"rest",false)
		p.walk_pet(6000)
		p.set_pet_role(a,"combat",false)
		p.walk_pet(0)
	check(p.pet_stats(a).bond == 3 and p.pet_progress[a].fed,"Idle time and reassignment give no credit")
	p.walk_pet(5999)
	check(p.save_profile() == OK and p.load_profile(0) and not p.feed_pet(a,"meal") and p.pet_stats(a).bond == 3,"Save preserves partial travel and fullness")
	check(p.walk_pet(1) != "" and p.pet_stats(a).bond == 4 and not p.pet_progress[a].fed,"Only actual distance earns travel Bond")
	check(p.feed_pet(a,"meal") and p.meals == 2 and p.pet_stats(a).bond == 6,"Packed meal consumes one and awards two")
	p.reward_pet(a,12)
	check(not p.pet_progress[a].fed and p.pet_stats(a).bond == 9,"Winning restores appetite")
	p.pet_progress[a].bond = 29
	var before := p.pet_progress.duplicate(true)
	var bag := p.bag_slots.duplicate()
	var splits := p.split_counts.duplicate(true)
	var disk := FileAccess.get_sha256(p.file_path())
	Data.save_root = folder.path_join("missing")
	check(not p.feed_pet(a,"Fish Fillet#1") and p.pet_progress == before and p.bag_slots == bag
		and p.split_counts == splits and p.quantity("Fish Fillet") == 40,"Failed save restores stacks, positions and pet")
	check(not p.feed_pet(b,"meal") and p.meals == 2 and p.pet_progress == before,"Failed save restores packed meal")
	Data.save_root = folder
	check(FileAccess.get_sha256(p.file_path()) == disk,"Previous file remains intact")
	check(p.feed_pet(a,"Fish Fillet#1") and "Arms" in p.bond_message(a,29) and p.load_profile(0)
		and p.pet_stats(a).bond == 32 and p.quantity("Fish Fillet") == 39,"Cross a role gate and save food and Bond together")
	p.pet_progress[b].bond = 99
	check(p.feeding(b,"meal").gain == 1 and p.feed_pet(b,"meal") and p.pet_stats(b).bond == 100,"Preview and cap the actual gain")
	check(not p.feed_pet(b,"meal") and p.meals == 1 and p.walk_pet(0).is_empty(),"Maximum stays capped without wasted meals")
	p.meals = 0
	check(p.feeding(a,"meal").reason == "No servings left." and not p.feed_pet(a,"meal"),"No negative inventory")
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Pet care: %d failures" % failures)
	quit(int(failures > 0))
