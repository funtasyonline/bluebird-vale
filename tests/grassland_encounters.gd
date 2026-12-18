extends "res://tests/playtest.gd"
## Test the encounter plan independently of its source dictionaries.
const Plan = Areas.Grasslands
const BANDS := {
	"north":[["metal_wolf","earth_lion"],["metal_spider","earth_butterfly"],["metal_rat","earth_hedgehog"]],
	"south":[["fire_crab","mud_eagle"],["fire_bull","earth_poli"]]
}
const LEVELS := {
	"metal_rat":[4,5],"earth_hedgehog":[4,5],"metal_spider":[6,7],"earth_butterfly":[6,7],
	"metal_wolf":[8,9],"earth_lion":[8,9],"fire_bull":[10,11,12],"earth_poli":[11,12],
	"fire_crab":[13,14,15],"mud_eagle":[13,14,15]
}
const MATERIALS := {
	"north":["Apple","Peach","Chicken","Mutton","Meat","Fish"],
	"south":["Peach","Mutton","Sheep Wool","Cow Skin","Meat","Crystal Ore","Old Ginger","Yellow Herb","Shell Herb","Carp","Bronze Ore"]
}
var rolls := RandomNumberGenerator.new()
var clearings := {}

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("wildlife-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	rolls.seed=9247
	var original := {}
	for category in ["card_chance","doll_chance","regional_chance","material_chance","herb_chance"]:
		var key: String = "loot/"+category
		original[key] = ProjectSettings.get_setting(key)
		ProjectSettings.set_setting(key,1.0)
	for region in BANDS:
		_plan(region)
	_captures()
	for key in original: ProjectSettings.set_setting(key,original[key])
	if not shots.is_empty(): await _field()
	finish()

func _plan(region: String) -> void:
	var a := Areas.new(region)
	var p := Data.new()
	p.area=region
	var width: float = a.bounds.x/BANDS[region].size()
	check(not a.wild_at(Plan.HOME[region]),region+" entrance is safe")
	var supplies := {}
	clearings[region]=[]
	for col in BANDS[region].size():
		var pair: Array = BANDS[region][col]
		for x in [width*col,width*(col+1)-.1]:
			for y in [0.,a.bounds.y*.5,a.bounds.y-1.]:
				check(Plan.pool(region,Vector2(x,y))==pair,"Band edge %s at %s, %s"%[region,x,y])
		p.spot=Vector2((col+.5)*width,480)
		while p.spot.y<a.bounds.y and (not a.wild_at(p.spot) or not a.wild_at(p.spot+Vector2(120,0))):
			p.spot.y+=48
		check(p.spot.y<a.bounds.y,"Encounter clearing for "+str(pair))
		clearings[region].append(p.spot)
		var seen := {}
		var pack_sizes := {}
		for i in 120:
			p.level = 1 if i%2 else 170
			var ritual := 5 if i%3==0 else 0
			var battle := Combat.new(p,pair[i%2],0,[],ritual,rolls)
			pack_sizes[battle.enemies.size()]=true
			for foe in battle.enemies:
				if not check(foe.species in pair,"Pack confined to "+str(pair)): continue
				var lv: int = foe.level-ritual
				check(lv in LEVELS[foe.species],"Correct level for "+foe.species)
				seen[foe.species+str(lv)]=true
				foe.hp=0
			var results := Data.Loot.award(p,battle.enemies,rolls)
			results.append_array(Data.Loot.regional(p,battle.enemies,rolls))
			check(results.size()==2,"One roll per category")
			for drop in results:
				check(drop.id in MATERIALS[region] and drop.kept==1,"Usable local drop "+drop.id)
				supplies[drop.id]=true
		check(pack_sizes.size()==2 and pack_sizes.has_all([1,2]),"Only single or paired encounters")
		for id in pair:
			for lv in LEVELS[id]: check(id+str(lv) in seen,"Possible roll %s, level %d"%[id,lv])
	check(supplies.has_all(MATERIALS[region]),region+" full material pool")

func _captures() -> void:
	var p := Data.new()
	p.hero_name="Rowan"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.level=10
	p.job="Journeyman"
	check(p.promote("Beastmaster"),"Train Beastmaster")
	for region in BANDS:
		p.area=region
		for col in BANDS[region].size():
			p.spot=clearings[region][col]
			for id in BANDS[region][col]:
				p.rest()
				p.add_stack("stone")
				var battle := Combat.new(p,id)
				battle.rng.seed=13
				battle.enemy_hp=1
				check(battle.resolve("seal","guard") and battle.outcome=="Sealed","Capture "+id)
				check(battle.drops.is_empty(),"No materials, cards or dolls on capture")
				var key := p.first_pet(id)
				if not check(key!="","Recruited "+id): continue
				var pet: Dictionary = p.pet_progress[key]
				check(pet.location==region and pet.start_level==battle.enemies[0].level,"Preserve area and level")
				check(p.reward_pet(key,Data.PetStats.threshold(pet.level)) and Data.PetStats.valid(pet),"Gain a level with "+id)
				var fight := Combat.new(p,id)
				fight.enemies[0].hp=0
				fight._reward()
				for drop in fight.drops:
					check(drop.id in MATERIALS[region] or drop.id in ["card:"+id,"doll:"+id],"Local drops only")
				for prefix in ["card:","doll:"]:
					check(p.bag_count(prefix+id)==1 and p.file_collectible(prefix+id),"Keep "+prefix+id)
	var loaded := Data.new()
	if check(p.save_profile()==OK and loaded.load_profile(0),"Reload the extended roster"):
		check(loaded.owned_species().size()==10 and LEVELS.has_all(loaded.owned_species()),"Keep all new companions")
		for id in LEVELS: check(id in loaded.album("card") and id in loaded.dolls,"Keep card and doll for "+id)

func _field() -> void:
	seed(93)
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name="Rowan"
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.legacy=true
	p.level=16
	p.job="Soldier"
	p.recruit("dark_sheep")
	p.rest()
	for region in BANDS:
		p.area=region
		p.spot=Plan.HOME[region]
		if not game.world: game.enter_world(p)
		else: game._build_area()
		await _settle()
		for i in 42: await process_frame
		var field=game.world
		for point in field.area.points.values(): check(point.kind!="wild","No roaming foes")
		for col in BANDS[region].size():
			var at: Vector2=clearings[region][col]
			field.relocate(at)
			await _settle()
			field.roaming=.1
			check(field.navigate(at+Vector2(120,0)),"Walk into encounter")
			await until_still()
			await until_revealed()
			if not check(game.arena!=null,"Walking starts combat at "+str(at)): return
			for foe in game.arena.fight.enemies:
				check(foe.species in BANDS[region][col] and foe.level in LEVELS[foe.species],"Walking rolls local pets")
			check(_resume().spot.distance_to(field.hero.position)<.1,"Battle checkpoint")
			await shot("%s-band-%d"%[region,col])
			game.arena.fight.outcome="Escaped"
			await game.return_from_battle()
			check(not game.arena and not field.blocked,"Resume travel")
