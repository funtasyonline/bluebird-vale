extends SceneTree
## One transparent inventory atlas rendered directly from the rotatable
## shelf models. Run after importing the project using a graphical driver.
## godot --path . --script res://docs/cast/print_plush.gd
const Plush=preload("res://scripts/plush_model.gd")
const TILE=256

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("A graphical render is needed to bake the doll atlas.")
		quit(1)
		return
	var rows:=ceili(Plush.INDEX.size()/5.)
	var atlas:=Image.create_empty(5*TILE,rows*TILE,false,Image.FORMAT_RGBA8)
	for i in Plush.INDEX.size():
		var view:=Plush.stage(Plush.INDEX[i],TILE*2)
		root.add_child(view)
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		image.resize(TILE,TILE,Image.INTERPOLATE_LANCZOS)
		var box:=image.get_used_rect()
		print(Plush.INDEX[i]," ",box)
		atlas.blit_rect(image,Rect2i(0,0,TILE,TILE),Vector2i(i%5,i/5)*TILE)
		view.queue_free()
		await process_frame
	var out:="res://assets/keepsakes/plushies.png"
	if OS.get_cmdline_user_args(): out=OS.get_cmdline_user_args()[0]
	quit(atlas.save_png(out))
