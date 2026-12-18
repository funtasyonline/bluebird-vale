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
	var pets: Array[Actor] = []
	for species in Data.PETS:
		var n := pets.size()
		var unit := _actor(stage,species,stage.size*Vector2(.1+.2*(n%5),.411+.46*floori(n/5.)),stage.size.y*.139)
		_exercise(unit)
		pets.append(unit)
	for pace in 2:
		for unit in pets:
			unit.running = pace==1
			unit._run_progress = float(pace)
			_pose(unit,1,1.19)
		await _capture("pets-running" if pace else "pets-walking",pets)
	for unit in pets: unit.free()
	var bounds: Array[Actor]=[]
	for row in 3:
		for phase in 5:
			var key: String=["fox","hare","dark_sheep"][row]
			var unit:=_actor(stage,key,stage.size*Vector2(.1+.2*phase,.262+row*.32),stage.size.y*.152)
			unit._run_progress=1.
			unit.running=true
			_pose(unit,2,TAU*phase*.2)
			bounds.append(unit)
	await _capture("bounding",bounds)
	stage.free()
	print("Gaits: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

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
