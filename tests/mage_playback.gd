extends "res://tests/playtest.gd"
## godot --headless --fixed-fps 60 --script res://tests/mage_playback.gd
const Arena = preload("res://scripts/arena.gd")
const MageCast = preload("res://scripts/mage_cast.gd")
const Spell = preload("res://scripts/spell.gd")

class CueSpy extends "res://scripts/battle_sound.gd":
	var calls: Array[String] = []
	var speed := 0.0
	func cue(key: String, pace := 1.0) -> void:
		calls.append(key)
		speed = pace

var arena: Arena
var sound := CueSpy.new()
var live_cast: MageCast
var impacts: Array[Dictionary] = []
var casts := 0
var releases := 0
var hits := 0
var fire_projectiles := 0
const TechniqueFX=preload("res://scripts/technique_fx.gd")
var inferno_hits: Array[int] = []
var generic_during_cast := false
var displayed_mp := 0
var seats: Array[int] = []
var spell_id := ""

func _watch_child(child: Node) -> void:
	if child is MageCast:
		casts += 1
		live_cast = child
		live_cast.released.connect(_released)
		live_cast.hit.connect(_hit)
	elif child is TechniqueFX and child.effect_id=="inferno":
		child.hit.connect(func(index: int): inferno_hits.append(index))
	elif child is Spell:
		if is_instance_valid(live_cast) and not live_cast.is_queued_for_deletion(): generic_during_cast = true
		if child.effect=="fire": fire_projectiles += 1

func _released() -> void:
	releases += 1
	var hero = arena.actors.hero
	check(hero.facing!=1 and hero._hit>0 and hero.position==arena.stage.home.hero,"Caster faces the row and strikes without leaving the ring")
	check(live_cast.skill_id==spell_id and live_cast.source.y<hero.position.y,"Spell starts above the caster")
	check(live_cast.marks.size()==seats.size(),"One cast includes every target")
	for i in seats.size():
		var key := "foe%d"%seats[i]
		check(live_cast.marks[i]==arena.stage.home[key],"Pass local target positions in hit order")
	check(impacts.is_empty() and arena.mana_bar.value==displayed_mp,"Release precedes impact and displayed mana changes")
	check(sound.calls==[spell_id],"Play the spell cue once on release")
	var speed := arena.pace*clampf(5.0/arena.fight.events.size(),.5,1.)
	check(is_equal_approx(sound.speed,speed),"Use the same playback rate for audio and animation")

func _hit(index: int) -> void:
	# The stage subscribes first, so its presentation is complete for this
	# snapshot even when a short frame budget advances past multiple hits.
	var event := arena.fight.events[index]
	var stage := arena.stage
	check(releases==1 and index==hits and impacts.size()==index+1,"Emit each impact once in order")
	check(arena.mana_bar.value==event.mp and arena.hp_top.value==event.hp,"Impact displays the correct traveler vitals")
	for key in stage.bars:
		check(stage.bars[key].value==event.vitals[key],"Never display a later hit on "+key)
	check(stage.actors[event.target]._hit<0,"Enemy recoils on contact")
	check(stage.pads[event.target].visible==(event.vitals[event.target]>0),"Only defeated enemies lose their rings")
	check(stage.get_children().any(func(n): return n is Label and n.text==event.amount),"Show the damage number")
	check(sound.calls==[spell_id],"No individual hit sounds during the cast")
	hits += 1

func _cast(id: String, row: Array[int]) -> void:
	var c := arena.fight
	var p := c.profile
	var skill := Data.Skills.get_skill(id)
	spell_id = id
	seats = row
	casts = 0
	releases = 0
	hits = 0
	generic_during_cast = false
	impacts.clear()
	sound.calls.clear()
	displayed_mp = p.mp
	arena.actors.hero.facing = 1
	var first: Dictionary = c.enemies[row[0]]
	first.hp = 1
	arena.stage.bars[first.key].value = 1
	# Three successful rolls at the 95% hit cap. This test follows the
	# damage, recoil and death animations of a fully connected cast.
	c.rng.seed = 42
	arena.select_action("cast:"+id)
	arena.commit_target(row[0])
	check(arena.companion==p.pet and p.pet_species(p.pet)=="water_spider" and casts==0 and p.mp==displayed_mp,"Wait for the companion before casting")
	arena.select_action("guard")
	check(arena.busy and casts==1 and releases==0 and impacts.is_empty(),"Start one delayed animation")
	check(arena.prompt.text.contains(skill.name),"Name the active spell while it plays")
	check(p.mp==displayed_mp-skill.mp and arena.mana_bar.value==displayed_mp,"Spend MP once, preserving the visual checkpoint")
	check(first.hp==0 and arena.stage.bars[first.key].value==1,"Defeat waits for the first hit")
	for i in c.events.size():
		var event := c.events[i]
		if i<row.size():
			check(event.skill_id==id and event.element==skill.element and event.target=="foe%d"%row[i],"Identify the actual spell and target")
			check(event.effect==("fire" if id=="fireball" else "magic"),"Each projectile connects with its target")
		else:
			check(not event.has("skill_id"),"Leave other actors and rewards untagged")
	arena.size = Vector2(1440,900) if id=="fireball" else Vector2(800,600)
	check(live_cast.get_global_transform()==arena.stage.get_global_transform(),"Spell stays in formation space after resize")
	var elapsed := 0.0
	var animated := 0.0
	while arena.busy and elapsed<12.0:
		await process_frame
		elapsed += arena.get_process_delta_time()
		if is_instance_valid(live_cast): animated = elapsed
	check(not arena.busy,"Finish the entire round")
	if id=="fireball":
		check(animated>.90 and animated<1.2,"Finish one short animation for all three hits")
	else:
		check(animated<.5,"Respect accelerated playback even when hits share a frame")
	check(casts==1 and releases==1 and hits==row.size(),"Complete a single multi-target spell")
	check(not generic_during_cast,"No generic projectile or burst during a row animation")
	check(impacts==c.events and impacts[row.size()].actor=="pet","Continue with pet and enemy events in order")
	check(not arena.actors[first.key].visible and not arena.stage.pads[first.key].visible,"Finish defeat fade")
	check(arena.actors.hero.facing==1 and arena.time_left()>0,"Restore heading and resume the next decision")
	check(not is_instance_valid(live_cast) and not arena.stage.get_children().any(func(n): return n is MageCast),"Free the completed effect")

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("funtasy-mage-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	var p := Data.new()
	p.job = "Diviner"
	p.specialization = "Mage"
	p.level = 40
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "village"
	p.spot = Areas.HOME.village
	p.recruit("water_spider")
	p.rest()
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await process_frame
	game.encounter_size = 6
	await game.start_battle("fire_beetle")
	arena = game.arena
	arena.use_clock(func(): return 0.)
	# Keep the secondary targets alive for Inferno across wild pack rolls.
	for foe in arena.fight.enemies:
		foe.attributes = [8,8,1,8,1,8]
		foe.maximum = 1000
		foe.hp = foe.maximum
		arena.stage.bars[foe.key].max_value = foe.maximum
		arena.stage.bars[foe.key].value = foe.hp
	arena.stage.add_child(sound)
	arena.stage.sound = sound
	arena.stage.child_entered_tree.connect(_watch_child)
	arena.stage.impact.connect(func(event): impacts.append(event))
	# Nine events in the first round. Compensate for the arena's speedup so
	# Fireball plays at its authored duration, then stress a very fast cast.
	arena.pace = 9.0/5.0
	await _cast("fireball",[2,0,1])
	arena.pace = .05
	await _cast("blizzard",[4,3,5])
	# Inferno has its own timeline with an eruption on each remaining target.
	fire_projectiles = 0
	casts = 0
	arena.select_action("cast:inferno")
	arena.commit_target(0)
	arena.select_action("guard")
	await until_acted()
	check(casts==0 and fire_projectiles==0 and inferno_hits==[0,1],"Inferno animates two targets without a duplicate generic cast")
	finish()
