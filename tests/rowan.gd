extends "res://tests/cast.gd"
## Render Rowan with the game's Actor, camera and materials. No saved profile.
## godot --resolution 1600x900 --fixed-fps 60 --script res://tests/rowan.gd -- --shots=path [--spin [--dressed]]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if not shots.is_empty() and DirAccess.make_dir_recursive_absolute(shots) != OK:
		push_error("Cannot create Rowan review directory")
		quit(1)
		return
	var stage := _studio()
	stage.material = Actor._ink("""
		void fragment() {
			float shade = smoothstep(.12,.79,length(UV - vec2(.43,.48)));
			float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
			COLOR = vec4(mix(vec3(.99,.947,.85),vec3(.77,.694,.597),shade) + (grain-.5)*.012,1.);
		}
	""")
	var p := Data.new()
	p.job = "Diviner"
	p.dye = 1
	var actor := _actor(stage,"human",stage.size * Vector2(.5,.86),stage.size.y * .78,p)
	_enlarge_portrait(actor,4)
	_pose(actor,1)
	check(actor.figure.is_rowan, "The Human base look loads Rowan")
	_check_vertex_paint(actor)
	await _capture("base",[actor])
	if args.has("--spin") and not shots.is_empty() and DisplayServer.get_name() != "headless":
		if args.has("--dressed"):
			p.equipment = p.starter_equipment()
			actor.setup("human",stage.size.y * .685,p.dye,p)
			_enlarge_portrait(actor,4)
			_pose(actor,1)
		for frame in 192:
			actor.figure.rotation.y = PI / 4 + TAU * frame / 192.0
			actor.portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
			actor.queue_redraw()
			await shot("turn-%03d" % frame)
	actor.free()
	p.equipment.clear()
	var lineup: Array[Actor] = []
	for i in 4:
		var foot := stage.size * Vector2(.125 + .25 * i,.745)
		var view := _actor(stage,"human",foot,stage.size.y * .51,p)
		_enlarge_portrait(view,3)
		_pose(view,[0,1,6,4][i])
		lineup.append(view)
	await _capture("turnaround",lineup)
	for view in lineup: view.free()
	p.equipment = p.starter_equipment()
	actor = _actor(stage,"human",stage.size * Vector2(.47,.88),stage.size.y * .705,p)
	_enlarge_portrait(actor,4)
	_pose(actor,1)
	await _capture("traveler",[actor])
	actor.free()
	lineup.clear()
	p.equipment.clear()
	for i in 4:
		if i > 0:
			p.job = ["Journeyman","Soldier","Diviner"][i-1]
			p.equipment = p.starter_equipment()
		var foot := stage.size * Vector2(.125 + .25 * i,.745)
		var view := _actor(stage,"human",foot,stage.size.y * .51,p)
		_enlarge_portrait(view,3)
		_pose(view,7 if i in [1,2] else 1)
		lineup.append(view)
	await _capture("wardrobe",lineup)
	for view in lineup: view.free()
	lineup.clear()
	for i in 3:
		p.job = Data.JOBS[i]
		p.equipment = p.starter_equipment()
		var foot := stage.size * Vector2([.206,.51,.828][i],.815)
		var view := _actor(stage,"human",foot,stage.size.y * .625,p)
		_enlarge_portrait(view,3)
		_pose(view,1 if p.job=="Diviner" else 7)
		lineup.append(view)
	await _capture("classes",lineup)
	for i in 3: _pose(lineup[i],3 if i == 1 else 5,PI/2)
	await _capture("classes-back",lineup)
	for i in 3: _pose(lineup[i],1 if i == 1 else 7,PI*1.5)
	await _capture("classes-stride",lineup)
	if not shots.is_empty() and DisplayServer.get_name() != "headless":
		for view in lineup: view.free()
		await _book_views(stage)
	stage.free()
	print("ROWAN: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)

# Inspect the book and custom grasp through the actual game camera.
func _book_views(stage: Control) -> void:
	var size := stage.size
	var actors: Array[Actor] = []
	for index in 3:
		var person := Data.new()
		person.job = "Diviner"
		person.dye = 1
		person.equipment = person.starter_equipment()
		var actor := _actor(stage,"human",Vector2.ZERO,140,person)
		actors.append(actor)
		_pose(actor,1)
		actor.figure.rotation.y = [.92,.14,-.96][index]
		actor.figure.pose(1.35,index == 1,.31,.79 if index == 2 else 0.0)
		var hold := actor.figure.body.find_child("BookHold",true,false) as Node3D
		if not check(hold != null,"Hold the spellbook in each pose"): continue
		var aim := hold.global_position - Vector3(0,.079,0)
		var camera := actor.portrait.get_camera_3d()
		var pitch: float = [.38,.06,-.24][index]
		camera.look_at_from_position(aim + Vector3(0,sin(pitch),cos(pitch))*8,aim,Vector3.UP)
		camera.size = .965
		actor.shadow.hide()
		actor.portrait.size = Vector2i(Vector2(size.x/3-2,size.y)*1.6)
		actor.portrait.render_target_update_mode = SubViewport.UPDATE_ONCE
		actor.art.offset = Vector2.ZERO
		actor.art.scale = Vector2(size.x/3-2,size.y) / Vector2(actor.portrait.size)
		actor.position = Vector2(size.x*index/3+1,size.y+160)
		actor.art.position.y = -actor.position.y
	await process_frame
	await shot("book-grip")
	for actor in actors: actor.free()

# The glTF exporter can silently replace painted data with uniform white.
# Inspect the imported mesh, including the brush mask used by the shader.
func _check_vertex_paint(actor: Actor) -> void:
	var cheek := false
	var roots := false
	var strokes := false
	for part: MeshInstance3D in actor.figure.head.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			if not part.mesh.surface_get_material(i): continue
			var swatch := part.mesh.surface_get_material(i).resource_name
			if swatch != "Skin" and swatch != "Hair": continue
			var colors = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
			if colors == null: continue
			for c: Color in colors:
				if swatch == "Skin":
					cheek = cheek or c.r - c.g > .10
				else:
					roots = roots or c.r < .80
					strokes = strokes or c.a < .50
	check(cheek,"Rowan retains the painted cheek tint")
	check(roots,"Rowan retains shadow between locks")
	check(strokes,"Rowan retains the hair highlight mask")
