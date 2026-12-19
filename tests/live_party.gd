extends "res://tests/playtest.gd"
const Main = preload("res://scenes/Main.tscn")
const FieldParty = preload("res://scripts/field_party.gd")

func _spawn(slot: int, point: Vector2):
	var p := Data.new()
	p.local_profile = "Table"
	p.slot = slot
	p.hero_name = ["Rowan","Elara","Bram"][slot]
	p.race = Data.RACES[slot]
	p.job = Data.JOBS[slot]
	p.equipment = p.starter_equipment()
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "village"
	p.spot = point
	p.rest()
	check(p.save_profile()==OK,"Save traveling hero")
	var other = Main.instantiate()
	if slot == 0: root.add_child(other)
	else:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(800,600)
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(viewport)
		viewport.add_child(other)
	other.enter_world(p)
	return other

func _frames(count := 16) -> void:
	for i in count: await process_frame

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("local-party-%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	var home := Vector2(3396,924)
	game = _spawn(0,home)
	var leader = _spawn(1,home+Vector2(42,0))
	var third = _spawn(2,home+Vector2(80,0))
	await _frames(30)
	var party: FieldParty = game.party
	if not check(party.peers.size() == 2,"Discover both local travelers"):
		finish()
		return
	game.dispatch("friends")
	var tools=game.hud.tools
	tools.frame.find_children("*","LineEdit",true,false)[0].text="Elara"
	press(tools.frame,"Add friend")
	await _frames()
	var row:Control=tools.frame.find_child("Presence",true,false).get_parent()
	check(row.get_node("Presence").text=="Online","Show a live friend's presence")
	await click_control(row,MOUSE_BUTTON_RIGHT)
	check(game.hud.conversation.recipient.text=="Elara" and game.hud.conversation.channel=="Whisper","Right click opens whisper")
	game._say("Whisper","Private","Elara")
	game._say("Global","Everyone","")
	game._say("Market","Trading","")
	await _frames()
	check(leader.logs.has(["Whisper","Rowan · Private"]) and not third.logs.has(["Whisper","Rowan · Private"]) and leader.profile.inbox.is_empty(),"Whispers arrive live and stay out of mail")
	check(third.logs.has(["Global","Rowan · Everyone"]) and leader.logs.has(["Market","Rowan · Trading"]),"Global and market reach live travelers")
	var target: Vector2 = leader.world.hero.position-Vector2(0,22)
	for key in Data.REQUESTS: game.hud.show_tool(key)
	check(not game.hud.tools.frame and not game.world.following,"Unselected action does nothing")
	check(not party.select_at(third.world.hero.position-Vector2(0,22)),"Beyond adjacency")
	check(game.hud.conversation.recipient.text=="Bram","Distant players can be whispered without permitting an action")
	leader.profile.toggle_preference("Party")
	await _frames()
	check(party.select_at(target),"Select nearby traveler")
	game.hud.show_tool("Party")
	await _frames()
	check(party.following < 0,"Respect party preference")
	leader.profile.toggle_preference("Party")
	await _frames()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	mouse.position = game.world.get_global_transform_with_canvas()*target
	game.world._unhandled_input(mouse)
	check(party.selected == 1,"Right click selects a specific live player")
	check(game.hud.conversation.recipient.text=="Elara" and game.world.path.is_empty(),"Right click fills whisper without walking")
	await click_control(game.hud.requests.Trade)
	await click_control(game.hud.requests.PvP)
	await _frames()
	check(leader.profile.inbox.size()==2 and third.profile.inbox.is_empty(),"Deliver both invitations only to selected player")
	leader.profile.gion_coins=50
	var before_coins: int=game.profile.gion_coins
	check(game.profile.add_stack("doll:water_spider")==1 and party.can_trade(),"Carry a tradable doll near a willing buyer")
	game._review_collectible("doll:water_spider")
	await _frames(20)
	press(game.modal,"Trade")
	await _frames()
	if check(leader.modal!=null,"Present offer only to the buyer"):
		var tag: String=game.profile.life.sale.tag
		press(leader.modal,"Buy · 25 coins")
		await _frames(76)
		check(leader.profile.gion_coins==25 and leader.profile.bag_count("doll:water_spider")==1,"Receive doll and pay once")
		check(game.profile.gion_coins==before_coins+25 and game.profile.bag_count("doll:water_spider")==0 and not game.profile.life.has("sale"),"Seller receives payment and releases reservation")
		check(leader.party._offered(0,tag).is_empty(),"Consumed offer cannot be accepted twice")
	check(party.select_at(target),"Reselect the buyer after closing trade")
	var coins: int = leader.profile.gion_coins + 7
	leader.profile.gion_coins = coins
	check(game.hud.tools.post.send("Elara","Meet at the fountain.")=="","Mail an active traveler")
	await _frames()
	var saved := Data.new()
	saved.local_profile = "Table"
	check(saved.load_profile(1) and saved.gion_coins == coins and saved.inbox.size()==3,"Recipient saves mail with latest local changes")
	await click_control(game.hud.requests.Party)
	await _frames()
	check(party.following == 1 and leader.party_slots == [0],"Join with one click")
	check(not game.world.navigate(home) and not game.world.steering,"Manual movement locked")
	leader.party.select_at(home)
	leader.hud.show_tool("Party")
	check(leader.party.following == -1,"No cycles")
	check(third.party.select_at(target),"Second follower selects the leader")
	third.hud.show_tool("Party")
	await _frames()
	check(leader.hud.tools.party_members().size()==2 and third.party.following==1,"Two followers with one leader")
	leader.world.roaming = 9999
	game.world.roaming = 0
	check(leader.world.navigate(home+Vector2(156,0)),"Leader walks")
	await _frames(100)
	await shot("local-party")
	check(game.world.hero.position.distance_to(home)>68 and game.world.hero.position.distance_to(leader.world.hero.position)<48,"Follow and stop nearby")
	check(not game.arena and not game.battle_fade.visible,"Followers do not roll encounters")
	await click_control(party._leave)
	await _frames()
	check(not game.world.following and leader.party_slots == [2],"Leave restores movement")
	leader.party.leave()
	await _frames()
	check(not third.world.following,"Disband releases followers")
	leader.world.relocate(home+Vector2(280,0))
	await _frames()
	var before: int = leader.profile.inbox.size()
	game.hud.show_tool("Trade")
	await _frames()
	check(party.selected == -1 and leader.profile.inbox.size()==before,"Cannot reuse stale selection")
	# Stand near an actual entrance. Map transitions must keep the session,
	# honor the normal door, and restore the follower lock in the new world.
	var door: Vector2 = game.world.area.points.west_inn.landing
	game.world.relocate(door+Vector2(0,42))
	leader.world.relocate(door)
	await _frames()
	check(party.select_at(door-Vector2(0,20)),"Meet at West Inn")
	game.hud.show_tool("Party")
	await _frames()
	check(party.following == 1,"Join before travel")
	check(leader.world.navigate(leader.world.area.approach_point("west_inn")),"Walk into West Inn")
	await _frames(75)
	check(game.profile.area == "west_inn" and game.world.following,"Follow into a village room")
	check(leader.world.navigate(leader.world.area.approach_point(Areas.Rooms.DOOR)),"Walk outside")
	await _frames(75)
	check(game.profile.area == "village" and game.world.following,"Follow back into Bluebird")
	door = game.world.area.points.hall.landing
	game.world.relocate(door+Vector2(0,42))
	leader.world.relocate(door)
	await _frames()
	leader._travel("hall")
	await _frames(75)
	check(game.profile.area == "town" and game.world.following and party.following == 1,"Follow through a doorway")
	leader.party.stop()
	await _frames()
	check(not game.world.following and party.following == -1,"Disconnect releases follower")
	third.party.stop()
	game.party.stop()
	finish()
