extends "res://tests/playtest.gd"
func click_caption(parent, text):
	for b in parent.find_children("*","Button",true,false):
		if b.text==text and b.is_visible_in_tree() and not b.disabled:
			await click_control(b)
			return
	check(false,"No button "+text)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("bluebird-resize-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await click_caption(game.entry,"Display")
	check(game.display.is_open(),"Display settings open before sign-in")
	await tap(KEY_ESCAPE)
	await login_for_test()
	if game.entry.test_all_skills: await click_caption(game.entry,"On")
	await click_caption(game.entry,"Display")
	check(game.display.is_open(),"Display settings available during sign-in")
	await tap(KEY_ESCAPE)
	await click_caption(game.entry,"SnowWhite")
	await click_caption(game.entry,"START")
	check(game.world!=null,"All real buttons from title to town")
	await click_control(game.hud.conversation.icons[8])
	await click_caption(game.hud.tools.frame,"Display")
	check(game.display.is_open() and game.world.blocked,"Display menu pauses field input")
	await shot("display")
	var frame_height: float = root.get_visible_rect().size.y / game.world.camera.zoom.y
	await click_caption(game.display,"Large")
	await process_frame
	check(is_equal_approx(root.get_visible_rect().size.y/game.world.camera.zoom.y,frame_height),"UI size leaves world framing unchanged")
	await click_caption(game.display,"110%")
	check(is_equal_approx(game.world.camera.zoom.y,1.1),"Zoom independent of large HUD")
	await tap(KEY_I)
	check(game.hud.panels.windows.is_empty(),"Inventory shortcut blocked behind Display")
	await click_caption(game.display,"Done")
	check(not game.world.blocked and not game.display.is_open(),"Closing Display restores field input")
	await floor_click(Vector2(712,566))
	await until_still()
	check(game.world.hero.position.is_equal_approx(Vector2(712,566)),"Ground aligned at 110 percent")
	game.dispatch("display")
	await click_caption(game.display,"Balanced")
	await click_caption(game.display,"100%")
	await tap(KEY_ESCAPE)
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
		var viewport: ScrollContainer = game.hud.panels._bag_view
		viewport.scroll_vertical = 100000
		check(viewport.scroll_vertical>0,"Scroll after resize")
		viewport.scroll_vertical = 0
		check(viewport.scroll_vertical==0,"Return to first row")
		var bar = game.hud.bar
		var chat = game.hud.conversation
		check(chat.recipient.get_global_rect().end.x < bar.slots[0].get_global_rect().position.x,"Whisper field clears slot one")
		check(bar.slots[7].get_global_rect().end.x<=s.x,"Last skill slot stays on screen")
		check(game.hud.xp.get_global_rect().end.x < game.hud.requests.Party.get_global_rect().position.x-40,"XP clears pigeon mail")
		check(absf(game.hud.quest.get_global_rect().get_center().x-s.x/2)<1.1,"Objective centered")
		check(is_equal_approx(s.y/game.world.camera.zoom.y,600.),"Fixed scale after resize")
		check(not game.hud.map_panel.get_global_rect().intersects(game.hud.panels.windows.status.get_global_rect()),"Map clears Attributes")
		check(not chat.mask.get_global_rect().intersects(game.hud.panels.windows.status.get_global_rect()),"Attributes clear chat history")
		check(chat.mask.get_global_rect().end.x < s.x*.5-80,"Chat leaves the gate visible")
	game.hud.panels.close_all()
	if "--large" in OS.get_cmdline_user_args():
		await _large_displays()
	check(not game.hud.quest.visible,"No objective before the first conversation")
	var mark = game.world.quest_marks.head
	check(mark.is_visible_in_tree() and mark.state=="!","Jeff offers the tutorial above his name")
	check(game.world._at(mark.get_global_rect().get_center())=="head","Clicking the sign targets Jeff")
	await _visit("head",true)
	await answer_head(1,1)
	check(not mark.visible,"An accepted quest no longer shows as new")
	check(game.profile.quest=="active","Objective walk and accept via UI")
	await click_control(game.hud.quest)
	await until_still()
	check(game.profile.area=="dungeon","Use objective to enter dungeon")
	await click_control(game.hud.quest)
	await until_still()
	await click_caption(game.modal,"Continue")
	check(game.profile.bag_slots.has("gion_wand"),"Claim reward by clicking objective")
	# Allow the chest reward sound to finish before tearing down the audio player.
	while game.cue.playing: await process_frame
	await process_frame
	finish()

# Use borderless client sizes to exercise render targets beyond the desktop.
func _large_displays() -> void:
	var original := root.size
	var borderless := root.borderless
	root.borderless = true
	for pixels in [Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160),Vector2i(800,1024)]:
		root.size = pixels
		for i in 5: await process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().get_size()==pixels,"Rendered image dimensions "+str(pixels))
		var field: Vector2 = root.get_visible_rect().size/game.world.camera.zoom
		for density in ["Compact","Large","Balanced"]:
			game.display._select(density)
			for i in 3: await process_frame
			var view := root.get_visible_rect().size
			# EXPAND rounds the longer dimension to a whole logical pixel.
			check((view/game.world.camera.zoom).distance_to(field)<1.0,"Stable framing at "+str(pixels))
			check(absf(game.hud.quest.get_global_rect().get_center().x-view.x*.5)<1.1,"Objective on centerline")
			check(game.hud.bar.get_global_rect().end.x<=view.x,"Action bar fits")
			if pixels.x==3840 or density=="Balanced":
				await shot(str(pixels.x)+"-"+density)
		var start: Vector2 = game.world.hero.position
		var target := start+Vector2(55,7)
		await floor_click(target)
		await until_still()
		check(game.world.hero.position.distance_to(target)<.1,"Pointer alignment at "+str(pixels))
		game.world.relocate(start)
		await _settle()
	root.borderless = borderless
	root.size = original
	for i in 5: await process_frame
