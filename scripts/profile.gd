extends RefCounted

const Errands = preload("res://scripts/gion_errands.gd")
var errands := {}
var gion_coins := 0
var reputation := 0

const JOBS = ["Soldier", "Diviner", "Journeyman"]
const RACES = ["Human", "Elf", "Dwarf"]
const DYES = ["Sapphire", "Juniper", "Cranberry"]
const SKILL = {"Soldier":"Impact", "Diviner":"Fire Bolt", "Journeyman":"Feint"}
const DESCRIPTIONS = {
	"Soldier":"A shield-bearing apprentice. Impact strikes and softens the next enemy blow.",
	"Diviner":"A spellcasting apprentice. Fire Bolt delivers the strongest single hit.",
	"Journeyman":"A nimble apprentice. Feint distracts the enemy and leaves at least 1 HP."
}
const PETS = {
	"slime":{"name":"Dew Slime", "element":"Water", "power":4, "hp":30},
	"fox":{"name":"Cinder Fox", "element":"Fire", "power":6, "hp":34},
	"hare":{"name":"Clover Hare", "element":"Wood", "power":5, "hp":32}
}
const START = Vector2(768, 540)
const SAVE_VERSION = 3
const CHESTS = ["armory", "storeroom", "hatchery"]
const GEAR = ["weapon", "armour", "ring"]
const REWARDS = {"armory":["weapon"], "storeroom":["armour","ring"], "hatchery":["egg"]}
const WEAPONS = {
	"Soldier":["Oak Sword", 0, 3],
	"Diviner":["Willow Staff", 2, 2],
	"Journeyman":["Trail Dagger", 1, 2]
}
const ATTRIBUTES = ["STR", "DEX", "INT", "CHA", "LUK", "CON"]
const BASE_FIELDS = [
	"hero_name", "race", "job", "dye", "bonus", "level", "xp", "hp", "mp", "herbs", "stones",
	"egg", "roster", "pet", "spot", "area", "bag_slots", "nickname", "feminine", "look",
	"suit_color", "hair_color", "skin_color", "quest", "claimed", "equipment", "egg_roll",
	"hatched_species", "legacy"
]
const FIELDS = BASE_FIELDS + ["growth","satiety","meals","minutes","preferences","bindings","friends","inbox","dolls"]
const CHANNELS = ["Local","Whisper","Party","Guild"]
const REQUESTS = ["Party","Trade","PvP"]
const HERO_ACTIONS = ["skill","strike","guard","herb","stone","eat","wave","map","bag"]
const PET_ACTIONS = ["Assist","Guard","pet_skill","pet_spell","book","slime","hare","fox"]
const BAG_SIZE = 60
static var save_root := "user://"

var hero_name := "Robin"
var race := "Human"
var job := "Soldier"
var dye := 0
var bonus: Array[int] = [0,0,0,0,0,0]
var level := 1
var xp := 0
var hp := 40
var mp := 16
var herbs := 3
var stones := 5
var egg := false
var roster: Array[String] = []
var pet := ""
var area := "town"
var bag_slots := {"herb":0, "stone":1}
var equipment := {}
var quest := "new"
var claimed: Array[String] = []
var egg_roll := ""
var hatched_species := ""
var starter_pool: Array = ["slime", "fox", "hare"]
var legacy := false
var error_message := ""
var nickname := ""
var feminine := false
var look := 0
var suit_color := Color.TRANSPARENT
var hair_color := Color.TRANSPARENT
var skin_color := Color("#efbd95")
var spot := START
var slot := 0
var local_profile := "Guest"
# Level gains are independent of the three creation points and equipment.
var growth := [0,0,0,0,0,0]
var satiety := 100
var meals := 3
var minutes := 8*60
var preferences := {
	"Party":true,"Trade":true,"PvP":true,"mask":true,"names":true,"objective":true,
	"Local chat":true,"Whisper chat":true,"Party chat":true,"Guild chat":true,"System chat":true,
	"pet_bar":false
}
var bindings := [["","","","","","","",""],["","","","","","","",""]]
var friends := []
var inbox := []
var dolls := []

func remaining_points() -> int:
	var remaining := (level-1)*3
	for n in growth: remaining -= n
	return remaining

func raise_attribute(index: int) -> bool:
	if index not in range(6) or remaining_points()<=0: return _reject("No points available.")
	var previous := _snapshot()
	growth[index] += 1
	if index==5: hp += 2
	if index==2: mp += 1
	return _commit(previous)

func toggle_preference(key: String) -> bool:
	if not preferences.has(key): return false
	var previous := _snapshot()
	preferences[key] = not preferences[key]
	return _commit(previous)

func assign_slot(bar: int,index: int,id: String,persist := true) -> bool:
	if bar not in [0,1] or index not in range(8): return false
	if id!="" and id not in (HERO_ACTIONS if bar==0 else PET_ACTIONS): return false
	if id in PETS and id not in roster: return false
	var previous := _snapshot()
	bindings[bar][index] = id
	return _commit(previous) if persist else true

func advance_time(count: int) -> void:
	if count <= 0: return
	satiety = maxi(0,satiety-floori((minutes%30+count)/30.0))
	minutes += count

func eat() -> bool:
	if satiety>=100: return _reject("Already full.")
	if meals<=0: return _reject("Visit Ivo at the fountain for more food.")
	var previous := _snapshot()
	meals -= 1
	satiety = mini(100,satiety+30)
	return _commit(previous)

func toggle_friend(index: int) -> bool:
	if index==slot or index not in range(3): return false
	var previous := _snapshot()
	if index in friends: friends.erase(index)
	else: friends.append(index)
	return _commit(previous)

func receive_letter(sender: String,message: String,kind: String) -> bool:
	if kind in REQUESTS and not preferences[kind]:
		return _reject("This traveler declines %s requests." % kind)
	if inbox.size()>=50: return _reject("Mailbox full.")
	var previous := _snapshot()
	inbox.push_front({"sender":sender,"text":message.left(300),"kind":kind,"unread":true})
	return _commit(previous)

func open_letter(index: int, discard := false) -> bool:
	if index not in range(inbox.size()): return false
	var previous := _snapshot()
	if discard: inbox.remove_at(index)
	else: inbox[index].unread = false
	return _commit(previous)


func stats() -> Array:
	var result: Array = {"Human":[7,7,7,7,7,7], "Elf":[5,8,9,6,8,6], "Dwarf":[9,5,5,8,6,9]}[race].duplicate()
	var index: int = {"Soldier":0, "Diviner":2, "Journeyman":1}[job]
	result[index] += 2
	for i in range(bonus.size()):
		result[i] += bonus[i] + growth[i]
	if equipment.has("weapon"):
		result[WEAPONS[job][1]] += WEAPONS[job][2]
	if equipment.has("armour"):
		result[5] += 2
	if equipment.has("ring"):
		result[4] += 1
	return result

func max_hp() -> int:
	return 25 + int(stats()[5]) * 2 + (level - 1) * 4 + (5 if job == "Soldier" else 0)

func max_mp() -> int:
	return 5 + int(stats()[2]) + (level - 1) * 2 + (6 if job == "Diviner" else 0)

func rest() -> void:
	satiety = 100
	meals = maxi(meals,3)
	hp = max_hp()
	mp = max_mp()
	herbs = maxi(herbs, 3)
	stones = maxi(stones, 5)

func objective() -> String:
	if quest == "new":
		return "Speak to the Village Head"
	if quest == "ready":
		return "Report to the Village Head" if area == "town" else "Go upstairs to report to the Village Head"
	if quest == "complete":
		if area=="gion":
			var contact := Errands.target(self)
			if contact!="": return "Find "+contact.capitalize()
		return {"town":"Step outside into Gion", "dungeon":"Climb back to Town Center",
			"gion":"Explore Gion", "village":"Explore Bluebird Village"}[area]
	if egg:
		return "Open Inventory → Beast Egg → Hatch"
	if area == "town":
		return "Take the stairs to the Newbie Dungeon"
	for id in CHESTS:
		if id not in claimed:
			return "Open the %s chest" % id.capitalize()
	return "Return to the Village Head"

func quantity(id: String) -> int:
	match id:
		"egg": return int(egg)
		"herb": return herbs
		"stone": return stones
	return int(bag_slots.has(id) or equipment.has(id))

func item_name(id: String) -> String:
	return {"weapon":WEAPONS[job][0], "armour":"Scout Armour", "ring":"Clover Ring",
		"egg":"Beast Egg", "herb":"Field Herb", "stone":"Seal Stone"}.get(id, id.capitalize())

func item_note(id: String) -> String:
	match id:
		"weapon": return "%s  +%d %s" % [job, WEAPONS[job][2], ATTRIBUTES[WEAPONS[job][1]]]
		"armour": return "+2 CON (+4 max HP)"
		"ring": return "+1 LUK"
		"egg": return "Hatch a companion"
		"herb": return "Restores 18 HP"
		"stone": return "Target at ≤ 50% HP"
	return ""

# Apply small changes as a unit. No caller needs to undo an individual part
# of a multi-item reward, an equipment change or a failed hatch.
func _snapshot() -> Dictionary:
	var state := {"errands":errands,"gion_coins":gion_coins,"reputation":reputation}
	for key in FIELDS:
		state[key] = get(key)
	return state.duplicate(true)

func _reject(reason: String) -> bool:
	error_message = reason
	return false

func _commit(previous: Dictionary) -> bool:
	if save_profile() == OK:
		return true
	for key in previous:
		set(key, previous[key])
	return _reject("Could not save. Your items and quest are unchanged. Try again.")

func accept_quest() -> bool:
	if area != "town" or quest != "new":
		return _reject("Speak to the Village Head in Town Center.")
	var previous := _snapshot()
	quest = "active"
	return _commit(previous)

func _empty_slot(layout: Dictionary) -> int:
	var used := layout.values()
	for i in range(BAG_SIZE):
		if i not in used:
			return i
	return -1

func _roll() -> String:
	if starter_pool.is_empty():
		return ""
	var choice = starter_pool.pick_random()
	return choice if PETS.has(choice) else ""

func claim(id: String) -> bool:
	if id not in CHESTS or area != "dungeon" or quest != "active" or id in claimed:
		return _reject("This chest is unavailable.")
	if id == "hatchery" and ("armory" not in claimed or "storeroom" not in claimed):
		return _reject("Open the Armory and Storeroom chests first.")
	var layout := bag_slots.duplicate()
	for item in REWARDS[id]:
		var index := _empty_slot(layout)
		if index < 0:
			return _reject("Free two inventory slots." if REWARDS[id].size() == 2 else "Free an inventory slot.")
		layout[item] = index
	var roll := _roll() if id == "hatchery" else ""
	if id == "hatchery" and roll.is_empty():
		return _reject("The egg is not ready. Try again later.")
	var previous := _snapshot()
	bag_slots = layout
	claimed.append(id)
	if id == "hatchery":
		egg_roll = roll
		egg = true
	return _commit(previous)

func hatch() -> bool:
	if not egg or egg_roll not in PETS or not bag_slots.has("egg") or not hatched_species.is_empty():
		return _reject("You need an unhatched Beast Egg.")
	if not legacy and (quest != "active" or area not in ["town","dungeon"] or claimed.size() != CHESTS.size()):
		return _reject("Collect all three chests before hatching.")
	var previous := _snapshot()
	egg = false
	bag_slots.erase("egg")
	hatched_species = egg_roll
	if hatched_species not in dolls: dolls.append(hatched_species)
	recruit(hatched_species)
	pet = hatched_species
	if not legacy:
		quest = "ready"
	return _commit(previous)

func report() -> bool:
	if area != "town" or quest != "ready" or hatched_species not in roster or claimed.size() != CHESTS.size():
		return _reject("Hatch your Beast Egg, then speak to the Village Head.")
	var previous := _snapshot()
	quest = "complete"
	return _commit(previous)

func equip(id: String) -> bool:
	if id not in GEAR or not bag_slots.has(id) or equipment.has(id):
		return _reject("That item cannot be equipped.")
	var previous := _snapshot()
	bag_slots.erase(id)
	equipment[id] = id
	return _commit(previous)

func unequip(id: String) -> bool:
	if id not in GEAR or not equipment.has(id):
		return _reject("That item is not equipped.")
	var index := _empty_slot(bag_slots)
	if index < 0:
		return _reject("Free an inventory slot first.")
	var previous := _snapshot()
	equipment.erase(id)
	bag_slots[id] = index
	hp = mini(max_hp(), hp)
	mp = mini(max_mp(), mp)
	return _commit(previous)

func move_item(id: String, index: int) -> bool:
	if not bag_slots.has(id) or quantity(id) <= 0 or index < 0 or index >= BAG_SIZE:
		return _reject("That move is unavailable.")
	var previous := _snapshot()
	var other = bag_slots.find_key(index)
	if other != null:
		bag_slots[other] = bag_slots[id]
	bag_slots[id] = index
	return _commit(previous)

func choose_pet(id: String) -> bool:
	if id not in roster or not can_recruit():
		return _reject("You haven't discovered this companion.")
	var previous := _snapshot()
	pet = id
	return _commit(previous)

func field_herb() -> bool:
	var previous := _snapshot()
	if use_herb() == 0:
		return _reject("You need a field herb and missing HP.")
	return _commit(previous)

func can_recruit() -> bool:
	return legacy or not hatched_species.is_empty()

func recruit(species: String) -> bool:
	if not can_recruit() or not PETS.has(species):
		return false
	if not roster.has(species):
		roster.append(species)
	if pet.is_empty():
		pet = species
	return true

func use_herb() -> int:
	if herbs <= 0 or hp >= max_hp():
		return 0
	herbs -= 1
	var before := hp
	hp = mini(max_hp(), hp + 18)
	return hp - before

func reward(amount := 12) -> bool:
	var start := level
	xp += amount
	while level<999 and xp>=level*24:
		xp -= level*24
		level+=1
	if level==999: xp=mini(xp,level*24-1)
	if level==start: return false
	hp = max_hp()
	mp = max_mp()
	return true

func file_path() -> String:
	var profile_key := local_profile.strip_edges().to_lower().sha256_text().left(24)
	var filename := "%s_traveler_%d.cfg" % [profile_key,slot]
	if save_root != "user://":
		return save_root.path_join(filename)
	return _slot_path(OS.get_user_data_dir(), filename)

# Renaming the project moves user://. Resolve each slot independently, keeping
# the original file in place, even if it's damaged or from a later version.
static func _slot_path(directory: String, filename: String) -> String:
	var current := directory.path_join(filename)
	var previous := directory.get_base_dir().path_join("Bluebird Vale").path_join(filename)
	if not FileAccess.file_exists(current) and FileAccess.file_exists(previous):
		return previous
	return current

func save_profile() -> Error:
	error_message = ""
	var cfg := ConfigFile.new()
	cfg.set_value("traveler", "version", SAVE_VERSION)
	cfg.set_value("gion","tasks",errands)
	cfg.set_value("gion","coins",gion_coins)
	cfg.set_value("gion","reputation",reputation)
	for key in FIELDS:
		cfg.set_value("traveler", key, get(key))
	var path := file_path()
	var tmp := path + ".tmp"
	var err := cfg.save(tmp)
	if err == OK and FileAccess.get_file_as_string(tmp) != cfg.encode_to_text():
		err = ERR_FILE_CANT_WRITE
	if err == OK:
		err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		error_message = "Could not write the save file. Check the save folder."
	return err

func load_profile(which: int) -> bool:
	slot = which
	error_message = ""
	var cfg := ConfigFile.new()
	var status := cfg.load(file_path())
	if status == ERR_FILE_NOT_FOUND and not FileAccess.file_exists(file_path()):
		return false
	if status != OK or not cfg.has_section("traveler"):
		return _reject("Cannot read this save. The original file has been kept.")
	var previous := _snapshot()
	if _read_traveler(cfg):
		return true
	for key in previous:
		set(key, previous[key])
	if error_message.is_empty():
		error_message = "Damaged or unsupported save. The original file has been kept."
	return false

func _read_traveler(cfg: ConfigFile) -> bool:
	var data = func(key, fallback): return cfg.get_value("traveler", key, fallback)
	var stages=cfg.get_value("gion","tasks",{})
	var coins=cfg.get_value("gion","coins",0)
	var fame=cfg.get_value("gion","reputation",0)
	if not stages is Dictionary or not coins is int or not fame is int or coins<0 or fame<0: return false
	for k in stages:
		if k not in Errands.JOBS or not stages[k] is int or stages[k] not in [1,2,3]: return false
	errands=stages
	gion_coins=coins
	reputation=fame
	var unversioned := not cfg.has_section_key("traveler", "version")
	if unversioned:
		# Both shipped prototypes wrote these keys. A missing quest key alone
		# never grants access, even if a milestone traveler was in the village.
		for key in ["hero_name", "race", "job", "egg", "roster", "spot"]:
			if not cfg.has_section_key("traveler", key):
				return false
		for key in ["quest", "claimed", "hatched_species", "equipment", "egg_roll", "legacy"]:
			if cfg.has_section_key("traveler", key):
				return false
		if data.call("area","village") not in ["basement","village"]:
			return false
	elif data.call("version",0) not in [2,SAVE_VERSION]:
		return false
	else:
		for key in (BASE_FIELDS if data.call("version",0)==2 else FIELDS):
			if not cfg.has_section_key("traveler", key):
				return false
	for key in FIELDS:
		if cfg.has_section_key("traveler", key) and typeof(data.call(key,null)) != typeof(get(key)):
			return false
	race = data.call("race","")
	job = data.call("job","")
	hero_name = data.call("hero_name","").strip_edges().left(16)
	if race not in RACES or job not in JOBS or hero_name.is_empty():
		return false
	dye = clampi(int(data.call("dye",0)),0,2)
	var saved_bonus = data.call("bonus",[])
	bonus = [0,0,0,0,0,0]
	if saved_bonus is Array and saved_bonus.size() == 6:
		var pool := 3
		for i in range(6):
			if not saved_bonus[i] is int:
				return false
			bonus[i] = clampi(int(saved_bonus[i]),0,pool)
			pool -= bonus[i]
	equipment = data.call("equipment", {})
	for id in equipment:
		if id not in GEAR or equipment[id] != id:
			return false
	level = clampi(int(data.call("level",1)),1,999)
	if not _load_hud(cfg, data.call("version",0)==SAVE_VERSION): return false
	xp = clampi(int(data.call("xp",0)),0,level*24-1)
	hp = clampi(int(data.call("hp",max_hp())),1,max_hp())
	mp = clampi(int(data.call("mp",max_mp())),0,max_mp())
	herbs = maxi(0,int(data.call("herbs",3)))
	stones = maxi(0,int(data.call("stones",5)))
	egg = data.call("egg",false)
	roster.clear()
	for item in data.call("roster",[]):
		if not PETS.has(item):
			return false
		if item not in roster:
			roster.append(item)
	pet = str(data.call("pet",""))
	if pet not in roster:
		pet = "" if roster.is_empty() else roster[0]
	area = data.call("area","village")
	bag_slots = data.call("bag_slots",{"egg":0,"herb":1,"stone":2})
	if unversioned and not egg:
		bag_slots.erase("egg")
	var positions := {}
	for key in bag_slots:
		if not key is String or key.is_empty():
			return false
		var dest = bag_slots[key]
		if not dest is int or dest < 0 or dest >= BAG_SIZE or positions.has(dest) or equipment.has(key):
			return false
		positions[dest] = true
	if not bag_slots.has_all(["herb","stone"]) or bag_slots.has("egg") != egg:
		return false
	nickname = str(data.call("nickname","")).left(16)
	feminine = bool(data.call("feminine",false))
	look = clampi(int(data.call("look",0)),0,1)
	for key in ["suit_color","hair_color","skin_color"]:
		var tint = data.call(key,get(key))
		if tint is Color: set(key,tint)
	spot = data.call("spot",START)
	legacy = unversioned or data.call("legacy",false)
	quest = data.call("quest","complete")
	claimed.clear()
	for id in data.call("claimed",CHESTS):
		if id not in CHESTS or id in claimed:
			return false
		claimed.append(id)
	hatched_species = data.call("hatched_species","")
	egg_roll = _roll() if unversioned and egg else data.call("egg_roll","")
	if not _valid_quest():
		return false
	if data.call("version",0)!=SAVE_VERSION and not hatched_species.is_empty():
		dolls.append(hatched_species)
	if unversioned:
		area = "town" if area == "basement" else "village"
		spot = START if area == "town" else Vector2(680,864)
		# Don't reveal a legacy egg until its one-time roll is safely on disk.
		return save_profile() == OK
	if area not in ["town","dungeon","village","gion"] or (area in ["gion","village"] and quest != "complete") or (area == "dungeon" and quest == "new"):
		area = "town"
		spot = START
	return true

func _valid_quest() -> bool:
	if egg and (egg_roll not in PETS or not hatched_species.is_empty()):
		return false
	if not hatched_species.is_empty() and (hatched_species != egg_roll or hatched_species not in roster):
		return false
	if legacy:
		return quest == "complete" and claimed.size() == CHESTS.size()
	for chest in ["armory","storeroom"]:
		for item in REWARDS[chest]:
			if (item in bag_slots or item in equipment) != (chest in claimed):
				return false
	if "hatchery" in claimed:
		if claimed.size() != CHESTS.size() or (not egg and hatched_species.is_empty()):
			return false
	elif egg or not egg_roll.is_empty() or not hatched_species.is_empty():
		return false
	if hatched_species.is_empty():
		return roster.is_empty() and (quest == "active" or (quest == "new" and claimed.is_empty()))
	return quest in ["ready","complete"]


func _load_hud(cfg: ConfigFile,current: bool) -> bool:
	var defaults = get_script().new()
	for key in FIELDS:
		if key in BASE_FIELDS: continue
		var value = cfg.get_value("traveler",key) if current else defaults.get(key)
		if key == "preferences":
			preferences = defaults.preferences
			for pref in value:
				if not value[pref] is bool: return false
				if preferences.has(pref): preferences[pref] = value[pref]
		else: set(key,value)
	if growth.size()!=6 or satiety<0 or satiety>100 or meals<0 or minutes<0: return false
	for n in growth:
		if not n is int or n<0 or n>2994: return false
	if remaining_points()<0 or bindings.size()!=2: return false
	for bar in 2:
		if not bindings[bar] is Array or bindings[bar].size()!=8: return false
		for id in bindings[bar]:
			if id!="" and id not in (HERO_ACTIONS if bar==0 else PET_ACTIONS): return false
	for i in friends:
		if i not in range(3): return false
	for species in dolls:
		if species not in PETS: return false
	for letter in inbox:
		if not letter is Dictionary or not letter.get("sender") is String or not letter.get("text") is String: return false
		if not letter.get("kind") is String or not letter.get("unread") is bool: return false
	return true
