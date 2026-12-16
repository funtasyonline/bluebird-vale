extends SceneTree
## godot --headless --script res://tests/foe_affixes.gd
const Equipment = preload("res://scripts/foe_equipment.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_catalog()
	_gear_rolls()
	_validation()
	_source_rolls()
	_endpoints()
	print("FOE crafted affixes: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(message)

func _catalog() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 386
	var counts := {}
	var choices := 0
	var priority := 0
	var dual := 0
	for id in Equipment.TABLE:
		var row: Dictionary = Equipment.TABLE[id]
		var defaults: Dictionary = Equipment.BONUSES[id]
		counts[row.slots] = counts.get(row.slots,0) + 1
		choices += row.types
		if row.has("priority"): priority += 1
		if defaults.size()==2: dual += 1
		_check(Equipment.valid(id,{}) and Equipment.valid(id,defaults),id + " supports empty rolls and the stock minimums")
		for key in defaults:
			var low: int = row[key][0]
			var high: int = row[key][1]
			_check(low==defaults[key] and Equipment.valid(id,{key:low}) and Equipment.valid(id,{key:high}),id + " includes both bounds")
			_check(not Equipment.valid(id,{key:low-1}) and not Equipment.valid(id,{key:high+1}),id + " excludes values outside the source range")
		var seen := {}
		var legal := true
		for trial in 512:
			var result := Equipment.roll(id,rng)
			legal = legal and Equipment.valid(id,result)
			seen[int(result.has("max_hp")) + 2 * int(result.has("max_mp"))] = true
		_check(legal and seen.size()==(1 << defaults.size()),id + " produces all legal subsets")
	_check(Equipment.TABLE.size()==124 and choices==1612,"All recipes and enum-defined choices")
	_check(counts=={1:13,2:4,3:49,4:58} and priority==3 and dual==12,"Slot, priority and dual-pool counts")

func _validation() -> void:
	var rng := RandomNumberGenerator.new()
	var before := rng.state
	_check(Equipment.roll("moon_charm",rng)=={} and before==rng.state,"Unrelated equipment does not consume RNG")
	_check(not Equipment.valid("moon_charm",{}) and not Equipment.valid("shop_notebook_1",{}),"Only crafted recipe IDs accept stored affixes")
	for invalid in [null,1,[],{"max_hp":20.0},{"max_hp":true},{"max_mp":20},{"max_hp":20,"max_mp":10},
			{"max_hp":20,"bonus":1},{1:20},{"max_hp":-1},{"max_hp":0}]:
		_check(not Equipment.valid("Amethyst Necklace",invalid),"Reject noninteger, unknown or incompatible bonuses")
	_check(Equipment.valid("Book of Wanderer",{"max_hp":200,"max_mp":400}),"Both bonuses can coexist")
	_check(Equipment.valid("Odin Plate Mail",{"max_mp":700}) and not Equipment.valid("Odin Plate Mail",{"max_hp":350}),"Plate armor GID 31135 boosts MP")
	_check(Equipment.valid("Dragon God Helm",{"max_hp":1250}) and not Equipment.valid("Dragon God Helm",{"max_hp":1251}),"Non-doubled upper bound on GID 30140")
	_check(Equipment.valid("Black Iron Staff",{"max_mp":250}),"GID 40444 allows five times its minimum")

func _gear_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 311
	_check(Equipment.GEAR.size()==808 and Equipment.RATINGS.size()==807,"All equipment recipes with one unrated Agate Whip")
	var choices := 0
	for id in Equipment.GEAR:
		var data: Array = Equipment.GEAR[id]
		choices += int((data.size()-8)/3.0)
		var legal := true
		for n in 16:
			var rolls := Equipment.roll(id,rng)
			if not Equipment.rollable(id):
				legal = legal and rolls.is_empty()
				continue
			if not Equipment.valid(id,rolls): legal = false
			for index in range(8,data.size(),3):
				if data[index] >= 0: continue
				var key: String = Equipment.KEYS[-data[index]]
				legal = legal and rolls.has(key)
		_check(legal,id+" produces valid rolls including priority affixes")
	_check(choices==5420,"Full SQL bonus pool, including duplicate source rows")
	_check(Equipment.combat_item("Newbie Sword")=={"combat_level":1,"hit_rate":11,"damage":9}
		and Equipment.combat_item("shop_sword_1")==Equipment.combat_item("Newbie Sword"),"GID 40101 Normal stock")
	_check(Equipment.combat_item("shop_armor_1")=={"combat_level":1,"armor_class":6,"defense_bonus":54},"GID 31101 Normal stock")
	_check(not Equipment.valid("Newbie Sword",{"damage":14}) and not Equipment.valid("Newbie Sword",{"hit_rate":10}),
		"GID 40101 bounds are 9 to 13 damage and 11 to 15 hit")
	_check(not Equipment.valid("Odin Plate Mail",{"defense_bonus":1076}) and not Equipment.valid("Odin Plate Mail",{"defense_attribute":8}),"Armor ratings and element values are bounded")
	_check(not Equipment.valid("Dragon God Axe",{"bonus_str":25,"bonus_luk":25,"axe":25,"bonus_dex":25,"bonus_int":25}),
		"Weapon ratings do not permit a fifth affix")

# Expanded SQL rows [bonus_type, min_value, max_value]. Compare a complete
# roll including non-pool values against the compact production catalog.
func _reference(rng: RandomNumberGenerator, slots: int, rows: Array, priority: int) -> Dictionary:
	var picked := {}
	for row in rows:
		if row[0]==priority: picked[priority] = rng.randi_range(row[1],row[2])
	while picked.size()<slots:
		var row: Array = rows[rng.randi_range(0,rows.size()-1)]
		if picked.has(row[0]): continue
		picked[row[0]] = row[1] if row[1]==row[2] else rng.randi_range(row[1],row[2])
	var result := {}
	for type in picked:
		if Equipment.KEYS.has(type): result[Equipment.KEYS[type]] = picked[type]
	return result

func _compare(id: String, slots: int, rows: Array, priority := -1) -> void:
	var source := RandomNumberGenerator.new()
	var actual := RandomNumberGenerator.new()
	source.seed = 196
	actual.seed = source.seed
	for trial in 512:
		var expected := _reference(source,slots,rows,priority)
		var result := Equipment.roll_bonuses(id,actual)
		if result!=expected or source.state!=actual.state:
			_check(false,"%s diverged from MakeBonusSet at craft %d" % [id,trial])
			return
	_check(true,id + " preserves the source's choices and value draws")

func _source_rolls() -> void:
	_compare("Green Jade Necklace",2,[[13,1,5],[16,5,10],[14,1,5],[15,1,5],[17,1,5],[18,1,5],[23,280,560],[68,1,4]],16)
	_compare("Blue Jade Necklace",2,[[13,1,5],[16,1,5],[14,5,10],[15,1,5],[17,1,5],[18,1,5],[23,250,500],[68,1,3]],14)
	_compare("Yellow Jade Necklace",2,[[13,1,5],[16,1,5],[14,1,5],[15,1,5],[17,1,5],[18,5,10],[24,100,200],[5,50,200]],18)
	_compare("Celestin Necklace",1,[[13,1,5],[16,1,5],[14,1,5],[15,1,5],[17,1,5],[18,1,5],[23,70,150],[68,1,1]])
	_compare("Star Charm",3,[[13,3,8],[16,3,8],[14,3,8],[15,3,8],[17,3,8],[18,3,8],[23,380,760],[24,160,320]])
	_compare("Chain of Dragon",4,[[13,25,50],[16,25,50],[14,25,50],[15,25,50],[17,25,50],[18,25,50],
		[23,1000,2000],[24,500,1000],[5,600,800],[35,45,90],[68,8,18],[71,45,90],[75,50,100]])
	_compare("Notebook",1,[[12,5,10],[13,1,3],[16,1,3],[14,1,3],[15,1,3],[17,1,3],[18,1,3],[24,10,20],
		[27,5,10],[28,5,10],[29,5,10],[30,5,10],[31,5,10],[32,5,10],[33,5,10],[64,1,3],[65,1,3],[66,1,3],[78,1,3],[79,1,3]])

func _endpoints() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 75
	var seen := {}
	for trial in 4096:
		var result := Equipment.roll("Amethyst Necklace",rng)
		if result.has("max_hp"): seen[result.max_hp] = true
	_check(seen.size()==21 and seen.has(20) and seen.has(40),"The 1-slot Amethyst roll can grant every integer from 20 to 40")
