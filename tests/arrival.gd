extends "res://tests/playtest.gd"
const Account = preload("res://scripts/local_account.gd")
const Actor = preload("res://scripts/actor.gd")
const S = preload("res://scripts/skin.gd")

func _lineup() -> void:
	var board := ColorRect.new()
	board.color=Color("#e8dfcc")
	root.add_child(board)
	board.size=root.get_visible_rect().size
	var zoom := minf(board.size.x/940.,board.size.y/600.)
	var tray := Control.new()
	board.add_child(tray)
	tray.position=(board.size-Vector2(940,600)*zoom)*.5
	tray.scale=Vector2.ONE*zoom
	S.label(tray,Rect2(0,8,940,40),"FUNTASY ONLINE    /    Character models",24,S.INK,true,true)
	for i in 4:
		S.label(tray,Rect2(116+204*i,50,204,28),("Male" if i<2 else "Female")+"    "+str(1+i%2),16,S.INK,true,true)
	for j in 3:
		var race: String=Data.RACES[j]
		S.label(tray,Rect2(10,132+171*j,124,32),race,18,S.INK,true,true)
		for i in 4:
			var p:=Data.new()
			p.race=race
			p.look=i%2
			p.feminine=i>=2
			var doll:=Actor.new()
			tray.add_child(doll)
			doll.preview=true
			doll.facing=0
			doll.position=Vector2(218+204*i,214+171*j)
			doll.setup(race.to_lower(),118 if j==2 else 132,p.dye,p)
			S.label(tray,Rect2(116+204*i,222+171*j,204,24),doll.figure.model_id,14,S.INK,true)
	await process_frame
	await shot("lineup")
	board.queue_free()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("fo-arrival-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root=test_dir
	check(Account.derive("password","salt".to_utf8_buffer(),2).hex_encode()=="ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43","Password verifier matches PBKDF2-SHA256 vector")
	# The lineup is a screenshot-only scene. The creator checks below
	# exercise all twelve previews through the actual model controls.
	if not shots.is_empty() and DisplayServer.get_name() != "headless":
		await _lineup()
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var e=game.entry
	check(e.stage=="login" and e.password.secret,"Launch at masked sign-in")
	press(e,"Start")
	check(e.stage=="login" and not e.working.is_started(),"Reject blanks")
	e.sign_in()
	e.name_edit.release_focus()
	check(e.layout==0,"Open Valley is the shipping layout")
	await shot("login-1")
	e.name_edit.text = "Hearth"
	e.password.text = "local test fixture"
	press(e,"Start")
	check(not FileAccess.file_exists(Account.location("Hearth")),"Sign in never creates an account")
	e.service = ""
	press(e,"Create an account")
	check(e.password.text=="local test fixture" and e.email.visible,"Shared registration fields")
	await shot("signup")
	e.email.text = "no_address"
	press(e,"Create")
	check(not e.working.is_started(),"Reject an invalid email")
	press(e,"Back")
	await login_for_test("Hearth")
	var file:=Account.location("hearth")
	check(FileAccess.file_exists(file) and FileAccess.get_file_as_bytes(file).size()==81,"Local salt and digest saved")
	var hash_before:=FileAccess.get_sha256(file)
	press(e,"Sign out")
	e.name_edit.text="hearth"
	e.password.text="an invalid test password"
	press(e,"Start")
	await wait_for_login()
	check(e.stage=="login" and FileAccess.get_sha256(file)==hash_before and e.password.text.is_empty(),"Wrong password cannot replace account")
	await login_for_test("Hearth")
	if e.test_all_skills: press(e,"On")
	press(e,"Server 01")
	check(e.stage=="create","First-time login enters creator")
	var seen:={}
	for race in 3:
		for sex in 2:
			await click_control(e.model_keys.Sex[sex])
			for model in 2:
				await click_control(e.model_keys.Looks[model])
				var id: String=e.preview.figure.model_id
				check(e.draft.race==Data.RACES[race] and e.draft.look==model and e.draft.feminine==(sex==1) and not seen.has(id),"Unique model "+id)
				seen[id]=true
		e.cycle("Race",1)
	check(seen.size()==12,"Twelve race, sex and model combinations")
	press(e,"EXIT")
	for i in 3:
		var p:=Data.new()
		p.local_profile="Hearth"
		p.slot=i
		p.race=Data.RACES[i]
		p.hero_name=["Tobi","Lucee","Teddy"][i]
		p.job=Data.JOBS[i]
		p.look=int(i==2)
		p.feminine=i==1
		p.rest()
		check(p.save_profile()==OK,"Create slot fixture")
	press(e,"Back")
	for i in 3:
		e.layout=i
		e.realm()
		await shot("server-"+str(i+1))
		press(e,"Server 01")
		check(e.stage=="slots" and e.pages.size()==3,"Existing account enters character selection")
		if i!=1:
			await click_control(e.find_child("NextSlot",true,false))
			check(e.selected==1,"Next character")
			var turn := InputEventMouseMotion.new()
			turn.relative=Vector2(58,0)*e.page.get_global_transform_with_canvas().get_scale()
			turn.button_mask=MOUSE_BUTTON_MASK_LEFT
			turn.position=e.focus_card.get_node("RotateTraveler").get_global_rect().get_center()
			root.push_input(turn,true)
			check(is_instance_valid(e.preview) and e.preview.facing==2,"Drag the selected traveler to turn")
		await shot("choose-"+str(i+1))
		if i!=1:
			press(e,"Delete")
			press(e,"Cancel")
			check(e.pages[1].hero_name=="Lucee","Cancel keeps selected model")
		press(e,"Back")
	e.slots()
	e.choose_slot(1)
	await process_frame
	check(game.profile.hero_name=="Lucee" and game.profile.feminine and game.profile.race=="Elf","Resume selected model")
	game.to_entry()
	await process_frame
	check(game.entry.stage=="realm" and game.entry.local_profile=="Hearth","Switch keeps account and returns to servers")
	press(game.entry,"Sign out")
	await login_for_test("Fresh traveler")
	press(game.entry,"Server 01")
	game.entry.cycle("Race",1)
	press(game.entry,"Female")
	await click_control(game.entry.model_keys.Looks[0])
	await shot("creator")
	press(game.entry,"START")
	await process_frame
	var fresh:=Data.new()
	fresh.local_profile="Fresh traveler"
	check(fresh.load_profile(0) and fresh.feminine and fresh.look==0 and fresh.race=="Elf","Model loads in a new profile")
	finish()
