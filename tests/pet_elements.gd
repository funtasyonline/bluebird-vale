extends SceneTree
## godot --headless --script res://tests/pet_elements.gd
## Check the damage applied and the element reported to the battle stage.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func _owner(species: String, level := 1, testing := false) -> Data:
	var p := Data.new(testing)
	p.life.front=true
	p.level = level
	p.legacy = true
	p.equipment = {"weapon":"weapon","chest":"armour"}
	p.recruit(species)
	p.pet_progress[p.pet].bond = 80
	p.set_pet_role(p.pet,"arms",false)
	return p

func _fight(p: Data, species: String, party := []) -> Combat:
	p.rest()
	for ally in party: ally.rest()
	var c := Combat.new(p,species,1,party)
	c.rng.seed = 42
	c.enemies[0].maximum = 1000000
	c.enemy_hp = c.enemy_max
	# No dodge or random defense subtraction in the worked examples.
	for actor in ["hero","ally0"]:
		c.grant(actor,"sure_hit",3)
		c.grant(actor,"counter",3)
	return c

func _attacks() -> void:
	# The Arms pet has already augmented the traveler's rating. The matchup
	# applies exactly once and adds no further flat support bonus.
	var pairs := {"metal_slug":1.5,"water_spider":0.5,"wood_rat":1.2,"earth_slime":0.8,"fire_beetle":1.0}
	for level in [1,10]:
		var p := _owner("fire_beetle" if level == 1 else "fire_beetle",level)
		for id in pairs:
			var c := _fight(p,id)
			var expected := int(c.basic_power(p) * pairs[id])
			if level >= 10: expected = int(expected * 1.2)
			check(c.resolve("attack") and c.enemy_max - c.enemy_hp == expected,"One Fire multiplier vs " + id)
			var e := c.events[0]
			check(e.element == "Fire" and e.defense_element == Data.PETS[id].element and e.element_multiplier == pairs[id],"Report " + id)
		p.job = "Journeyman"
		var c := _fight(p,"metal_slug")
		var feint := 7 + int(p.stats()[1]/4.0) + p.level
		check(c.resolve("skill") and c.enemy_max - c.enemy_hp == int(feint * 1.5) and c.events[0].element == "Fire","Feint at level %d" % level)
		p.equipment.erase("weapon")
		c = _fight(p,"metal_slug")
		check(c.resolve("attack") and c.events[0].element == "" and c.active_support(p,"arms") == "","Pause on unequip")
		p.equipment.weapon = "weapon"
		check(c.physical_element(p) == "Fire","Resume after re-equipping")

func _skills() -> void:
	var p := _owner("water_spider",10,true)
	var c := _fight(p,"fire_beetle")
	var impact := int(2.5 * (Combat.Physical.rating(p) + 5))
	check(c.resolve("cast:impact") and c.enemy_max - c.enemy_hp == int(int(impact * 1.5) * 1.2),"Apply Water once before the front row multiplier")
	check(c.events[0].element == "Water" and c.events[0].text.contains("Water vs Fire"),"Report the actual strike")
	c = _fight(p,"fire_beetle")
	check(c.resolve("cast:double_combo") and c.events[0].element == "Water" and c.events[1].element == "Water","Both combo hits inherit Arms")
	for id in ["draco","air_sword","haymaker"]:
		c = _fight(p,"fire_beetle")
		check(c.resolve("cast:" + id) and c.events[0].element == "" and c.events[0].element_multiplier == 1.0,"Non-element exception for " + id)
	var ally := _owner("wood_rat")
	c = _fight(p,"earth_slime",[ally])
	check(c.resolve("guard") and c.events[1].actor == "ally0" and c.events[1].element == "Wood"
		and c.enemy_max - c.enemy_hp == int(c.basic_power(ally) * 1.5),"Ally uses its own Arms pet")
	p.recruit("fire_beetle")
	p.set_pet_role(p.first_pet("fire_beetle"),"combat",false)
	ally.recruit("metal_slug")
	ally.set_pet_role(ally.first_pet("metal_slug"),"combat",false)
	c = _fight(p,"earth_slime",[ally])
	check(c.resolve("cast:unleash","guard") and c.events[1].element == "Fire" and c.events[2].element == "Metal","Unleash uses the attacking combat pets")

func _spells() -> void:
	var p := _owner("water_spider",10,true)
	p.job = "Diviner"
	var c := _fight(p,"metal_slug")
	check(c.resolve("skill") and c.events[0].element == "Fire","Fire Bolt keeps Fire")
	c = _fight(p,"metal_slug")
	check(c.resolve("cast:fireball") and c.events[0].element == "Fire" and c.enemy_hp < c.enemy_max,"Spell keeps its own element")
	var hp := c.enemy_hp
	p.set_pet_role(p.first_pet("water_spider"),"rest",false)
	c = _fight(p,"metal_slug")
	check(c.resolve("cast:fireball") and hp == c.enemy_hp,"Removing Arms does not affect spell damage")
	p.job = "Journeyman"
	p.set_pet_role(p.first_pet("water_spider"),"arms",false)
	p.recruit("earth_slime")
	p.pet_progress[p.roster.back()].bond = 60
	p.set_pet_role(p.first_pet("earth_slime"),"magic",false)
	c = _fight(p,"metal_slug")
	check(c.resolve("magic") and c.events[0].element == "Earth","Borrowed spells take Magic, independent of Arms")
	c = _fight(Data.new(),"metal_slug",[p])
	c.grant("ally0","spell_power",2,10)
	check(c.resolve("guard") and c.events[1].element == "Wood","Force of Nature retains its own spell element")

func _armor() -> void:
	var p := _owner("water_spider")
	p.set_pet_role(p.first_pet("water_spider"),"armor",false)
	var c := _fight(p,"fire_beetle")
	var foe := c.enemies[0]
	foe.damage = 95 # 100 power before Water resistance and the front row modifier.
	for enabled in [true,false]:
		if not enabled: p.equipment.erase("chest")
		c.rng.seed = 42
		var roll := c.rng.randi_range(1000,2000) * 0.0001
		c.rng.seed = 42
		var expected := int((60 if enabled else 120) - (5 + 2 * p.stats()[5]) * roll)
		check(Combat.EnemyCombat.incoming(c,foe,p,"hero",false) == expected,"Use Water defense only with chest armor")
	p.equipment.chest = "armour"
	c = _fight(Data.new(),"fire_beetle",[p])
	c.round_no = 2
	c.grant("hero","hidden",1)
	c.enemies[0].hit = 10000
	check(c.resolve("timeout") and c.events[-1].target == "ally0" and c.events[-1].defense_element == "Water"
		and c.events[-1].element_multiplier == 0.5,"Incoming attacks check the actual recipient's armor")
	c = _fight(p,"fire_beetle")
	var magic := Combat.EnemyCombat.incoming(c,c.enemies[0],p,"hero",true)
	p.set_pet_role(p.first_pet("water_spider"),"rest",false)
	check(magic == Combat.EnemyCombat.incoming(c,c.enemies[0],p,"hero",true),"Armor's elemental resistance is melee only")

func _initialize() -> void:
	_attacks()
	_skills()
	_spells()
	_armor()
	print("Pet elements: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
