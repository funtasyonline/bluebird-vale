extends "res://tests/skill_field.gd"
## godot --resolution 1024x768 --fixed-fps 30 --script res://tests/prayer_preview.gd -- --frames=<folder> --shots=<stills>
## Render the live field action and export its sound alongside the numbered PNGs.
const INTRO := 15
const OUTRO := 17
var frame := 0
var frames := ""

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="): frames = arg.trim_prefix("--frames=")
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	for path in [frames,shots]:
		if path.is_empty(): continue
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(path) != OK:
			push_error("Capture needs a graphical display and a writable output directory.")
			quit(1)
			return
	test_dir = OS.get_temp_dir().path_join("funtasy-prayer-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create a disposable save folder.")
		quit(1)
		return
	Data.save_root = test_dir
	root.gui_disable_input = true
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await _record()
	game.cue.stop()
	game.cue.stream = null
	# Fixed-fps rendering can finish before the audio thread has mixed the stop.
	if DisplayServer.get_name() != "headless":
		var drain_until := Time.get_ticks_msec() + 100
		while Time.get_ticks_msec() < drain_until: await process_frame
	finish()

func _record() -> void:
	var p := _traveler("")
	p.hero_name = "Iris"
	p.race = "Elf"
	p.feminine = true
	p.look = 1
	p.level = 9
	p.growth = [0,0,18,0,0,6]
	p.preferences.objective = false
	p.preferences.names = false
	p.set_pet_role(p.pet,"rest",false)
	p.spot = Vector2(1692,1420)
	# Cross a normal five-minute recovery boundary while the cast is visible.
	p.minutes = 8*60+3
	p.rest()
	p.mp = 0
	check(p.assign_slot(0,0,"cast:prayer",false),"Bind Prayer to the first slot")
	game.enter_world(p)
	game.hud.set_map(2)
	game.world.hero.facing = 1
	game.world.camera.offset = Vector2(0,-47)
	game.world.set_field_zoom(1.45)
	await _settle()
	check(game.world.hero.position == p.spot and game.hud.bar.is_visible_in_tree(),"Stand by the lily pond")
	var outfit: Array = game.world.hero.appearance.duplicate(true)
	for i in INTRO:
		await _capture("before" if i == 0 else "")
		if errors: return
	var hp := p.hp
	print("Prayer audio starts at frame %05d" % frame)
	game.hud.bar.activate(0)
	var casts := _prayer_casts()
	if not check(casts.size() == 1 and p.hp == hp-p.prayer_cost(),"Shortcut starts one Prayer cast"): return
	var pose := 0.0
	var elapsed := 0.0
	while is_instance_valid(casts[0]) and elapsed < 6.0:
		var still: String = {12:"gather",32:"rise",46:"angels",62:"light"}.get(frame-INTRO,"")
		await _capture(still)
		if errors: return
		pose = maxf(pose,game.world.hero.prayer_pose)
		elapsed += game.get_process_delta_time()
	check(_prayer_casts().is_empty() and pose > 0.5,"Complete the Prayer gesture and remove the effect")
	for i in OUTRO:
		await _capture("after" if i == OUTRO-1 else "")
		if errors: return
	check(is_zero_approx(game.world.hero.prayer_pose),"Return to the idle pose")
	check(game.world.hero.appearance == outfit,"Restore the staff and spellbook after Prayer")
	check(game.modal == null and game.hud.panels.windows.is_empty(),"No window obscures the cast")
	if not frames.is_empty():
		var sample: AudioStreamWAV = game.cue.samples.get("prayer")
		var wav := frames.path_join("prayer.wav")
		if check(sample != null and not FileAccess.file_exists(wav), "Fresh path and Prayer sample"):
			check(sample.save_to_wav(wav) == OK,"Write Prayer audio")
	print("Prayer frames 00000–%05d (%d cast frames)" % [frame-1,frame-INTRO-OUTRO])

func _capture(still: String) -> void:
	if DisplayServer.get_name() == "headless":
		await process_frame
	else:
		await RenderingServer.frame_post_draw
		if not frames.is_empty() or (still != "" and not shots.is_empty()):
			var image := root.get_texture().get_image()
			if not check(image != null and not image.is_empty(),"Read Prayer frame"): return
			if not frames.is_empty():
				var path := frames.path_join("%05d.png" % frame)
				if not check(not FileAccess.file_exists(path),"Use a fresh folder, frame already exists at " + path): return
				check(image.save_png(path) == OK,"Write " + path)
			if still != "" and not shots.is_empty():
				check(image.save_png(shots.path_join("prayer-" + still + ".png")) == OK,"Write " + still)
				print("  %05d prayer-%s" % [frame,still])
	frame += 1
