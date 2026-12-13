extends SceneTree
## godot --fixed-fps 30 --script res://tests/work_preview.gd -- --frames=<folder> --shots=<folder>
## A four-second cycle of the live traveler rigs. Either output is optional.
## The 1920 × 1440 render target is independent of the size of the preview window.
const Actor = preload("res://scripts/actor.gd")
const Data = preload("res://scripts/profile.gd")
const Work = preload("res://scripts/work_skills.gd")
const FishingLine = preload("res://scripts/fishing_line.gd")
const S = preload("res://scripts/skin.gd")
const SURFACES = preload("res://assets/vale/surfaces.png")
const STONEWORK = preload("res://assets/vale/stonework.webp")
const SIZE := Vector2i(1920,1440)
const FPS := 30
const COUNT := 4*FPS
const COLUMNS := 6
const STILL := 18
var stage: SubViewport
var backdrop: Node2D
var glow := GradientTexture2D.new()
var actors: Array[Actor] = []
var frames := ""
var shots := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="): frames = arg.trim_prefix("--frames=")
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var headless := DisplayServer.get_name()=="headless"
	for path in [frames,shots]:
		if path.is_empty(): continue
		if headless or DirAccess.make_dir_recursive_absolute(path)!=OK:
			push_error("Image capture needs a display and a writable folder.")
			quit(1)
			return
	_setup()
	if actors.size()!=30:
		push_error("Expected 30 trades in the lineup.")
		quit(1)
		return
	await process_frame
	for frame in COUNT:
		# Step every worker on the same clock, even when encoding takes longer
		# than a frame. Leave the actual work, tool and rod poses to the game.
		var t := float(frame)/FPS
		for actor in actors:
			actor.work_time = t
			actor._age = t
			actor._pose()
		if headless:
			await process_frame
			continue
		await RenderingServer.frame_post_draw
		if not frames.is_empty() and not _write(frames.path_join("%05d.png" % frame)): return
		if frame==STILL and not shots.is_empty() and not _write(shots.path_join("work-skills.png")): return
	print("Work Skills • %d trades • %d frames at %d fps" % [actors.size(),COUNT,FPS])
	quit()

func _write(path: String) -> bool:
	var image := stage.get_texture().get_image()
	if image==null or image.is_empty() or FileAccess.file_exists(path) or image.save_png(path)!=OK:
		push_error("Could not save a fresh frame to "+path)
		quit(1)
		return false
	return true

func _setup() -> void:
	stage = SubViewport.new()
	stage.size = SIZE
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var preview := TextureRect.new()
	root.add_child(preview)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.texture = stage.get_texture()
	backdrop = Node2D.new()
	stage.add_child(backdrop)
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1,.5)
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("#44788899"),Color("#244a6600")])
	backdrop.draw.connect(_draw_studio)
	S.label(backdrop,Rect2(0,19,SIZE.x,55),"Work Skills",40,S.CREAM,true,true)
	S.label(backdrop,Rect2(35,29,250,36),"FUNTASY ONLINE",20,S.GOLD,true,true)
	S.label(backdrop,Rect2(1635,29,250,36),"GION   ·   30 TRADES",18,S.GOLD,true,true)
	for id in Work.NAMES:
		var i := actors.size()
		var foot := _foot(i)
		var p := Data.new()
		var row := floori(float(i)/COLUMNS)
		var slot := (i+row)%COLUMNS
		var model: String = ["human","elf","human","dwarf","elf","dwarf"][slot]
		p.feminine = slot in [1,2,5]
		p.look = row%2 if model!="human" else 0
		p.job = ["Journeyman","Diviner","Soldier"][slot%3]
		p.hair_color = Color(["#74381f","#d9a350","#513447","#9a492b","#d2b88c","#92392e"][(i+3*row)%6])
		p.skin_color = Color(["#efbd95","#ab664d","#f2b98d","#d59463"][(i+row)%4])
		p.equipment = {"chest":"armour","feet":"boots"}
		var actor := Actor.new()
		backdrop.add_child(actor)
		actor.set_process(false)
		actor.position = foot+Vector2(76 if id=="fishing" else 20,0)
		actor.facing = 7
		actor.work_skill = id
		actor.setup(model,140 if model=="dwarf" else 150,(slot+row)%3,p)
		if id=="fishing": actor.add_child(FishingLine.new(actor,Vector2(-180,18)))
		actors.append(actor)
		S.label(backdrop,Rect2(foot+Vector2(-152,39),Vector2(304,29)),Work.NAMES[id],21,S.CREAM,true,true)
		S.label(backdrop,Rect2(foot+Vector2(-152,67),Vector2(304,23)),Work.TOOLS[id],17,Color("#9be4d7"),true)

func _foot(index: int) -> Vector2:
	return Vector2(185+310*(index%COLUMNS),247+264*floori(float(index)/COLUMNS))

func _draw_studio() -> void:
	var bounds := Rect2(Vector2.ZERO,SIZE)
	backdrop.draw_rect(bounds,Color("#0e1c2e"))
	backdrop.draw_rect(bounds.grow(-10),Color("#c19b61"),false,2)
	backdrop.draw_rect(bounds.grow(-15),Color("#69523c"),false,1)
	for side in [-1,1]:
		var start := Vector2(960+150*side,47)
		backdrop.draw_line(start,start+Vector2(510*side,0),Color("#b99968"),2)
		for x in [0,510]:
			backdrop.draw_set_transform(start+Vector2(x*side,0),PI/4)
			backdrop.draw_rect(Rect2(-5,-5,10,10),S.GOLD)
		backdrop.draw_set_transform(Vector2.ZERO)
	for i in actors.size():
		var foot := _foot(i)
		backdrop.draw_texture_rect(glow,Rect2(foot-Vector2(162,175),Vector2(324,236)),false)
		_draw_ground(foot,actors[i].work_skill)

func _draw_ground(foot: Vector2, id: String) -> void:
	# Cut an oval from the same tile atlases as the field. The pond extends
	# past the angler's feet so the float lands in water throughout the cast.
	var field: bool = id in Work.GROUPS.Gathering
	var atlas := SURFACES if field or id in Work.GROUPS.Equipment else STONEWORK
	var tile := Vector2.ZERO
	if id in Work.GROUPS.Equipment: tile.y = .5
	if id in Work.GROUPS.Weapons: tile.x = .5
	var center := foot
	if id=="fishing":
		backdrop.draw_set_transform(foot+Vector2(-50,10),0,Vector2(1,.29))
		backdrop.draw_circle(Vector2.ZERO,96,Color("#6fbcb4"),true,-1,true)
		backdrop.draw_circle(Vector2.ZERO,93,Color("#247a91"),true,-1,true)
		center += Vector2(70,0)
	var radius := 67 if id=="fishing" else 105
	backdrop.draw_set_transform(center,0,Vector2(1,28./radius))
	backdrop.draw_circle(Vector2(0,radius*.22),radius,Color("#422e2c"),true,-1,true)
	backdrop.draw_circle(Vector2(0,radius*.13),radius,Color("#9d6b42"),true,-1,true)
	backdrop.draw_circle(Vector2.ZERO,radius,Color("#eed092"),true,-1,true)
	var ring := PackedVector2Array()
	var uv := PackedVector2Array()
	for step in 64:
		var v := Vector2.from_angle(TAU*step/64.)
		ring.append(v*.97*radius)
		uv.append(tile+Vector2(.25,.25)+v*Vector2(.23,.16))
	backdrop.draw_colored_polygon(ring,Color("#daeadf"),uv,atlas)
	backdrop.draw_set_transform(Vector2.ZERO)
