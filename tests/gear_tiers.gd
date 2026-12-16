extends "res://tests/cast.gd"
## godot --resolution 1200x852 --fixed-fps 60 --script res://tests/gear_tiers.gd -- --shots=path
const Panels = preload("res://scripts/panels.gd")
const OUTFITS := {
	"Soldier":["helm","armor","shield","sword","gauntlets","boots"],
	"Diviner":["hat","robe","wand","pendant","gloves","shoes"],
	"Journeyman":["hat","jerkin","pendant","ring","gloves","shoes"]
}
var panels := Panels.new()

func _check_icons() -> void:
	for shop in Data.ShopGear.LINES.values():
		for line in shop:
			var designs := []
			for level in Data.ShopGear.LEVELS:
				var id := "shop_%s_%d" % [line,level]
				var icon := panels.item_icon(id)
				if not check(icon != null,"Inventory icon for " + id): continue
				check(panels.item_icon(id + "#1") == icon,"Duplicate keeps the same icon for " + id)
				if DisplayServer.get_name() == "headless": continue
				var image := icon.get_image()
				if not check(image != null and image.get_used_rect().has_area(),"Visible art for " + id): continue
				image.clear_mipmaps()
				image.resize(30,30,Image.INTERPOLATE_LANCZOS)
				var signature := hash(image.get_data())
				check(signature not in designs,"Distinct at inventory size " + id)
				designs.append(signature)

func _outfit(stage: Control, center: Vector2, row: int, level: int) -> Actor:
	var p := Data.new()
	p.job = OUTFITS.keys()[row]
	p.race = Data.RACES[row]
	p.feminine = row == 1
	p.level = level
	var items: Array = OUTFITS[p.job]
	var grid := center + Vector2(17,-47)
	S.label(stage,Rect2(grid-Vector2(0,34),Vector2(152,27)),p.job,18,S.INK,true,true)
	for i in items.size():
		var id := "shop_%s_%d" % [items[i],level]
		check(p.can_equip(id),p.job + " can wear " + id)
		p.equipment[Data.ShopGear.ITEMS[id].slot] = id
		var tile := grid + Vector2(52*(i%3),52*floori(i/3.0))
		S.plate(stage,Rect2(tile,Vector2(48,48)),"slot")
		S.tex(stage,Rect2(tile+Vector2(3,3),Vector2(42,42)),panels.item_icon(id))
	var actor := Actor.new()
	stage.add_child(actor)
	actor.position = center + Vector2(-82,92)
	var kind := p.race.to_lower()
	actor.setup(kind,174 * Actor.field_height(kind) / Actor.field_height("human"),p.dye,p)
	_enlarge_portrait(actor,2)
	actor.preview_yaw = [-.26,.45,-.45][row]
	_pose(actor,0)
	return actor

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		quit(1)
		return
	panels.profile = Data.new()
	_check_icons()
	root.content_scale_size = Vector2i(1200,852)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stage := _studio()
	stage.color = Color("f6eedf")
	stage.draw.connect(func():
		for y in [50,328,578,828]:
			stage.draw_line(Vector2(26,y),Vector2(1174,y),Color("d3bc93"),1.0)
	)
	S.label(stage,Rect2(0,4,1200,42),"Gion equipment",26,S.INK,true,true)
	var actors: Array[Actor] = []
	for col in Data.ShopGear.LEVELS.size():
		var level: int = Data.ShopGear.LEVELS[col]
		var x := 210+390*col
		S.label(stage,Rect2(x-180,56,360,28),"Level %d" % level,20,S.INK,true,true)
		for row in OUTFITS.size():
			actors.append(_outfit(stage,Vector2(x,204+250*row),row,level))
	await _capture("gear-tiers",actors)
	if DisplayServer.get_name() != "headless":
		var looks := {}
		for actor in actors:
			var signature := hash(actor.portrait.get_texture().get_image().get_data())
			check(not looks.has(signature),"Worn tiers differ on " + actor.model)
			looks[signature] = true
	stage.free()
	panels.free()
	print("Gear tiers: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
