extends "res://tests/playtest.gd"
## godot --headless --script res://tests/foe_equipment.gd
const Equipment = preload("res://scripts/foe_equipment.gd")
const Store = preload("res://scripts/gion_store.gd")
const Icons = preload("res://scripts/gear_icons.gd")
const BOOK := "shop_notebook_1"
const AMETHYST := "shop_amethyst_necklace_5"
const CORAL := "shop_coral_necklace_10"

func run() -> void:
	test_dir = OS.get_temp_dir().path_join("foe-gear-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_absolute(test_dir) != OK:
		quit(1)
		return
	Data.save_root = test_dir
	_catalog()
	_crafted()
	_counter()
	finish()

func _catalog() -> void:
	var hp_count := 0
	var mp_count := 0
	var both := 0
	var p := Data.new()
	for id in Equipment.BONUSES:
		var row: Dictionary = Equipment.BONUSES[id]
		var gear := Data.gear_item(id,"Diviner")
		if not check(not Data.Work.find_item(id).is_empty() and gear.has("slot"),"Recipe and slot for " + id): continue
		p.job = gear.get("job","Diviner")
		check(p.can_equip(id) and gear.has("attribute") and gear.bonus > 0,"Preserve crafted permissions and stats for " + id)
		p.equipment = {gear.slot:id}
		check(p.max_hp()-85 == row.get("max_hp",0) and p.max_mp()-60 == row.get("max_mp",0),"Worn effect of " + id)
		if row.has("max_hp"): hp_count += 1
		if row.has("max_mp"): mp_count += 1
		if row.has_all(["max_hp","max_mp"]): both += 1
	check(Equipment.BONUSES.size() == 124 and hp_count == 56 and mp_count == 80 and both == 12,"All 136 HP and MP entries in equipment_bonuses")
	check(Data.gear_item("Dragon God Helm","Soldier").max_hp == 725 and Data.gear_item("Mage Wand","Diviner").max_mp == 450,"FOE crafting IDs 30140 and 40452")
	check(Data.gear_item("Odin Plate Mail","Soldier").max_mp == 350,"GID 31135 gives mana despite its armor slot")
	check(not Data.gear_item("moon_charm","Diviner").has("max_mp") and Data.gear_item("Moon Charm","Diviner").max_mp == 160,"Do not change the unrelated monster drop sharing a display name")

func _traveler() -> Data:
	var p := Data.new()
	p.job = "Diviner"
	p.legacy = true
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.area = "gion_14"
	p.spot = Areas.new(p.area).points[p.area].landing
	p.gion_coins = 120
	p.rest()
	return p

func _crafted() -> void:
	var p := _traveler()
	for name in ["Amethyst Necklace","Coral Necklace","Star Charm","Book of Wanderer"]:
		check(p.add_stack(name) == 1 and p.equip(name),"Crafted gear remains wearable at level 1 for " + name)
	check(p.max_hp() == 665 and p.max_mp() == 420,"Dual bonuses on two different slots stack")
	check(p.hp == 85 and p.mp == 60,"Putting on equipment grants capacity without healing")
	var saved := Data.new()
	if not check(saved.load_profile(0),"Load the crafted pieces"): return
	check(saved.max_hp() == 665 and saved.max_mp() == 420,"Reload each worn modifier exactly once")
	saved.rest()
	check(saved.unequip("Star Charm") and saved.hp == 285 and saved.mp == 260,"Removing a dual bonus clamps both current pools")
	check(saved.unequip("Book of Wanderer") and saved.max_hp() == 85 and saved.max_mp() == 60,"Recover the original maxima")

func _counter() -> void:
	var p := _traveler()
	var room := Areas.new(p.area)
	check(Store.stock(room.id).slice(-3) == [BOOK,AMETHYST,CORAL],"One offer per level in the workshop's last row")
	for id in [BOOK,AMETHYST,CORAL]:
		var icon := Icons.icon(id)
		check(icon != null and icon.get_width() >= 64 and icon.get_width() == icon.get_height(),"Shop icon for " + id)
	p.job = "Soldier"
	check(not Store.purchase(p,room,BOOK,room.id),"Notebook requires a Diviner")
	p.job = "Diviner"
	check(Store.purchase(p,room,BOOK,room.id) and p.equip(BOOK) and p.max_mp() == 70 and p.stats()[2] == 8,"Notebook gives +10 max MP and +1 INT")
	check(not Store.purchase(p,room,AMETHYST,room.id),"Shop copy requires level 5")
	p.level = 5
	var hp := p.max_hp()
	check(Store.purchase(p,room,AMETHYST,room.id) and p.equip(AMETHYST) and p.max_hp() == hp+20,"Amethyst Necklace gives +20 max HP")
	check(not Store.purchase(p,room,CORAL,room.id),"Shop copy requires level 10")
	p.level = 10
	check(Store.purchase(p,room,CORAL,room.id) and p.gion_coins == 0,"Buy all three pieces for exactly 120 coins")
	var rng := RandomNumberGenerator.new()
	rng.seed = 711
	var expected := Data.Growth.advance(p.race,p.feminine,p.level,p.stats(),rng)
	rng.seed = 711
	hp = p.permanent_hp() + expected.hp
	var mp: int = p.permanent_mp() + expected.mp
	check(p.reward(p.xp_needed(),rng) and p.hp == hp+20 and p.mp == mp+10,"A level refills permanent and equipped capacity")
	check(p.equip(CORAL) and p.hp == hp and p.mp == mp+10 and p.max_mp() == mp+20,"Swap necklaces and stack both MP bonuses without a refill")
	var saved := Data.new()
	if not check(saved.load_profile(0),"Load the purchased equipment"): return
	check(saved.max_hp() == hp and saved.max_mp() == mp+20,"Reload the shop pieces and earned growth")
	check(saved.unequip(CORAL) and saved.unequip(BOOK) and saved.max_hp() == hp and saved.max_mp() == mp,"Flat equipment bonuses stay out of permanent gains")
