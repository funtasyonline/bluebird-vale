extends "res://tests/playtest.gd"
const Actor=preload("res://scripts/actor.gd")
const Work=preload("res://scripts/work_skills.gd")
const FX=preload("res://scripts/technique_fx.gd")
const Stage=preload("res://scripts/battle_stage.gd")
const S=preload("res://scripts/skin.gd")
const Book=preload("res://scripts/work_book.gd")
const NAME_LIST=["Wood Rat","Metal Slug","Water Spider","Fire Beetle","Earth Slime","Light Bull","Dark Sheep"]
# Pet ability effects follow learned FOE commands. Water Spider and Light
# Bull have no battle spells in the server's species tables.
const ORDERS := {
	"wood_rat":[1041,1161],"metal_slug":[1051,1151],"water_spider":[1041,1081],
	"fire_beetle":[1041,1211],"earth_slime":[1051,1221],"light_bull":[1021,1061],
	"dark_sheep":[1051,1261]
}

func run() -> void:
	test_dir=OS.get_temp_dir().path_join("gion-roster-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	var p:=Data.new()
	p.quest="complete"
	p.legacy=true
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.job="Journeyman"
	p.level=10
	check(p.promote("Beastmaster") and p.knows("ensnare"),"Promote the collector before wild captures")
	p.rest()
	check(p.starter_pool.size()==7 and p.starter_pool==Data.PetStats.GION,"Exact starter roster")
	var rolls:={}
	seed(729)
	for i in 300:
		var id:=p._roll()
		check(id in Data.PetStats.EGG_POOL,"New egg pool")
		rolls[id]=true
	check(rolls.size()==5 and rolls.has_all(["earth_slime","wood_rat","water_spider","fire_beetle","metal_slug"]),"Ordinary eggs draw all five eligible species")
	for i in 7:
		var id: String=Data.PetStats.GION[i]
		check(Data.PETS[id].name==NAME_LIST[i],"Display name "+id)
		var egg:=Data.new()
		egg.local_profile=id
		egg.starter_pool=[id]
		egg.quest="active"
		egg.area="dungeon"
		egg.spot=Areas.HOME.dungeon
		egg.rest()
		for chest in Data.CHESTS: check(egg.claim(chest),"Receive "+chest)
		var saved:=Data.new()
		saved.local_profile=id
		check(saved.load_profile(0) and saved.egg_roll==id,"Save rolled egg")
		check(saved.hatch() and saved.pet_species(saved.pet)==id and saved.pet_progress[saved.pet].bond==30,"Hatch "+id)
		p.rest()
		check(p.recruit(id,"Captured",10) and p.choose_pet(p.first_pet(id)),"Follow "+id)
		var first:=p.pet
		check(p.assign_slot(1,i,first),"Bind "+id)
		for skill in ORDERS[id]:
			check(Data.PetActions.teach(p,first,skill,Data.PetActions.Trainers.teacher(skill))=="","Learn %d on %s" % [skill,id])
			p.rest()
			var fight:=Combat.new(p,id,8)
			fight.rng.seed=0
			for e in fight.enemies: fight.grant(e.key,"stun",1)
			var action:="pet:%d"%skill
			var target:=-2 if skill in [1021,1221] else 0
			check(fight.resolve("guard",action,0,target),"Use "+action)
			check(fight.events.any(func(e): return e.get("pet_move")==id and e.actor=="pet" and e.pet_magic==(skill>=1141)),"Companion FX "+action)
			for e in fight.enemies: check(e.species in p.starter_pool,"No legacy pack members")
		p.rest()
		p.add_stack("stone")
		var capture:=Combat.new(p,id)
		capture.enemy_hp=1
		capture.rng.seed=13
		check(capture.resolve("seal","guard") and capture.captured_ids == [p.roster.back()] and p.pet_species(p.roster.back()) == id,"Seal "+id)
		var second:String=p.roster.back()
		check(first!=second and p.pet_species(second)==id and p.pet==first,"Separate individuals for "+id)
		check(p.bindings[1][i]==first and p.pet_progress[second].xp==0 and p.pet_progress[second].bond==30 and p.pet_progress[second].skills.is_empty(),"Keep original shortcut and rewards for "+id)
	check(p.roster.size()==14 and p.owned_species().size()==7,"Count each species only once in Collection")
	check(p.save_profile()==OK,"Save both sets of seven")
	var resumed:=Data.new()
	check(resumed.load_profile(0) and resumed.roster==p.roster and resumed.bindings==p.bindings
		and resumed.pet==p.pet,"Resume all fourteen with independent bindings")
	for id in resumed.roster:
		var restored: Dictionary = resumed.pet_progress[id].duplicate(true)
		var prior: Dictionary = p.pet_progress[id]
		# ConfigFile decimal serialization can round fractional intimacy.
		check(is_equal_approx(restored.bond_fraction,prior.bond_fraction),"Restore fractional Bond")
		restored.bond_fraction = prior.bond_fraction
		check(restored==prior,"Exact skills, attributes, and progress for "+p.pet_name(id))
	var area:=Areas.new("gion")
	for id in Work.NAMES:
		if not Work.local_trade(id):
			check(not p.study(area,id),"Cannot train distant skill "+id)
			continue
		if id in Work.TUITION:
			p.add_stack(Work.TUITION[id][0],Work.TUITION[id][1])
		p.spot=area.points[Work.station(id)].landing
		check(not p.complete_work(area,id,0),"Working needs a lesson for "+id)
		p.spot=area.points[Work.teacher(id)].landing
		check(not p.study(area,id),"No lessons through the door "+id)
		p.area=Work.teacher(id)
		var lesson:=Areas.new(p.area)
		p.spot=lesson.points[p.area].landing
		check(p.study(lesson,id) and Work.level(p,id)==1,"Learn "+id)
		check(not p.study(lesson,id),"No duplicate learning")
		p.area="gion"
		for i in Work.RECIPES[id].size(): check(Work.available(p,id,i)==(Work.local_recipe(id,i) and Work.RECIPES[id][i][1]<=1),"Filter "+id)
		p.work_xp[id]=Work.MAX_XP
		for i in Work.RECIPES[id].size(): check(Work.available(p,id,i)==Work.local_recipe(id,i),"Unlock local recipe "+id)
	await _roster_ui(p)
	await _visuals(p)
	await _catalog_fx()
	await _timeline(p)
	finish()

func _roster_ui(p: Data) -> void:
	p.work_xp={}
	p.spot=Areas.Gion.HOME
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.enter_world(p)
	await _settle()
	game.dispatch("book")
	await _settle()
	await shot("companions-book")
	var panel=game.hud.panels.windows.book
	var initial:=p.pet
	var before:=p._snapshot()
	await click_control(panel.find_child("Closeup_"+initial,true,false))
	await _settle()
	var detail=panel.get_node_or_null("PetCloseup")
	if check(detail!=null,"Open a collected miniature"):
		var yaw:float=detail.model.preview_yaw
		press(detail,">")
		check(detail.model.preview_yaw!=yaw,"Turn the miniature")
		press(detail,"<")
		press(detail,"Walk")
		check(detail.model.walk,"Preview its stride")
		press(detail,"Idle")
		await shot("gion-closeup")
		press(detail,"Strike")
		check(detail.model._hit>0.,"Preview an attack")
		press(detail,"Back to list")
		check(not panel.has_node("PetCloseup"),"Return to list")
	for species in Data.PetStats.GION:
		# Let Godot retire the previous viewport before opening the next one.
		await process_frame
		game.hud.panels._closeup(p.first_pet(species),"book")
		var view=panel.get_node_or_null("PetCloseup")
		check(view!=null and view.model.model==species,"Correct model in "+species+" closeup")
		if view: game.hud.panels.close_top()
	check(p.pet==initial and p.stories==before.stories and p.roster==before.roster,"Preview does not change companion or progress")
	game.hud.panels.close_all()
	game.dispatch("album")
	var book=preload("res://scripts/keepsakes.gd")
	var page_count:=ceili(book.INDEX.size()/float(book.PER_PAGE))
	for i in page_count:
		check(game.hud.tools.album_page==i*book.PER_PAGE,"Album page "+str(i+1))
		await shot("cards-"+str(i))
		if i+1<page_count: press(game.hud.tools.frame,"›")
	game.hud.tools.close()
	game.encounter_size=7
	game.world.relocate(game.world.area.points.fire_beetle.landing)
	await game.start_battle("fire_beetle")
	var a=game.arena
	await _settle()
	await shot("gion-battle-pets")
	a.show_panel("pets")
	check(a.command_menu.choices.size()==14,"Switch menu reaches both members of each species")
	await shot("companions-swap")
	a.close_panel()
	a.fight.outcome="Escaped"
	await game.return_from_battle()
	game.free()
	game=null
	await process_frame

func _visuals(p: Data) -> void:
	var canvas:=Control.new()
	root.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var center:=canvas.size/2.
	var rect:=ColorRect.new()
	rect.color=Color("#122239")
	S.place(canvas,rect,Rect2(Vector2.ZERO,canvas.size))
	S.label(canvas,Rect2(center.x-340,center.y-262,680,34),"FUNTASY  ONLINE    /    GION",16,S.GOLD,true,true)
	S.label(canvas,Rect2(center.x-340,center.y-227,680,43),"Starter companions",30,S.CREAM,true,true)
	var models: Array[Actor]=[]
	for i in 7:
		var id: String=Data.PetStats.GION[i]
		var info: Dictionary=Data.PETS[id]
		var x: float=(i-1.5)*186. if i<4 else (i-5)*186.
		var at:=center+Vector2(x,-55 if i<4 else 158)
		var pet:=Actor.new()
		canvas.add_child(pet)
		pet.position=at-Vector2(0,14 if i in [2,3] else 0)
		pet.facing=1 if x<0 else 7
		pet.preview=true
		pet.setup(id,80 if i in [2,3] else 95 if i!=5 else 109)
		var rig=pet.figure.local_pet
		match id:
			"wood_rat":
				rig.pose(0.,false,.92,0.)
				check(rig.tail.rotation.z>.24,"A sniff sets the bud in motion")
				rig.pose(0.,true,.92,0.)
				check(is_zero_approx(rig.tail.rotation.z),"Stride replaces the sniff")
			"metal_slug":
				rig.pose(0.,false,.34,0.)
				check(rig.flaps[0].rotation.x-rig.flaps[1].rotation.x>.4,"Staggered optical shutters")
			"water_spider":
				rig.pose(0.,false,.255,0.)
				check(rig.legs[6].rotation.x<-.10 and is_zero_approx(rig.legs[7].rotation.x),"A single test tap")
			"fire_beetle":
				rig.pose(0.,false,.6,0.)
				check(rig.flaps[0].rotation.x<-.15 and rig.flaps[1].rotation.x<-.15,"Paired wing flare")
			"earth_slime":
				rig.pose(0.,false,.84,0.)
				check(rig.body.scale.y<.85 and rig.body.scale.x>1.06,"Slump spreads the base")
			"light_bull":
				rig.pose(0.,false,.95,0.)
				check(rig.head.rotation.x<-.3 and rig.head.rotation.y>.11,"Chin lift")
			"dark_sheep":
				rig.pose(0.,false,.675,0.)
				check(rig.head.rotation.y<-.23 and rig.head.rotation.z>.1,"Sheep looks back")
		rig.pose(0.,false,0.,0.)
		models.append(pet)
		S.label(canvas,Rect2(at+Vector2(-90,18),Vector2(180,25)),info.name,17,S.CREAM,true,true)
		S.label(canvas,Rect2(at+Vector2(-90,43),Vector2(180,21)),info.moves[1],12,FX.Colors[info.element],true)
	for j in 4: await process_frame
	await shot("gion-companions")
	for pet in models:
		pet.walk=true
		pet.facing=3
		pet.strike()
	await process_frame
	await shot("gion-motion")
	canvas.free()
	var book:=Book.new()
	root.add_child(book)
	p.work_xp={"fishing":0}
	book.setup(p,Areas.new("gion"),"fishing",5)
	check(book.index==0 and not book.results.has(["fishing",1]),"Invalid preferred recipe hidden")
	p.work_xp.fishing=(Work.RECIPES.fishing[1][1]-1)*Work.XP_PER_LEVEL
	book._select("fishing")
	check(book.results.has(["fishing",1]),"Show at exact unlock level")
	book.free()

func _catalog_fx() -> void:
	var total:=0
	for row in Data.Skills.all().values():
		var style:=FX.style(row)
		if not check(style!="","Mapped "+row.id): continue
		var fx:=FX.new()
		root.add_child(fx)
		var ids: Array[int]=[]
		fx.hit.connect(func(index: int): ids.append(index))
		fx.setup(row,Vector2(600,250),[Vector2(160,200),Vector2(300,260)])
		for t in [.16,.37,.55,.71]:
			fx.seek(t)
			if DisplayServer.get_name()!="headless": await process_frame
		fx.seek(fx.duration)
		fx.seek(fx.duration)
		check(ids==[0,1],"One ordered impact per target "+row.id)
		check(not fx.motif.is_empty(),"Named silhouette for "+row.id)
		check(fx.duration <= 1.07,"Short cast for "+row.id)
		fx.free()
		total+=1
	print("Visual coverage ",total," / ",Data.Skills.all().size())

func _timeline(p: Data) -> void:
	p.rest()
	p.choose_pet(p.first_pet("water_spider"))
	var arena:=Control.new()
	root.add_child(arena)
	arena.size=Vector2(800,600)
	var stage:=Stage.new()
	arena.add_child(stage)
	var fight:=Combat.new(p,"dark_sheep",4)
	stage.build(fight)
	var impacts: Array=[]
	stage.impact.connect(func(e): impacts.append(e))
	for id in ["quadruple_combo","primal","vampirism","holy_glow","super_burst"]:
		fight.events.clear()
		var row:=Data.Skills.get_skill(id)
		for enemy in fight.enemies: enemy.hp=2000
		Combat.Techniques.cast(fight,row,0 if row.target!="ally" else -2)
		for e in fight.events:
			e.skill_id=id
			e.element=row.element
		check(not fight.events.is_empty(),"Events "+id)
		impacts.clear()
		await stage.play_events(fight.events,.08)
		check(impacts==fight.events and stage.actors.hero.position==stage.home.hero,"Synchronized "+id)
	# The accelerated timeline can finish before the last impact is played.
	if stage.sound.playing: await stage.sound.finished
	arena.queue_free()
	await process_frame
