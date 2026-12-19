extends "res://tests/cast.gd"
## godot --resolution 1800x1080 --fixed-fps 60 --script res://tests/traveler_lineup.gd -- --shots=path
## Add --fittings to inspect walking poses in every class kit.

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create traveler screenshot directory")
		quit(1)
		return
	var stage := _studio()
	stage.color = Color("#f1e7d7")
	var cell := stage.size / Vector2(4,Data.RACES.size())
	var factor := minf(cell.y,cell.x) * .71 / Actor.field_height("human")
	var actors: Array[Actor] = []
	var profiles: Array[Data] = []
	var names := {}
	for row in Data.RACES.size():
		for col in 4:
			var p := Data.new()
			p.race = Data.RACES[row]
			p.feminine = col >= 2
			p.look = col % 2
			p.job = Data.JOBS[(row+col+1) % Data.JOBS.size()]
			var id := p.race.to_lower()
			var actor := Actor.new()
			stage.add_child(actor)
			actor.position = cell * Vector2(col+.5,row+.795)
			actor.setup(id,Actor.field_height(id)*factor,p.dye,p)
			_enlarge_portrait(actor,2)
			_pose(actor,1)
			var title := actor.figure.model_id
			check(not title.is_empty() and title not in names,"Unique playable model " + title)
			names[title] = true
			S.label(stage,Rect2(cell*Vector2(col,row+.875),cell*Vector2(1,.1)),title,11,S.INK,true,true)
			actors.append(actor)
			profiles.append(p)
	await _capture("travelers",actors)
	for actor in actors: _pose(actor,0)
	await _capture("travelers-front",actors)
	for actor in actors: _pose(actor,5)
	await _capture("travelers-back",actors)
	for actor in actors: _pose(actor,7)
	await _capture("travelers-left",actors)
	for unit in actors:
		var rig := unit.figure.adventurer
		check(rig and not rig.fitted and rig.joints.size()==12,unit.model+" uses the full imported skeleton")
		var arm := rig.skeleton.find_bone("LeftArm")
		var knee := rig.skeleton.find_bone("RightLeg")
		var rest_arm := rig.skeleton.get_bone_pose_rotation(arm)
		var rest_knee := rig.skeleton.get_bone_pose_rotation(knee)
		unit._run_progress=1.
		_pose(unit,1,PI*.28)
		check(rest_arm.angle_to(rig.skeleton.get_bone_pose_rotation(arm))>.05,"Run swings the imported arm")
		check(rest_knee.angle_to(rig.skeleton.get_bone_pose_rotation(knee))>.05,"Run flexes the imported knee")
	await _capture("travelers-running",actors)
	for i in actors.size():
		var p := profiles[i]
		var actor := actors[i]
		actor._run_progress=0.
		p.equipment = p.starter_equipment()
		actor.setup(actor.model,actor._height*.88,p.dye,p)
		_enlarge_portrait(actor,2)
		_pose(actor,1 if p.job == "Diviner" else 7)
		var rig := actor.figure.adventurer
		check(rig.fitted and rig.model.visible,"Keep the imported portrait under equipment")
		var fitted_face := false
		for mesh: MeshInstance3D in rig.model.find_children("*","MeshInstance3D",true,false):
			if mesh.visible:
				check(mesh.name in ["Head","Hair","Head_Hair"],"No starting linen clips through class equipment")
				fitted_face = fitted_face or mesh.name in ["Head","Head_Hair"]
		check(fitted_face,actor.figure.model_id+" keeps the selected face")
	await _capture("travelers-geared",actors)
	if "--fittings" in OS.get_cmdline_user_args():
		for job in Data.JOBS:
			for i in actors.size():
				var p := profiles[i]
				if p.job == job: continue
				p.job = job
				p.equipment = p.starter_equipment()
				var actor := actors[i]
				actor.setup(actor.model,actor._height,p.dye,p)
				_enlarge_portrait(actor,2)
			for direction in [1,5]:
				for actor in actors: _pose(actor,direction,PI*.5)
				await _capture("travelers-%s-%d" % [job.to_lower(),direction],actors)
	stage.free()
	print("Traveler lineup: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
