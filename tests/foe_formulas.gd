extends SceneTree
## godot --headless --script res://tests/foe_formulas.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const F = preload("res://scripts/foe_formulas.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const Incoming = preload("res://scripts/enemy_combat.gd")
const Spells = preload("res://scripts/foe_spells.gd")
const Effects = preload("res://scripts/foe_effects.gd")
var checks := 0
var failures := 0

func _check(value: bool, description: String) -> void:
	checks += 1
	if value: return
	failures += 1
	push_error("FAIL: " + description)

func _player(job: String, path: String, level: int) -> Data:
	var p := Data.new()
	p.life.front=true
	p.job = job
	p.specialization = path
	p.level = level
	p.advanced = level >= 60
	p.legacy = true
	p.rest()
	return p

func _ratings() -> void:
	for pair in [["Fire","Metal"],["Metal","Wood"],["Wood","Earth"],["Earth","Water"],["Water","Fire"]]:
		_check(F.element(pair[0],pair[1]) == 1.5,"Primary advantage " + pair[0])
		_check(F.element(pair[1],pair[0]) == 0.5,"Primary resistance " + pair[1])
	_check(F.element("Light","Dark") == 1.5 and F.element("Dark","Light") == 1.5,"Light and Dark")
	_check(F.element("Wood","Water") == 1.2 and F.element("Water","Wood") == 0.8,"Secondary cycle")
	_check(F.element("Earth","Earth") == 1.0 and F.element("","Wood") == 1.0,"Neutral matchups")
	var p := _player("Diviner","Mage",24)
	p.growth[2] += 100 - p.stats()[2]
	var e := {"attributes":[10,8,35,15,40,20],"hp":10}
	_check(F.magic_hit(p,e) == 0.95,"Ordinary spell hit cap")
	_check(is_equal_approx(F.effect_hit(p,e),21.2 / 28.1),"School and INT against target INT and LUK")
	_check(is_equal_approx(F.resistance(100,e),41.0 / 540.0),"Raw resistance before handler cap")
	_check(is_equal_approx(F.physical_hit(50,50),0.69),"Melee accuracy")
	_check(is_equal_approx(F.physical_hit(0.5,2),0.276),"Sub-unit accuracy survives blinding")
	_check(is_equal_approx(F.physical_hit(1,0.5),0.92),"Sub-unit evasion survives exposure")
	_check(F.physical_hit(1,1000) == 0.05 and F.physical_hit(1000,1) == 0.95,"Melee hit limits")
	_check(F.pet_multiplier(100,false) == 1.25 and F.pet_multiplier(100,true) == 1.265625,"Matching magic pet")
	_check(F.wand_bonus(p,200) == 1,"Empty weapon slot")
	p.equipment.weapon = "willow_staff"
	_check(F.wand_bonus(p,200) == 10,"Neutral equip-level weapon")
	_check(F.tunneling(p,[e]) == 0.95,"Tunneling normal cap")
	p.growth[1] += 200 - p.stats()[1]
	_check(F.tunneling(p,[e]) == 1.0,"200 DEX guarantees escape")
	var novice := _player("Diviner","Mage",10)
	novice.race = "Dwarf"
	novice.feminine = false
	novice.random_growth.fill(0)
	novice.mastery_seed = 1
	var bull := {"species":"light_bull","level":1}
	_check(is_equal_approx(F.effect_hit(novice,bull),0.65 / 0.84),"INT 3 and rank 1 against a level-one cow")

func _resources() -> void:
	var p := _player("Diviner","Mage",30)
	for balance in [14,15,29,30,50]:
		p.rest()
		p.mp = balance
		var fight := Combat.new(p,"fire_beetle")
		fight.rng.seed = 13
		var cast := fight.resolve("cast:whirlpool")
		var price := 0 if balance < 15 else (15 if balance < 30 else 30)
		_check(cast == (balance >= 15) and p.mp == balance - price,"Mage Whirlpool at %d MP" % balance)
	p.specialization = "Priest"
	p.rest()
	p.mp = 50
	var priest := Combat.new(p,"fire_beetle")
	priest.rng.seed = 13
	_check(priest.resolve("cast:priest_whirlpool") and p.mp == 35,"Priest Whirlpool pays once")
	var recovery := Skills.get_skill("recovery")
	_check(Skills.mana(p,recovery) == 10 and Skills.mana(p,recovery,true) == 20,"Field and battle Recovery differ")
	p = _player("Journeyman","Martial Artist",65)
	for pair in [["acceleration",10],["breaking_fist",20],["fist_bust",50]]:
		p.rest()
		var fight := Combat.new(p,"fire_beetle")
		fight.rng.seed = 13
		var action: String = "cast:" + pair[0]
		var price: int = pair[1]
		p.mp = price - 1
		_check(not fight.resolve(action) and p.mp == price-1 and fight.events.is_empty(),"No partial charge for " + action)
		p.mp = price
		_check(fight.resolve(action) and p.mp == 0,"Full cost for " + action)
	var impact := Skills.get_skill("god_of_beast_impact")
	for amount in [1,100,250,251,310]:
		p.hp = amount
		_check(Skills.health(p,impact) == mini(250,amount-1),"Impact HP floor at %d HP" % amount)
	_check(F.prayer_tick(90,88) == 26 and F.prayer_tick(90,100) == 30,"Prayer endpoints truncate per tick")
	_check(F.prayer_tick(90,88,2) == 28,"Prayer gear bonus after truncation")
	_check(F.bargain(20,45,true) == 17 and F.bargain(20,45,false) == 13,"Trader rank 45")
	_check(F.picking_rate(50,10) == 85 and F.picking_rate(200,10) == 35,"Picking step count and cap")
	_check(F.looting_chance(0.5,20,50) == 0.5 and F.looting_chance(0.5,500,200) == 1.0,"Looting floor and cap")

func _effects() -> void:
	var p := _player("Journeyman","Beastmaster",30)
	p.growth[3] += 20 - p.stats()[3]
	var c := Combat.new(p,"fire_beetle")
	var e := c.enemies[0]
	e.attributes = [8,10,10,20,6,5]
	e.maximum = 100
	e.hp = 25
	_check(is_equal_approx(c.capture_chance(0),0.45),"Beast Lore and minimum CHA contribution")
	c.grant("foe0","snared",3,90)
	_check(is_equal_approx(c.capture_chance(0),0.7125),"Entrap uses one tenth target CHA")
	c.grant("foe0","tamed",3)
	_check(is_equal_approx(c.capture_chance(0),0.95),"An explicit Tamed flag adds a quarter before multiplication")
	var other := _player("Soldier","Axeman",30)
	other.growth[3] += 20 - other.stats()[3]
	_check(is_equal_approx(F.capture(other,e,false,true),0.00375),"An ordinary seal uses 0.005 without any Beast Lore or Tamed contribution")
	e.hp = 100
	_check(is_equal_approx(F.capture(other,e,false,false),0.0025),"Equal CHA gives an ordinary traveler a 0.25% roll")
	_check(is_equal_approx(F.capture(other,e,true,false),0.005),"Entrap cannot raise ordinary full-health captures above 0.5%")
	e.attributes[3] = 9
	e.hp = 25
	_check(is_equal_approx(F.capture(other,e,true,false),0.0075),"Zero CHA after Entrap still respects the ordinary ceiling")
	_check(is_equal_approx(F.capture(p,e,true,false),0.7125),"A specialist keeps the full Entrap benefit at zero target CHA")
	other.growth[3] += 200
	e.hp = 1
	_check(is_equal_approx(F.capture(other,e,false,false),0.0099),"Very high charisma stays below 1% even at 1 HP")
	_check(is_equal_approx(F.capture(other,e,true,true),0.0099),"Combining statuses cannot bypass the ordinary limit")
	p = _player("Soldier","Bladesman",70)
	# Compare matching rolls against a resistant foe. Stay above the
	# minimum hit and allow time for three status ticks under retaliation.
	p.growth[0] += 100
	p.growth[5] += 500
	p.rest()
	c = Combat.new(p,"fire_beetle")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	_check(c.resolve("attack") and c.enemy_hp < 99_999,"Ordinary hit above the damage floor")
	var ordinary := 100_000 - c.enemy_hp
	p.rest()
	c = Combat.new(p,"fire_beetle")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	var mana := p.mp
	_check(c.resolve("cast:crit_hit") and p.mp == mana-50 and c.status("hero","crit_hit") == 5000,"Critical Hit grants flat damage")
	var before := c.enemy_hp
	c.rng.seed = 13
	_check(c.resolve("attack") and before - c.enemy_hp == ordinary + 5000,"Critical bonus follows level resistance")
	_check(c.resolve("guard") and c.round_no == 4 and not c.status("hero","crit_hit"),"Critical Hit expires on tick three")
	p = _player("Diviner","Priest",65)
	c = Combat.new(p,"metal_rat")
	c.rng.seed = 13
	c.enemy_hp = 100_000
	var health := p.hp
	c.grant("hero","thorns",4,1234)
	c.resolve("guard")
	_check(c.enemy_hp == 98_766 and p.hp == health,"Flame Shield replaces incoming melee damage")
	c.resolve("guard")
	_check(c.enemy_hp == 98_766 and p.hp < health,"Flame Shield leaves spells alone")

func _wear(p: Data, id: String, rolls: Dictionary) -> void:
	var item := Data.gear_item(id,p.job)
	_check(p.can_equip(id) and Data.Affixes.valid(id,rolls),"Legal rolled fixture "+id)
	p.equipment[item.slot] = id
	p.affixes["@"+id] = rolls

func _equipment() -> void:
	# UserInfo.cs:3585–3735, SkillUtils.cs:961–1266. Training uses the
	# physical copy's rating and weapon type, then adds the -5 base offset.
	var p := _player("Soldier","Axeman",60)
	_wear(p,"Dragon God Axe",{"hit_rate":220,"damage":500,"bonus_str":25,"axe":40,"damage_type":4,"bonus_int":25})
	_check(Physical.weapon_bonus(p)==8745,"500 - 5 + 500 × (60 + 40) × 0.165")
	_check(Physical.hit_rating(p)==5*p.stats()[1]+7+660,"Apply the same training to the 220 hit roll")
	_check(p.skill_rank("axe_skill")==60,"The temporary equipment bonus does not train a school")
	p.specialization = "Bladesman"
	_check(Physical.weapon_bonus(p)==895,"A mismatched class uses only the axe affix at the default 2% coefficient")
	p.specialization = "Axeman"
	p.faith = {"Water":71,"Wood":71,"Fire":65}
	_check(F.attack_element(p)=="Fire" and F.defense_element(p)=="Wood","Weapon overrides tied faith in enum order")
	_wear(p,"Odin Plate Mail",{"armor_class":150,"defense_bonus":800,"defense_attribute":5,"fire_resistance":100,"max_mp":350})
	_check(F.defense_element(p)=="Earth" and Incoming.defense_rating(p)==2*p.stats()[5]+800,"Chest element and rolled armor defense")
	var c := Combat.new(p,"metal_slug")
	_check(Incoming.evasion(c,p,"hero")==maxi(2,2*p.stats()[1]+p.stats()[4]-2)+150,"Armor class adds flat evasion")
	p.recruit("water_spider")
	var id := p.pet
	p.pet_progress[id].bond = 100
	_check(p.set_pet_role(id,"arms",false) and F.attack_element(p)=="Water","Arms takes precedence over weapon and faith")
	_check(p.set_pet_role(id,"armor",false) and F.defense_element(p)=="Water","Armor pet takes precedence over chest")
	p = _player("Journeyman","Martial Artist",70)
	_wear(p,"Mars Fighting Gloves",{"damage":250,"hit_rate":300,"force":15,"fist":20,"fighting_will":15,"damage_type":6})
	_check(Physical.weapon_bonus(p)==2495 and F.attack_element(p)=="Light","Fighting gloves are weapons in the unarmed path")
	_check(Effects.healing(p,"healing_force",true)==555,"Healing Force applies Force from the gloves")
	c = Combat.new(p,"fire_beetle")
	c.Techniques.cast(c,Skills.get_skill("rage"),-1)
	_check(is_equal_approx(F.factor(c,"hero","attack"),18.07),"Rage adds Fighting Will gear after the rank coefficient")
	p = _player("Journeyman","Beastmaster",70)
	_wear(p,"Beast God Whip",{"damage":300,"hit_rate":350,"whip_skill":30,"animal_training":30,"bonus_str":25,"bonus_int":25})
	_check(Physical.weapon_bonus(p)==1495 and Physical.hit_rating(p)==5*p.stats()[1]+7+560,
		"WhipSkill 34 trains damage only. Whip gear contributes to damage and hit")

func _faith_and_resistance() -> void:
	var p := _player("Diviner","Mage",60)
	_wear(p,"Dragon God Wand",{"hit_rate":300,"damage":155,"element_control":30,"light_magic":25,"damage_type":4,"bonus_int":35})
	_wear(p,"Notebook",{"armor_class":3,"defense_bonus":9,"element_control":2})
	p.growth[2] += 100 - p.stats()[2]
	p.faith = {"Fire":100000,"Light":140000}
	var row := Skills.get_skill("fireball")
	var school := F.school(p,row)
	_check(school.gear==32 and school.level==60 and school.faith==100000,"Each cast reads its element and both eligible slots")
	_check(Spells.base_damage(row,school,p.current_class())==307 and F.wand_bonus(p,1000)==200,
		"Fireball uses trained plus equipped rank, faith and the level 200 wand")
	_check(F.school(p,Skills.get_skill("rain_of_grace")).gear==32 and F.school(p,Skills.get_skill("nightmare")).gear==32,
		"Rain of Grace and Nightmare use Element Control equipment")
	_check(Effects.healing(p,"recovery")==339 and Effects.healing(p,"recovery",true)==372,
		"Recovery uses Light gear, then applies faith only to the pet term in combat")
	var c := Combat.new(p,"fire_beetle")
	c.grant("hero","counter",2)
	c.enemies[0].level = 50
	p.faith.Fire = 650000
	_check(Physical.damage(c,p,0,1000)==1320 and Physical.damage(c,p,0,1000,"hero","haymaker")==1320,
		"Ordinary and non-element attacks apply attack faith after the row bonus")
	p = _player("Journeyman","Trader",60)
	p.random_growth.fill(0)
	_wear(p,"Fire Guardian",{"armor_class":100,"defense_bonus":215,"bonus_str":7,"fire_resistance":50})
	c = Combat.new(p,"fire_beetle")
	var e := c.enemies[0]
	e.attributes[2] = 100
	_check(F.armor_resistance(p,"Fire",c.rng)==20.0 and F.armor_resistance(p,"Earth",c.rng)==0,"Only matching resistance applies")
	p.recruit("fire_beetle")
	var id := p.pet
	p.pet_progress[id].bond = 100
	p.pet_progress[id].attributes[2] = 100
	_check(p.set_pet_role(id,"soul",false) and is_equal_approx(F.soul_resistance(p,"Fire"),0.05)
		and is_equal_approx(F.soul_resistance(p,"Water"),0.02),"Soul uses its INT and the incoming element")
	var stats := p.stats()
	var resist: float = (stats[2]+stats[4]*0.15)/(stats[2]+100)/4.0 + 0.05
	_check(resist < 0.12 and Incoming.incoming(c,e,p,"hero",true)==int(206-206*resist)-20,"Soul percentage precedes the flat 20 resistance")
	var spell := Incoming.incoming(c,e,p,"hero",true)
	p.buffs["Bumper Doll"] = int(Time.get_unix_time_from_system()) + 3600
	_check(Incoming.incoming(c,e,p,"hero",true)==spell,"A Bumper Doll never halves spells")
	c.grant(e.key,"counter",2)
	e.level = 10
	e.damage = 96
	_check(Incoming.incoming(c,e,p,"hero",false)==60,"Bumper Doll halves the 121 point front-row hit")

func _initialize() -> void:
	_ratings()
	_resources()
	_effects()
	_equipment()
	_faith_and_resistance()
	print("Shared FOE formulas · %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
