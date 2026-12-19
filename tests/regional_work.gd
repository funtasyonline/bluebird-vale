extends "res://tests/work_skills.gd"
## Use a temporary save to visit both banks, both sand deposits and every
## harvest marker. Exercise the same book and completion path as in Gion.
const PLAN := {
	"west":{
		"farming":["Flax","Flower"], "rice":["Sorghum"], "fishing":["Fish"],
		"fishing_2":["Sea Eel"], "hunting":["Deer Meat","Deer Skin"], "hunting_2":["Deer Horn"]
	},
	"valley":{
		"fishing":["Fish"], "mining":["Grinding Sand"], "mining_2":["Grinding Sand"],
		"hunting":["Chicken","Meat"], "hunting_2":["Mutton","Sheep Skin"]
	}
}

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("regional-work-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(test_dir)
	Data.save_root=test_dir
	if DisplayServer.get_name()=="headless": root.size=Vector2i(800,600)
	game=preload("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var p:=Data.new()
	p.hero_name="Rowan"
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.legacy=true
	p.recruit("dark_sheep")
	p.rest()
	for region in PLAN:
		p.area=region
		p.spot=Areas.Grasslands.HOME[region]
		if not game.world: game.enter_world(p)
		else: game._build_area()
		await _settle()
		var area: Areas=game.world.area
		for key in PLAN[region]:
			var items: Array=PLAN[region][key]
			if not check(key in area.points,"Marker "+region+" "+key): continue
			var point: Dictionary=area.points[key]
			check(point.kind=="work" and point.get("resource")==items[0],"First choice for "+key)
			check(area.walkable(point.landing) and not area.wild_at(point.landing),"Safe landing for "+key)
			for product in items:
				await _gather(p,area,key,product,items[0]==product)
		var start: String="fishing" if region=="west" else "hunting"
		var goal: String=start+"_2"
		var item: String=PLAN[region][goal][0]
		game.world.relocate(area.points[start].landing)
		await tap(KEY_W)
		await _click(item)
		await _click("Walk to site")
		check(game.world.arrival==goal,"Route to "+item)
		game.world.freeze(true)
		game.world.freeze(false)
	finish()

func _gather(p: Data, area: Areas, key: String, product: String, first: bool) -> void:
	var recipe:=Work.find_item(product)
	var trade: String=recipe[0]
	var index: int=recipe[1]
	var rank: int=Work.RECIPES[trade][index][1]
	var tool:=Work.tool(trade,index)
	var w=game.world
	var point: Dictionary=area.points[key]
	w.relocate(point.landing)
	check(point.get("trade")==trade and product in point.title,"Correct sign for "+product)
	check(Work.regional_station(p,area,trade,index)==key and Work.at_station(p,area,trade,index),"Correct station for "+product)
	check(not Work.at_station(p,area,"farming",0),"No Gion apples at "+product)
	p.work_xp.erase(trade)
	check(not p.complete_work(area,trade,index),"Learn trade before gathering "+product)
	if rank>1:
		p.work_xp[trade]=(rank-2)*Work.XP_PER_LEVEL
		check(not p.complete_work(area,trade,index) and "level" in p.error_message,"Level gate for "+product)
		game.interact(key)
		if check(_book()!=null,"Book for locked "+product):
			await _click(product)
			var start:=_button(_book(),"Start")
			check(start!=null and start.disabled,"Locked recipe cannot start for "+product)
			await tap(KEY_ESCAPE)
	p.work_xp[trade]=(rank-1)*Work.XP_PER_LEVEL
	if p.bag_count(tool)==0:
		check(not p.complete_work(area,trade,index) and tool in p.error_message,"Missing "+tool)
		p.add_stack(tool)
		check(p.durability(tool)==Work.DURABILITY,"New "+tool)
	w.relocate(Areas.Grasslands.HOME[p.area])
	check(not p.complete_work(area,trade,index),"No remote "+product)
	w.relocate(point.landing)
	if first:
		await tap(KEY_W)
		if check(_book()!=null,"Open work skills beside "+product):
			check(_book().skill==trade and _book().index==index and _book().expanded,"Choose nearby "+product)
			await tap(KEY_ESCAPE)
	game.interact(key)
	if not check(_book()!=null,"Open site for "+product): return
	if not first: await _click(product)
	check(_book().skill==trade and _book().index==index,"Select "+product)
	if product=="Flax": await shot("flax")
	var old:=p.bag_count(product)
	var uses:=p.durability(tool)
	var xp: int=p.work_xp[trade]
	await _click("Start")
	if not check(game.work_session!=null,"Start "+product): return
	game.work_session.advance(Work.SECONDS*.5)
	check(p.durability(tool)==uses and p.bag_count(product)==old,"No early reward for "+product)
	if trade=="fishing":
		var at: Vector2=w.hero.position+w._fishing_line.water
		check(Geometry2D.is_point_in_polygon(at,Areas.Grasslands.vertices(Areas.Grasslands.SHORE[area.id])),"Float lands on water for "+key)
	if product in ["Sea Eel","Grinding Sand","Mutton"]: await shot(area.id+"-"+key)
	game.work_session.advance(Work.SECONDS*.5)
	check(p.durability(tool)==uses-1 and p.bag_count(product)==old+1 and p.work_xp[trade]==xp+Work.gain(trade),"Reward, XP and wear for "+product)
	await click_control(game.work_session.stop_button)
	var saved:=_resume()
	check(saved.area==area.id and saved.durability(tool)==uses-1 and saved.bag_count(product)==old+1,"Saved "+product)
