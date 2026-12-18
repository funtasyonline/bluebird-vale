extends SceneTree
## godot --headless --script res://tests/affix_inventory.gd
const Data = preload("res://scripts/profile.gd")
const Areas = preload("res://scripts/areas.gd")
const Vendor = preload("res://scripts/vendor.gd")
const AMETHYST := "Amethyst Necklace"
const CORAL := "Coral Necklace"
const STAR := "Star Charm"
var checks := 0
var failures := 0
var vendor_area: Areas

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok

func _initialize() -> void:
	var directory := OS.get_temp_dir().path_join("vale-affixes-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(directory) != OK:
		quit(1)
		return
	Data.save_root = directory
	vendor_area = Areas.new("gion")
	_workshop()
	_seeded_crafts()
	_duplicates()
	_matching_swaps()
	_empty_and_partial()
	_old_saves()
	_invalid_records()
	_rollback()
	for id in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(id))
	DirAccess.remove_absolute(directory)
	print("Crafted gear inventory: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _traveler(account: String) -> Data:
	var p := Data.new()
	p.local_profile = account
	p.job = "Diviner"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = vendor_area.id
	p.spot = vendor_area.points.mark.landing
	p.rest()
	return p

# Use known valid rolls when a case needs distinguishable physical copies.
func _piece(p: Data, id: String, values: Dictionary) -> String:
	var key := Data._stack_key(id,p.bag_count(id))
	check(Data.Affixes.valid(id,values) and p.add_stack(id)==1,"Create fixture "+key)
	p.affixes[key] = values
	return key

func _workshop() -> void:
	var p := _traveler("Jeweler")
	p.area = "gion_09"
	var room := Areas.new(p.area)
	p.spot = room.points[p.area].landing
	var recipe := Data.Work.find_item(AMETHYST)
	p.add_stack(Data.Work.tool(recipe[0],recipe[1]))
	p.work_xp.jewelmakin = 80 # Recipe unlocks at work level 5.
	check(p.add_stack("Amethyst")==1 and p.add_stack("Copper Ingot")==1 and p.add_stack(AMETHYST)==1
		and p.save_profile()==OK,"Supply the workshop and one older necklace")
	var before := p._snapshot()
	var folder := Data.save_root
	Data.save_root = folder.path_join("missing")
	check(not p.complete_work(room,recipe[0],recipe[1]) and p._snapshot()==before and p.affixes.is_empty(),
		"Failed craft restores both ingredients and removes the new roll")
	Data.save_root = folder
	check(p.complete_work(room,recipe[0],recipe[1]) and p.load_profile(0) and p.work_xp.jewelmakin==100
		and p.bag_count("Amethyst")==0 and p.bag_count("Copper Ingot")==0 and p.bag_count(AMETHYST)==2
		and p.affixes.size()==1 and Data.Affixes.valid(AMETHYST,p.affixes.get(AMETHYST+"#1")),
		"The real recipe rolls the new copy once and leaves existing stock untouched")
	var tool := Data.Work.tool(recipe[0],recipe[1])
	check(p.durability(tool)==199,"Only successful crafts consume durability and the use is saved")
	p.life.uses[tool]=1
	p.add_stack("Amethyst")
	p.add_stack("Copper Ingot")
	check(p.complete_work(room,recipe[0],recipe[1]) and p.durability(tool)==0 and not p.bag_slots.has(tool),"Tool breaks on its final use")
	p.add_stack("Amethyst")
	p.add_stack("Copper Ingot")
	check(not p.complete_work(room,recipe[0],recipe[1]) and p.bag_count("Amethyst")==1,"Do not spend materials without the tool")

func _seeded_crafts() -> void:
	var p := _traveler("Workshop")
	var rng := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	rng.seed = 173
	reference.seed = rng.seed
	var expected := {}
	for i in 48:
		var key := Data._stack_key(STAR,i)
		expected[key] = Data.Affixes.roll(STAR,reference)
		if not check(p.add_crafted_item(STAR,rng)==1 and p.affixes.get(key)==expected[key],
				"Each crafted copy stores the next roll at "+key): return
	check(expected.values().all(func(v): return v.size()==3) and expected.values().any(func(v): return not v.has("max_hp") and not v.has("max_mp"))
		and expected.values().any(func(v): return v.has("max_hp") and v.has("max_mp")),
		"Exercise three separate stats, including copies with neither pool and copies with both")
	check(p.add_crafted_item("Apple",rng)==1 and p.add_stack(AMETHYST)==1 and p.affixes==expected,
		"Ordinary materials and unrolled grants create no affix records")
	check(p.save_profile()==OK and p.load_profile(0) and p.affixes==expected and p.bag_count(STAR)==48,
		"Persist all rolls including empty ones across multiple bag pages")

func _duplicates() -> void:
	var p := _traveler("Duplicates")
	var first := _piece(p,AMETHYST,{"max_hp":21})
	var second := _piece(p,AMETHYST,{"max_hp":29})
	var third := _piece(p,AMETHYST,{"max_hp":38})
	var other := _piece(p,CORAL,{"max_mp":17})
	check(p.move_item(third,59) and p.move_item(first,p.bag_slots.herb)
		and "+21 Max HP" in p.item_note(first) and "+38 Max HP" in p.item_note(third),
		"Moving a copy or swapping inventory positions keeps its own description")
	var sold_position: int = p.bag_slots[second]
	check(Vendor.sell(p,vendor_area,"mark",second,1) and p.gion_coins==Vendor.price(second),
		"Sell the selected middle necklace through the vendor")
	check(p.load_profile(0) and p.bag_count(AMETHYST)==2 and third not in p.affixes and third not in p.bag_slots
		and sold_position not in p.bag_slots.values() and p.bag_slots[second]==59
		and p.affixes.get(second)=={"max_hp":38},"Keep the last copy's position and roll when its key changes")
	check(p.equip(first) and p.max_hp()==106 and p.bag_slots[first]==59
		and "+21 Max HP" in p.item_note(first,true) and "+38 Max HP" in p.item_note(first),
		"Disambiguate the equipped necklace from a bag copy with the same name")
	check(p.load_profile(0) and p.affixes=={"@"+AMETHYST:{"max_hp":21},first:{"max_hp":38},other:{"max_mp":17}},
		"Reload worn and bag copies separately")
	p.rest()
	var swap_position: int = p.bag_slots[other]
	check(p.equip(other) and p.hp==85 and p.max_mp()==77 and p.bag_slots[second]==swap_position
		and p.affixes.get(second)=={"max_hp":21} and p.affixes.get("@"+CORAL)=={"max_mp":17},
		"Swapping gear moves the old roll into the freed cell as a second copy")
	check(p.unequip(other) and p.load_profile(0) and p.affixes.get(other)=={"max_mp":17}
		and p.max_mp()==60 and "@"+CORAL not in p.affixes,"Unequip restores the same MP roll")
	check(p.add_stack(AMETHYST)==1 and third not in p.affixes,"Add an unrolled third copy")
	p._take_stack(first)
	check(first not in p.affixes and "+20 Max HP" in p.item_note(first) and p.affixes.get(second)=={"max_hp":21},
		"An unrolled last copy cannot inherit a removed copy's bonus")
	p._take_stack(first)
	check(p.affixes.get(first)=={"max_hp":21} and second not in p.affixes,
		"A rolled last copy keeps its bonus when replacing an unrolled first copy")
	check(p.equip(first) and p.unequip(first) and p.load_profile(0) and p.affixes.get(first)=={"max_hp":21},
		"Repeated equip and unequip never reroll the survivor")

func _matching_swaps() -> void:
	var p := _traveler("Matching necklaces")
	var first := _piece(p,AMETHYST,{"max_hp":23})
	var second := _piece(p,AMETHYST,{"max_hp":36})
	var blank := _piece(p,AMETHYST,{})
	var plain := AMETHYST+"#3"
	check(p.add_stack(AMETHYST)==1 and p.equip(plain) and p.max_hp()==105,"Wear an unrolled copy first")
	var positions := p.bag_slots.duplicate()
	check(p.equip(second) and p.max_hp()==121 and second not in p.affixes and "+20 Max HP" in p.item_note(second),
		"Replace a worn default copy with a rolled duplicate")
	p.rest()
	check(p.equip(first) and p.hp==108 and p.affixes.get(first)=={"max_hp":36}
		and p.affixes.get("@"+AMETHYST)=={"max_hp":23},"Swap two matching rolled pieces and clamp HP")
	check(p.equip(blank) and p.max_hp()==85 and p.affixes.get(blank)=={"max_hp":23}
		and p.affixes.get("@"+AMETHYST)=={},"An empty roll swaps with a worn positive roll")
	check(p.equip(second) and p.load_profile(0) and p.max_hp()==105 and "@"+AMETHYST not in p.affixes
		and p.affixes.get(second)=={} and p.bag_slots==positions and p.quantity(AMETHYST)==4,
		"Default and empty rolls stay distinct through a swap and reload")
	var equal := _piece(p,AMETHYST,{"max_hp":20})
	check(not p.can_swap_copy(equal) and not p.equip(equal) and p.affixes.has(equal),
		"A minimum roll is equivalent to the worn template and needs no swap")

func _empty_and_partial() -> void:
	var p := _traveler("Blank and partial")
	var blank := _piece(p,STAR,{})
	var hp_only := _piece(p,STAR,{"max_hp":456})
	var both := _piece(p,STAR,{"max_hp":510,"max_mp":238})
	check(p.equip(blank) and p.load_profile(0) and p.affixes.get("@"+STAR)=={}
		and p.max_hp()==85 and p.max_mp()==60 and "Max HP" not in p.item_note(STAR,true)
		and "Max MP" not in p.item_note(STAR,true),"Explicit empty roll overrides both template defaults")
	check(p.unequip(STAR) and p.affixes.get(both)=={} and p.equip(hp_only) and p.load_profile(0)
		and p.max_hp()==541 and p.max_mp()==60 and "Max MP" not in p.item_note(STAR,true),
		"An HP-only roll cannot gain the template's MP")
	check(p.unequip(STAR) and p.equip(STAR) and p.load_profile(0) and p.max_hp()==595 and p.max_mp()==298
		and "+510 Max HP" in p.item_note(STAR,true) and "+238 Max MP" in p.item_note(STAR,true),
		"Equip a dual roll that moved to the first key")
	p._take_stack(STAR,2,false)
	check(p.save_profile()==OK and p.load_profile(0) and p.bag_count(STAR)==0
		and p.affixes=={"@"+STAR:{"max_hp":510,"max_mp":238}},"Bulk removal leaves only the worn roll")

func _old_saves() -> void:
	var p := _traveler("Earlier saves")
	check(p.add_stack(AMETHYST,2)==2 and p.equip(AMETHYST) and p.affixes.is_empty(),
		"Unrolled stock retains the template minimum")
	var cfg := ConfigFile.new()
	check(cfg.load(p.file_path())==OK,"Read an unrolled fixture")
	if cfg.has_section_key("traveler","affixes"): cfg.erase_section_key("traveler","affixes")
	for version in [13,12]:
		cfg.set_value("traveler","version",version)
		if version==12: cfg.erase_section_key("traveler","buffs")
		p.affixes[AMETHYST] = {"max_hp":40}
		check(cfg.save(p.file_path())==OK and p.load_profile(0) and p.affixes.is_empty()
			and p.max_hp()==105 and "+20 Max HP" in p.item_note(AMETHYST)
			and "+20 Max HP" in p.item_note(AMETHYST,true),"Restore minimums without rerolling v%d" % version)

func _invalid_records() -> void:
	var p := _traveler("Validation")
	_piece(p,AMETHYST,{"max_hp":37})
	check(p.save_profile()==OK and p.load_profile(0),"Start with a valid rolled item")
	var cfg := ConfigFile.new()
	var old := p._snapshot()
	var other := _traveler(p.local_profile)
	other.slot = 1
	check(cfg.load(p.file_path())==OK and cfg.get_value("traveler","affixes")==p.affixes,"Read stored rolls")
	for invalid in [[],{1:{}},{"herb":{}},{"@"+AMETHYST:{}},{AMETHYST+"#1":{}},{AMETHYST+"#0":{}},
			{AMETHYST:42},{AMETHYST:{"max_hp":41}},{AMETHYST:{"max_mp":15}},{AMETHYST:{"max_hp":37.0}}]:
		cfg.set_value("traveler","affixes",invalid)
		check(cfg.save(other.file_path())==OK and not p.load_profile(1) and p.slot==0 and p._snapshot()==old,
			"Reject unsupported, orphaned or malformed rolls "+str(invalid))
	var original := FileAccess.get_sha256(p.file_path())
	p.affixes[AMETHYST].max_hp = 999
	check(p.save_profile()==ERR_INVALID_DATA and FileAccess.get_sha256(p.file_path())==original,
		"Refuse to overwrite a valid profile with out-of-range gear")

func _rollback() -> void:
	var p := _traveler("Rollback")
	var first := _piece(p,AMETHYST,{"max_hp":31})
	var second := _piece(p,AMETHYST,{"max_hp":39})
	var coral := _piece(p,CORAL,{"max_mp":16})
	check(p.equip(coral) and p.load_profile(0),"Prepare a worn roll and duplicates")
	var old := p._snapshot()
	var saved := p.affixes.duplicate(true)
	var folder := Data.save_root
	Data.save_root = folder.path_join("missing")
	check(not p.equip(first) and p._snapshot()==old and p.affixes==saved,"Roll back the full equipment swap")
	check(not p.unequip(coral) and p._snapshot()==old and p.affixes==saved,"Roll back removing worn gear")
	check(not Vendor.sell(p,vendor_area,"mark",first,1) and p._snapshot()==old and p.affixes==saved,
		"Roll back a sale and the final copy's key change")
	Data.save_root = folder
	check(p.load_profile(0) and p.affixes==saved and p.equip(second) and p.max_hp()==124,
		"Retry with the original second copy")
	old = p._snapshot()
	Data.save_root = folder.path_join("missing")
	check(p.can_swap_copy(first) and not p.equip(first) and p._snapshot()==old and p.max_hp()==124,
		"Failed same-name swap leaves the worn and bag bonuses in place")
	Data.save_root = folder
