extends "res://tests/playtest.gd"

const Options=preload("res://scripts/options.gd")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots=arg.trim_prefix("--shots=")
	test_dir=OS.get_temp_dir().path_join("vale-parchment-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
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
	p.pet_progress[p.pet].xp=Data.PetStats.threshold(1)-1
	p.xp=p.xp_needed()-1
	game.enter_world(p)
	await _settle()
	var w=game.world
	var portal: Dictionary=w.area.points.bluebird
	w.roaming=1.e6
	w.relocate(portal.landing)
	await _settle()
	check(w.signs.bluebird.text.is_empty() and w._at(portal.pos)=="bluebird","Waystone can be used without a permanent label")
	check(w.signs.gion_21.text=="Northern Grassland" and w.signs.gion_20.text=="Southern Grassland","Plain destination signs")
	check(not w.area.points.has("gion_25"),"Retired second portal")
	await shot("waystone")
	w.relocate(w.area.points.mentor.landing)
	await _settle()
	check(w.signs.mentor.get_node("Role").get_theme_color("font_color")!=w.signs.mentor.get_theme_color("font_color"),"Trainer role has a distinct color")
	await shot("trainer")
	w.relocate(w.area.points.wood_rat.landing)
	game.encounter_size=1
	await game.start_battle("wood_rat")
	if not check(game.arena!=null,"Start a battle for the results screen"):
		finish()
		return
	var fight: Combat=game.arena.fight
	fight.rng.seed=13
	fight.enemy_hp=1
	fight.grant("foe0","stun",6)
	for i in 5:
		if fight.outcome!="": break
		fight.resolve("attack","attack")
	check(fight.outcome=="Victory" and not fight.level_gains.is_empty() and p.pet in fight.pet_levels,"Both companions and traveler can level in one fight")
	game.arena.returning=true
	await game.return_from_battle()
	if check(game.receipt!=null,"Win opens the results panel"):
		var names: Array[Label]=[]
		for label in game.receipt.find_children("*","Label",true,false):
			if label.has_meta("leveled"): names.append(label)
			check("→" not in label.text and "Level up" not in label.text,"Level details stay out of the receipt")
		check(names.size()==2 and names[0].text==p.hero_name and names[1].text==p.pet_name(p.pet),"Highlight only the names of those who leveled")
		await shot("level-results")
		for i in 25: await process_frame
		for tag in names: check(tag.modulate.a<.6,"Blink "+tag.text)
		press(game.receipt,"Continue")
		await _settle()
		await shot("level-chat")
	var green: Array=game.logs.filter(func(line):return line.size()>2 and line[2]=="level")
	check(green.size()>=2 and green.back()[1].contains(p.pet_name(p.pet)),"Green chat lines include both level-ups")
	await _timber(p)
	finish()

func _timber(p: Data) -> void:
	var w=game.world
	w.roaming=1.e6
	w.relocate(w.area.points.woodcutting.landing)
	p.work_xp.woodcutting=15*Data.Work.XP_PER_LEVEL
	for id in ["Woodcutting Axe","Bamboo","Rattan","Poplar"]:
		p.add_stack(id,1 if id=="Woodcutting Axe" else 7)
	game._work_book("woodcutting")
	await _settle()
	var book:=game.hud.panels.get_node("WorkSkills") as Control
	var items:=book.find_child("AvailableMaterials",true,false)
	check(items!=null,"Open the timber list at the work site")
	var icons: Array=[]
	for b in book.find_children("*","Button",true,false):
		check(b.text!="Here","No location tab")
		if b.accessibility_name in ["Bamboo","Rattan","Poplar"]:
			var art: TextureRect=b.find_children("*","TextureRect",true,false)[0]
			check(art.texture not in icons,"Separate artwork for "+b.accessibility_name)
			icons.append(art.texture)
	check(icons.size()==3,"All three local timbers displayed")
	for label in book.find_children("*","Label",true,false):
		check(label.text not in ["7","1/1","1 / 1"] and "4 sec" not in label.text and "in inventory" not in label.text,"Compact recipe details")
	await shot("woodcutting")
	await tap(KEY_ESCAPE)
