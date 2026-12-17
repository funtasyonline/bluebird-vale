extends "res://tests/playtest.gd"
## Disposable save and viewport input, including route cancellation and Stop.
const Work = preload("res://scripts/work_skills.gd")
const Book = preload("res://scripts/work_book.gd")
const Actor = preload("res://scripts/actor.gd")

func _button(parent: Node, title: String) -> Button:
	for b in parent.find_children("*","Button",true,false):
		if (b.text == title or b.accessibility_name == title) and b.is_visible_in_tree():
			return b
	return null

func _click(title: String) -> void:
	var b := _button(game.modal,title)
	if check(b != null and not b.disabled,"Button available: " + title):
		await click_control(b)

func _goods_in_bag(p: Data) -> Dictionary:
	var counts := {}
	for key in p.bag_slots:
		var id := Data.base_id(key)
		if Work.find_item(id).is_empty(): continue
		counts[id] = counts.get(id,0) + p.stack_count(key)
	return counts

func _catalog(p: Data) -> void:
	var area: Areas = game.world.area
	var all := []
	var total := 0
	for group in Work.GROUPS.values(): all.append_array(group)
	check(all.size()==30 and Work.RECIPES.size()==30,"30 skills in the book")
	for id in all:
		var station := Work.station(id)
		check(id in Work.NAMES and (station in area.points or not Work.local_trade(id)),"Station for " + id)
		var rows: Array = Work.RECIPES[id]
		check(rows[0][1]==1 and rows[-1][1]==200,"Starter and final recipe for "+id)
		var ordered := true
		var previous := 1
		for index in rows.size():
			var row: Array = rows[index]
			if row[1] < previous or Work.find_item(row[0]) != [id,index]: ordered = false
			for item in row[2]:
				if Work.find_item(item).is_empty() or row[2][item] <= 0: ordered = false
			if Work.price(row[0]) < 1: ordered = false
			previous = row[1]
			total += 1
		check(ordered,"Unique, ordered recipes with obtainable materials for "+id)
		check(not p.complete_work(area,id,0),"No remote work for "+id)
		if not Work.local_trade(id):
			check(not Work.local_recipe(id,0),"No local resources for "+id)
			continue
		var landing: Vector2 = area.points[station].landing
		check(area.walkable(landing) and not area.wild_at(landing),"Safe station for "+id)
		check(game.world.approach(station),"Route to "+id)
		game.world.freeze(true)
		game.world.freeze(false)
	check(total==1178 and _goods_in_bag(p).is_empty() and p.work_xp.is_empty(),"Complete catalog, no early rewards")

func _work_poses() -> void:
	var p := Data.new()
	p.job = "Diviner"
	p.equipment = {"weapon":"willow_staff","offhand":"book","hands":"gloves","chest":"armour"}
	var equipment := p.equipment.duplicate()
	check(Work.tool("farming")=="Scissors" and Work.tool("farming",Work.find_item("Rice")[1])=="Hoe","Choose a tool by crop")
	for model in ["human","elf","dwarf"]:
		var paths := []
		for id in Work.NAMES:
			var hero := Actor.new()
			root.add_child(hero)
			hero.facing = 7
			hero.work_skill = id
			hero.setup(model,Actor.field_height(model),0,p)
			var motion := hero.work_motion
			var hand := motion.palms[1].get_node("GripR") as Node3D
			var label: String = model + " " + id
			check(motion.tool==Work.TOOLS[id] and hand.visible and not hero.figure.armed and not hero.figure.holds_book,"Free hands for "+label)
			check(id=="fishing" or (motion.grip.get_child_count()>0 and motion.site.get_child_count()>0),"Visible tool and workstation for "+label)
			var path := PackedVector3Array()
			var start := motion.grip.transform
			var smooth := true
			for frame in range(1,121):
				hero.work_time = frame * Work.SECONDS / 120.
				var before := motion.palms[1].quaternion
				hero._pose()
				if before.angle_to(motion.palms[1].quaternion) > 1.: smooth = false
				if not hand.global_position.is_equal_approx(motion.grip.global_position): smooth = false
				path.append(motion.grip.position)
			check(smooth and motion.grip.transform.is_equal_approx(start),"Continuous grip and looping pose for "+label)
			check(not paths.has(path) and path[0].distance_to(path[13])>.001,"Distinct moving hand for "+label)
			paths.append(path)
			if id in Work.GROUPS.Gathering:
				hero.work_recipe = Work.RECIPES[id].size()-1
				hero.setup(model,Actor.field_height(model),0,p)
				check(hero.work_motion.special,"High-level tool for "+label)
			if id=="farming":
				hero.work_recipe = Work.find_item("Rice")[1]
				hero.setup(model,Actor.field_height(model),0,p)
				check(hero.work_motion.tool=="Hoe" and hero.work_motion.grip.get_child_count()>0,"Field crop changes the prop for "+label)
			hero.work_skill = ""
			hero.setup(model,Actor.field_height(model),0,p)
			check(not hero.work_motion and hero.figure.armed and hero.figure.holds_book and p.equipment==equipment,"Restore both hands for "+label)
			hero.free()

func _storage(p: Data) -> void:
	check(not Work.valid_save({"Fish":1},{"unknown":1}),"Reject unknown work skills")
	check(not Work.valid_save({},{"cooking":Work.MAX_XP+1}),"Reject invalid XP")
	var before := p._snapshot()
	Data.save_root = test_dir.path_join("missing")
	check(not p.complete_work(game.world.area,"cooking",0),"Cannot write reward into missing directory")
	check(before==p._snapshot(),"Roll back slots, inputs, output and XP in one transaction")
	Data.save_root = test_dir

func _goods(p: Data) -> void:
	p.rest()
	var panels = game.hud.panels
	p.hp = 1
	p.mp = 0
	p.satiety = 20
	for id in ["Fish Fillet","Ginger Tea","Rice Wine","Vinegar"]:
		check(p.add_stack(id)==1 and p.bag_slots.has(id),"Receive "+id+" in Inventory")
	check(p.consume_work_item("Fish Fillet") and p.satiety==50 and p.hp==1,"Cooked food starts recovery")
	p.minutes = 480
	p.advance_time(150)
	var con: int = p.stats()[5]
	var recovered := 13 + int(con * 1.3) + int(con * 1.294)
	check(p.hp == recovered and p.satiety == 48 and p.food_ticks == 0,"Cooked meal and two hours of natural recovery")
	check(p.consume_work_item("Ginger Tea") and p.hp>recovered,"Remedies restore health")
	var mana := p.mp
	check(p.consume_work_item("Rice Wine") and p.mp>mana,"Brewing restores mana")
	check(not p.consume_work_item("Vinegar") and p.quantity("Vinegar")==1,"Recipe-only supplies cannot be drunk")
	check(_goods_in_bag(p)=={"Vinegar":1} and not p.bag_slots.has("Rice Wine"),"Empty stacks free their inventory slots")
	p.rest()
	check(p.add_stack("Bronze Ingot",4)==4 and p.add_stack("Poplar",8)==8 and p.add_stack("Notebook")==1,"Stock workshop supplies")
	p.bag_slots["weapon"] = p._empty_slot(p.bag_slots)
	check(p.equip("weapon"),"Equip starter before testing swaps")
	p.level = 10
	check(p.promote("Swordsman"),"Choose the matching class path")
	check(not p.equip("Notebook") and p.quantity("Notebook")==1,"Crafted offhands respect class")
	check(p.complete_work(game.world.area,"swordmaking",0),"First workshop cycle")
	check(p.complete_work(game.world.area,"swordmaking",0) and _goods_in_bag(p)=={"Newbie Sword":2,"Notebook":1,"Vinegar":1},"Multiple ingredient types and spare copies")
	if not check(p.bag_slots.has_all(["Newbie Sword","Newbie Sword#1"]),"Each crafted weapon occupies its own slot"): return
	var spare: int = p.bag_slots["Newbie Sword"]
	var slot: int = p.bag_slots["Newbie Sword#1"]
	check(spare!=slot and p.stack_count("Newbie Sword")==1 and p.stack_count("Newbie Sword#1")==1,"Crafted gear never stacks")
	panels.show_item("Newbie Sword")
	await process_frame
	panels._search.text = "newbie sword"
	panels._search.text_changed.emit("newbie sword")
	var first: String = panels.item_key
	panels._search.text_submitted.emit("newbie sword")
	check(first!=panels.item_key and Data.base_id(first)=="Newbie Sword" and Data.base_id(panels.item_key)=="Newbie Sword",
		"Search distinguishes identical pieces of crafted gear")
	await click_control(panels.bag_grid.get_child(slot%Data.BAG_PAGE_SIZE))
	check(panels.item_action.text=="Swap","Inventory offers to swap the equipped weapon")
	await click_control(panels.item_action)
	check(p.bag_count("Newbie Sword")==1 and p.quantity("Newbie Sword")==2 and p.bag_slots.get("Newbie Sword")==spare
		and p.bag_slots.get("weapon")==slot,"The displaced weapon takes the selected copy’s slot and leaves the spare in place")
	var saved := _resume()
	check(saved.equipment.get("weapon")=="Newbie Sword" and saved.stacks==p.stacks and saved.bag_slots==p.bag_slots,"Save crafted gear alongside spare copy")
	check(saved.equipment_error("sword_skill")=="" and saved.stats()[0]==11+saved.random_growth[0],"Crafted gear counts for skills and stats")
	await click_control(panels._gear_buttons["Newbie Sword"],MOUSE_BUTTON_RIGHT)
	check(p.bag_count("Newbie Sword")==2 and not p.is_equipped("Newbie Sword") and p.bag_slots.get("Newbie Sword")==spare
		and p.bag_slots.has("Newbie Sword#1"),"Unequip restores a separate weapon without moving its spare")
	check(p.equip("Newbie Sword") and p.equip("weapon") and p.bag_count("Newbie Sword")==2,"Swap back without losing crafted gear")
	panels.close_all()

func _extra_pages(p: Data) -> void:
	var panels = game.hud.panels
	p.satiety = 20
	check(p.add_stack("Fish Fillet",81)==81 and p.add_stack("Rice",2400)==2400,"Fill several pages with recipe ingredients and food")
	if not check(p.bag_capacity()>Data.BAG_SIZE,"Expand Inventory for additional stacks"): return
	panels.show_item("Fish Fillet#2")
	await process_frame
	var slot: int = p.bag_slots["Fish Fillet#2"]
	await click_control(panels.bag_grid.get_child(slot%Data.BAG_PAGE_SIZE))
	for i in 4:
		var next := _button(panels.windows.bag,"Next inventory page")
		if not check(next!=null and not next.disabled,"Navigate beyond the first four pages"): return
		await click_control(next)
	await click_control(panels.bag_grid.get_child(0))
	check(p.bag_slots["Fish Fillet#2"]==Data.BAG_SIZE and p.bag_count("Fish Fillet")==81,"Move only the partial stack to page five")
	panels._search.text = "fillet"
	panels._search.text_changed.emit("fillet")
	check(panels.bag_page==0 and panels.item_key=="Fish Fillet","Search returns to the first matching slot")
	for i in 2: panels._search.text_submitted.emit("fillet")
	check(panels.bag_page==4 and panels.item_key=="Fish Fillet#2","Enter cycles to additional stacks across pages")
	await click_control(panels.bag_grid.get_child(0),MOUSE_BUTTON_RIGHT)
	var loaded := _resume()
	check(loaded.satiety==50 and loaded.bag_count("Fish Fillet")==80 and Data.BAG_SIZE not in loaded.bag_slots.values(),
		"Using the last serving frees its own slot on the extended page")
	panels.close_all()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	test_dir = OS.get_temp_dir().path_join("funtasy-work-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root = test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	game = preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p := Data.new()
	p.hero_name = "Rowan"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.recruit("slime")
	p.rest()
	game.enter_world(p)
	await _settle()
	await tap(KEY_W)
	check(_button(game.modal,"Farmhouse")==null,"Cannot study or route from the hall")
	await tap(KEY_W)
	await tap(KEY_F2)
	await tap(KEY_W)
	await _click("Inventory")
	check(game.hud.visible and game.world.signs.hero.visible and game.hud.panels.windows.has("bag"),"Opening Inventory from hidden HUD restores nameplates")
	await tap(KEY_I)
	await _visit("street")
	var w = game.world
	_catalog(p)
	_work_poses()
	check(Work.level(p,"fishing")==0 and not p.study(w.area,"fishing"),"No remote lessons")
	await tap(KEY_W)
	check(game.modal.get_child(0).directory and game.modal.get_child(0).results.is_empty(),"Empty book hides unlearned trades")
	await shot("work-teachers")
	await tap(KEY_ESCAPE)
	await _visit("gion_18")
	await _visit("gion_18")
	w=game.world
	await _click("Work Skills")
	await until_still()
	await _settle()
	check(not p.study(w.area,"mining"),"Wrong building cannot teach")
	check(_button(game.modal,"Fish")==null,"No recipes before lesson")
	await shot("work-learn")
	await _click("Learn Fishing")
	check(Work.level(p,"fishing")==1 and _resume().work_xp=={"fishing":0},"Learned at level one and saved")
	check(not p.study(w.area,"fishing"),"Lesson can only be taken once")
	await tap(KEY_ESCAPE)
	await tap(KEY_W)
	check(game.modal.get_child(0).lessons.is_empty(),"W stays personal even beside a teacher")
	await tap(KEY_ESCAPE)
	await _visit("courtyard")
	await _visit("gion_11")
	await _visit("gion_11")
	w=game.world
	await _click("Work Skills")
	await until_still()
	await _settle()
	check(not p.study(w.area,"cooking"),"Lesson requires materials")
	check(p.add_stack("Mutton",10)==10,"Bring the Deli supplies")
	game._work_book("cooking")
	await process_frame
	await _click("Learn Cooking")
	await tap(KEY_ESCAPE)
	await _visit("courtyard")
	w=game.world
	w.relocate(Areas.Gion.HOME)
	await tap(KEY_W)
	var book: Book = game.modal.get_child(0)
	book.search.text = "fillet"
	book.search.text_changed.emit("fillet")
	check(book.skill=="cooking","Search finds distant products")
	await _click("Find Fish")
	check(book.skill=="fishing","Recipe links to source")
	await _click("‹ Back")
	check(book.skill=="cooking","Return to product")
	await _click("Walk to site")
	check(w.arrival=="gion_11","Walk to deli")
	check(w.approach("fishing"),"Change route to pond")
	await until_still()
	await _settle()
	check(game.modal.get_child(0).skill=="fishing","New route cancels earlier recipe")
	check(_button(game.modal,"Carp")==null and not p.complete_work(w.area,"fishing",1),"Hide locked work levels")
	var fresh: Book=game.modal.get_child(0)
	fresh.search.text="Carp"
	fresh.search.text_changed.emit("Carp")
	check(fresh.results.is_empty(),"Search hides higher levels")
	fresh.search.text=""
	fresh.search.text_changed.emit("")
	await _click("Fish")
	await shot("work-fishing")
	var at: Vector2 = w.hero.position
	await _click("Start")
	await _settle()
	check(w.hero.work_skill=="fishing" and w.hero.z_index==1 and w.hero.position==at,"Raise the fishing pose without moving the traveler")
	game.work_session.advance(Work.SECONDS*.5)
	await shot("working")
	check(w.hero.work_motion.tool=="Fishing Pole" and w._fishing_line.is_visible_in_tree(),"Reel in from the pond")
	check(w.hero.work_time==game.work_session.elapsed and game.work_session.tool_label.text==w.hero.work_motion.tool,"Tool and motion match the active cycle")
	check(w.blocked and w.working and w.work_tag.is_visible_in_tree() and w.work_tag.text=="Working","Work lock and overhead title")
	check(w.work_tag.get_parent()==w.hero and w.work_tag.position.y<w.signs.hero.position.y,"Title above nameplate")
	check(not w.navigate(Areas.Gion.HOME) and not w.approach("center"),"Block ground and routes")
	w.freeze(false)
	game._travel("center")
	game.start_battle("fox")
	game.dispatch("objective")
	game.dispatch("switch")
	game._cast_field("home_portal")
	await floor_click(at+Vector2(50,20))
	await tap(KEY_ESCAPE)
	check(w.blocked and w.hero.position==at and w.path.is_empty() and not game.arena and not game.modal,"No movement, portal, switch, battle or escape")
	await tap(KEY_F2)
	check(not game.hud.visible and w.work_tag.is_visible_in_tree() and game.work_session.stop_button.is_visible_in_tree(),"F2 leaves Stop and title available")
	await tap(KEY_F2)
	await click_control(game.work_session.stop_button)
	check(w.hero.work_motion==null and w._fishing_line==null,"Stop removes the tool and float")
	check(w.hero.work_skill.is_empty() and w.hero.z_index==0 and w.hero.position==at,"Restore field depth at the same fishing spot")
	check(_goods_in_bag(p).is_empty() and p.work_xp=={"cooking":0,"fishing":0},"No partial credit")
	check(not w.blocked and not w.work_tag.visible and w.path.is_empty(),"Stop releases movement without stale route")
	await floor_click(w.area.points.fishing.hit.get_center())
	await until_still()
	await _settle()
	await _click("Start")
	game.work_session.advance(Work.SECONDS*2)
	check(_goods_in_bag(p)=={"Fish":2} and p.bag_slots.has("Fish") and p.quantity("Fish")==2 and Work.level(p,"fishing")==2,"Automatic repeat, inventory stack, and XP")
	var loaded := _resume()
	check(loaded.stacks==p.stacks and loaded.work_xp==p.work_xp and loaded.bag_slots==p.bag_slots,"Save each cycle before Stop")
	await click_control(game.work_session.stop_button)
	await tap(KEY_W)
	await _click("Inventory")
	check(game.hud.panels.item_key=="Fish" and game.hud.panels.windows.has("bag"),"The fishing recipe opens its catch in Inventory")
	await tap(KEY_I)
	await click_control(game.hud.conversation.icons[1])
	await _click("Processing")
	check(game.modal.get_child(0).find_child("AvailableMaterials",true,false)==null,"Wait for a trade before listing items")
	await _click("Cooking")
	check(game.modal.get_child(0).find_child("AvailableMaterials",true,false)!=null,"Open unlocked materials alongside the trade")
	await _click("Walk to site")
	await until_still()
	await _settle()
	w=game.world
	check(game.modal.get_child(0).skill=="cooking" and not game.work_session,"Arrival keeps recipe and awaits Start")
	_storage(p)
	await shot("work-recipe")
	await _click("Start")
	var cooking = w.hero.work_motion
	w.refresh()
	check(cooking==w.hero.work_motion and cooking.tool=="Ladle","Refresh preserves the active tool")
	await shot("work-cooking")
	game.work_session.advance(Work.SECONDS)
	check(_goods_in_bag(p)=={"Fish":1,"Fish Fillet":1},"Craft exactly one and keep the remaining ingredient")
	await tap(KEY_I)
	var panels = game.hud.panels
	check(_button(panels.windows.bag,"Work")==null,"Only regular inventory pages")
	var slot: int = p.bag_slots["Fish Fillet"]
	await click_control(panels.bag_grid.get_child(slot%Data.BAG_PAGE_SIZE))
	check(panels.item_key=="Fish Fillet","Select a crafted meal directly from Inventory")
	game.work_session.advance(Work.SECONDS)
	game.work_session.advance(Work.SECONDS)
	await process_frame
	check(_goods_in_bag(p)=={"Fish Fillet":2} and not p.bag_slots.has("Fish") and p.bag_slots["Fish Fillet"]==slot,"Production stacks in place and releases the spent ingredient slot")
	check(panels.item_key=="Fish Fillet" and _button(panels.windows.bag,"Sell one")==null and _button(panels.windows.bag,"Sell stack  ·  2")==null,
		"Live production keeps the selected stack and selling stays at the vendor")
	check(w.blocked and game.work_session.paused,"Empty supplies wait for Stop")
	check(w.hero.work_motion==null and w.work_tag.visible,"Pause puts away tools without releasing the work lock")
	await click_control(game.work_session.stop_button)
	p.satiety = 20
	game.hud.refresh()
	panels.show_item("Fish Fillet")
	await shot("work-inventory")
	await click_control(panels.item_action)
	check(p.satiety==50 and p.bag_count("Fish Fillet")==1 and p.bag_slots["Fish Fillet"]==slot,"Eat one meal and keep the same inventory slot")
	await click_control(panels.bag_grid.get_child(slot%Data.BAG_PAGE_SIZE),MOUSE_BUTTON_RIGHT)
	loaded = _resume()
	check(loaded.satiety==80 and _goods_in_bag(loaded).is_empty() and not loaded.bag_slots.has("Fish Fillet"),"Right-clicking the last meal saves an empty slot")
	await tap(KEY_I)
	await _visit("courtyard")
	await _visit("gion_16")
	await _visit("gion_16")
	await _click("Work Skills")
	await _click("Sword Making")
	await _click("Learn Sword Making")
	check(_button(game.modal,"Start").disabled,"Missing materials at workshop")
	await shot("work-shop")
	await tap(KEY_ESCAPE)
	await _goods(p)
	await _extra_pages(p)
	await _visit("courtyard")
	w=game.world
	await tap(KEY_N,true)
	await _settle()
	await shot("work-map")
	var map = game.hud.map_view
	for id in Areas.Gion.WORK_SITES:
		var target: Vector2 = map.origin+w.area.points[id].pos*map.scale_factor
		check(map._work_at(target)==id,"Selectable work marker: "+id)
	finish()
