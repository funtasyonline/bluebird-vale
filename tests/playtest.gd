extends SceneTree
## Run after the editor has imported the project. See project.md.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Areas = preload("res://scripts/areas.gd")
const BattleCases = preload("res://tests/battle_cases.gd")
const NavigationCases = preload("res://tests/navigation_cases.gd")
const ProfileCases = preload("res://tests/profile_cases.gd")
var game
var errors := 0
var checks := 0
var shots := ""
var test_dir := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		errors += 1
		push_error("FAIL: " + message)
	return ok

func press(parent: Node, caption: String) -> bool:
	for node in parent.find_children("*","Button",true,false):
		if node.text == caption and node.is_visible_in_tree() and not node.disabled:
			node.pressed.emit()
			return true
	check(false,"Accessible button: " + caption)
	return false

func shot(name_of_shot: String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	check(im.save_png(shots.path_join(name_of_shot+".png")) == OK,"Render " + name_of_shot)

func until_still() -> void:
	for i in range(260):
		# Simulate extra field ticks between rendered frames on long routes.
		for step in 10:
			if game.world.path.is_empty(): break
			game.world._physics_process(1.0/60)
		await physics_frame
		if game.world.path.is_empty():
			return
	check(false,"Movement arrived within 900 ticks")

func until_revealed() -> void:
	for i in 300:
		if not game.battle_fade.visible: return
		await process_frame
	check(false,"Battle fade finished within 300 frames")

func _check_fade(entering: bool) -> void:
	var cover: ColorRect = game.battle_fade.cover
	check(cover.is_visible_in_tree() and game.world.blocked,"Freeze as the fade starts")
	check(cover.get_global_rect()==root.get_visible_rect(),"Fade covers the entire viewport")
	await tap(KEY_ENTER)
	check(not game.hud.chat.has_focus(),"Enter cannot focus chat during the fade")
	# A walking encounter can start in physics, before the first idle tween tick.
	if cover.color.a == 0.0: await process_frame
	check(cover.color.a>0 and cover.color.a<1 and game.world.hero.visible==entering,"Original view fades out")
	for i in 90:
		if (game.arena!=null)==entering: break
		await process_frame
	if not check((game.arena!=null)==entering,"Reached the next view"): return
	check(cover.color==Color.BLACK and game.world.blocked and game.world.hero.visible!=entering,"Switch views under black")
	if entering:
		await tap(KEY_ENTER)
		await click_control(game.arena.target_button)
		await tap(KEY_F7)
		check(not game.arena.chat.has_focus() and game.arena.hero_order=="","Ignore arena clicks and shortcuts until reveal")
		check(game.arena.time_left()==0,"First decision clock is idle during reveal")
	else:
		await tap(KEY_I)
		check(game.hud.panels.windows.is_empty(),"Field shortcuts wait for reveal")
	for i in 90:
		if cover.color.a<1: break
		await process_frame
	check(cover.color.a>0 and cover.color.a<1 and game.world.blocked,"New view fades in before movement resumes")
	await until_revealed()
	check(cover.color.a==0 and game.world.blocked == (entering or game.receipt!=null),"Fade clears and restores the correct movement state")
	if entering: check(game.arena.time_left()>0,"First decision clock runs after reveal")

func until_acted() -> void:
	for i in range(300):
		await process_frame
		if not game.arena or not game.arena.busy:
			return
	check(false,"Combat resolved within 300 frames")

func click_control(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var at := control.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = button
		event.pressed = down
		root.push_input(event, true)
	await process_frame

func floor_click(point: Vector2) -> void:
	# Deliver the click through Godot's viewport, including GUI hit testing.
	var screen: Vector2 = game.world.get_global_transform_with_canvas() * point
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = screen
		event.global_position = screen
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)
	await physics_frame

# Pick a deterministic RNG state on either side of the actual Luck threshold.
func run_roll(fight: Combat, succeeds: bool) -> void:
	for value in range(1000):
		fight.rng.seed=value
		if (fight.rng.randi_range(1,100)<=fight.escape_chance())==succeeds:
			fight.rng.seed=value
			return
	check(false,"Could not find a suitable escape roll")

func rules() -> void:
	for race in Data.RACES:
		for job in Data.JOBS:
			var traveler := Data.new()
			traveler.race = race
			traveler.job = job
			traveler.rest()
			# The +5 encounter survives even the Dwarf's opening Impact.
			# This seed lands both the skill and the Fire Beetle's counterattack.
			var encounter := Combat.new(traveler,"fire_beetle",1,[],5)
			encounter.rng.seed = 1
			var initial_mana := traveler.mp
			var cost := 10 if job == "Soldier" else 3
			check(encounter.resolve("skill","guard") and traveler.mp == initial_mana-cost,"Class skill: %s %s" % [race,job])
			check(encounter.enemy_hp < encounter.enemy_max and traveler.hp < traveler.max_hp(),"Skill and retaliation")
			traveler.mp = 0
			check(not encounter.resolve("skill","attack"),"Insufficient MP")
	var p := Data.new()
	p.rest()
	var battle := Combat.new(p,"fire_beetle")
	check(not battle.resolve("seal","guard"),"An unhatched traveler cannot capture")
	check(not battle.resolve("herb","guard"),"Retired command is unavailable")
	p.hp = 1
	battle.rng.seed = 13 # Guard reduces damage, but the fire_beetle connects.
	check(battle.resolve("guard","guard") and battle.outcome=="Defeated","Defeat")
	check(not battle.resolve("attack","guard"),"Finished combat locked")
	p.rest()
	p.legacy = true
	p.recruit("water_spider")
	battle = Combat.new(p,"wood_rat")
	battle.rng.seed = 24
	p.hp -= 10
	check(not battle.resolve("herb","guard") and p.herbs == 3,"Food is field-only")
	while battle.outcome.is_empty():
		battle.resolve("attack","attack")
	# A level-one Wood Rat pays floor(51 × 5 × 0.9) + 5. The first 80 XP
	# become level two. The Water Spider trains on its own curve.
	check(battle.outcome=="Victory" and battle.player_xp==234 and p.level==2 and p.xp==154
		and p.unspent_points()==3 and battle.pet_xp.get(p.pet)==234,"Victory and individual training rewards")
	battle = Combat.new(p,"wood_rat")
	run_roll(battle,false)
	battle.resolve("flee","guard")
	check(battle.outcome=="" and battle.events.any(func(e): return e.actor=="foe0") and battle.last_roll>battle.escape_chance(),"Failed run gives the enemy a turn")
	run_roll(battle,true)
	battle.resolve("flee","guard")
	check(battle.outcome=="Escaped" and battle.player_xp==0 and p.level==2 and p.xp==154
		and p.pet_stats(p.pet).level==2 and p.pet_stats(p.pet).xp==154,"Flee gives no XP")
	check(not p.reward(245) and p.xp==399 and p.reward(1) and p.level==3 and p.xp==0,
		"Level two needs exactly 400 XP")

func tap(key: Key, ctrl := false) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		e.ctrl_pressed=ctrl
		root.push_input(e,true)
	await process_frame

func _settle() -> void:
	for i in 40:
		game.world._physics_process(1.0/60)
	game.hud._update_map()
	await process_frame
	await process_frame

func answer_head(trait_answer: int, weapon_answer: int) -> void:
	if not press(game.modal,"Accept quest"): return
	for i in [trait_answer,weapon_answer]:
		var option := game.modal.get_node_or_null("VillageQuiz/Answer%d" % i) as Button
		if not check(option != null, "Answer available"): return
		await click_control(option)

func _visit(key: String, mouse := false) -> void:
	if not check(game.world.area.points.has(key),"Present on this map: "+key): return
	if mouse:
		await _settle()
		await floor_click(game.world.area.points[key].hit.get_center())
	else:
		check(game.world.approach(key),"Approach "+key)
	await until_still()
	await until_revealed()
	await _settle()

func _match_view(name_of_shot: String) -> void:
	NavigationCases.new().run(self)
	await shot(name_of_shot)
	await tap(KEY_F2)
	check(not game.hud.visible,"F2 clean field view")
	await shot(name_of_shot+"-clean")
	await tap(KEY_F2)

func _resume() -> Data:
	var loaded := Data.new()
	check(loaded.load_profile(0),"Reload traveler at "+game.profile.quest)
	return loaded

func _walk(point: Vector2) -> void:
	check(game.world.navigate(point),"Safe route to "+str(point))
	var previous:Vector2=game.world.hero.position
	for next in game.world.path:
		check(game.world.clear_segment(previous,next),"Route clears footprints")
		previous=next
	await until_still()
	await _settle()
	check(game.world.hero.position.distance_to(point)<12 and not game.arena,"Reached "+str(point))

func _drag(f: Control) -> void:
	var original:=f.position
	var start:=original+Vector2(40,12)
	var down:=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	down.position=start
	down.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(down,true)
	var e:=InputEventMouseMotion.new()
	e.position=start+Vector2(-24,18)
	e.relative=Vector2(-24,18)
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)
	var up:=InputEventMouseButton.new()
	up.position=e.position
	up.button_index=MOUSE_BUTTON_LEFT
	root.push_input(up,true)
	await process_frame
	check(f.position!=original and f.position.x>=0,"Panel drag within client")

func bind_from_status(id: String, slot: int) -> void:
	var panels = game.hud.panels
	panels.close_all()
	game.dispatch("status")
	var status: Panel = panels.windows.status
	var tab := 2 if Data.Skills.get_skill(id).kind=="spell" else 1
	await click_control(status.find_child("StatusTab%d"%tab,true,false))
	var row := status.find_child("Skill_"+id,true,false) as Control
	if not check(row!=null,"Find learned skill "+id): return
	var scroll: ScrollContainer = row.get_parent().get_parent()
	scroll.ensure_control_visible(row)
	await process_frame
	await drag_item(row,game.hud.bar.slots[slot])
	check(game.profile.bindings[0][slot]=="cast:"+id,"Drop "+id+" in slot "+str(slot))
	panels.close_all()

func drag_item(source: Control, target: Control) -> void:
	var start := source.get_global_rect().get_center()
	var end := target.get_global_rect().get_center()
	for at: Vector2 in [start,start+Vector2(14,0),end]:
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.global_position = at
		motion.relative = at-start
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT if at!=start else 0
		root.push_input(motion,true)
		if at==start or at==end:
			var mouse := InputEventMouseButton.new()
			mouse.position = at
			mouse.global_position = at
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = at==start
			mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if at==start else 0
			root.push_input(mouse,true)
		await process_frame

func _controls() -> void:
	await tap(KEY_M)
	check(game.hud.mode==2,"M hides minimap")
	await tap(KEY_M)
	await tap(KEY_N,true)
	check(game.hud.mode==1,"Overview")
	await tap(KEY_N,true)
	await tap(KEY_N,true)
	check(game.hud.mode==0,"Cycle to compact")
	await tap(KEY_I)
	var panels=game.hud.panels
	await tap(KEY_Z,true)
	check(panels.windows.has_all(["status","bag"]),"Inventory with status")
	await tap(KEY_X,true)
	check(panels.windows.has_all(["work","bag","status"]),"Class skills, inventory and status open independently")
	await tap(KEY_C,true)
	check(panels.windows.has_all(["book","bag"]),"Pet List and Inventory")
	await _drag(panels.windows.bag)
	var scroller: ScrollContainer = panels._bag_view
	check(panels.bag_grid.get_child(15).get_global_rect().end.y<=scroller.get_global_rect().end.y+1,"Bottom right slot is visible")
	await drag_item(panels.bag_grid.get_child(0),panels.bag_grid.get_child(9))
	scroller.scroll_vertical = panels._row_height*2
	await process_frame
	await drag_item(panels.bag_grid.get_child(9),panels.bag_grid.get_child(17))
	check(game.profile.bag_slots.herb==17 and game.world.path.is_empty(),"Drag between slots without click-through")
	panels.close_all()
	await tap(KEY_B,true)
	check(panels.windows.has("bag"),"Ctrl+B")
	await tap(KEY_ESCAPE)
	await tap(KEY_F10)
	check(game.hud.chat.has_focus(),"F10 local chat")
	await tap(KEY_C,true)
	await tap(KEY_F5)
	check(panels.windows.is_empty(),"No shortcuts during chat")
	game.hud.chat.release_focus()

func login_for_test(account := "Guest", key := "local test fixture") -> void:
	check(game.entry.stage=="login","Open with account and password")
	game.entry.name_edit.text = account
	game.entry.password.text = key
	var create := not FileAccess.file_exists(preload("res://scripts/local_account.gd").location(account))
	if create:
		game.entry.service = ""
		press(game.entry,"Create an account")
		game.entry.email.text = "test@example.invalid"
	press(game.entry,"Create" if create else "Start")
	await wait_for_login()
	check(game.entry.stage=="realm","Login opens server selection")

func wait_for_login() -> void:
	var deadline := Time.get_ticks_msec()+30000
	while game.entry.working.is_started() and Time.get_ticks_msec()<deadline:
		OS.delay_msec(12)
		await process_frame
	check(not game.entry.working.is_started(),"Account job finished")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir = OS.get_temp_dir().path_join("bluebird-playtest-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	seed(1649)
	rules()
	ProfileCases.new().run(self)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await shot("00-login")
	await login_for_test()
	await shot("00-realm")
	if game.entry.test_all_skills: press(game.entry,"On")
	check(not game.entry.test_all_skills,"Exercise regular character progression")
	press(game.entry,"Server 01")
	check(game.entry.stage=="create","Empty account goes directly to creation")
	var viewer = game.entry.preview
	var facing: int = viewer.facing
	game.entry._turn(-2)
	check(viewer.facing == posmod(facing - 2,8),"Preview wraps around to the left")
	var spin := InputEventMouseMotion.new()
	spin.button_mask = MOUSE_BUTTON_MASK_LEFT
	spin.relative = Vector2(56,0)
	game.entry._spin(spin)
	check(viewer.facing == facing,"Drag turns the preview in eighth turns")
	await click_control(game.entry.walk_toggle)
	check(viewer.walk,"Walk preview is animated")
	game.entry.cycle("Race",1)
	game.entry.cycle("Trim dye",1)
	game.entry.cycle("Sex",1)
	game.entry.cycle("Looks",1)
	game.entry.nick.text="Finch"
	game.entry.select_tint("Hair")
	game.entry.sliders[0].value=160
	game.entry.sliders[1].value=85
	game.entry.sliders[2].value=49
	check(viewer.walk and viewer.facing == facing and game.entry.swatch.color.is_equal_approx(game.entry.draft.hair_color),"Dye and race edits preserve turn and gait")
	await click_control(game.entry.walk_toggle)
	check(not viewer.walk,"Stand returns to idle")
	check(game.entry.draft.bonus == [0,0,0,0,0,0],"Creation has no bonus points")
	game.entry.name_edit.text = "  "
	game.entry.confirm()
	check(game.entry.stage=="create","Reject empty traveler name")
	game.entry.name_edit.text = "Rowan"
	game.entry.name_edit.text_changed.emit("Rowan")
	await shot("00-traveler")
	press(game.entry,"START")
	await process_frame
	if not check(is_instance_valid(game.world),"Enter the field"):
		finish()
		return
	var p: Data = game.profile
	check(p.race=="Elf" and p.job=="" and p.dye==1,"Creator selections survive entry")

	check(p.area=="town" and p.feminine and p.nickname=="Finch" and p.hair_color.a==1,"Creator appearance and starting area")
	check(p.claimed.is_empty() and p.equipment.is_empty() and not p.egg and not p.can_recruit(),"No quest gear or pets")
	check(_resume().quest=="new","Saving does not accept the quest")
	p.starter_pool=["wood_rat"]
	await _settle()
	await _match_view("01-town-center")
	check(p.hp==p.max_hp() and p.mp==p.max_mp(),"Start with the selected race’s HP and MP")
	check(p.bag_slots.is_empty() and p.meals==0 and p.herbs==0 and p.stones==0 and _resume().bag_slots.is_empty(),"Empty starting inventory, even on reload")
	p.add_stack("herb")
	await _controls()
	var floor_point := Vector2(711.25,565.75)
	await floor_click(floor_point)
	await until_still()
	check(game.world.hero.position.is_equal_approx(floor_point), "Walk to the exact ground click between grid cells")
	await _walk(Areas.HOME.town)
	await _visit("street",true)
	check(game.modal!=null and p.area=="town","Street locked before acceptance")
	await shot("02-locked-street")
	await tap(KEY_ESCAPE)
	await _visit("stairs")
	check(game.modal!=null and p.area=="town","Stair locked before acceptance")
	await tap(KEY_ESCAPE)
	await _visit("head")
	check(game.modal.get_child(0).get_node("Dialogue").size.x<=378,"Intro wraps within dialogue")
	await shot("03-village-head")
	press(game.modal,"Back")
	check(p.quest=="new","Back out of the offer")
	await _visit("head",true)
	await answer_head(1,1)
	check(p.quest=="active" and Areas.can_travel(p,"stairs") and not Areas.can_travel(p,"street"),"Only stairs unlocked")
	await _walk(Vector2(1152,420))
	await shot("04-east-stairs")
	await _visit("stairs",true)
	if not check(p.area=="dungeon","Stairs to Newbie Dungeon"):
		finish()
		return
	await _match_view("05-dungeon")
	await _visit("armory",true)
	check("gion_wand" in p.bag_slots and _resume().claimed==["armory"],"Armory")
	await shot("06-armory")
	await tap(KEY_ESCAPE)
	await _visit("armory")
	check(p.claimed.size()==1 and not game.modal,"Revisit open chest")
	await _visit("up")
	check(p.area=="town" and not Areas.can_travel(p,"street"),"Partial return")
	await _visit("head")
	press(game.modal,"Continue")
	await _visit("stairs")
	await _visit("storeroom")
	check(p.bag_slots.has_all(p.rewards_for("storeroom")) and p.equipment.is_empty(),"Storeroom clothing stays in the bag")
	await shot("07-storeroom")
	await tap(KEY_ESCAPE)
	await _visit("up")
	check(p.area=="town" and not Areas.can_travel(p,"street"),"Return after second chest")
	await _visit("stairs")
	await _visit("hatchery")
	check(p.egg and _resume().egg_roll=="wood_rat","Stable hidden outcome")
	await shot("08-hatchery")
	press(game.modal,"Inventory")
	var panels=game.hud.panels
	for id in p.starter_equipment().values():
		await click_control(panels.bag_grid.get_child(p.bag_slots[id]),MOUSE_BUTTON_RIGHT)
	check(p.equipment == {"weapon":"gion_wand","chest":"gion_robe","ring":"gion_int"},"Equip exactly the chosen starter gear")
	await click_control(panels._gear_buttons.gion_int,MOUSE_BUTTON_RIGHT)
	check(not p.is_equipped("gion_int") and p.bag_slots.has("gion_int") and p.is_equipped("gion_wand"),"Remove only the quiz ring")
	await click_control(panels.bag_grid.get_child(p.bag_slots.gion_int),MOUSE_BUTTON_RIGHT)
	check(p.equipment == p.starter_equipment(),"Wear the ring again")
	await tap(KEY_Z,true)
	await shot("09-equipment")
	panels.close_all()
	await _visit("up")
	check(not Areas.can_travel(p,"street") and p.area=="town","No street before hatch")
	await _visit("head")
	press(game.modal,"Continue")
	await tap(KEY_I)
	panels=game.hud.panels
	await shot("10-inventory-egg")
	await click_control(panels.item_action)
	check(not p.egg and p.pet_species(p.pet)=="wood_rat" and not game.world.hero.magic_orb and p.quest=="ready","Hatch uses saved species")
	check(not p.hatch() and not Areas.can_travel(p,"street"),"No duplicate or early exit")
	await shot("11-hatched")
	panels.close_all()
	var resumed:=_resume()
	check(resumed.equipment==p.equipment and resumed.bag_slots.herb==17 and resumed.quest=="ready" and resumed.pet==p.pet and resumed.pet_species(resumed.pet)=="wood_rat","Ready saved")
	check(resumed.nickname=="Finch" and resumed.look==1 and resumed.feminine and resumed.hair_color==p.hair_color and resumed.bonus==p.bonus,"Appearance and bonus survive")
	await _visit("street")
	check(game.modal!=null and p.area=="town","Report mandatory")
	press(game.modal,"Find the Head")
	await until_still()
	await _settle()
	await shot("12-report")
	press(game.modal,"Report success")
	check(p.quest=="complete" and _resume().quest=="complete" and not p.report(),"Report exactly once")
	await _walk(Vector2(768,540))
	await shot("13-unlocked")
	await _visit("street",true)
	if not check(p.area=="gion" and _resume().area=="gion","Gion opens"):
		finish()
		return
	await _match_view("14-gion")
	await _visit("mentor")
	press(game.modal,"Diviner")
	press(game.modal,"Begin apprenticeship")
	check(_resume().apprentice and p.job == "Diviner" and p.knows("prayer") and p.knows("timber_strike") and p.knows("enchant_blade"),"Train as Diviner in Gion")
	await _visit("bluebird")
	press(game.modal,"Visit Bluebird")
	await _settle()
	if not check(p.area=="village" and _resume().area=="village","Village opens"):
		finish()
		return
	await _match_view("14-village")
	await _village(p)
	if errors == 0: await _beastmaster_capture()
	finish()

func _village(p: Data) -> void:
	await tap(KEY_N,true)
	await shot("14-village-map")
	await tap(KEY_ESCAPE)
	game.dispatch("guide")
	await shot("14-village-npcs")
	game.dispatch("guide")
	await _visit("wayfinder",true)
	check(game.modal!=null,"Village NPC via viewport")
	await tap(KEY_ESCAPE)
	await _walk(Vector2(1332,540))
	await shot("15-market")
	await _walk(Vector2(1932,540))
	await _walk(Vector2(1944,1392))
	await _walk(Vector2(1344,1392))
	await shot("15-pond")
	await _walk(Vector2(1272,936))
	await shot("16-fountain")
	await _visit("keeper")
	check(p.hp==p.max_hp() and p.mp==p.max_mp(),"Keeper recovery")
	await tap(KEY_ESCAPE)
	await _walk(Vector2(2532,864))
	await shot("17-bridge")
	await _walk(Vector2(2976,876))
	await shot("17-wild-trail")
	game.encounter_size=1
	game.world.roaming = 12
	await _visit("fire_beetle",true)
	if not check(is_instance_valid(game.arena) and game.arena.fight.species == "fire_beetle","Walking encounter on the trail"): return
	await BattleCases.new().run(self)
	check(p.pet_species(p.pet)=="wood_rat" and _resume().pet==p.pet,"Diviner retains the hatched companion")
	game.dispatch("collection")
	game.world.roaming=12
	check(game.world.navigate(Vector2(3504,1080)),"Walk in meadow")
	await until_still()
	await _check_fade(true)
	if not check(game.arena!=null and game.hud.panels.windows.is_empty(),"Walking battle clears panels"): return
	game.arena.pace=0.08
	var hp:=p.hp
	game.arena.fight.rng.seed=8
	await tap(KEY_F7)
	await tap(KEY_F7)
	await until_acted()
	check(p.hp<hp and _resume().hp==hp,"Mid-battle reload uses checkpoint")
	run_roll(game.arena.fight,true)
	await tap(KEY_F11)
	await tap(KEY_F7)
	await until_acted()
	check(game.arena.fight.outcome=="Escaped","Escape")
	await _check_fade(false)
	check(game.receipt==null and not game.world.blocked,"Skip rewards after escape")
	check(not game.world.blocked,"Escape restores field input")
	p.hp=1
	await _visit("wood_rat")
	game.arena.pace=0.08
	game.arena.fight.rng.seed=8
	await tap(KEY_F7)
	await tap(KEY_F7)
	await until_acted()
	check(game.arena.fight.outcome=="Defeated","Defeat")
	await until_revealed()
	check(not game.receipt and p.area=="gion_12" and p.hp==0,"Return to hospital without a receipt")
	await _visit("gion_12")
	press(game.modal,"Heal")
	check(p.hp==p.max_hp(),"Recover at the hospital")
	await _visit("courtyard")
	await _visit("center")
	check(p.area=="town","Gion to town")
	await _visit("stairs")
	check(p.area=="dungeon" and game.world.chests.hatchery.kind=="open","Revisit dungeon")
	await _visit("up")
	check(p.area=="town" and p.quest=="complete","Free return")
	Data.save_root=test_dir.path_join("missing/sub")
	game.to_entry()
	check(game.profile==p and game.modal!=null,"Failed switch preserves traveler")
	Data.save_root=test_dir
	game.close_modal()
	game.to_entry()
	game.entry.slots()
	press(game.entry,"Start")
	await process_frame
	check(game.profile.hero_name=="Rowan" and game.profile.pet==p.pet and game.profile.pet_species(p.pet)=="wood_rat" and game.profile.quest=="complete","Resume from traveler picker")
	await process_frame

func _beastmaster_capture() -> void:
	# Use a separate traveler so the Diviner's class, loadout and pet remain intact.
	var p := Data.new()
	p.slot = 1
	p.hero_name = "Briar"
	p.job = "Journeyman"
	p.starter_pool = ["wood_rat"]
	check(p.accept_quest(),"Start the future Beastmaster's tutorial")
	p.area = "dungeon"
	for id in Data.CHESTS: check(p.claim(id),"Claim "+id)
	check(p.hatch(),"Journeyman can hatch a starter")
	p.area = "town"
	check(p.report(),"Complete the first quest before promotion")
	p.area = "village"
	p.spot = Vector2(3396,924)
	# Use deterministic level growth and spend the earned points on DEX.
	p.level = 10
	p.growth[1] = p.unspent_points()
	p.rest()
	var trial := Combat.new(p,"fire_beetle")
	trial.enemy_hp = 1
	check(trial.allowed("seal") and p.stones==5 and trial.round_no==1,"An apprentice can select a capsule without spending it")
	if not check(p.promote("Beastmaster"),"Specialize in Beastlore"): return
	game.enter_world(p)
	await process_frame
	game.encounter_size = 1
	await game.start_battle("fire_beetle")
	await BattleCases.new().capture(self)
	await tap(KEY_P)
	var captured := p.first_pet("fire_beetle")
	game.hud.panels.choose_pet(captured)
	var loaded := Data.new()
	check(p.pet==captured and loaded.load_profile(1) and loaded.pet==captured and loaded.pet_species(captured)=="fire_beetle" and loaded.sealed_count==1,"New active follower persists")
	game.dispatch("collection")
	await shot("28-collection")

func finish() -> void:
	if is_instance_valid(game):
		game.free()
	var folder := test_dir.simplify_path()
	if check(folder.is_absolute_path() and folder.get_base_dir() == OS.get_temp_dir().simplify_path(),"Use a dedicated temporary test folder"):
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	print("PLAYTEST: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
