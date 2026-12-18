extends "res://tests/playtest.gd"

const Options=preload("res://scripts/options.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-field-life-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	Options.file_path=test_dir.path_join("preferences.cfg")
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name="Rowan"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.job="Diviner"
	p.apprentice=true
	p.recruit("dark_sheep")
	p.rest()
	p.stones=0
	p.gion_coins=200
	_drops(p)
	game.enter_world(p)
	await _settle()
	await _walk_check(p)
	await _albums(p)
	await _preferences()
	_battle_food()
	for tool in ["settings","keys","motions","friends"]:
		game.hud.show_tool(tool)
		await _settle()
		await shot(tool)
		game.hud.tools.close()
	await tap(KEY_ESCAPE)
	await shot("logout")
	check(game.modal!=null,"Escape in the field opens logout confirmation")
	game.close_modal()
	await _fight(p)
	finish()

func _preferences() -> void:
	game.dispatch("settings")
	var tools=game.hud.tools
	tools.frame.get_node("Sound").value=0
	tools.frame.get_node("Music").value=47
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Sound")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"Independent audio channels")
	press(tools.frame,"Hotkeys")
	press(tools.frame,"I")
	await tap(KEY_B)
	check(Options.action_for(KEY_B)=="Inventory" and Options.action_for(KEY_I)=="","Capture hotkey once")
	tools.close()
	Options.settings.clear()
	Options.load_settings()
	check(Options.volume("Music")==47 and Options.volume("Sound")==0,"Remember both volumes")
	await tap(KEY_B)
	check(game.hud.panels.windows.has("bag"),"Open bag with the persisted binding")
	game.hud.panels.close_all()
	Options.clear_keys()
	Options.set_volume("Sound",85)
	Options.set_volume("Music",30)

func _battle_food() -> void:
	var p:=Data.new()
	p.rest()
	p.satiety=45
	var c:=Combat.new(p,"wood_rat")
	c.grant("foe0","stun",4)
	p.job="Diviner"
	p.apprentice=true
	preload("res://scripts/foe_mastery.gd")._record(c,"element_control",100)
	check(not c.pending_mastery.has("element_control"),"No Element Control training as an apprentice")
	var n:=p.herbs
	check(c.resolve("use:herb") and p.herbs==n-1 and p.satiety>45,"Eat exactly one apple in battle")
	var potion: String=Data.Work.RECIPES.apothecary[0][0]
	p.add_stack(potion)
	p.hp=1
	check(c.resolve("use:"+potion) and p.hp>1 and p.bag_count(potion)==0,"Drink a potion in battle")

func _drops(p: Data) -> void:
	var rates := {}
	for kind in ["card","doll"]:
		var key: String="loot/"+kind+"_chance"
		rates[key]=ProjectSettings.get_setting(key)
		ProjectSettings.set_setting(key,1.)
	var enemy: Dictionary={"species":"dark_sheep","hp":0,"fled":false,"sealed":false}
	var pack := [enemy,merged(enemy,"hp",1),merged(enemy,"fled",true),merged(enemy,"sealed",true)]
	var loot := Data.Loot.collectibles(p,pack,RandomNumberGenerator.new())
	check(loot.size()==2 and p.bag_count("card:dark_sheep")==1 and p.bag_count("doll:dark_sheep")==1,"Only a defeated pet can drop one of each collectible")
	for key in rates: ProjectSettings.set_setting(key,0.)
	check(Data.Loot.collectibles(p,pack,RandomNumberGenerator.new()).is_empty(),"Zero disables both rare drops")
	for key in rates: ProjectSettings.set_setting(key,rates[key])
	for species in Data.PETS:
		for kind in ["card:","doll:"]:
			check(preload("res://scripts/keepsakes.gd").icon(kind+species)!=null,"Unique collectible for "+kind+species)

func merged(foe: Dictionary, key: String, value) -> Dictionary:
	var result := foe.duplicate()
	result[key]=value
	return result

func _walk_check(p: Data) -> void:
	var w=game.world
	var sheep := p.pet
	for direction in 8:
		w.hero.facing=direction
		w._follow_pets(1.)
		check(w.followers.combat.facing==direction and w.followers.combat.position.distance_to(w.hero.position)<60.,"Tight combat follower in direction %d"%direction)
	check(p.set_pet_role(sheep,"walk"),"Begin a walk")
	w.refresh()
	await _settle()
	var start: Vector2=p.spot
	var bond: int=p.pet_progress[sheep].bond
	check(w.walk_in_sight(),"Visible at the walking spot")
	p.walk_time(true,121)
	check(p.pet_progress[sheep].bond>bond,"Reward time in view")
	bond=p.pet_progress[sheep].bond
	w.relocate(w.area.points.gion_03.landing)
	await _settle()
	for i in 180: w._follow_pets(.2)
	check(w.followers.walk.position.distance_to(start)<160 and not w.walk_in_sight(),"Roam near the starting point even when the traveler walks away")
	p.walk_time(false,599)
	check(p.pet_progress[sheep].bond==bond,"Forgive a short absence")
	p.walk_time(false,1)
	check(p.pet_progress[sheep].bond==bond-1,"Very slow bond loss out of view")
	w.relocate(start)
	await _settle()
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT
	click.pressed=true
	click.position=w.followers.walk.get_global_transform_with_canvas()*Vector2(0,-16)
	root.push_input(click,true)
	click.pressed=false
	root.push_input(click,true)
	await process_frame
	check(p.pet_role(sheep)=="rest" and not w.followers.has("walk"),"Right-click a walking pet to dismiss")
	check(p.set_pet_role(sheep,"combat"),"Call combat pet")
	w.refresh()

func _albums(p: Data) -> void:
	var h=game.hud
	var menu: Button=h.books.get_parent().get_child(h.books.get_index()-1)
	await click_control(menu)
	check(h.books.visible,"Books drop down")
	await shot("book-menu")
	await click_control(h.books.find_children("*","Button",true,false)[1])
	check(h.tools.current=="album" and h.tools.album_dolls,"Open doll silhouettes")
	await shot("doll-shadows")
	h.tools.close()
	for kind in ["card","doll"]:
		var key:String=kind+":dark_sheep"
		h.panels.close_all()
		game.dispatch("bag")
		await _settle()
		var slot:Control=h.panels.bag_grid.get_child(p.bag_slots[key])
		await click_control(slot,MOUSE_BUTTON_RIGHT)
		if not check(game.modal!=null,"Right click opens a permanent collection warning for "+key): return
		await shot("confirm-"+kind)
		press(game.modal,"Cancel")
		check(p.stack_count(key)==1 and p.album(kind).is_empty(),"Cancel keeps the tradable copy")
		await click_control(slot,MOUSE_BUTTON_RIGHT)
		press(game.modal,"Add to book")
		await _settle()
		check("dark_sheep" in _resume().album(kind) and p.stack_count(key)==0,"Saved one permanent "+kind)
		if h.panels.windows.has("bag"): h.panels._close("bag")
		check(h.tools.current=="album" and h.tools.album_dolls==(kind=="doll") and h.tools.album_page==preload("res://scripts/keepsakes.gd").INDEX.find("dark_sheep"),"Show the newly filed copy")
		await shot("owned-"+kind)
		h.tools.close()
		p.add_stack(key)
		check(not p.file_collectible(key) and p.stack_count(key)==1,"Duplicate remains tradable")

func _fight(p: Data) -> void:
	p.mp=p.max_mp()
	game.world.relocate(game.world.area.points.wood_rat.landing)
	await game.start_battle("wood_rat")
	var a=game.arena
	if not check(a!=null,"Start field combat"): return
	a.use_clock(func():return 0.)
	await click_control(a.commands[0])
	check(a.stage.hovered<0 and a.pending=="attack","Attack does not highlight a target before hover")
	await tap(KEY_ESCAPE)
	a.select_action("cast:enchant_blade")
	await _settle()
	await shot("wand")
	if check(a.stage.friends.has("hero") and a.stage.hover_friend=="","Wait for a friendly target on the stage"):
		await click_control(a.stage.friends.hero)
		check(a.hero_order=="cast:enchant_blade" and a.hero_target==-2,"Cast directly on the character")
	a.fight.outcome="Defeated"
	game.return_from_battle()
	for i in 95: await process_frame
	await shot("rescue")
	await until_revealed()
	await _settle()
	await shot("hospital")
	check(_resume().hp==0 and p.area=="gion_12" and game.receipt==null,"Defeat goes straight to hospital with zero HP")
	p.advance_time(600)
	check(p.hp==0,"Only treatment can revive you")
	check(p.treatment_price()==0,"Treatment free at low level")
	p.level=11
	check(p.treatment_price()==10,"Above level 10 charge five percent")
	check(p.treat() and p.hp==p.max_hp() and p.gion_coins==190,"Restore the party and charge once")
