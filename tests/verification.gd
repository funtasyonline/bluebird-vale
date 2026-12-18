extends "res://tests/playtest.gd"
## Run via services/check_client.py. No outbound email.
const Account = preload("res://scripts/local_account.gd")

func _wait(entry) -> void:
	var timeout := Time.get_ticks_msec()+15000
	while entry.pending and not entry.working.is_started() and Time.get_ticks_msec()<timeout:
		OS.delay_msec(5)
		await process_frame

func run() -> void:
	test_dir=OS.get_temp_dir().path_join("mail-check-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	var mailbox:=OS.get_environment("FUNTASY_TEST_INBOX")
	if mailbox.is_empty():
		print("Use services/check_client.py to run against the test inbox")
		finish()
		return
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var login=game.entry
	var path:=Account.location("Rose")
	press(login,"Create an account")
	login.name_edit.text="Rose"
	login.password.text="local test fixture"
	login.email.text="rose@example.invalid"
	press(login,"Send code")
	await _wait(login)
	check(login.challenge!="" and not FileAccess.file_exists(path),"Sending code does not open account")
	var code:=FileAccess.get_file_as_string(mailbox)
	check(code.length()==6,"Test mailbox received six digits")
	login.email.text="111111" if code!="111111" else "222222"
	press(login,"Verify")
	await _wait(login)
	check(not FileAccess.file_exists(path) and login.stage=="login","Wrong code rejected")
	login.email.text=code
	press(login,"Verify")
	await _wait(login)
	await wait_for_login()
	var stored:=FileAccess.get_file_as_bytes(path)
	check(stored.size()==81 and stored[48]==1 and login.stage=="realm","Verified signup reaches server screen")
	if stored.size()==81:
		var file:=FileAccess.open(path,FileAccess.WRITE)
		file.store_buffer(stored.slice(0,48))
		file.close()
		press(login,"Sign out")
		await login_for_test("Rose")
		check(FileAccess.get_file_as_bytes(path).size()==48,"Legacy local password still works")
	finish()
