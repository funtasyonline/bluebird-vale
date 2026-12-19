extends "res://tests/cast.gd"
## Pose the Western Grassland and Valley of Fear families in the gameplay camera.
const Rigs = Actor.Figure.LocalPets
const FAMILIES = [
	["wood_rat","metal_rat","light_mouse"],
	["light_bull","fire_bull","black_bull"],
	["fire_beetle","dark_beetle","light_beetle"],
	["earth_butterfly","angel_butterfly"],
	["mud_eagle","evil_vulture"],
	["dark_sheep","light_sheep"]
]

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var stage:=_studio()
	stage.color=Color("efe2c9")
	await _sheet(stage,Rigs.VALLEY,"Valley of Fear","valley-pets")
	await _sheet(stage,Rigs.WESTERN,"Western Grassland","western-pets")
	await _families(stage)
	stage.free()
	print("Valley and western rigs: %d checks, %d failures"%[checks,errors])
	quit(1 if errors else 0)

func _sheet(stage: ColorRect, ids: Array, heading: String, title: String) -> void:
	var sheet:=Control.new()
	S.place(stage,sheet,Rect2(Vector2.ZERO,stage.size))
	var actors:Array[Actor]=[]
	var n:=ids.size()/2
	var factor:=minf(stage.size.x/960.,stage.size.y/720.)
	S.label(sheet,Rect2(0,17,stage.size.x,48),heading,roundi(25*factor),S.INK,true,true)
	for i in ids.size():
		var id:String=ids[i]
		var at:=stage.size*Vector2((i%n+.5)/n,.40 if i<n else .847)
		var body_height:float=Actor.HEIGHTS[id]
		var unit:=_actor(sheet,id,at,minf(105. if n==3 else 122.,199./body_height)*factor*body_height)
		unit.preview=true
		actors.append(unit)
		S.label(sheet,Rect2(at+Vector2(-143,46*factor),Vector2(286,45)),Data.PETS[id].name,roundi(19*factor),S.INK,true,true)
		var rig:=unit.figure.local_pet
		check(rig and rig.flaps.size()==2 and rig.eyes and rig.crest,id+" articulated")
		for pace in [0.,1.]:
			unit._run_progress=pace
			for phase in 20:
				unit._age=phase/20.
				_pose(unit,2,TAU*phase/20.)
				for j in rig.legs.size():
					var height:float=(rig.legs[j].global_transform*rig.soles[j]).y
					check(height>=-.005 and height<.201,id+" feet meet the floor")
		unit._age=.014
		unit._run_progress=0.
		unit.preview_yaw=(1. if i%n==0 else -1.)*(.23 if id in ["night_monkey","wisp","night_eagle","dark_beetle","light_beetle"] else .64)
		_pose(unit,0)
	await _capture(title,actors)
	for heading_index in [0,1,2,3,4,5,6,7]:
		for unit in actors:
			unit.preview_yaw=0.
			unit._age=heading_index*.066
			_pose(unit,heading_index)
		await _capture(title+"-%d"%heading_index,actors)
	for hit in [-1.,1.]:
		for unit in actors:
			unit._hit=hit
			_pose(unit,1)
			check(unit.figure.body.position.z*hit>0.,unit.model+" responds to hit")
		await _capture(title+("-attack" if hit>0 else "-recoil"),actors)
	sheet.free()

func _families(stage: ColorRect) -> void:
	var actors:Array[Actor]=[]
	var factor:=minf(stage.size.x/960.,stage.size.y/720.)
	for j in FAMILIES.size():
		var row:Array=FAMILIES[j]
		var feet:int=-1
		for i in row.size():
			var id:String=row[i]
			var at:=stage.size*Vector2((.5+i)/row.size(),(.78+j%3)/3.)
			var unit:=_actor(stage,id,at,Actor.field_height(id)*2.20*factor)
			var rig:=unit.figure.local_pet
			if i==0: feet=rig.legs.size()
			check(rig.legs.size()==feet,id+" shares the gait of "+row[0])
			unit.preview=true
			unit.preview_yaw=.59
			_pose(unit,0)
			actors.append(unit)
			S.label(stage,Rect2(at+Vector2(-124,21*factor),Vector2(248,39)),Data.PETS[id].name,roundi(15*factor),S.INK,true,true)
		if j%3==2:
			await _capture("families-%d"%j,actors)
			for unit in actors: unit.free()
			for label in stage.find_children("*","Label",false,false): label.free()
			actors.clear()
