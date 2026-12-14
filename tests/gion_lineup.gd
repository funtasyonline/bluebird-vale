extends "res://tests/cast.gd"
## All views below use live game actors and their real materials and poses.
const IDS = Data.PetStats.GION
const TINT := ["5d842f","647588","207d9a","bb411b","a15d26","bf7f1c","674886"]
const HEIGHT := [137,125,131,141,142,163,162]

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if shots!="": DirAccess.make_dir_recursive_absolute(shots)
	var studio:=_studio()
	studio.color=Color("f8efda")
	var size:=studio.size
	var scale_factor:float=minf(size.x/960.,size.y/600.)
	var center:=size*.5
	var models:Array[Actor]=[]
	var lift := [2,10,16,13,3,3,0]
	var ink:=Color("392945")
	var header:=S.label(studio,Rect2(center.x-410,center.y-291,820,32),"G I O N    /    F U N T A S Y   O N L I N E",14,Color("84512c"),true,true)
	header.add_theme_constant_override("outline_size",0)
	for i in IDS.size():
		var column:=i if i<4 else i-4
		var x:=float(column)-(1.5 if i<4 else 1.)
		var foot:Vector2=center+Vector2(x*237, -68 if i<4 else 188)*scale_factor
		var actor:=Actor.new()
		studio.add_child(actor)
		actor.position=foot-Vector2(0,lift[i]*scale_factor)
		actor.setup(IDS[i],HEIGHT[i]*scale_factor)
		if DisplayServer.get_name()!="headless": _enlarge_portrait(actor,2)
		models.append(actor)
		var row:Dictionary=Data.PETS[IDS[i]]
		var name_tag:=S.label(studio,Rect2(foot+Vector2(-110,37),Vector2(220,28)),row.name,19,ink,true,true)
		name_tag.add_theme_constant_override("outline_size",0)
		var ability:=S.label(studio,Rect2(foot+Vector2(-110,62),Vector2(220,18)),row.moves[1],12,Color(TINT[i]),true)
		ability.add_theme_constant_override("outline_size",0)
		_pose(actor,0)
		var rig:=actor.figure.local_pet
		check(rig!=null and rig.body.is_ancestor_of(rig.eyes),IDS[i]+" blink pivot")
		check(rig.soles.size()==[2,0,8,6,0,4,4][i],IDS[i]+" stance footprint")
		check(rig.crest!=null and rig.crest.mesh is ArrayMesh,IDS[i]+" sculpted element")
		for frame in 12:
			rig.pose(frame*TAU/12.,true,1.25,0.)
			for foot_index in rig.soles.size():
				var sole:Vector3=rig.legs[foot_index].global_transform*rig.soles[foot_index]
				check(sole.y>=-.001 and sole.y<.13,IDS[i]+" footing")
		_pose(actor,0)
	await _capture("gion-front",models)
	for i in models.size():
		var a:=models[i]
		_pose(a,1 if i in [0,1,4,5] else 7)
		a.figure.rotation.y=[.62,.69,-.73,-.55,.46,.51,-.52][i]
	await _capture("gion-seven",models)
	for i in models.size(): _pose(models[i],5 if i%2 else 3)
	await _capture("gion-rear",models)
	for direction in [1,4,6,7]:
		for actor in models: _pose(actor,direction)
		await _capture("gion-view-%d"%direction,models)
	for i in models.size(): _pose(models[i],2 if i%2 else 6,1.15)
	await _capture("gion-stride",models)
	for i in models.size():
		_pose(models[i],1,.8)
		models[i].figure.pose(.8,true,1.3,1.)
	await _capture("gion-strike",models)
	for i in models.size():
		var a:=models[i]
		a.setup(IDS[i],Actor.field_height(IDS[i]))
		_pose(a,7)
	await _capture("gion-scale",models)
	studio.free()
	print("Gion model review: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
