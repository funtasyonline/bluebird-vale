extends SceneTree
## godot --headless --script res://tests/foe_growth.gd
const Growth = preload("res://scripts/foe_growth.gd")
# Creation values in Vale order, then FOE's inclusive cutoffs from
# UserInfo.cs:5820–5868 in STR, CON, DEX, INT, CHA order. LUK gets the rest.
const CASES = [
	["Human",false,[7,7,7,7,5,7],85,60,[175,350,525,700,875]],
	["Human",true, [7,8,7,8,4,6],80,60,[175,325,525,700,900]],
	["Elf",false,  [5,7,9,8,5,6],80,70,[125,275,450,675,875]],
	["Elf",true,   [4,6,10,9,6,5],75,75,[100,225,375,625,850]],
	["Dwarf",false,[10,4,3,4,10,9],95,40,[250,475,575,650,750]],
	["Dwarf",true, [9,5,4,5,9,8],90,45,[225,425,550,650,775]]
]
var failures := 0

func _check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	push_error(label)

func _initialize() -> void:
	for row in CASES:
		_creation(row)
		_level_rolls(row)
	# Old level 1 and INT 6 give 7.5 before truncation. The lower bound
	# is 3, whereas truncating 7.5 before multiplying by 0.4 would give 2.
	_pool_bounds(1,5,6,[3,6,3,7])
	_pool_bounds(50,100,120,[87,175,78,195])
	print("FOE character growth, %d failures" % failures)
	quit(1 if failures else 0)

func _creation(row: Array) -> void:
	var stats := Growth.starting(row[0],row[1])
	_check(stats == row[2],"Starting stats for " + str(row))
	_check(Growth.initial_hp(stats[5]) == row[3] and Growth.initial_mp(stats[2]) == row[4],
		"Starting pools for " + str(row))
	stats[0] += 5
	_check(Growth.starting(row[0],row[1]) == row[2],"Each traveler receives a private copy")

func _expected_index(roll: int, limits: Array) -> int:
	if roll <= limits[0]: return 0
	if roll <= limits[1]: return 5
	if roll <= limits[2]: return 1
	if roll <= limits[3]: return 2
	if roll <= limits[4]: return 3
	return 4

func _level_rolls(row: Array) -> void:
	# Replay a seeded stream against the original cutoffs, including every
	# boundary. Deliberately uneven current stats must leave the weights fixed.
	var current := [900,10,120,60,50,100]
	var rng := RandomNumberGenerator.new()
	var reference := RandomNumberGenerator.new()
	rng.seed = 9153
	reference.seed = rng.seed
	var seen := {}
	var triple := false
	for i in 6000:
		var expected := [0,0,0,0,0,0]
		for draw in 3:
			var roll := reference.randi_range(1,1000)
			seen[roll] = true
			expected[_expected_index(roll,row[5])] += 1
		var hp := 175 + int(expected[5])
		var mp := 195 + int(expected[2])
		var expected_hp := reference.randi_range(int(hp * 0.5),hp)
		var expected_mp := reference.randi_range(int(mp * 0.4),mp)
		var result := Growth.advance(row[0],row[1],50,current,rng)
		if result.gains != expected or result.hp != expected_hp or result.mp != expected_mp:
			_check(false,"Growth mismatch for %s on roll %d" % [row,i])
			return
		if result.gains.has(3): triple = true
		if seen.size() == 1000 and triple: break
	_check(seen.size()==1000 and triple,"All 1,000 outcomes and a triple stat gain for " + str(row))
	_check(current == [900,10,120,60,50,100],"Advancement leaves the supplied stats intact")

func _pool_bounds(level: int, con: int, intel: int, bounds: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var observed := [1000,0,1000,0]
	for i in 4096:
		var growth := Growth.roll_pools(level,con,intel,rng)
		observed[0] = mini(observed[0],growth.hp)
		observed[1] = maxi(observed[1],growth.hp)
		observed[2] = mini(observed[2],growth.mp)
		observed[3] = maxi(observed[3],growth.mp)
	_check(observed == bounds,"Inclusive HP and MP bounds from level %d" % level)
