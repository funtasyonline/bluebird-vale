extends "res://tests/cast.gd"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	var studio:=_studio()
	studio.color=Color("f8efda")
	var roster: Array[Actor] = []
	var labels: Array = Data.PETS.keys()
	var player:=Data.new()
	const PER_ROW:=7
	var rows:=ceili(labels.size()/float(PER_ROW))
	for i in labels.size()+rows:
		var col:=i%(PER_ROW+1)
		var row:=floori(i/float(PER_ROW+1))
		var pos:=Vector2((col+.5)*studio.size.x/(PER_ROW+1),(row+.70)*studio.size.y/rows)
		var id: String = "human" if not col else labels[PER_ROW*row+col-1]
		var model:=_actor(studio,id,pos,Actor.field_height(id)*1.21,player)
		roster.append(model)
		var tag:=S.label(studio,Rect2(pos.x-60,pos.y+14,120,20),Data.PETS[id].name if col else "Traveler",13,S.INK,true,true)
		tag.add_theme_constant_override("outline_size",0)
	for face: int in [0,1,2,5]:
		for a in roster: _pose(a,face)
		await process_frame
		await shot("size-%d"%face)
		if DisplayServer.get_name()=="headless": continue
		for a in roster:
			var box:=a.portrait.get_texture().get_image().get_used_rect()
			var dims := Vector2(box.size) * a.art.scale
			check(dims.x > 0 and dims.y > 0,a.model+" is visible")
			if a.model in ["earth_butterfly","fire_crab","angel_butterfly","dark_beetle","light_beetle","light_mouse","wisp"]:
				check(dims.length() > 56.,a.model+" remains readable at heading "+str(face))
	studio.free()
	print("Field scale: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
