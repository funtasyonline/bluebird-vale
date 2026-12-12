extends RefCounted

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
const START = Vector2(554,424)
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
var egg := true
var roster: Array[String] = []
var pet := ""
var area := "basement"
var bag_slots := {"egg":0,"herb":1,"stone":2}
var nickname := ""
var feminine := false
var look := 0
var suit_color := Color.TRANSPARENT
var hair_color := Color.TRANSPARENT
var skin_color := Color("#efbd95")
var spot := START
var slot := 0
var local_profile := "Guest"

func stats() -> Array:
	var result: Array = {"Human":[7,7,7,7,7,7], "Elf":[5,8,9,6,8,6], "Dwarf":[9,5,5,8,6,9]}[race].duplicate()
	var index: int = {"Soldier":0, "Diviner":2, "Journeyman":1}[job]
	result[index] += 2
	for i in range(bonus.size()):
		result[i] += bonus[i]
	return result

func max_hp() -> int:
	return 25 + int(stats()[5]) * 2 + (level - 1) * 4 + (5 if job == "Soldier" else 0)

func max_mp() -> int:
	return 5 + int(stats()[2]) + (level - 1) * 2 + (6 if job == "Diviner" else 0)

func rest() -> void:
	hp = max_hp()
	mp = max_mp()
	herbs = maxi(herbs, 3)
	stones = maxi(stones, 5)

func hatch() -> bool:
	if not egg:
		return false
	egg = false
	recruit("slime")
	return true

func recruit(species: String) -> void:
	if not roster.has(species):
		roster.append(species)
	if pet.is_empty():
		pet = species

func use_herb() -> int:
	if herbs <= 0 or hp >= max_hp():
		return 0
	herbs -= 1
	var before := hp
	hp = mini(max_hp(), hp + 18)
	return hp - before

func reward() -> bool:
	xp += 12
	if xp < level * 24:
		return false
	xp -= level * 24
	level += 1
	hp = max_hp()
	mp = max_mp()
	return true

func file_path() -> String:
	var profile_key := local_profile.strip_edges().to_lower().sha256_text().left(24)
	return save_root.path_join("%s_traveler_%d.cfg" % [profile_key,slot])

func save_profile() -> Error:
	var cfg := ConfigFile.new()
	for key in ["hero_name","race","job","dye","bonus","level","xp","hp","mp","herbs","stones","egg","roster","pet","spot","area","bag_slots","nickname","feminine","look","suit_color","hair_color","skin_color"]:
		cfg.set_value("traveler", key, get(key))
	var path := file_path()
	var err := cfg.save(path + ".tmp")
	if err != OK:
		return err
	return DirAccess.rename_absolute(path + ".tmp", path)

func load_profile(which: int) -> bool:
	slot = which
	var cfg := ConfigFile.new()
	if cfg.load(file_path()) != OK:
		return false
	var data = func(key, fallback): return cfg.get_value("traveler", key, fallback)
	race = str(data.call("race","Human"))
	job = str(data.call("job","Soldier"))
	if race not in RACES or job not in JOBS:
		return false
	hero_name = str(data.call("hero_name","Robin")).left(16)
	dye = clampi(int(data.call("dye",0)),0,2)
	var saved_bonus = data.call("bonus",[])
	bonus = [0,0,0,0,0,0]
	if saved_bonus is Array and saved_bonus.size() == 6:
		var pool := 3
		for i in range(6):
			bonus[i] = clampi(int(saved_bonus[i]),0,pool)
			pool -= bonus[i]
	level = clampi(int(data.call("level",1)),1,999)
	xp = clampi(int(data.call("xp",0)),0,level*24-1)
	hp = clampi(int(data.call("hp",max_hp())),1,max_hp())
	mp = clampi(int(data.call("mp",max_mp())),0,max_mp())
	herbs = maxi(0,int(data.call("herbs",3)))
	stones = maxi(0,int(data.call("stones",5)))
	egg = bool(data.call("egg",true))
	roster.clear()
	for item in data.call("roster",[]):
		if PETS.has(item) and item not in roster:
			roster.append(item)
	pet = str(data.call("pet",""))
	if pet not in roster:
		pet = "" if roster.is_empty() else roster[0]
	area = str(data.call("area","village"))
	if area not in ["basement","village"]: area="basement"
	var saved_slots = data.call("bag_slots",{})
	if saved_slots is Dictionary:
		var mapped: Dictionary={}
		for item in ["egg","herb","stone"]:
			var dest:int=int(saved_slots.get(item,bag_slots[item]))
			if dest<0 or dest>=60 or mapped.values().has(dest): break
			mapped[item]=dest
		if mapped.size()==3: bag_slots=mapped
	nickname = str(data.call("nickname","")).left(16)
	feminine = bool(data.call("feminine",false))
	look = clampi(int(data.call("look",0)),0,1)
	for key in ["suit_color","hair_color","skin_color"]:
		var tint = data.call(key,get(key))
		if tint is Color: set(key,tint)
	var point = data.call("spot",START)
	spot = point if point is Vector2 else START
	return true

