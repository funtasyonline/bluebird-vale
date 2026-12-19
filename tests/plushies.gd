extends SceneTree
## Validate framing over a full turn, including angles between the preview
## shots. Use a graphical driver and -- --shots=path for contact sheets.
const Plush = preload("res://scripts/plush_model.gd")
const Pets = preload("res://scripts/pet_stats.gd")
const ATLAS = preload("res://assets/keepsakes/plushies.png")
const TILE = 192

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	var sheets: Array[Image] = []
	if not shots.is_empty() and DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(shots)
		for i in 8:
			sheets.append(Image.create_empty(TILE*5,TILE*4,false,Image.FORMAT_RGBA8))
	var failures := 0
	if not Pets.SPECIES.has_all(Plush.INDEX) or Plush.INDEX.size()!=Pets.SPECIES.size():
		push_error("Every species needs a shelf model.")
		failures+=1
	var atlas: Image
	if not sheets.is_empty(): atlas=ATLAS.get_image()
	var points := {}
	for i in Plush.INDEX.size():
		var stage := Plush.stage(Plush.INDEX[i],TILE)
		root.add_child(stage)
		var doll: Node3D = stage.get_node("Plush")
		var camera: Camera3D = stage.get_camera_3d()
		var elevation := camera.basis.y
		var center := camera.position.dot(elevation)
		var extent := 0.
		for part: MeshInstance3D in doll.get_children():
			if not points.has(part.mesh):
				points[part.mesh]=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in points[part.mesh]:
				var p: Vector3 = part.transform*vertex
				var radius := Vector2(p.x,p.z).length()
				# At either end of one diameter the vertex is closest to
				# a horizontal frame edge, at a quarter turn to a vertical one.
				var height := absf(p.y*elevation.y-center)+absf(elevation.z)*radius
				extent=maxf(extent,maxf(radius,height))
		if extent >= camera.size*.49:
			push_error("%s needs a camera span greater than %.3f" % [Plush.INDEX[i],extent/.49])
			failures+=1
		if atlas:
			await RenderingServer.frame_post_draw
			var cell := i+preload("res://scripts/keepsakes.gd").ART_OFFSET
			var tile := atlas.get_region(Rect2i(Vector2i(cell%5,cell/5)*256,Vector2i.ONE*256))
			if not _matches(tile,stage.get_texture().get_image()):
				push_error("%s has a stale inventory tile" % Plush.INDEX[i])
				failures+=1
		for j in sheets.size():
			doll.rotation.y=-j*TAU/8.
			stage.render_target_update_mode=SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var frame := stage.get_texture().get_image()
			if frame.get_used_rect().size.y<TILE*.53:
				push_error("%s has no full-size turntable image" % Plush.INDEX[i])
				failures+=1
			sheets[j].blit_rect(frame,Rect2i(0,0,TILE,TILE),Vector2i(i%5,i/5)*TILE)
		stage.queue_free()
		await process_frame
	for j in sheets.size():
		if sheets[j].save_png(shots.path_join("plush-%d.png"%j))!=OK:
			failures+=1
	print("Checked %d plushies across a full rotation. %d failures."%[Plush.INDEX.size(),failures])
	quit(1 if failures else 0)

# Compare small silhouettes to tolerate driver-specific antialiasing, lighting
# and the difference in resolution between inventory and turntable renders.
func _matches(tile: Image, stage: Image) -> bool:
	const SIDE := 32
	for picture in [tile,stage]:
		picture.resize(SIDE,SIDE,Image.INTERPOLATE_LANCZOS)
	var difference := 0.
	for y in SIDE:
		for x in SIDE:
			difference+=absf(tile.get_pixel(x,y).a-stage.get_pixel(x,y).a)
	return difference/(SIDE*SIDE)<.02
