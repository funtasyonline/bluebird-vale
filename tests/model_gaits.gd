extends "res://tests/cast.gd"
## Inspect real, foot-anchored 3D rigs through the playable motion switch.
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty(): DirAccess.make_dir_recursive_absolute(shots)
	var stage := _studio()
	stage.color = Color("f7efdf")
	var people: Array[Actor] = []
	for row in 2:
		S.label(stage,Rect2(0,row*stage.size.y*.455+5,stage.size.x,24),"Walk" if row==0 else "Run",16,S.INK,true,true)
		for phase in 5:
			var p := Data.new()
			p.look = 0
			var unit := _actor(stage,"human",stage.size*Vector2(.1+.2*phase,.448+row*.455),stage.size.y*.34,p)
			unit._run_progress = float(row)
			unit.running = row==1
			_pose(unit,2,TAU*phase*.1)
			people.append(unit)
			if phase==0: _exercise(unit)
			_pose(unit,2,TAU*phase*.1)
	await _capture("walk-and-run",people)
	for unit in people: unit.free()
	for label in stage.find_children("*","Label",false,false): label.free()
	# Keep all actors on camera. Offscreen actors skip pose updates.
	for page in range(0,Data.PETS.size(),10):
		var pets: Array[Actor] = []
		for species in Data.PETS.keys().slice(page,page+10):
			var n := pets.size()
			var unit := _actor(stage,species,stage.size*Vector2(.1+.2*(n%5),.411+.46*floori(n/5.)),stage.size.y*.139)
			_exercise(unit)
			if species=="dark_sheep": _sheep(unit)
			pets.append(unit)
		for pace in 2:
			for unit in pets:
				unit.running = pace==1
				unit._run_progress = float(pace)
				_pose(unit,1,1.19)
			var suffix := "" if page==0 else "-%d" % page
			await _capture(("pets-running" if pace else "pets-walking")+suffix,pets)
		for unit in pets: unit.free()
	var bounds: Array[Actor]=[]
	for row in 3:
		for phase in 5:
			var key: String=["fire_beetle","wood_rat","dark_sheep"][row]
			var unit:=_actor(stage,key,stage.size*Vector2(.1+.2*phase,.262+row*.32),stage.size.y*.152)
			unit._run_progress=1.
			unit.running=true
			_pose(unit,2,TAU*phase*.2)
			bounds.append(unit)
	await _capture("bounding",bounds)
	for unit in bounds: unit.free()
	await _outfits(stage)
	stage.free()
	await _combat_follower()
	print("Gaits: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

func _combat_follower() -> void:
	var p:=Data.new()
	p.legacy=true
	p.quest="complete"
	p.area="gion"
	p.hero_name="Mira"
	p.job="Diviner"
	p.feminine=true
	p.spot=Areas.Gion.HOME
	p.equipment={"chest":"starlight_robes","feet":"diviner_boots"}
	check(p.recruit("dark_sheep"),"Recruit Dark Sheep")
	var field:=preload("res://scripts/world.gd").new()
	field.profile=p
	root.add_child(field)
	field.set_physics_process(false)
	field.set_process(false)
	var hero:=field.hero
	var pet:Actor=field.followers.combat
	field.relocate(hero.position+Vector2(-80,100))
	field.camera.position.x+=66.
	field.camera.force_update_scroll()
	hero.set_process(false)
	pet.set_process(false)
	check(pet.portrait.msaa_3d==Viewport.MSAA_4X and pet.portrait.size.y>=432,"Full detail on the field follower")
	# A 120 Hz display gets two frames per movement update. A follower
	# already at its target must still animate throughout both frames.
	for running in [false,true]:
		hero.running=running
		hero.walk=true
		for frame in 36:
			if frame%2==0:
				hero.position.x+=(field.SPEED if running else field.WALK_SPEED)/60.
			field._follow_pets(1./120.)
			hero._process(1./120.)
			pet._process(1./120.)
			check(pet.walk and pet.running==running and pet.facing==hero.facing,"Match the traveler's gait between physics updates")
		await shot("following-run" if running else "following-walk")
	field.free()

func _outfits(stage:ColorRect) -> void:
	var runners:Array[Actor]=[]
	for row in 3:
		var p:=Data.new()
		p.job="Diviner"
		p.feminine=row==2
		p.look=1
		if row<2: p.equipment={"chest":"starlight_robes" if row==0 else "wayfarer_tunic","feet":"diviner_boots"}
		for phase in 5:
			var unit:=_actor(stage,"human",stage.size*Vector2(.1+.2*phase,.3+.334*row),stage.size.y*.269,p)
			unit._run_progress=1.
			unit.running=true
			runners.append(unit)
	for heading in [0,1,2,3,4]:
		for n in runners.size(): _pose(runners[n],heading,TAU*(n%5)*.1)
		await _capture("running-robes-%d"%heading,runners)
	for unit in runners: unit.free()

func _sheep(unit:Actor) -> void:
	var sheep:=unit.figure.local_pet
	for pace in [0.,.5,1.]:
		unit._run_progress=pace
		for i in 48:
			_pose(unit,2,TAU*i/48.)
			for side in 2:
				var front:=sheep.legs[side+2] as MeshInstance3D
				var back:=sheep.legs[side] as MeshInstance3D
				var fore:=front.transform*front.get_aabb()
				var hind:=back.transform*back.get_aabb()
				check(fore.position.z>hind.end.z,"Keep fore and hind hooves apart at step %d, pace %s"%[i,pace])
	unit.running=true
	unit.walk=false
	var moving:=sheep.legs[0].global_transform
	unit._process(1./60.)
	check(unit._walk_progress>0. and unit._walk_progress<1.,"Ease out of the stride before standing")
	check(moving.origin.distance_to(sheep.legs[0].global_position)<.08,"No hoof pops at the end of a run")
	unit._process(.25)
	check(unit._walk_progress==0.,"Sheep settles into idle")

func _exercise(unit: Actor) -> void:
	var before := unit.running
	var rig := unit.figure
	unit.running=false
	unit.walk=true
	unit._age=0.
	unit._walk_progress=1.
	unit._run_progress=0.
	unit._stride=.6
	unit._process(.01)
	var slow:=unit._stride-.6
	var walk_body:=rig.body.transform
	var walk_shoulder:=rig.arms[0].transform if rig.traveler else Transform3D()
	unit.running=true
	unit._process(.09)
	check(unit._run_progress>0. and unit._run_progress<1.,unit.model+" blends in mid-stride")
	unit._process(.2)
	unit._stride=.6
	unit._process(.01)
	check(unit._stride-.6>slow,unit.model+" runs at a faster cadence")
	unit._stride=.6+slow
	unit._age=.01
	unit._pose()
	check(not rig.body.transform.is_equal_approx(walk_body),unit.model+" changes pose at identical stride phase")
	if rig.traveler:
		check(not rig.arms[0].transform.is_equal_approx(walk_shoulder),"Swing bent arms when running")
		var flight := false
		for i in 32:
			unit._stride=TAU*i/32.
			unit._pose()
			var low := minf(rig.feet[0].to_global(rig.BOOT_SOLE).y,rig.feet[1].to_global(rig.BOOT_SOLE).y)
			check(low>=-.012,"Running sole above ground at step "+str(i))
			flight = flight or low>.045
		check(flight,"Brief flight between left and right landing")
	elif rig.local_pet and not rig.local_pet.legs.is_empty():
		var animal=rig.local_pet
		for i in 32:
			unit._stride=TAU*i/32.
			unit._pose()
			for j in animal.legs.size():
				var floor_y: float=(animal.legs[j].global_transform*animal.soles[j]).y
				check(floor_y>=-.005 and floor_y<.2,unit.model+" paw stays in range at step "+str(i))
	unit.running=before
	unit._run_progress=float(before)
	unit._age=0.
