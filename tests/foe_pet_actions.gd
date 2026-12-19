extends SceneTree
## godot --headless --script res://tests/foe_pet_actions.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const A = preload("res://scripts/foe_pet_actions.gd")
const F = preload("res://scripts/foe_formulas.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(label)

func _initialize() -> void:
	var previous := Data.save_root
	var folder := OS.get_temp_dir().path_join("vale-pet-actions-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(folder) != OK:
		quit(1)
		return
	Data.save_root = folder
	_teaching()
	_field()
	_catalog()
	_melee()
	_effects()
	_magic()
	_costs()
	_sacrifice()
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	Data.save_root = previous
	print("Pet actions: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func traveler(species: String, testing := false, level := 80) -> Data:
	var p := Data.new(testing)
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.level = 80
	p.recruit(species,"Captured",level)
	p.rest()
	return p

func arena(p: Data, count := 1, party := []) -> Combat:
	var c := Combat.new(p,"wood_rat",count,party)
	for e in c.enemies:
		e.hp = 10000000
		e.maximum = e.hp
		c.grant(e.key,"stun",100)
	c.rng.seed = 0
	return c

func _teaching() -> void:
	var p := traveler("light_bull")
	var id := p.pet
	var pet: Dictionary = p.pet_progress[id]
	check(A.slots("light_bull") == 2 and A.slots("fire_beetle") == 3 and A.slots("earth_slime") == 4,"Species have distinct limits")
	check(A.teach(p,id,1023,"Ravel") != "" and A.teach(p,id,1151,"Encron") != "" and pet.skills.is_empty(),"Cannot skip ranks or cross species")
	check(A.teach(p,id,1021,"Ravel") == "" and A.teach(p,id,1121,"Puzka") == "","Learn a basic and a passive")
	check(A.teach(p,id,1031,"Lans") != "" and A.teach(p,id,1022,"Ravel") == "","Full books permit upgrades only")
	check(pet.skills == [1022,1121] and A.valid(pet),"Upgrading replaces the earlier action")
	check(A.teach(p,id,1021,"Ravel") != "" and A.teach(p,id,1022,"Ravel") != "","No downgrade or duplicate")
	var path := p.file_path()
	check(not p.learn_pet_skill(id,1023) and not p.begin_pet_lesson("Ravel"),"Cannot learn from the ordinary field")
	p.area = "gion_13"
	p.spot = Data.Areas.new(p.area).points.gion_13.landing
	check(not p.learn_pet_skill(id,1023) and p.begin_pet_lesson("Ravel"),"Being near the teacher still requires talking")
	var counter := p.spot
	p.spot = Data.Areas.Rooms.SPAWN
	check(not p.learn_pet_skill(id,1023) and not p.erase_pet_skill(id,1022),"Leaving the counter blocks teaching and erasure")
	p.spot = counter
	check(p.learn_pet_skill(id,1023) and FileAccess.file_exists(path),"Persist max-rank upgrade")
	var loaded := Data.new()
	check(loaded.load_profile(0) and loaded.pet_progress[id].skills == [1023,1121],"Pet skills survive save/load")
	check(not loaded.erase_pet_skill(id,1023),"A save does not reopen the NPC conversation")
	for bad in [[1021,1022],[1121,1121],[1022,1121,1111],[1231],[1024],["1021"],[1021.0],null]:
		var altered := pet.duplicate(true)
		altered.skills = bad
		check(not A.valid(altered),"Reject invalid learned skill set %s"%[bad])
	p = traveler("metal_slug",false,74)
	check(A.teach(p,p.pet,1151,"Encron") == "" and A.teach(p,p.pet,1152,"Encron") == "","Learn the first two Metal ranks")
	check(1153 in A.offered(p,p.pet) and A.teach(p,p.pet,1153,"Encron") != "","Golden Needle Shoot is visible before level 75")
	p.pet_progress[p.pet].level = 75
	check(A.teach(p,p.pet,1153,"Encron") == "","Golden Needle Shoot level 75")

func _field() -> void:
	var p := traveler("metal_slug")
	var id := p.pet
	var pet: Dictionary = p.pet_progress[id]
	pet.skills = [1031,1091]
	pet.max_hp = 100
	pet.hp = 48
	p.mp = 24
	check(A.field(p,id,1031) != "" and p.mp == 24 and pet.hp == 48,"Short on owner mana")
	p.mp = 100
	check(A.field(p,id,1031) == "" and p.mp == 75 and pet.hp == 100,"Heal jumps to full when half leaves a gap of two")
	check(A.field(p,id,1031) != "" and p.mp == 75,"No cost at full HP")
	pet.hp = 49
	check(A.field(p,id,1031) == "" and pet.hp == 99,"One point gap stays unfilled")
	check(A.teach(p,id,1032,"Lans") == "" and A.field(p,id,1032) == "" and pet.hp == 100 and p.mp == 20,"Full Heal")
	p.hp = 1
	pet.bond = 65
	check(A.field(p,id,1091) == "" and p.hp == 66 and pet.hp == 1 and p.mp == 20,"Field transfer")
	p = traveler("fire_beetle")
	id = p.pet
	pet = p.pet_progress[id]
	pet.skills = [1071]
	var luck: int = p.stats()[4]
	var intel: int = pet.attributes[2]
	var start := int(Time.get_unix_time_from_system())
	p.mp = 35
	check(A.field(p,id,1071) == "" and p.mp == 25 and p.stats()[4] == luck + 10 + int(intel/3.0),"Goodwill bonus")
	check(p.goodwill.until - (10 + intel) * 500 in [start,start+1],"Goodwill duration")
	p = traveler("light_bull")
	id = p.pet
	pet = p.pet_progress[id]
	pet.skills = [1111]
	p.mp = 25
	check(A.field(p,id,1111) != "","Cart Pulling requires a cart")
	pet.accessory = "Fairy Alpha"
	check(A.field(p,id,1111) == "" and p.cart_pet == id and p.mp == 25,"Start pulling with exactly 25 MP")
	check(A.field(p,id,1111) == "" and p.cart_pet == "" and p.mp == 25,"Stop pulling without spending MP")

func _catalog() -> void:
	var battle := {}
	var field := {}
	var passive := {}
	for species in Data.PETS:
		var p := traveler(species)
		var id := p.pet
		var record: Dictionary = p.pet_progress[id]
		record.bond = 90
		for skill in A.offered(p,id):
			var move := A.row(skill)
			record.skills.clear()
			var first: int = skill - skill % 10 + 1
			for rank in range(first,skill + 1):
				check(A.teach(p,id,rank,A.Trainers.teacher(rank)) == "","Learn %d for %s" % [rank,species])
			check(A.valid(record) and record.skills == [skill],"One chain slot for %d"%skill)
			if move.field: field[skill] = true
			if move.kind == "passive": passive[skill] = true
			if not move.battle or skill in battle: continue
			var c := arena(p,6)
			var target := 1 if move.target == "enemy" else (-2 if move.target in ["ally","friendly"] else -1)
			if skill == 1091: p.hp = 1
			var mp := p.mp
			var command := "pet:%d"%skill
			check(c.pet_choices(id,move.kind) == [command],"Exposed battle order for %d"%skill)
			check(c.resolve("guard",command,0,target),"Valid paid pet order for %d"%skill)
			check(p.mp == mp - move.cost,"Exact owner MP for %d"%skill)
			var acts := c.events.filter(func(event): return event.actor == "pet")
			check(not acts.is_empty() and acts[0].effect != "miss","Seeded cast has an impact for %d"%skill)
			if skill == 1021: check(acts[0].element == Data.PETS[species].element,"Boost uses the casting pet's element for its visual")
			if target == 1: check(acts[0].target == "foe1","Primary target for %d"%skill)
			if skill in [1153,1211,1212,1231]: check(acts.size() == 3,"Three foes in selected row")
			if skill == 1232: check(acts.size() == 6,"Meteor Shower targets every foe")
			if skill == 1091: check(p.pet == "" and record.hp == 1 and p.hp > 1,"Transfer withdraws this pet")
			battle[skill] = true
			p.pet = id
			p.rest()
			record.bond = 90
			record.hp = record.max_hp
	check(battle.size() == 37 and field.size() == 5 and passive.keys() == [1121],"All live actions, dual-use Transfer HP, Sacrifice")
	# These five moves can still be used by converted pets but cannot be
	# learned from scratch by any of the current species.
	for skill in [1181,1182,1191,1192,1301]:
		var p := traveler("fire_beetle" if skill == 1301 else "water_spider")
		var pet: Dictionary = p.pet_progress[p.pet]
		check(not battle.has(skill) and A.teach(p,p.pet,skill,A.Trainers.teacher(skill)) != "","No new lesson for %d" % skill)
		pet.skills = [skill]
		check(not A.valid(pet) and A.valid(pet,true),"Only migrated companions retain %d" % skill)
		pet.inherited_lessons = true
		var c := arena(p)
		var mana := p.mp
		var target := -2 if skill == 1301 else 0
		check(A.valid(pet) and c.resolve("guard","pet:%d" % skill,0,target) and p.mp == mana - A.row(skill).cost,"Cast inherited action %d" % skill)

func _melee() -> void:
	var p := traveler("fire_beetle")
	var id := p.pet
	var record: Dictionary = p.pet_progress[id]
	record.attributes = [50,50,100,5,50,5]
	var c := arena(p)
	var e := c.enemies[0]
	e.attributes = [3,4,5,6,3,2]
	var sheet := p.pet_stats(id)
	check(sheet.damage == 280 and sheet.hit == 400 and sheet.dodge == 260,"Pet ratings and complete groups of 50")
	check(is_equal_approx(A.hit_chance(c,"pet",7,0),0.8),"Pet accuracy uses coefficient 1.6")
	c.grant("pet","counter",4,2000)
	for level in [50,51,100,101]:
		e.level = level
		c.rng.seed = 62
		var roll := c.rng.randi_range(1000,2000)
		c.rng.seed = 62
		# 285 * 1.2 Fire vs Wood -> 342 -> row 410 -> resistance 246.
		var expected := int((410 if level <= 50 else 246) - 26 * (roll * 0.0001))
		check(A.physical_damage(c,"pet","Fire",0,285) == expected,"Pet defense and resistance at %d"%level)
	c.rng.seed = 0
	var rolls := RandomNumberGenerator.new()
	rolls.seed = 0
	rolls.randf()
	var hit := int(246 - 26 * (rolls.randi_range(1000,2000) * 0.0001))
	A.basic(c,p,"pet",0)
	check(e.maximum-e.hp == hit and c.events[0].element_multiplier == 1.2,"Real basic attack and matching element")
	check(c.rng.state == rolls.state,"High Luck does not add a crit roll")
	var follow := int(246 - 26 * (rolls.randi_range(1000,2000) * 0.0001))
	var before_combo: int = e.hp
	c.rng.seed = 0
	A.cast(c,id,1041,0)
	check(before_combo-e.hp == int(hit*0.85) + int(follow*0.85) and c.rng.state == rolls.state,
		"Combo splits 1.7× basic damage across two defense rolls after a successful opener")
	c.grant("foe0","mirage",2)
	c.grant("pet","sure_hit",2)
	A.basic(c,p,"pet",0)
	check(c.events.back().effect == "miss","Mirage blocks pet basic even with Sure Hit")
	c.rng.seed = 0
	A.cast(c,id,1041,0)
	check(c.events[-2].effect == "miss" and c.events[-1].effect != "miss","Combo rolls anew after a failed opener")
	c.statuses.clear()
	c.rng.seed = 0
	c.set_pet_hp(p,id,1)
	var hp: int = e.hp
	A.cast(c,id,1102,0)
	check(c.pet_hp(p) == 1 + int((hp - e.hp) * 0.8) and c.status("foe0","infested") == 1,"Infest applies immediate drain")
	hp = c.pet_hp(p)
	c.hurt("hero",0,60,"Follow-up")
	check(c.pet_hp(p) == hp + 20,"Infest restores one third of subsequent damage")

func _effects() -> void:
	var p := traveler("fire_beetle")
	var id := p.pet
	var c := arena(p)
	var stats := [20,1,250,1,120,1]
	check(is_equal_approx(A.multiplier(1023,stats,300),2.65),"Berserk uses STR")
	check(is_equal_approx(A.multiplier(1301,stats,300),2.275),"Dance uses INT and LUK")
	check(A.multiplier(1141,stats,800) == 2.0,"Lower caster INT attenuates strong effects to a floor of two")
	check(is_equal_approx(A.multiplier(1201,stats,1000),2.0),"Liquefy uses a separate curve")
	F.grant_factor(c,"hero","weakened",2,2)
	A.cast(c,id,1021,-2)
	check(not c.status("hero","weakened") and not c.status("hero","attack"),"Opposing buffs cancel the penalty first")
	A.cast(c,id,1021,-2)
	check(c.statuses.hero.attack.turns == 4,"Boost lasts four turns")
	for skill in [1061,1062,1063]:
		c.rng.seed = 0
		A.cast(c,id,skill,-1)
		check(c.status("pet","hidden") == 1,"Concealment %d"%skill)
		A.basic(c,p,"pet",0)
		check(bool(c.status("pet","hidden")) == (skill != 1061),"Basic reveal rule %d"%skill)
		A.cast(c,id,1041,0)
		check(bool(c.status("pet","hidden")) == (skill == 1063),"Skill reveal rule %d"%skill)
	var ally := traveler("wood_rat")
	c = arena(p,1,[ally])
	c.set_pet_hp(ally,ally.pet,1)
	A.cast(c,id,1222,-6)
	var gain := int(70 + 2.3 * p.pet_stats(id).attributes[2])
	c._tick_effects()
	check(c.pet_hp(ally) == 1 + gain and not c.status("pet","regen"),"Companion regeneration targets the selected ally's pet")
	c = arena(p)
	A.cast(c,id,1272,0)
	var poison := int(60 + 1.4 * p.pet_stats(id).attributes[2])
	var hp := c.enemy_hp
	c._tick_effects()
	c._tick_effects()
	check(hp - c.enemy_hp == 3 * poison,"Lethal Poison ramps each tick")
	c.enemy_hp = 3
	c._tick_effects()
	check(c.enemy_hp == 1,"Pet poison is nonlethal")

func _magic() -> void:
	var p := traveler("fire_beetle")
	var c := arena(p,2)
	var e := c.enemies[0]
	e.species = "wood_rat"
	e.attributes = [1,1,50,1,40,1]
	c.enemies[1].attributes = e.attributes.duplicate()
	c.enemies[1].species = "metal_slug"
	check(A.spell_stat([90,1,10]) == 70 and A.spell_stat([10,1,90]) == 90,"Direct spells blend STR only when higher than INT")
	check(A.spell_hit(1151,100,e) == 0.85 and A.spell_hit(1211,1,e) == 0.5,"Single ceiling and area floor")
	check(A.spell_hit(1151,1,e) == 0.05 and A.spell_hit(1211,100,e) == 0.95,"General spell bounds")
	check(is_equal_approx(A.effect_hit(40,e),10.0 / 19.0),"Pet effect accuracy has no owner skill bonus")
	F.grant_factor(c,"pet","spell_power",2,1.3)
	F.grant_factor(c,"foe1","magic_defense",2,1.2)
	# 440 -> Wood affinity 528 -> 686 -> 621 after resistance -> 517.
	check(A.spell_damage(c,1211,100,1,0,100) == 517,"Area spell uses primary element and recipient defense")
	check(A.spell_damage(c,1211,100,1,1,100) > 517,"Metal target changes Fire matchup")
	c.statuses.clear()
	check(A.spell_damage(c,1153,100,1,1,100) == A.spell_damage(c,1153,100,1,0,100),"Golden Needle Shoot uses each recipient's element")
	check(A.spell_damage(c,1151,1000000,0,0,105) <= 3000000,"Base damage capped before element")
	p.pet_progress[p.pet].attributes = [90,50,10,1,5,1]
	var rolls := RandomNumberGenerator.new()
	rolls.seed = 0
	rolls.randf()
	var expected := A.spell_damage(c,1212,70,0,0,rolls.randi_range(90,105))
	c.rng.seed = 0
	A.cast(c,p.pet,1212,0)
	check(e.maximum-e.hp == expected,"Fireball uses the pet's blended spell stat")

func _costs() -> void:
	var p := traveler("wood_rat")
	var pet: Dictionary = p.pet_progress[p.pet]
	pet.skills = [1131,1091,1161]
	var c := arena(p)
	check(not c.resolve("guard","pet:1091",0,-2),"Block transfers to a healthy traveler")
	p.hp -= 1
	check(not c.resolve("herb","pet:1091",0,-2) and p.hp == p.max_hp()-1,"Retired action cannot queue a transfer")
	p.hp = p.max_hp()
	check(not c.resolve("guard","pet:1131"),"Desperate Strike requires 80 Bond")
	pet.bond = 80
	p.mp = 9
	check(not c.resolve("guard","pet:1131") and p.mp == 9,"Unaffordable pet order is atomic")
	p.mp = 10
	var hp: int = pet.hp
	check(c.resolve("guard","pet:1131") and p.mp == 0 and c.enemy_max - c.enemy_hp == hp,"Desperate Strike deals current HP")
	check(pet.hp == 1 and pet.bond == 70 and pet.recent.begins_with("Desperate Strike"),"Desperate Strike consumes HP and Bond")
	p.rest()
	c.grant("pet","silenced",1)
	check(not c.resolve("guard","pet:1161"),"Silence blocks magic orders")
	p.recruit("metal_slug","Captured",10)
	var other: String = p.roster.back()
	p.pet_progress[other].skills = [1151]
	c = arena(p)
	p.mp = 24
	check(not c.resolve("call:"+other,"pet:1151") and p.pet != other and p.mp == 24,"Call plus cast must both be affordable")
	p.mp = 25
	check(c.resolve("call:"+other,"pet:1151") and p.pet == other and p.mp == 0,"Validate the selected companion before the swap")
	p = traveler("wood_rat",true)
	c = arena(p)
	p.mp = 0
	check(c.resolve("guard","pet:1131") and p.mp == 0 and p.pet_progress[p.pet].bond == 30,"Free preview preserves owner MP and pet Bond")

func _sacrifice() -> void:
	var p := traveler("light_bull")
	var id := p.pet
	var pet: Dictionary = p.pet_progress[id]
	pet.skills = [1121]
	var c := arena(p)
	p.hp = 0
	check(not A.sacrifice(c,p,"hero"),"Sacrifice needs 50 Bond")
	pet.bond = 100
	var hp: int = pet.hp
	check(A.sacrifice(c,p,"hero") and p.hp == mini(p.max_hp(),406),"Sacrifice restores 1 + 5 times the next level")
	check(p.pet == "" and id in c.withdrawn and pet.hp == hp and pet.bond == 96 and pet.recent.begins_with("Sacrifice"),"Sacrifice withdraws the active pet and deducts four Bond")
