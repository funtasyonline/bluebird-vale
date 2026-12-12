extends "res://tests/playtest.gd"
func click_caption(parent, text):
	for b in parent.find_children("*","Button",true,false):
		if b.text==text and b.is_visible_in_tree() and not b.disabled:
			await click_control(b)
			return
	check(false,"No button "+text)

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("bluebird-resize-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await click_caption(game.entry,"SnowWhite")
	await click_caption(game.entry,"Sign in")
	await click_caption(game.entry,"Create")
	await click_caption(game.entry,"START")
	check(game.world!=null,"All real buttons from title to town")
	await tap(KEY_I)
	await tap(KEY_Z,true)
	for new_size in [Vector2i(1280,720),Vector2i(800,600),Vector2i(1024,768)]:
		root.size=new_size
		for frame in 20: await process_frame
		var s:=root.get_visible_rect().size
		print(new_size," viewport ",s)
		check((root.size-new_size).length()<2,"Resolution applied")
		for key in ["bag","status"]:
			var panel:Panel = game.hud.panels.windows[key]
			check(Rect2(Vector2.ZERO,s).encloses(panel.get_global_rect()),key+" stays on screen")
		await click_control(game.hud.panels.page_buttons[2])
		check(game.hud.panels.bag_page==2,"Page after resize")
		await click_control(game.hud.panels.page_buttons[0])
		check(game.hud.panels.bag_page==0,"Return page after resize")
		var bar = game.hud.bar
		var chat = game.hud.conversation
		check(chat.recipient.get_global_rect().end.x < bar.slots[0].get_global_rect().position.x,"Whisper field clears slot one")
		check(bar.slots[7].get_global_rect().end.x<=s.x,"Last skill slot stays on screen")
		check(game.hud.xp.get_global_rect().end.x < game.hud.requests.Party.get_global_rect().position.x-40,"XP clears pigeon mail")
		check(absf(game.hud.quest.get_global_rect().get_center().x-s.x/2)<1.1,"Objective centered")
	game.hud.panels.close_all()
	await click_control(game.hud.quest)
	await until_still()
	await click_caption(game.modal,"Accept quest")
	check(game.profile.quest=="active","Objective walk and accept via UI")
	await click_control(game.hud.quest)
	await until_still()
	check(game.profile.area=="dungeon","Use objective to enter dungeon")
	await click_control(game.hud.quest)
	await until_still()
	await click_caption(game.modal,"Continue")
	check(game.profile.bag_slots.has("weapon"),"Claim reward by clicking objective")
	# Allow the chest reward sound to finish before tearing down the audio player.
	while game.cue.playing: await process_frame
	await process_frame
	finish()
