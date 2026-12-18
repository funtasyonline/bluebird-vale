extends "res://tests/cast.gd"
## Inspect the new companions, sharing the gameplay camera and real posing.
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var stage := _studio()
	stage.color = Color("f7efdf")
	var pets: Array[Actor] = []
	var ids = Actor.Figure.LocalPets.GRASSLANDS
	for j in 2:
		var region := "Northern Grassland" if j==0 else "Southern Grassland"
		var header := S.label(stage,Rect2(0,16+stage.size.y*.5*j,stage.size.x,28),region,20,Color("785334"),true,true)
		header.add_theme_constant_override("outline_size",0)
	for n in ids.size():
		var id: String = ids[n]
		var north:=n<6
		var pos := stage.size * Vector2((n+.5)/6. if north else (n-5.5)/4., .376 if north else .856)
		var size:=minf(stage.size.x/960.,stage.size.y/720.)*(65. if north else 81.)
		var unit := _actor(stage,id,pos,size*Actor.HEIGHTS[id])
		unit.preview = true
		var animal = unit.figure.local_pet
		check(animal and animal.eyes and animal.flaps.size() == 2, id+" has working joints")
		if id=="metal_rat": check(animal.legs.size()==2,"Metal Rat walks on one pair of feet")
		pets.append(unit)
		var label:=S.label(stage,Rect2(pos+Vector2(-78,29),Vector2(156,23)),Data.PETS[id].name,15,S.INK,true,true)
		var move:=S.label(stage,Rect2(pos+Vector2(-78,50),Vector2(156,20)),Data.PETS[id].moves[1],12,Color(Data.PETS[id].color),true)
		for text in [label,move]: text.add_theme_constant_override("outline_size",0)
	for heading in [0,1,2,3,4,5,6,7]:
		for unit in pets:
			_pose(unit,heading)
			if heading in [1,7]:
				var side:=1. if (heading==1)==(pets.find(unit)<(3 if pets.find(unit)<6 else 8)) else -1.
				unit.preview_yaw = side*.59-heading*PI/4.
			else: unit.preview_yaw = 0.
			unit._pose()
		await _capture("grassland-cast-%d" % heading,pets)
	for pace in [0.,1.]:
		for i in 16:
			for unit in pets:
				unit._age = i/16.
				unit._run_progress = pace
				unit.preview_yaw = 0.
				_pose(unit,2,TAU*i/16.)
				var rig := unit.figure.local_pet
				for j in rig.legs.size():
					var floor_y: float = (rig.legs[j].global_transform * rig.soles[j]).y
					check(floor_y >= -.005 and floor_y <= .201,unit.model+" plants each foot")
			if i == 3: await _capture("grassland-pace-%d"%int(pace),pets)
	for hit in [-1.,1.]:
		for unit in pets:
			unit._hit = hit
			_pose(unit,1)
			check(unit.figure.body.position.z*hit>0.,unit.model+" responds to impact")
		await _capture("grassland-attack" if hit>0 else "grassland-recoil",pets)
	stage.free()
	print("Grassland models: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
