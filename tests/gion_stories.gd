extends "res://tests/playtest.gd"

const Routes=Data.Stories
const Store=preload("res://scripts/gion_store.gd")
const Icons=preload("res://scripts/town_icons.gd")

func traveler() -> Data:
	var p:=Data.new()
	p.hero_name="Rowan"
	p.race="Human"
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.recruit("water_spider")
	p.rest()
	return p

func route_cases(p:Data) -> void:
	check(Routes.ROUTES.size()==20,"Twenty staged chains alongside three local errands and the tutorial")
	for label in Icons.ICONS.keys()+Icons.CELLS.keys()+Icons.S.SUBJECTS.keys()+Icons.S.PET_TILES.keys()+["growth"]:
		var icon:=Icons.icon(label)
		check(icon!=null and icon.get_width()>=64 and Icons.icon(label)==icon,"Icon "+label)
	for shop in Areas.Rooms.ROOMS:
		var goods:=Store.stock(shop)
		for key in goods: check(Store.price(p,key)>0,"Registered stock "+key)
		for skill in Data.Work.lessons(shop):
			check(Data.Work.supplies(skill).all(func(tool):return tool in goods),"Matching tools at "+shop)
		for tool in goods:
			if Data.Work.is_work_tool(tool):
				check(Data.Work.lessons(shop).any(func(skill):return tool in Data.Work.supplies(skill)),"Shop sells only its own tools")
	check(not Store.stock("gion_09").has("Honey") and not Store.stock("gion_09").has("Life Doll"),"No caravan stock")
	for material in ["Honey","Bamboo Shoot","Deer Meat"]:
		var source:=Data.Work.find_item(material)
		check(Data.Work.local_recipe(source[0],source[1]),"Gather "+material)
	for id in Routes.ROUTES:
		var test:=traveler()
		test.level=30
		test.rest()
		test.reputation=3500
		test.gion_coins=87000
		test.herbs=0 # The delivery check starts without apples.
		test.work_xp.farming=39*Data.Work.XP_PER_LEVEL
		test.errands.katz=3
		test.story_flags.absent=1
		if id=="chest_key": test.add_stack("Hunter's Delight")
		for pre in ["supper","apple_message","winter_gloves","granddaughter","amy_herbs","shoots"]:
			if id!=pre: test.stories[pre]=-1
		var row:Array=Routes.ROUTES[id]
		check(Routes.requirement(test,id)=="","Unlock "+id+"  "+Routes.requirement(test,id))
		for key in row[6]:
			check(not Data.Work.find_item(key).is_empty() or key=="stone","Supported payout "+key)
		for n in Routes.route(test,id).size():
			var person:String=Routes.route(test,id)[n]
			check(not Routes.advance(test,id,n,"missing"),"No unrelated contact can advance "+id)
			if ":" in person:
				check(Routes.destination(test,id) in game.world.area.points,"Marked exit "+id)
				check(not Routes.advance(test,id,n,person),"No remote delivery from town "+id)
				check(Routes.step(test,id)==n and Routes.goal(test,id).contains("·"),"Retained off-map stage "+id)
				break
			if person=="light_bull":
				var fight:=Combat.new(test,person,6)
				check(fight.bull_trial and fight.enemies.size()==1 and fight.enemies[0].level==4,"Al's level 4 trial")
				Routes.bull_result(test,"Victory")
				continue
			test.area="town" if person in ["head","clerk"] else "gion"
			test.spot=Areas.HOME[test.area]
			check(person in Areas.new(test.area).points,"Address for "+person)
			if id=="power" and n==3:
				check(not Routes.advance(test,id,n,person),"Wait for Katz")
				test.story_flags.ready_at=1
			var needs:=Routes.materials(test,id)
			if not needs.is_empty():
				check(not Routes.advance(test,id,n,person),"Check delivery before payment "+id)
				for key in needs: check(test.add_stack(key,needs[key])==needs[key],"Parcel "+key)
			check(Routes.advance(test,id,n,person),"Advance %s %d  %s"%[id,n,test.error_message])
			check(not Routes.advance(test,id,n,person),"No double reward "+id)
			check(Routes.valid(test),"Valid route state "+id)
		if Routes.step(test,id)==-1: check(test.tracked_quest=="","Clear completed route "+id)
	var alt:=traveler()
	alt.feminine=true
	alt.reputation=50
	check(Routes.route(alt,"deeca")[1]=="gion_17","Seth's detour")
	alt.stories.deeca=4
	check(Routes.advance(alt,"deeca",4,"gion_08",1) and alt.bag_count("Healing Potion")==15,"Potion choice")
	alt.stories.bull=1
	Routes.bull_result(alt,"Escaped")
	check(alt.stories.bull==1,"Leaving is not defeating the bull")
	Routes.bull_result(alt,"Defeated")
	check(Routes.advance(alt,"bull",2,"al") and alt.gion_coins==300,"Consolation reward")
	check(Routes.requirement(p,"supper")!="" and Routes.requirement(p,"shoots")!="","Level and fame locks")
	check(not Store.purchase(p,game.world.area,"Honey"),"No purchase across town")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("fo-stories-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p:=traveler()
	game.enter_world(p)
	await _settle()
	route_cases(p)
	var w=game.world
	for key in w.area.points:
		var pt:Dictionary=w.area.points[key]
		if pt.kind=="npc": check(w._at(pt.hit.get_center())==key,"Selectable resident "+key)
	w.relocate(w.area.points.bobo.landing)
	await _visit("bobo",true)
	if check(game.modal!=null,"The lost puppy notice opens Bobo’s quest"):
		press(game.modal,"Accept quest")
		check(_resume().stories.get("puppy")==1 and Routes.target(p,"puppy")=="melanie","The notice preserves Bobo’s quest and next stop")
		game.close_modal()
	w.relocate(w.area.points.mark.landing)
	p.add_stack("Bamboo",20)
	check(game.Vendor.sell(p,w.area,"mark","Bamboo",20) and _resume().reputation==3,"Fame on a full consignment")
	check(not game.Vendor.sell(p,w.area,"mark","Bamboo",20) and p.reputation==3,"Cannot sell the same stack twice")
	p.add_stack("Apple")
	p.gion_coins=199
	p.reputation=50
	check(p.save_profile()==OK,"Seed town playthrough")
	w.relocate(w.area.points.gion_09.landing)
	check(not game.Vendor.sell(p,w.area,"gion_09","Apple",1),"Cannot sell through the outside wall")
	await _visit("gion_09")
	await _visit("gion_09")
	await shot("gion-shopkeeper")
	if press(game.modal,"Sell items"):
		await shot("gion-sell")
		press(game.modal,"Sell one")
		press(game.modal,"Confirm sale")
		var sold:=_resume()
		check(sold.gion_coins==199+game.Vendor.price("Apple") and sold.bag_count("Apple")==Data.HEALER_RESERVE.herb,"Sell only the surplus apple and save the sale")
		game.close_modal()
		game.interact("gion_09")
	press(game.modal,"Buy")
	await _settle()
	await shot("gion-store")
	check(not Store.purchase(p,game.world.area,"Honey"),"Honey no longer sold at the general store")
	var price:=Store.price(p,"stone")
	var before_stones:=p.bag_count("stone")
	press(game.modal,"%d coins"%price)
	check(p.gion_coins==199+game.Vendor.price("Apple")-price and _resume().bag_count("stone")==before_stones+1,"Capsule purchase survives reload")
	p.add_stack("Honey")
	game.close_modal()
	await _visit("courtyard")
	w=game.world
	w.relocate(w.area.points.amy.landing)
	game.interact("amy")
	press(game.modal,"Accept quest")
	check(_resume().stories.get("amy_herbs")==1,"Accepted stage survives reload")
	check(Data.Quests.marker(p,"amy")!="?","Amy needs the full delivery")
	p.add_stack("Ginger",2)
	p.add_stack("Shell Herb")
	check(Data.Quests.marker(p,"amy")=="?","Final story hand-in is marked")
	game.interact("amy")
	press(game.modal,"Collect reward")
	check(_resume().stories.get("amy_herbs")==-1 and p.bag_count("Honey")==0 and p.reputation==100,"Delivered exactly once")
	w.relocate(w.area.points.gion_08.landing)
	await _visit("gion_08")
	await _visit("gion_08")
	press(game.modal,"Meet Deeca")
	press(game.modal,"Accept quest")
	check(_resume().tracked_quest=="deeca","Tavern conversation")
	await _visit("courtyard")
	w=game.world
	w.relocate(w.area.points.claire.landing)
	game.interact("claire")
	press(game.modal,"Accept quest")
	check(_resume().tracked_quest=="birthday" and Routes.target(p,"birthday")=="gion_21","Saved regional handoff")
	w.relocate(w.area.points.gion_21.landing)
	game.interact("gion_21")
	check(game.modal==null and p.area=="north" and p.stories.birthday==1 and Routes.target(p,"birthday")=="earth_temple","Regional exit keeps the quest while crossing")
	await _visit("north_gion")
	w=game.world
	w.relocate(w.area.points.center.landing)
	await _visit("center")
	await _visit("head")
	if game.modal:
		press(game.modal,"Accept quest")
		check(_resume().tracked_quest=="apple_message" and Routes.target(p,"apple_message")=="street","Jeff hands off to outside")
	else: check(false,"Jeff dialogue in Town Center")
	finish()
