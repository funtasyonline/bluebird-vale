extends "res://tests/playtest.gd"
## godot --headless --script res://tests/loot_rates.gd
const Loot = Data.Loot
const KEYS := ["material_chance","regional_chance","equipment_multiplier","herb_chance"]
const SAMPLE := 5000
var rng := RandomNumberGenerator.new()

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("vale-loot-rates-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	var original := {}
	for key in KEYS:
		original[key] = ProjectSettings.get_setting("loot/"+key)
		ProjectSettings.set_setting("loot/"+key,null)
	_sample(1)
	_sample(8)
	_rates(0,0,0,0)
	_guarantees()
	_rates(1,1,100,1)
	_eligible()
	_herbs()
	for key in original: ProjectSettings.set_setting("loot/"+key,original[key])
	finish()

func _rates(material: float, regional: float, gear: float, herb: float) -> void:
	for i in KEYS.size():
		ProjectSettings.set_setting("loot/"+KEYS[i],[material,regional,gear,herb][i])

func _pack(id: String, size := 1) -> Array:
	var pack := []
	for i in size: pack.append({"species":id,"hp":0,"fled":false,"sealed":false})
	return pack

func _sample(size: int) -> void:
	var p := Data.new()
	p.area = "gion"
	rng.seed = 405
	var pack := _pack("wood_rat",size)
	var empty := 0
	var materials := 0
	var accessories := 0
	var regional := 0
	for i in SAMPLE:
		var drops := Loot.award(p,pack,rng)
		var local := Loot.regional(p,pack,rng)
		if drops.is_empty() and local.is_empty(): empty += 1
		regional += local.size()
		for drop in drops:
			if drop.id == "Apple": materials += drop.count
			else: accessories += drop.count
	# Wood Rat has the highest equipment rate. The chance of no item is
	# (1-.20) * (1-.15*.25) * (1-.05) = .7315 even in an eight-rat pack.
	check(absf(float(empty)/SAMPLE - .7315) < .03,"Most packs yield no items")
	check(absf(float(materials)/SAMPLE - .20) < .025,"One material roll per pack")
	check(absf(float(accessories)/SAMPLE - .0375) < .012,"Apply the species percentage and multiplier once")
	check(absf(float(regional)/SAMPLE - .05) < .015,"One regional roll per pack")
	print("Wood Rats x%d over %d wins, %d empty, %d materials, %d accessories, %d regional" % [size,SAMPLE,empty,materials,accessories,regional])

func _guarantees() -> void:
	var p := Data.new()
	p.area = "gion"
	var spiders := _pack("water_spider",8)
	var state := rng.state
	check(Loot.award(p,spiders,rng).is_empty() and Loot.regional(p,spiders,rng).is_empty(),"Optional drops can be disabled")
	check(not Loot.herb_roll(rng,99,null) and state == rng.state,"Disabled categories use no rolls")
	p.contracts.nets = 0
	var drops := Loot.award(p,spiders,rng)
	check(drops.size() == 1 and drops[0].id == "Silk Cocoon" and drops[0].count == 2,"Aggregate only missing delivery pieces")
	check(Loot.award(p,spiders,rng).is_empty(),"The quest does not guarantee surplus items")
	p._take_stack("Silk Cocoon")
	spiders[0].fled = true
	spiders[1].sealed = true
	check(Loot.award(p,spiders.slice(0,2),rng).is_empty(),"Only actual defeats count toward a delivery")
	check(Loot.award(p,spiders,rng)[0].count == 1,"Replace a spent delivery piece")
	p.contracts.nets = Data.Quests.CLAIMED
	p._take_stack("Silk Cocoon")
	check(Loot.award(p,spiders,rng).is_empty(),"Finished contracts do not force drops")
	p.contracts.sparks = 0
	check(Loot.award(p,_pack("fire_beetle",3),rng)[0].count == 2,"Sparks supplies the Lantern follow-up")
	p.contracts.sparks = Data.Quests.CLAIMED
	p._take_stack("Coal")
	p.contracts.lantern = 0
	check(Loot.award(p,_pack("fire_beetle",3),rng)[0].count == 1,"An active Lantern delivery covers a shortage")
	p.area = "village"
	p.stories.burger = 1
	check(Loot.award(p,_pack("fire_beetle"),rng)[0].count == 1 and p.bag_count("Meat") == 1,"One eligible defeat supplies one story item")
	check(Loot.grant(p,"moon_charm").kept == 1,"Explicit quest rewards bypass optional rates")
	var fight := Combat.new(Data.new(),"wood_rat")
	fight.rng.seed = 8
	fight.enemy_hp = 1
	check(fight.resolve("attack") and fight.outcome == "Victory" and fight.drops.is_empty(),"A victory without loot still resolves")
	check(fight.player_xp == 260 and fight.coins_awarded == 7,"Disabled items preserve XP and cash")

func _eligible() -> void:
	var p := Data.new()
	p.area = "gion"
	var pack := _pack("wood_rat",3)
	pack[0].hp = 1
	pack[1].fled = true
	pack[2].sealed = true
	check(Loot.award(p,pack,rng).is_empty() and Loot.regional(p,pack,rng).is_empty(),"No eligible targets even at maximum rates")
	pack.append_array(_pack("light_bull",5))
	var items := Loot.award(p,pack,rng)
	check(items.size() == 2 and items[0].id == "Cow Skin" and items[1].id == "sun_pendant","Only eligible species enter the two rolls")
	check(items[0].count == 1 and items[1].count == 1 and Loot.regional(p,pack,rng).size() == 1,"One item per optional category at 100%")
	check(Loot.regional(p,_pack("metal_rat"),rng).is_empty(),"Nonlocal species do not award regional supplies")
	p.area = "dungeon"
	check(Loot.regional(p,pack,rng).is_empty(),"Dungeon battles have no regional supplies")

func _herbs() -> void:
	var trader := Data.new()
	trader.level = 15
	trader.job = "Journeyman"
	trader.specialization = "Trader"
	check(not Loot.herb_roll(rng,7,null) and Loot.herb_roll(rng,8,null),"Luck threshold gates the optional herb")
	check(Loot.herb_roll(rng,1,trader),"A collector with Looting can earn a herb at low luck")
	_rates(1,0,0,0)
	check(not Loot.herb_roll(rng,999,trader),"Zero disables herbs for collectors as well")
	_herb_victory(["Apple"],"High luck cannot force herbs with a zero rate")
	_rates(0,0,0,1)
	_herb_victory([],"Even guaranteed herbs require a primary item")
	_rates(1,0,0,1)
	_herb_victory(["Apple","Apple"],"High luck adds one herb when both rolls succeed")

func _herb_victory(expected: Array, label: String) -> void:
	var p := Data.new()
	p.race = "Dwarf"
	p.rest()
	var herbs := p.herbs
	var fight := Combat.new(p,"wood_rat")
	fight.rng.seed = 8
	fight.enemy_hp = 1
	var won := fight.resolve("attack") and fight.outcome == "Victory"
	var ids := fight.drops.map(func(drop): return drop.id)
	check(won and ids == expected and p.herbs == herbs + expected.count("Apple"),label)
