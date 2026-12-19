extends SceneTree
const Lane = preload("res://scenes/SpringLane.tscn")
var out := ""
var failures := 0
var checks := 0
const HEADINGS := ["S","SE","E","NE","N","NW","W","SW"]
const SpringLane = preload("res://scripts/lane/spring_lane.gd")
var scene: SpringLane

func press(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	scene._unhandled_input(e)

func click(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.position = scene.camera.unproject_position(Vector3(at.x,SpringLane.Land.path_height(at),at.y))
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	scene._unhandled_input(e)

func inspect_party() -> void:
	var contacts:=2
	for i in range(1,scene.figures.size()): contacts+=scene.figures[i].local_pet.soles.size()
	check(scene.bodies.size()==4 and scene.soles.size()==contacts and contacts<=26,"body and footprint kernels")
	for i in scene.cast.size():
		var actor := scene.cast[i]
		var p := scene._position(i)
		check(is_equal_approx(actor.position.y,SpringLane.Land.path_height(p)),"on walking surface")
		check(scene.figures[i].scale.is_equal_approx(Vector3.ONE*SpringLane.Actor.METRES_PER_UNIT[scene.KINDS[i]]),"production scale")
		check(scene.camera.is_position_in_frustum(actor.position),"feet in frame")
		check(scene.camera.is_position_in_frustum(actor.position+Vector3.UP*(1.85 if i==0 else .88)),"head in frame")

# Measure actual rendered silhouettes against the screen, without rails and shadows.
func measure(angle: int) -> void:
	if DisplayServer.get_name()=="headless": return
	var heights := []
	for actor in scene.cast:
		var low := INF
		var high := -INF
		for part in actor.find_children("*","MeshInstance3D",true,false):
			if not part.is_visible_in_tree() or not part.mesh: continue
			var transform: Transform3D = scene.camera.global_transform.affine_inverse()*part.global_transform
			for surface in part.mesh.get_surface_count():
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for point in transform*vertices:
					low = minf(low,point.y)
					high = maxf(high,point.y)
		var height := (high-low)/scene.camera.size
		check(height>.031 and height<.23,"projected scale")
		heights.append(roundi(height*root.size.y))
	print(angle," degrees, cast pixel heights ",heights)

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func capture(label: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(out.path_join(label+".png"))==OK,label)
	print(label, " ",image.get_size())

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): out = arg.trim_prefix("--shots=")
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(out)
	scene = Lane.instantiate()
	scene.frozen = true
	root.add_child(scene)
	await process_frame
	check(scene.cast.size()==4,"four field models")
	for angle in [35,40,45]:
		scene.frame(angle,scene.FIELD)
		inspect_party()
		measure(angle)
		await capture("field-%d" % angle)
		scene.frame(angle,scene.DETAIL)
		inspect_party()
		await capture("detail-%d" % angle)
	scene.frame(35.,scene.FIELD)
	for i in HEADINGS.size():
		scene.orient(i)
		inspect_party()
		check(scene.facing==i,"orientation")
		await capture("heading-"+HEADINGS[i])
	scene.set_process(false)
	scene.frozen = false
	press(KEY_R)
	press(KEY_Q)
	check(scene.facing==2,"manual turn")
	press(KEY_E)
	press(KEY_3)
	check(scene.elevation==45. and scene.facing==1,"camera and turn")
	press(KEY_1)
	press(KEY_Z)
	check(scene.frame_height==scene.DETAIL,"inspection mode")
	press(KEY_Z)
	click(Vector2(-9.8,0))
	for i in 235:
		scene._process(1./60.)
		if i==158:
			inspect_party()
			check(scene.cast[0].position.y>.34,"walk on curved deck")
			await capture("crossing")
			scene.frame(35.,5.5)
			await capture("crossing-detail")
			scene.frame(35.,scene.FIELD)
	check(scene._position(0).distance_to(Vector2(-9.8,0))<.3,"cross brook")
	print("Trail: ",scene._position(0),scene._position(1),scene._position(2),scene._position(3))
	await capture("bank")
	for i in range(1,4):
		check(absf(scene._position(i).distance_to(scene._position(i-1))-1.04)<.11,"pet follows trail")
	inspect_party()
	click(Vector2(0,0))
	for i in 250: scene._process(1./60.)
	check(scene._position(0).length()<.4,"return over bridge")
	press(KEY_R)
	for i in scene.cast.size(): check(scene._position(i).is_equal_approx(scene.START[i]),"reset")
	print("Spring Lane: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
