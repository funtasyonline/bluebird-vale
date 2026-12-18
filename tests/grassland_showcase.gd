extends "res://tests/cast.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var stage := _studio()
	stage.color = Color("f7efdf")
	var pets: Array[Actor] = []
	var roster = Actor.Figure.LocalPets.GRASSLANDS
	for side in 2:
		var heading: String = ["Northern Grassland","Southern Grassland"][side]
		var ids: Array = roster.slice(0,6) if side==0 else roster.slice(6)
		var n := int(ids.size()/2.)
		var sheet := Control.new()
		S.place(stage,sheet,Rect2(Vector2.ZERO,stage.size))
		var scale_factor := minf(stage.size.x/960.,stage.size.y/720.)
		var title:=S.label(sheet,Rect2(0,19,stage.size.x,48),heading,roundi(25*scale_factor),S.INK,true,true)
		for i in ids.size():
			var id: String = ids[i]
			var left := i%n==0
			var position := stage.size*Vector2((i%n+.5)/n,.395 if i<n else .845)
			var unit := _actor(sheet,id,position,minf(107. if side==0 else 115.,199./Actor.HEIGHTS[id])*scale_factor*Actor.HEIGHTS[id])
			unit.preview=true
			pets.append(unit)
			_pose(unit,0)
			unit.preview_yaw=(.60 if left else -.60) if id!="fire_crab" else .245
			unit._pose()
			var name_tag:=S.label(sheet,Rect2(position+Vector2(-140,scale_factor*47),Vector2(280,45)),Data.PETS[id].name,roundi(19*scale_factor),S.INK,true,true)
		await _capture("showcase-%d"%side,pets)
		sheet.free()
		pets.clear()
	var rats: Array[Actor]=[]
	var height:=stage.size.y
	for row in 2:
		var id: String=["wood_rat","metal_rat"][row]
		S.label(stage,Rect2(0,height*(row*.49+.031),stage.size.x,52),Data.PETS[id].name,32,S.INK,true,true)
		for i in 4:
			var unit:=_actor(stage,id,stage.size*Vector2((i+.5)*.25,row*.48+.39),.235*height)
			unit.preview=true
			unit._run_progress=1. if i==3 else 0.
			_pose(unit,[0,1,2,2][i],[-1.,-1.,1.3,4.2][i])
			rats.append(unit)
	await _capture("rats",rats)
	stage.free()
	print("Grassland portraits: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
