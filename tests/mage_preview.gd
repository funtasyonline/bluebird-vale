extends "res://tests/playtest.gd"
## godot --resolution 1280x960 --fixed-fps 30 --script res://tests/mage_preview.gd -- --frames=<folder> --shots=<stills>
## A continuous 00000.png sequence, with no field transitions or counterattacks.
## The two WAV files start at the zero-based release frames in the output log.
## Either output is optional. Without output flags this checks the casts headlessly.
const Arena = preload("res://scripts/arena.gd")
const MageCast = preload("res://scripts/mage_cast.gd")
const SPELLS = ["fireball","blizzard"]
const SETUP_FRAMES := 15
var frames := ""
var frame := 0
var still := ""
var impacts: Array[String] = []
var release_frame := -1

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
	test_dir = OS.get_temp_dir().path_join("funtasy-mage-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		push_error("Cannot create an isolated save directory.")
		quit(1)
		return
	Data.save_root = test_dir
	root.gui_disable_input = true
	for slot in SPELLS.size():
		game = preload("res://scenes/Main.tscn").instantiate()
		root.add_child(game)
		await process_frame
		await _clip(slot)
		if errors: break
		game.free()
		await process_frame
	finish()

func _mage() -> Data:
	var p := Data.new()
	p.hero_name = "Iris"
	p.race = "Elf"
	p.feminine = true
	p.look = 1
	p.job = "Diviner"
	p.specialization = "Mage"
	p.level = 40
	p.equipment = p.starter_equipment()
	p.claimed.assign(Data.CHESTS)
	p.quest = "complete"
	p.egg_roll = "water_spider"
	p.hatched_species = p.egg_roll
	p.recruit(p.hatched_species)
	p.set_pet_role(p.pet,"rest",false)
	p.area = "village"
	p.spot = Vector2(3396,924)
	for i in SPELLS.size():
		check(p.assign_slot(0,i,"cast:" + SPELLS[i],false),"Assign " + SPELLS[i])
	p.rest()
	return p

func _clip(slot: int) -> void:
	var id: String = SPELLS[slot]
	game.enter_world(_mage())
	await process_frame
	game.encounter_size = 3
	await game.start_battle("wood_rat" if slot == 0 else "fire_beetle")
	var arena: Arena = game.arena
	if not check(arena != null and arena.fight.live_count() == 3, "One row of three enemies"): return
	# PNG encoding runs at machine speed. Keep the decision clock on the
	# recording timeline and compensate for the arena's six-event speedup.
	arena.use_clock(func(): return 0.0)
	arena.pace = 6.0 / 5.0
	arena.quick.activate(slot)
	if not check(arena.pending == "cast:" + id, "Targeting " + id): return
	var first := frame
	still = id + "-aim"
	for i in SETUP_FRAMES:
		await _draw_frame()
		if errors: return
	impacts.clear()
	arena.stage.impact.connect(func(event: Dictionary):
		if event.get("skill_id","") != id: return
		impacts.append(event.target)
		still = "%s-hit-%d" % [id,impacts.size()]
	)
	arena.commit_target(0)
	var cast: MageCast
	for child in arena.stage.get_children():
		if child is MageCast: cast = child
	if not check(is_instance_valid(cast) and cast.skill_id == id, "Started one " + id + " animation"): return
	var pace := arena.pace * clampf(5.0 / arena.fight.events.size(),.5,1.0)
	check(is_equal_approx(pace,1.0),"Playback matches original audio speed")
	release_frame = -1
	cast.released.connect(func():
		release_frame = frame
		still = id + "-release"
		print("%s release frame %05d, effective pace %.3f" % [id,frame,pace])
	)
	# The next action starts when the cast leaves the stage. Never render a
	# retaliation into the sequence, even if an effect's duration changes.
	for i in 300:
		await process_frame
		if not is_instance_valid(cast): break
		if release_frame >= 0 and frame == release_frame + 13:
			still = id + "-flight"
		await _draw_frame(cast)
		if errors: return
	check(not is_instance_valid(cast), "Finished " + id)
	check(release_frame >= first + SETUP_FRAMES and release_frame < frame, "Recorded " + id + " release")
	check(impacts == ["foe0","foe1","foe2"], "Each target hit once by " + id)
	if not frames.is_empty():
		var sample: AudioStreamWAV = arena.stage.sound.samples.get(id)
		var wav := frames.path_join(id + ".wav")
		if check(sample != null and not FileAccess.file_exists(wav), "Fresh output path and generated sample for " + id):
			check(sample.save_to_wav(wav) == OK, "Write " + wav)
	print("%s frames %05d–%05d (%d cast frames)" % [id,first,frame-1,frame-first-SETUP_FRAMES])
	await until_acted()
	# Let the audio driver release the last counterattack before teardown.
	arena.stage.sound.stop()
	await process_frame

func _draw_frame(cast: MageCast = null) -> void:
	if DisplayServer.get_name() == "headless":
		if cast == null: await process_frame
	else:
		var during_cast := cast != null
		await RenderingServer.frame_post_draw
		if during_cast and not is_instance_valid(cast): return
		if not frames.is_empty() or (still != "" and not shots.is_empty()):
			var image := root.get_texture().get_image()
			if not check(image != null and not image.is_empty(), "Captured a rendered frame"): return
			if not frames.is_empty():
				var path := frames.path_join("%05d.png" % frame)
				if not check(not FileAccess.file_exists(path), "Use a fresh folder, frame already exists at " + path): return
				check(image.save_png(path) == OK, "Write " + path)
			if still != "" and not shots.is_empty():
				check(image.save_png(shots.path_join(still + ".png")) == OK, "Write " + still)
				print("  %05d %s" % [frame,still])
	frame += 1
	still = ""
