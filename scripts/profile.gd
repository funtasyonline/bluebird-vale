extends RefCounted

const Rooms = preload("res://scripts/gion_rooms.gd")
const Areas = preload("res://scripts/areas.gd")
const Stories = preload("res://scripts/gion_stories.gd")
const Errands = preload("res://scripts/gion_errands.gd")
const Quests = preload("res://scripts/quests.gd")
const Progression = preload("res://scripts/foe_progression.gd")
const Growth = preload("res://scripts/foe_growth.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const Formulas = preload("res://scripts/foe_formulas.gd")
const Skills = preload("res://scripts/class_skills.gd")
const Profession = preload("res://scripts/profession.gd")
const Work = preload("res://scripts/work_skills.gd")
const Loot = preload("res://scripts/loot.gd")
var work_xp := {}
var errands := {}
var stories := {}
var story_flags := {}
var contracts := {}
var tracked_quest := ""
var gion_coins := 0
var reputation := 0

const JOBS = ["Soldier", "Diviner", "Journeyman"]
const RACES = ["Human", "Elf", "Dwarf"]
const DYES = ["Sapphire", "Juniper", "Cranberry"]
const SKILL = {"Soldier":"Impact", "Diviner":"Fire Bolt", "Journeyman":"Feint"}
const DESCRIPTIONS = {
	"Soldier":"Take up Impact and learn to block with a shield.",
	"Diviner":"Learn Prayer, Enchant Blade and Timber Strike.",
	"Journeyman":"Learn Speed and Dodge with Acceleration, Play Dead and Hide."
}
const PetStats = preload("res://scripts/pet_stats.gd")
const PetActions = preload("res://scripts/foe_pet_actions.gd")
const PETS = PetStats.SPECIES
const PET_ROLES = PetStats.ROLES
const START = Vector2(768, 540)
const SAVE_VERSION = 14
const Buffs = preload("res://scripts/foe_buffs.gd")
const Affixes = preload("res://scripts/foe_equipment.gd")
const Quiz = preload("res://scripts/village_quiz.gd")
const CHESTS = ["armory", "storeroom", "hatchery"]
# Slots are stable save keys. Different item IDs can share a slot or a visual.
# Resolve starter gear by the base job so promotions and older saves keep the same pieces.
const GEAR = ["head", "necklace", "hands", "chest", "weapon", "offhand", "ring", "feet"]
const RETIRED_GEAR = ["cape", "cloak"]
const OFFHANDS = {"Soldier":"shield", "Diviner":"book"}
const REWARDS = {
	"armory":["weapon"],
	"storeroom":["armour","ring","boots","gloves","hat","necklace"],
	"hatchery":["egg"]
}
const WEAPONS = {"Soldier":"oak_sword", "Diviner":"willow_staff", "Journeyman":"trail_dagger"}
const WAYFARER = ["wayfarer_tunic","wayfarer_gloves","wayfarer_boots","wayfarer_staff"]
const CLASS_OUTFITS = {
	"weapon":WEAPONS,
	"hat":{"Soldier":"scout_helm","Diviner":"starlight_hat","Journeyman":"scout_hat"},
	"gloves":{"Soldier":"soldier_gloves","Diviner":"diviner_gloves","Journeyman":"trail_gloves"},
	"boots":{"Soldier":"soldier_boots","Diviner":"diviner_boots","Journeyman":"trail_boots"},
	"armour":{"Soldier":"scout_armour","Diviner":"starlight_robes","Journeyman":"trail_jerkin"}
}
const CustomItems = preload("res://scripts/custom_items.gd")
const ShopGear = preload("res://scripts/gion_equipment.gd")
const GEAR_ITEMS = CustomItems.Catalog.GEAR_ITEMS
const ATTRIBUTES = PetStats.ATTRIBUTES
const RANDOM_POINTS_PER_LEVEL := 3
const FREE_POINTS_PER_LEVEL := 3
const BASE_FIELDS = [
	"hero_name", "race", "job", "dye", "bonus", "level", "xp", "hp", "mp", "herbs", "stones",
	"egg", "roster", "pet", "spot", "area", "bag_slots", "nickname", "feminine", "look",
	"suit_color", "hair_color", "skin_color", "quest", "claimed", "equipment", "egg_roll",
	"hatched_species", "legacy"
]
const V3_FIELDS = BASE_FIELDS + ["growth","satiety","meals","minutes","preferences","bindings","friends","inbox","dolls"]
const V5_FIELDS = V3_FIELDS + ["pet_progress","pet_roles","pending_gear"]
const CLASS_FIELDS = ["specialization","advanced","trials","sealed_count","waypoints","encounter_charm","charm_until","prayer_ticks"]
const V7_FIELDS = V5_FIELDS + CLASS_FIELDS
const V8_FIELDS = V7_FIELDS + ["stacks", "bag_size"]
const V9_FIELDS = V8_FIELDS + ["pet_key"]
const V10_FIELDS = V9_FIELDS + ["village_kit","discarded_egg"]
const V11_FIELDS = V10_FIELDS + ["apprentice","food_ticks","food_healing","food_rate"]
const V12_FIELDS = V11_FIELDS + ["base_hp","base_mp","old_origin","mastery","mastery_seed"]
const V13_FIELDS = V12_FIELDS + ["buffs"]
const FIELDS = V13_FIELDS + ["faith","goodwill","cart_pet"]
const CHANNELS = ["Local","Whisper","Party","Guild","Global","Market"]
const REQUESTS = ["Party","Trade","PvP"]
# The original item key is also a save field, a quest reward and a shortcut.
const CAPSULES := {"stone":20, "capsule_2":40, "capsule_3":60}
const CAPSULE_PRICES := {"stone":50, "capsule_2":250, "capsule_3":750}
const HERB_PRICE := 20
# Legacy saves use "herb" for the healer's supply slot. Keep that ID and
# its stack positions while treating the supply as an edible Apple.
const HEALER_RESERVE := {"herb":3, "stone":5}
const HERO_ACTIONS = ["skill","strike","guard","stone","capsule_2","capsule_3","wave","map","bag"]
const PET_ACTIONS = ["Assist","Guard","pet_skill","pet_spell","book"]
const BAG_SIZE = 60
const BAG_PAGE_SIZE := 15
const STACK_SIZE := 40
static var save_root := "user://"

var hero_name := "Robin"
var race := "Human"
# Authoring tools and pre-v11 saves have established jobs. Character
# creation explicitly starts a new, untrained traveler instead.
var job := "Soldier"
var apprentice := false
var food_ticks := 0
var food_healing := 0
var food_rate := 0.
var specialization := ""
var advanced := false
var trials := []
var sealed_count := 0
var waypoints := {}
var encounter_charm := ""
var charm_until := 0
var prayer_ticks := 0
var dye := 0
var bonus: Array[int] = [0,0,0,0,0,0]
var _level := 1
var level: int:
	get: return _level
	set(value):
		# Authoring tools can create a pre-leveled traveler directly. Give
		# them the same growth before calculating HP, MP or spell costs.
		var previous := _level
		_level = clampi(value,1,999)
		if _level == previous: return
		if _level < previous:
			random_growth = [0,0,0,0,0,0]
			base_hp = 0
			base_mp = 0
			previous = 1
		if mastery.is_empty(): mastery_seed = mini(level,Progression.MAX_LEVEL)
		_backfill_growth(previous)
var xp := 0
var hp := 85
var mp := 60
# A draft's race, sex and starting allocation can still change at level 1.
var base_hp := 0
var base_mp := 0
var buffs := {}
var faith := {}
var temple_lessons := []
var goodwill := {}
var cart_pet := ""
var old_origin := false
var mastery := {}
var mastery_seed := 1
var _herbs: int = HEALER_RESERVE.herb
var _stones: int = HEALER_RESERVE.stone
var herbs: int:
	get: return _herbs
	set(value):
		value = clampi(value,0,Work.MAX_ITEM_COUNT)
		_resize_stacks("herb",_herbs,value)
		_herbs = value
var stones: int:
	get: return _stones
	set(value):
		value = clampi(value,0,Work.MAX_ITEM_COUNT)
		_resize_stacks("stone",_stones,value)
		_stones = value
var egg := false
var pet_key := Crypto.new().generate_random_bytes(16).hex_encode()
var roster: Array[String] = []
var pet_progress := {}
# Support slots only. The combat slot is 'pet', and an unassigned pet rests.
var pet_roles := {}
var pet := ""
var area := "town"
var bag_slots := {"herb":0, "stone":1}
var bag_size := BAG_SIZE
# Unequipped totals for materials, consumables, gear and monster drops.
# Each physical copy of gear and each stack of supplies has its own bag slot.
var stacks := {}
# Only nonstandard distributions need storing, e.g. selling one from
# the first of two full stacks leaves 39 and 40 in those exact cells.
var split_counts := {}
var equipment := {}
# Rolled pool bonuses follow individual bag copies. A worn piece is keyed
# by @ plus its ID. No entry means a fixed legacy or shop item.
var affixes := {}
# Old chest rewards and unique monster drops wait here if the bag is full.
var pending_gear := []
var quest := "new"
var claimed: Array[String] = []
var village_kit: Array = []
var discarded_egg := false
var egg_roll := ""
var hatched_species := ""
var starter_pool: Array = PetStats.GION.duplicate()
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
# Only readable characters displayed on the selection screen can be removed.
var _selected_path := ""
var _selected_hash := ""
# Only an active NPC conversation can grant or erase training. Never save it.
var _pet_teacher := ""
var test_preview := false
# Keep player allocations, rolled gains and character creation bonuses separate.
var growth := [0,0,0,0,0,0]
var random_growth := [0,0,0,0,0,0]
var satiety := 100
var meals := 0 # Retained only to load older save files.
var minutes := 8*60
var preferences := {
	"Party":true,"Trade":true,"PvP":true,"mask":true,"names":true,"objective":true,
	"Local chat":true,"Whisper chat":true,"Party chat":true,"Guild chat":true,"System chat":true,"Global chat":true,"Market chat":true,
	"pet_bar":false,"run":true
}
var bindings := [["","","","","","","",""],["","","","","","","",""]]
var friends := []
var inbox := []
var dolls := []
# Optional fields keep older traveler saves loadable.
var life := {}
func front_row() -> bool:
	return life.get("front",false)

func swap_rows() -> bool:
	var previous := _snapshot()
	life.front = not front_row()
	return _commit(previous)

func walk_time(visible: bool, seconds: int) -> String:
	var id := active_pet("walk")
	if id.is_empty(): return ""
	var record: Dictionary = pet_progress[id]
	var before: int = record.bond
	if visible:
		PetStats.intimacy(record,seconds/120.0,"Walk")
	else:
		var elapsed: int = life.get("away",0)+seconds
		PetStats.reduce_bond(record,floori(elapsed/600.0),"Out of sight")
		life.away = elapsed%600
	if record.bond > before: return bond_message(id,before)
	if record.bond < before: return "%s lost Bond while out of sight."%pet_name(id)
	return ""

# Fixed for the lifetime of the traveler, including saves after a realm switch.
var _skill_test: bool

func _init(test_all_skills := false) -> void:
	_skill_test = test_all_skills

func testing_skills() -> bool:
	return _skill_test

func begin_traveler() -> void:
	stones = 0
	if testing_skills(): return
	job = ""
	herbs = 0
	meals = 0
	hp = max_hp()
	mp = max_mp()

static func job_title(id: String) -> String:
	return "Warrior" if id == "Soldier" else id

func at_trainer(id: String) -> bool:
	var trainer: Array = Areas.NPCS[id]
	return area == trainer[2] and spot.distance_to(trainer[3] + Vector2(0,48)) <= 15

func enroll(path: String) -> bool:
	if job != "" or path not in JOBS: return _reject("You already have a path.")
	if not at_trainer("mentor"): return _reject("Visit the class trainer outside Town Center.")
	var previous := _snapshot()
	var health := max_hp()
	var mana := max_mp()
	job = path
	apprentice = true
	hp += max_hp() - health
	mp += max_mp() - mana
	return _commit(previous)

func current_class() -> String:
	if job == "": return "Commoner"
	if apprentice: return "Apprentice " + job_title(job)
	if advanced: return Skills.PATHS[job][specialization]
	return job if specialization.is_empty() else specialization

func class_options() -> Dictionary:
	if advanced or job == "" or (apprentice and not at_trainer("guildmaster")): return {}
	var options := {}
	if specialization.is_empty():
		for path in Skills.PATHS[job]: options[path] = 10
	else:
		options[Skills.PATHS[job][specialization]] = 60
	return options

func promote(path: String) -> bool:
	var options := class_options()
	if path not in options: return _reject("That class is outside your path.")
	if level < options[path]: return _reject("Requires level %d." % options[path])
	var previous := _snapshot()
	if specialization.is_empty():
		specialization = path
		apprentice = false
		for i in bindings[0].size():
			if bindings[0][i].begins_with("cast:") and not can_bind(0,bindings[0][i]): bindings[0][i] = ""
		# Some pre-tutorial travelers never received an Armory chest.
		if legacy:
			for id in rewards_for("armory"):
				if quantity(id) == 0 and id not in pending_gear: pending_gear.append(id)
	else:
		advanced = true
	return _commit(previous)

func skill_book() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if testing_skills():
		entries.assign(Skills.all().values())
		return entries
	if job == "": return entries
	var paths: Dictionary = Skills.PATHS[job]
	var classes := [job]
	if specialization == "":
		classes.append_array(paths.keys())
		classes.append_array(paths.values())
	else:
		classes.append_array([specialization,paths[specialization]])
	for row in Skills.all().values():
		if (apprentice or row.job in classes) and knows(row.id): entries.append(row)
	return entries

func skill_rank(id: String) -> int:
	return Mastery.rank(self,id)

func skill_lock(id: String) -> String:
	return Profession.skill_lock(self,id)

func knows(id: String) -> bool:
	return skill_lock(id).is_empty()

# Keep the usual rank unlocks. Once per spell, an elemental teacher can
# finish the last school rank or offer a practice lesson for a known spell.
func temple_offer(teacher: String, id: String) -> Dictionary:
	if teacher not in Areas.Temples.TEACHERS or not at_trainer(teacher): return {}
	if testing_skills() or apprentice or job!="Diviner" or hp<=0 or id in temple_lessons: return {}
	var row:=Skills.get_skill(id)
	if row.is_empty() or row.job not in [specialization,current_class()]: return {}
	if row not in Skills.temple_spells(Areas.Temples.TEACHERS[teacher],specialization): return {}
	var school:=Mastery.school(id)
	var rank:=skill_rank(school)
	if rank>=Progression.MAX_LEVEL: return {}
	var learn:=not knows(id)
	var cost:=Progression.skill_cost(rank)
	if learn:
		if row.rank_school!=school or row.rank!=rank+1: return {}
		cost-=mastery.get(school,{}).get("xp",0)
	else:
		cost=maxi(1,roundi(cost*.10))
	return {"school":school,"xp":cost,"learn":learn}

func study_spell(teacher: String, id: String) -> bool:
	var offer:=temple_offer(teacher,id)
	if offer.is_empty(): return _reject("That lesson isn’t available.")
	var previous:=_snapshot()
	Mastery.award(self,{offer.school:offer.xp},1.)
	temple_lessons.append(id)
	return _commit(previous)

func equipment_error(id: String) -> String:
	return Profession.equipment_error(self,id)

func field_error(id: String) -> String:
	return Profession.field_error(self,id)

func prayer_cost() -> int:
	if testing_skills(): return 0
	return int(stats()[2] / 4.0)

func cast_field(id: String, destination := "") -> bool:
	var reason := field_error(id)
	if reason != "": return _reject(reason)
	var previous := _snapshot()
	if not Profession.apply_field(self,Skills.get_skill(id),destination): return _reject("Choose an available destination.")
	return _commit(previous)

func mark_waypoint(index: int) -> bool:
	if index not in range(3) or quest != "complete" or not knows("rainbow_bridge"):
		return _reject("Cannot mark this location.")
	var previous := _snapshot()
	waypoints[str(index)] = {"area":area,"spot":spot}
	return _commit(previous)

func herb_price(buying: bool) -> int:
	if knows("bargaining"):
		# Vale uses one vendor for buying and selling the same unlimited stock.
		var trading := skill_rank("bargaining") + Formulas.school_bonus(self,"trading")
		var purchase := Formulas.bargain(HERB_PRICE,trading,true)
		return purchase if buying else mini(purchase,Formulas.bargain(HERB_PRICE,trading,false))
	return HERB_PRICE if buying else CustomItems.resale(HERB_PRICE)

func trade_herb(buying: bool, area_data) -> bool:
	if area != "village" or not area_data or area_data.id != area or not area_data.points.has("market") \
			or spot.distance_to(area_data.points.market.landing) > 15:
		return _reject("Visit Sora at the Bluebird Village market.")
	var price := herb_price(buying)
	if buying and herbs >= Work.MAX_ITEM_COUNT: return _reject("You cannot carry any more Apples.")
	if buying and gion_coins < price: return _reject("Not enough coins.")
	if not buying and herbs <= HEALER_RESERVE.herb: return _reject("Keep the three Apples supplied by the healer.")
	var previous := _snapshot()
	herbs += 1 if buying else -1
	gion_coins += -price if buying else price
	return _commit(previous)

# Presence in work_xp is the unlock. Existing progress is already learned.
func study(area_data, skill: String) -> bool:
	if not Work.can_study(self,area_data,skill): return _reject("Visit the teacher in Gion.")
	if skill in work_xp: return _reject("Already learned.")
	var previous := _snapshot()
	if skill in Work.TUITION:
		var lesson: Array=Work.TUITION[skill]
		if bag_count(lesson[0])<lesson[1]: return _reject("Bring %d × %s to your teacher."%[lesson[1],lesson[0]])
		_take_stack(lesson[0],lesson[1],false)
	work_xp[skill]=0
	return _commit(previous)

func durability(tool: String) -> int:
	if bag_count(tool)==0: return 0
	return clampi(life.get("uses",{}).get(tool,Work.DURABILITY),0,Work.DURABILITY)

func buy_tool(field, skill: String, tool: String) -> bool:
	if not Work.can_study(self,field,skill) or tool not in Work.supplies(skill): return _reject("Visit the instructor.")
	if bag_count(tool)>0: return _reject("You already have a "+tool+".")
	if gion_coins<Work.TOOL_PRICE: return _reject("You need %d coins."%Work.TOOL_PRICE)
	var previous := _snapshot()
	gion_coins-=Work.TOOL_PRICE
	if life.has("uses"): life.uses.erase(tool)
	add_stack(tool)
	return _commit(previous)

# Check the station and ingredients again at completion. Nothing is reserved
# up front, so stopping partway through a cycle never costs materials.
func complete_work(area_data, skill: String, index: int) -> bool:
	var reason := Work.work_error(self,area_data,skill,index)
	if not reason.is_empty(): return _reject(reason)
	var previous := _snapshot()
	var row: Array = Work.RECIPES[skill][index]
	var tool := Work.tool(skill,index)
	var left := durability(tool)-1
	if left==0:
		_take_stack(tool)
		if life.has("uses"): life.uses.erase(tool)
	else:
		if not life.has("uses"): life.uses={}
		life.uses[tool]=left
	for input in row[2]:
		_take_stack(input,row[2][input],false)
	add_crafted_item(row[0])
	work_xp[skill] = mini(Work.MAX_XP,work_xp.get(skill,0) + Work.gain(skill))
	return _commit(previous)

static func item_effect(id: String) -> Dictionary:
	if id in CustomItems.items: return CustomItems.effect(CustomItems.items[id])
	return Work.effect(id)

func item_error(key: String) -> String:
	var effect := item_effect(base_id(key))
	if effect.is_empty() or stack_count(key)<1: return "Item unavailable."
	if effect.has("buff"): return Buffs.error(buffs,effect.buff,int(Time.get_unix_time_from_system()))
	if effect.has("food"): return "You are full." if satiety>=100 else ""
	if hp>=max_hp() or not effect.has("hp"):
		if mp>=max_mp() or not effect.has("mp"): return "Nothing to restore."
	return ""

func consume_work_item(key: String, persist := true) -> bool:
	if hp==0: return _reject("Speak to the hospital healer first.")
	var effect := item_effect(base_id(key))
	if effect.is_empty() or stack_count(key) < 1: return _reject("That item is unavailable.")
	if effect.has("buff"): return _use_buff(key,effect.buff,persist)
	var serving: int = effect.get("food",0)
	if serving > 0 and satiety >= 100: return _reject("You are full.")
	var health := hp if serving > 0 else mini(max_hp(),hp+effect.get("hp",0))
	var mana := mini(max_mp(),mp+effect.get("mp",0))
	var food := mini(100,satiety+effect.get("food",0))
	if health==hp and mana==mp and food==satiety: return _reject("Nothing to restore.")
	var previous := _snapshot()
	_take_stack(key)
	hp = health
	mp = mana
	if serving > 0: _digest(food-satiety,effect.get("hp",serving))
	return not persist or _commit(previous)

func _use_buff(key: String, id: String, persist := true) -> bool:
	var now := int(Time.get_unix_time_from_system())
	expire_buffs(now)
	var previous := _snapshot()
	if not Buffs.activate(buffs,id,now): return _reject(Buffs.error(buffs,id,now))
	_take_stack(key)
	return not persist or _commit(previous)

func expire_buffs(now := int(Time.get_unix_time_from_system())) -> bool:
	var changed := false
	if not goodwill.is_empty() and goodwill.until <= now:
		goodwill.clear()
		changed = true
	if buffs.is_empty() or not Buffs.prune(buffs,now): return changed
	hp = mini(hp,max_hp())
	mp = mini(mp,max_mp())
	return true

func _digest(amount: int, recovery: int) -> void:
	satiety += amount
	food_ticks += amount
	food_healing += recovery
	food_rate = float(food_healing)/food_ticks

func unspent_points() -> int:
	var remaining := (level-1)*FREE_POINTS_PER_LEVEL
	for n in growth: remaining -= n
	return remaining

func remaining_points() -> int:
	return unspent_points()

func raise_attribute(index: int) -> bool:
	if index not in range(6) or remaining_points()<=0: return _reject("No points available.")
	var previous := _snapshot()
	growth[index] += 1
	return _commit(previous)

# Only explicit overrides are saved, so older travelers follow the project defaults.
const ENCOUNTER_DEFAULTS := {"outdoor_percent":10,"dungeon_percent":100}
const MAX_ENCOUNTER_PERCENT := 200

func encounter_percent(key: String) -> int:
	if preferences.has(key): return preferences[key]
	var fallback: int = ENCOUNTER_DEFAULTS[key]
	var value = ProjectSettings.get_setting("encounters/"+key,fallback)
	if not (value is float or value is int) or not is_finite(float(value)): return fallback
	return roundi(clampf(value,0,MAX_ENCOUNTER_PERCENT))

func set_encounter_percent(key: String, percent: int) -> bool:
	if key not in ENCOUNTER_DEFAULTS or percent < -1 or percent > MAX_ENCOUNTER_PERCENT:
		return _reject("Invalid encounter rate.")
	var previous := _snapshot()
	if percent == -1: preferences.erase(key)
	else: preferences[key] = percent
	return _commit(previous)

func toggle_preference(key: String) -> bool:
	if not preferences.get(key) is bool: return false
	var previous := _snapshot()
	preferences[key] = not preferences[key]
	return _commit(previous)

func can_bind(bar: int, id: String) -> bool:
	if id == "": return true
	if id == "skill" and (job == "" or apprentice): return false
	if bar == 1 and id.begins_with("pet:"):
		var skill := id.substr(4).to_int()
		return id == "pet:%d"%skill and roster.any(func(pet_id): return skill in pet_progress[pet_id].skills) and PetActions.row(skill).get("battle",false)
	if bar == 1: return id in PET_ACTIONS or id in pet_progress
	if id.begins_with("cast:"):
		var key := id.substr(5)
		return knows(key) and Skills.get_skill(key).kind != "passive"
	return id in HERO_ACTIONS

func assign_slot(bar: int,index: int,id: String,persist := true) -> bool:
	if bar not in [0,1] or index not in range(8): return false
	if not can_bind(bar,id): return _reject("This shortcut is unavailable.")
	var previous := _snapshot()
	bindings[bar][index] = id
	return _commit(previous) if persist else true

func advance_time(count: int, rng: RandomNumberGenerator = null) -> void:
	while count > 0:
		# Field minutes advance once per second. Honor every crossed hour
		# even if a frame advances multiple prayer, food or upkeep ticks.
		var elapsed := mini(count,60 - minutes % 60)
		if hp>0: _pulse(elapsed)
		minutes += elapsed
		count -= elapsed
		if pet_roles.has("soul") and soul_seconds_left(pet_roles.soul) == 0:
			var expiry: int = pet_progress[pet_roles.soul].soul_until
			var id: String = pet_roles.soul
			_end_soul(id)
			pet_progress[id].soul_ready -= minutes - expiry
		if minutes % 60 == 0 and hp>0:
			if rng == null: rng = RandomNumberGenerator.new()
			_hourly_recovery(rng)

func _pulse(count: int) -> void:
	if prayer_ticks > 0:
		var ticks := mini(prayer_ticks,floori((minutes%5+count)/5.0))
		for i in ticks:
			mp = mini(max_mp(),mp + Formulas.prayer_tick(stats()[2],randi_range(88,100),Formulas.school_bonus(self,"prayer")))
			prayer_ticks -= 1
			if mp == max_mp():
				prayer_ticks = 0
				break
	# One pulse per five field minutes. A normal serving lasts 150 seconds.
	# Count crossed boundaries, even when a frame spans several ticks.
	var pulses := mini(food_ticks,floori((minutes%5+count)/5.0))
	for i in pulses:
		if satiety <= 0: break
		var restored := food_healing - floori(food_rate*(food_ticks-1)+.000001)
		hp = mini(max_hp(),hp + restored)
		food_healing -= restored
		food_ticks -= 1
	if food_ticks == 0: food_rate = 0.

# Vale pools the cost of resting pets, including paused equipment roles.
const ACTIVE_LEVELS_PER_MP := 8
const REST_LEVELS_PER_MP := 24
const REST_MP_CAP := 6

# Current rates for the roster and the hourly tick. Snapshot each role once
# so a pet forced to rest never gets charged a second time in the same hour.
func pet_upkeep() -> Dictionary:
	var a := stats()
	var food := 1.0 + satiety * 0.006
	var health: float = (a[5] + Formulas.extra(self,"hp_recovery")) * food
	var mana: float = (a[2] / 2.0 + Formulas.extra(self,"mp_recovery")) * food
	var cart := pet_cart(cart_pet)
	health += cart.get("hp",0)
	mana += cart.get("mp",0)
	var soul := active_pet("soul")
	if soul != "": mana += 5.0 + pet_stats(soul).attributes[2] * 0.2
	var active := {}
	var resting: Array[String] = []
	var active_mp := 0
	var reserve_levels := 0
	for id in roster:
		if pet_role(id) != "walk" and active_pet(pet_role(id)) == id:
			active[id] = floori(pet_progress[id].level / float(ACTIVE_LEVELS_PER_MP))
			active_mp += active[id]
		else:
			resting.append(id)
			reserve_levels += pet_progress[id].level
	var reserve_mp := mini(REST_MP_CAP,floori(reserve_levels / float(REST_LEVELS_PER_MP)))
	return {"hp_recovery":int(health),"mp_recovery":int(mana),"active":active,
		"resting":resting,"active_mp":active_mp,"reserve_mp":reserve_mp}

func _fed_pet(id: String, rng: RandomNumberGenerator) -> void:
	var record: Dictionary = pet_progress[id]
	if record.bond < 30:
		PetStats.intimacy(record,rng.randi_range(2,6) * 0.01,"Upkeep")

# UserInfo.cs:2868–3034. Recover first, then pay active pets in roster order
# before sharing any remaining MP with the resting group.
func _hourly_recovery(rng: RandomNumberGenerator) -> void:
	var plan := pet_upkeep()
	satiety = maxi(0,satiety - maxi(1,Formulas.extra(self,"food_effect")))
	if satiety == 0:
		food_ticks = 0
		food_healing = 0
		food_rate = 0.
	hp = mini(max_hp(),hp + plan.hp_recovery)
	mp = mini(max_mp(),mp + plan.mp_recovery)
	for id in plan.active:
		if mp >= plan.active[id]:
			mp -= plan.active[id]
			_fed_pet(id,rng)
		else:
			_assign_pet(id,"rest")
	var fed := mp >= int(plan.reserve_mp)
	if fed: mp -= plan.reserve_mp
	for id in plan.resting:
		if fed:
			_fed_pet(id,rng)
		elif rng.randf() < 0.2:
			var record: Dictionary = pet_progress[id]
			PetStats.reduce_bond(record,1,"Hungry")
			if record.bond < PET_ROLES[pet_role(id)]: _assign_pet(id,"rest")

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


func _origin() -> Array:
	# Keep existing characters' exact pre-migration racial and job stats.
	if not old_origin: return Growth.starting(race,feminine)
	var result: Array = {"Human":[7,7,7,7,7,7], "Elf":[5,8,9,6,8,6], "Dwarf":[9,5,5,8,6,9]}[race].duplicate()
	if job != "":
		var index: int = {"Soldier":0, "Diviner":2, "Journeyman":1}[job]
		result[index] += 2
	return result

func stats() -> Array:
	var result := _origin()
	for i in range(bonus.size()):
		result[i] += bonus[i] + growth[i] + random_growth[i]
		if not affixes.is_empty(): result[i] += Formulas.extra(self,"bonus_"+ATTRIBUTES[i].to_lower())
	for id in equipment.values():
		var item := gear_item(id,job)
		if item.has("attribute") and gear_requirement(item).is_empty():
			result[item.attribute] += item.bonus
	if not buffs.is_empty(): Buffs.apply_stats(result,buffs,int(Time.get_unix_time_from_system()))
	if not goodwill.is_empty() and goodwill.until > int(Time.get_unix_time_from_system()):
		result[4] += goodwill.luck
	return result

# Only these two values are saved and carried forward by level-up rolls.
func permanent_hp() -> int:
	return base_hp if base_hp > 0 else Growth.initial_hp(_origin()[5] + bonus[5])

func permanent_mp() -> int:
	return base_mp if base_mp > 0 else Growth.initial_mp(_origin()[2] + bonus[2])

# UserInfo.RecalculateStats adds worn affixes before applying timed dolls.
func equipment_bonus(key: String) -> int:
	var total := 0
	for id in equipment.values():
		var item := gear_item(id,job)
		var modifiers: Dictionary = affixes.get("@"+id,item)
		if modifiers.has(key) and gear_requirement(item).is_empty(): total += modifiers[key]
	return total

func max_hp() -> int:
	var amount := permanent_hp() + equipment_bonus("max_hp")
	return amount if buffs.is_empty() else Buffs.max_hp(amount,buffs,int(Time.get_unix_time_from_system()))

func max_mp() -> int:
	var amount := permanent_mp() + equipment_bonus("max_mp")
	return amount if buffs.is_empty() else Buffs.max_mp(amount,buffs,int(Time.get_unix_time_from_system()))

func treatment_price() -> int:
	return mini(gion_coins,maxi(1,floori(gion_coins*.05))) if level>10 else 0

func treat() -> bool:
	if area!="gion_12": return _reject("Visit the hospital.")
	var previous := _snapshot()
	gion_coins-=treatment_price()
	rest()
	return _commit(previous)

func rest() -> void:
	prayer_ticks = 0
	food_ticks = 0
	food_healing = 0
	food_rate = 0.
	satiety = 100
	hp = max_hp()
	mp = max_mp()
	for record in pet_progress.values(): record.hp = record.max_hp
	herbs = maxi(herbs, HEALER_RESERVE.herb)


func objective() -> String:
	if quest == "new":
		return "Speak to the Village Head"
	if quest == "ready":
		return "Report to the Village Head" if area == "town" else "Go upstairs to report to the Village Head"
	if quest == "complete":
		var goal := Quests.objective(self)
		if goal != "": return goal
		if area in Areas.CustomMaps.exits:
			var link := Areas.link_to(self,Areas.objective(self))
			return "Travel to " + Areas.TITLES[link[1]]
		if area in Areas.ROOM_PARENTS: return "Step outside into " + Areas.TITLES[Areas.ROOM_PARENTS[area]]
		if area in Areas.Grasslands.RETURN: return "Return to Gion"
		return {"town":"Step outside into Gion", "dungeon":"Climb back to Town Center",
			"gion":"Explore Gion", "village":"Explore Bluebird Village"}[area]
	if egg:
		return "Open Inventory → Beast Egg → Hatch"
	if area == "town":
		return "Take the stairs to the Newbie Dungeon"
	if discarded_egg: return "Collect a replacement egg from the Hatchery"
	for id in CHESTS:
		if id not in claimed:
			return "Open the %s chest" % id.capitalize()
	return "Return to the Village Head"

static func gear_item(id: String, profession: String) -> Dictionary:
	id = base_id(id)
	var item := _gear_definition(id,profession)
	var combat := Affixes.combat_item(id)
	return item.merged(combat,true) if not item.is_empty() and not combat.is_empty() else item

static func _gear_definition(id: String, profession: String) -> Dictionary:
	if id in Quiz.ITEMS: return Quiz.ITEMS[id]
	if id in ShopGear.ITEMS: return ShopGear.ITEMS[id]
	if id in CustomItems.items: return CustomItems.gear(CustomItems.items[id])
	if id in CLASS_OUTFITS: id = CLASS_OUTFITS[id].get(profession,"")
	if id in GEAR_ITEMS: return GEAR_ITEMS[id]
	if id in Loot.GEAR: return Loot.GEAR[id]
	return Work.gear(id,GEAR_ITEMS,CLASS_OUTFITS,profession)

static func gear_visual(id: String, profession: String) -> String:
	var item := gear_item(id,profession)
	return item.get("visual","") if item.get("job",profession) == profession else ""

func gear_requirement(item: Dictionary) -> String:
	if item.get("job",job) != job: return "Requires " + item.job
	if item.get("equip_level",1) > level: return "Requires level %d" % item.equip_level
	return ""

func can_equip(id: String) -> bool:
	var item := gear_item(id,job)
	return not item.is_empty() and gear_requirement(item).is_empty()

func rewards_for(key: String) -> Array:
	if not village_kit.is_empty(): return Quiz.rewards(village_kit,key)
	var items: Array = REWARDS.get(key,[]).duplicate()
	if key == "armory" and OFFHANDS.has(job): items.append(OFFHANDS[job])
	return items

func starter_equipment() -> Dictionary:
	# Return the class-specific pieces in the same order as the inventory.
	var defaults := {}
	for id in rewards_for("armory") + rewards_for("storeroom"):
		var item := gear_item(id,job)
		if item.is_empty(): continue
		var key: String = item.slot
		if not defaults.has(key): defaults[key] = id
	var result := {}
	for key in GEAR:
		if defaults.has(key): result[key] = defaults[key]
	return result

func is_equipped(id: String) -> bool:
	return equipment.find_key(id) != null

func can_swap_copy(key: String) -> bool:
	var id := base_id(key)
	if not Affixes.rollable(id) or not is_equipped(id) or key not in bag_slots: return false
	var fixed: Dictionary = Affixes.BONUSES.get(id,{})
	return affixes.get(key,fixed) != affixes.get("@"+id,fixed)

func bag_capacity() -> int:
	return bag_size

static func base_id(key: String) -> String:
	return key.get_slice("#",0)

static func stack_limit(key: String) -> int:
	var id := base_id(key)
	if id in CustomItems.items: return 1 if CustomItems.items[id].kind == "gear" else STACK_SIZE
	if id=="herb" or id in CAPSULES or id in Buffs.ITEMS: return STACK_SIZE
	var recipe := Work.find_item(id)
	return STACK_SIZE if not recipe.is_empty() and recipe[0] not in Work.PATTERNS else 1

static func _stack_key(id: String, index: int) -> String:
	return id if index == 0 else id + "#" + str(index)

static func _stack_index(key: String) -> int:
	# Without a delimiter get_slice may return the entire numeric item name.
	return key.get_slice("#",1).to_int() if "#" in key else 0

static func _stack_slots(id: String, count: int) -> int:
	return ceili(float(count) / stack_limit(id))

func bag_count(key: String) -> int:
	var id := base_id(key)
	if id=="Apple": return herbs
	match id:
		"egg": return int(egg)
		"herb": return herbs
		"stone": return stones
	return stacks.get(id,int(bag_slots.has(id)))

func quantity(key: String) -> int:
	return bag_count(key) + int(is_equipped(base_id(key)))

static func bag_key(key: String) -> String:
	return "herb"+key.substr(5) if base_id(key)=="Apple" else key

func stack_count(key: String) -> int:
	key=bag_key(key)
	if key not in bag_slots: return 0
	var index := _stack_index(key)
	var id := base_id(key)
	if id in split_counts: return split_counts[id][index]
	var limit := stack_limit(key)
	return clampi(bag_count(key) - index * limit,0,limit)

# Normally only the final stack is partially full. Keep other partial stacks
# in place after a vendor sale, then top them up before opening new slots.
func _resize_split(id: String, before: int, delta: int, selected: int) -> int:
	var sizes: Array = split_counts.get(id,[])
	if sizes.is_empty():
		sizes.resize(_stack_slots(id,before))
		sizes.fill(STACK_SIZE)
		if before % STACK_SIZE: sizes[-1] = before % STACK_SIZE
	if delta > 0:
		for i in sizes.size():
			var added := mini(delta,STACK_SIZE-sizes[i])
			sizes[i] += added
			delta -= added
			if delta == 0: break
		while delta > 0:
			sizes.append(mini(delta,STACK_SIZE))
			delta -= sizes[-1]
	else:
		while delta < 0:
			var index := selected if selected >= 0 else sizes.size()-1
			var taken := mini(-delta,sizes[index])
			sizes[index] -= taken
			delta += taken
			if sizes[index] == 0:
				sizes[index] = sizes[-1]
				sizes.pop_back()
			selected = -1
	split_counts.erase(id)
	for i in range(sizes.size()-1):
		if sizes[i] != STACK_SIZE:
			split_counts[id] = sizes
			break
	return sizes.size()

# Keep the original key for the first stack. Positions are independent of
# key order, so renaming the last key can free the exact slot just sold.
func _resize_stacks(id: String, before: int, after: int, key := "") -> void:
	var start: int = split_counts[id].size() if id in split_counts else _stack_slots(id,before)
	var end := _stack_slots(id,after)
	var selected := _stack_index(key) if key != "" else -1
	if id in split_counts or (selected >= 0 and selected < start-1 and stack_limit(id) > 1):
		end = _resize_split(id,before,after-before,selected)
	if start == end: return
	if end < start:
		# A removed individual copy is replaced by the last bag key.
		# Preserve that copy's rolled bonuses, including an empty roll.
		if not affixes.is_empty() and stack_limit(id) == 1:
			if selected >= 0 and selected < end:
				affixes.erase(key)
				_move_affixes(_stack_key(id,start-1),key)
			for i in range(end,start): affixes.erase(_stack_key(id,i))
		if selected >= 0 and selected < end: bag_slots[key] = bag_slots[_stack_key(id,start-1)]
		for i in range(end,start): bag_slots.erase(_stack_key(id,i))
		return
	var used := {}
	for pos in bag_slots.values(): used[pos] = true
	var index := 0
	for i in range(start,end):
		while index in used: index += 1
		if index == bag_size: bag_size += BAG_PAGE_SIZE
		bag_slots[_stack_key(id,i)] = index
		index += 1

static func collectible(id: String) -> bool:
	return id.count(":")==1 and id.get_slice(":",0) in ["card","doll"] and id.get_slice(":",1) in PETS

func album(kind: String) -> Array:
	return dolls if kind=="doll" else life.get("cards",[])

func file_collectible(key: String) -> bool:
	var id:=base_id(key)
	if not collectible(id) or not stack_count(key): return _reject("This collectible is unavailable.")
	var species:=id.get_slice(":",1)
	if species in album(id.get_slice(":",0)): return _reject("Already in the book. You can trade this copy.")
	var previous:=_snapshot()
	_take_stack(key)
	if id.begins_with("card:"):
		if not life.has("cards"): life.cards=[]
		life.cards.append(species)
	else: dolls.append(species)
	return _commit(previous)

static func _non_recipe_stock(id: String) -> bool:
	return collectible(id) or Work.is_work_tool(id) or id in ["capsule_2","capsule_3"] or id in Loot.GEAR or id in ShopGear.ITEMS or id in CustomItems.items or id in Buffs.ITEMS or id in PetStats.ACCESSORIES

static func is_stock(id: String) -> bool:
	return _non_recipe_stock(id) or not Work.find_item(id).is_empty()

func add_crafted_item(id: String, rng: RandomNumberGenerator = null) -> int:
	var index := bag_count(id)
	if add_stack(id) != 1: return 0
	if Affixes.rollable(id):
		if rng == null: rng = RandomNumberGenerator.new()
		affixes[_stack_key(id,index)] = Affixes.roll(id,rng)
	return 1

func _move_affixes(source: String, destination: String) -> void:
	if source in affixes:
		affixes[destination] = affixes[source]
		affixes.erase(source)

func _valid_affixes() -> bool:
	for key in affixes:
		if not key is String: return false
		var id := base_id(key)
		if key.begins_with("@"):
			id = key.substr(1)
			if not is_equipped(id): return false
		elif key not in bag_slots: return false
		if not Affixes.valid(id,affixes[key]): return false
	return true

func add_stack(id: String, count := 1) -> int:
	if id=="Apple": id="herb"
	if count <= 0 or (id not in ["herb","stone"] and not is_stock(id)): return 0
	var before := bag_count(id)
	var kept := mini(count,Work.MAX_ITEM_COUNT - before)
	if kept <= 0: return 0
	if id == "herb": herbs += kept
	elif id == "stone": stones += kept
	else:
		_resize_stacks(id,before,before+kept)
		stacks[id] = before + kept
	return kept

func _take_stack(key: String, count := 1, exact := true) -> void:
	key=bag_key(key)
	var id := base_id(key)
	var before := bag_count(id)
	if key not in bag_slots or count < 1 or count > before or (exact and count > stack_count(key)): return
	var after := before - count
	_resize_stacks(id,before,after,key if exact else "")
	if id == "herb": _herbs = after
	elif id == "stone": _stones = after
	elif after > 0: stacks[id] = after
	else: stacks.erase(id)

func item_name(key: String) -> String:
	var id := base_id(key)
	if collectible(id): return PETS[id.get_slice(":",1)].name+" "+id.get_slice(":",0).capitalize()
	if Work.is_work_tool(id) or id in Buffs.ITEMS or id in PetStats.ACCESSORIES: return id
	if id in CustomItems.items: return CustomItems.items[id].name
	if id in CAPSULES: return "Capsule %d" % int(CAPSULES[id] / 20.0)
	if id in stacks and not _non_recipe_stock(id): return id
	if id == "weapon" and specialization in Profession.WEAPONS: return Profession.WEAPONS[specialization]
	var item := gear_item(id,job)
	if not item.is_empty(): return item.name
	return {"egg":"Beast Egg", "herb":"Apple"}.get(id, id.capitalize())

func item_note(key: String, worn := false) -> String:
	var id := base_id(key)
	if collectible(id): return "Rare · Right-click to trade or add to book"
	if Work.is_work_tool(id): return "Tool · %d / %d durability"%[durability(id),Work.DURABILITY]
	if id in PetStats.ACCESSORIES:
		var gear: Dictionary = PetStats.ACCESSORIES[id]
		var note := "Pet Lv. %d  ·  +%d %s" % [gear.level,gear.bonus,ATTRIBUTES[gear.attribute]]
		if gear.has("cart"): note += "  ·  Pull for +%d HP, +%d MP per hour" % [gear.cart.hp,gear.cart.mp]
		return note
	if id == "egg": return "Right-click to hatch · Cannot trade"
	if id in CAPSULES: return "Last wild pet in battle · Lv. 1–%d" % CAPSULES[id]
	var item := gear_item(id,job)
	var modifiers: Dictionary = affixes.get("@"+id if worn else key,item)
	var pools := ""
	if modifiers.has("max_hp"): pools += "  ·  +%d Max HP" % modifiers.max_hp
	if modifiers.has("max_mp"): pools += "  ·  +%d Max MP" % modifiers.max_mp
	var extra := Affixes.describe(affixes.get("@"+id if worn else key,{}))
	if extra != "": pools += "  ·  " + extra
	if id in ShopGear.ITEMS:
		return "Lv. %d  ·  +%d %s" % [item.equip_level,item.bonus,ATTRIBUTES[item.attribute]] + pools
	if item.get("job",job) != job: return "Requires %s" % item.job
	if item.has("note"): return item.note + pools
	if item.has("attribute"):
		return (job + "  " if id == "weapon" else "") + "+%d %s" % [item.bonus, ATTRIBUTES[item.attribute]] + pools
	if pools: return pools.trim_prefix("  ·  ")
	if id in CustomItems.items and CustomItems.items[id].kind == "material":
		var description: String = CustomItems.items[id].description
		return description if not description.is_empty() else "Material"
	return item_effect(id).get("note","")

# Apply small changes as a unit. No caller needs to undo an individual part
# of a multi-item reward, an equipment change or a failed hatch.
func _snapshot() -> Dictionary:
	var state := {"errands":errands,"gion_coins":gion_coins,"reputation":reputation}
	state.stories = stories
	state.story_flags = story_flags
	state.contracts = contracts
	state.tracked_quest = tracked_quest
	state.work_xp = work_xp
	state.temple_lessons=temple_lessons
	state.life = life
	for key in FIELDS:
		# Restoring a snapshot also restores its slots. Skip the supply
		# setters so a rollback cannot resize the old layout mid-restore.
		if key == "level": state._level = level
		elif key == "herbs": state._herbs = herbs
		elif key == "stones": state._stones = stones
		else: state[key] = get(key)
	state.split_counts = split_counts
	state.random_growth = random_growth
	state.affixes = affixes
	return state.duplicate(true)

func _reject(reason: String) -> bool:
	error_message = reason
	return false

func _commit(previous: Dictionary) -> bool:
	_deliver_pending_gear()
	if save_profile() == OK:
		return true
	for key in previous:
		set(key, previous[key])
	return _reject("Could not save. Your items and quest are unchanged. Try again.")

# The no-argument form preserves the class kits used by pre-quiz fixtures.
# The village head always supplies both choices after the player agrees.
func accept_quest(trait_answer := 0, weapon_answer := 0) -> bool:
	if area != "town" or quest != "new":
		return _reject("Speak to the Village Head in Town Center.")
	var kit := Quiz.choose(trait_answer,weapon_answer)
	if (trait_answer != 0 or weapon_answer != 0) and kit.is_empty(): return _reject("Answer both questions first.")
	var previous := _snapshot()
	village_kit = kit
	quest = "active"
	return _commit(previous)

# A test copy can go straight to outdoor battles and portals. Preserve any
# gear already collected, and honor a starter that has already been rolled.
func prepare_skill_test() -> void:
	if not testing_skills() or quest == "complete": return
	for chest in ["armory","storeroom"]:
		if chest not in claimed: pending_gear.append_array(rewards_for(chest))
	claimed.assign(CHESTS)
	if hatched_species.is_empty():
		if egg_roll.is_empty(): egg_roll = _roll()
		_hatch_starter()
	_deliver_pending_gear()
	quest = "complete"

func _empty_slot(layout: Dictionary) -> int:
	var used := {}
	for index in layout.values(): used[index] = true
	for i in bag_size:
		if i not in used:
			return i
	return -1

func _deliver_pending_gear() -> void:
	while not pending_gear.is_empty():
		if pending_gear.front() in Loot.GEAR:
			add_stack(pending_gear.pop_front())
			continue
		var index := _empty_slot(bag_slots)
		if index < 0: return
		bag_slots[pending_gear.pop_front()] = index

func can_use_rowan() -> bool:
	return race == "Human" and not feminine

func look_count() -> int:
	return 3 if can_use_rowan() else 2

func change_look(choice: int) -> bool:
	if area not in ["gion","gion_05"] or quest != "complete": return _reject("Visit the Tailor in Gion.")
	if choice not in range(look_count()): return _reject("That look is unavailable.")
	var previous := _snapshot()
	look = choice
	return _commit(previous)

func has_wayfarer_kit() -> bool:
	# These pieces stay with the traveler, whether in the bag or equipped.
	for id in WAYFARER:
		if quantity(id) > 0: return true
	return false

func claim_wayfarer() -> bool:
	if job != "Diviner": return _reject("The Wayfarer kit is for Diviners.")
	if area not in ["gion","gion_05"] or quest != "complete": return _reject("Visit the Tailor in Gion.")
	if has_wayfarer_kit(): return _reject("You already have the Wayfarer kit.")
	var layout := bag_slots.duplicate()
	for id in WAYFARER:
		var index := _empty_slot(layout)
		if index < 0: return _reject("Free four inventory slots for the Wayfarer kit.")
		layout[id] = index
	var previous := _snapshot()
	bag_slots = layout
	return _commit(previous)

func _roll() -> String:
	if starter_pool.is_empty():
		return ""
	var choice = (PetStats.EGG_POOL if starter_pool == PetStats.GION else starter_pool).pick_random()
	return choice if PETS.has(choice) else ""

func claim(id: String) -> bool:
	if id not in CHESTS or area != "dungeon" or quest != "active" or id in claimed:
		return _reject("This chest is unavailable.")
	if not village_kit.is_empty() and id == "storeroom" and "armory" not in claimed:
		return _reject("Open the weapon chest at the top right first.")
	if id == "hatchery" and ("armory" not in claimed or "storeroom" not in claimed):
		return _reject("Open the Armory and Storeroom chests first.")
	var layout := bag_slots.duplicate()
	var rewards := rewards_for(id)
	for item in rewards:
		var index := _empty_slot(layout)
		if index < 0:
			var count := rewards.size()
			return _reject("Free an inventory slot." if count == 1 else "This chest needs %d free slots." % count)
		layout[item] = index
	var roll := (egg_roll if discarded_egg else _roll()) if id == "hatchery" else ""
	if id == "hatchery" and roll.is_empty():
		return _reject("The egg is not ready. Try again later.")
	var previous := _snapshot()
	bag_slots = layout
	claimed.append(id)
	if id == "hatchery":
		egg_roll = roll
		discarded_egg = false
		egg = true
	return _commit(previous)

func discard_egg() -> bool:
	if not egg or not bag_slots.has("egg") or quest != "active" or "hatchery" not in claimed:
		return _reject("There is no quest egg to drop.")
	var previous := _snapshot()
	egg = false
	bag_slots.erase("egg")
	# Reopen just the last chest. The replacement keeps the original roll.
	claimed.erase("hatchery")
	discarded_egg = true
	return _commit(previous)

func hatch() -> bool:
	if not egg or egg_roll not in PETS or not bag_slots.has("egg") or not hatched_species.is_empty():
		return _reject("You need an unhatched Beast Egg.")
	if not legacy and (quest != "active" or area not in ["town","dungeon"] or claimed.size() != CHESTS.size()):
		return _reject("Collect all three chests before hatching.")
	var previous := _snapshot()
	_hatch_starter()
	if not legacy:
		quest = "ready"
	return _commit(previous)

func _hatch_starter() -> void:
	discarded_egg = false
	egg = false
	bag_slots.erase("egg")
	hatched_species = egg_roll
	recruit(hatched_species, "Hatched")
	_assign_pet(roster.back(),"combat")

func report() -> bool:
	if area != "town" or quest != "ready" or first_pet(hatched_species).is_empty() or claimed.size() != CHESTS.size():
		return _reject("Hatch your Beast Egg, then speak to the Village Head.")
	var previous := _snapshot()
	quest = "complete"
	return _commit(previous)

func equip(key: String) -> bool:
	var id := base_id(key)
	var item := gear_item(id,job)
	if item.is_empty() or key not in bag_slots or (is_equipped(id) and not can_swap_copy(key)):
		return _reject("That item cannot be equipped.")
	var requirement := gear_requirement(item)
	if requirement: return _reject(requirement + ".")
	var previous := _snapshot()
	# Equipment always occupies one whole slot, including duplicate copies.
	if is_equipped(id):
		# The stock ID, slot and quantities stay identical in this case.
		var worn = affixes.get("@"+id)
		affixes.erase("@"+id)
		_move_affixes(key,"@"+id)
		if worn != null: affixes[key] = worn
	else:
		if equipment.has(item.slot):
			if not _store_gear(equipment[item.slot],bag_slots[key]): return false
		_move_affixes(key,"@"+id)
		_take_stack(key)
		equipment[item.slot] = id
	hp = mini(max_hp(), hp)
	mp = mini(max_mp(), mp)
	return _commit(previous)

func _store_gear(id: String, index := -1) -> bool:
	if is_stock(id):
		var before: int = stacks.get(id,0)
		if before >= Work.MAX_ITEM_COUNT: return _reject("Free some inventory space first.")
		var key := _stack_key(id,before)
		if index < 0:
			if add_stack(id) != 1: return false
		else:
			bag_slots[key] = index
			stacks[id] = before + 1
		_move_affixes("@"+id,key)
		return true
	if index < 0: index = _empty_slot(bag_slots)
	if index < 0:
		return _reject("Free an inventory slot first.")
	bag_slots[id] = index
	return true

func unequip(id: String) -> bool:
	if not is_equipped(id):
		return _reject("That item is not equipped.")
	var previous := _snapshot()
	if not _store_gear(id): return false
	equipment.erase(equipment.find_key(id))
	hp = mini(max_hp(), hp)
	mp = mini(max_mp(), mp)
	return _commit(previous)

# Stack IDs stay dense for save compatibility. Only the last ID is renamed
# when a stack empties, and that stack keeps its position in the bag.
func _combine_stacks(source: String, target: String) -> void:
	var id := base_id(source)
	var sizes: Array = split_counts.get(id,[]).duplicate()
	if sizes.is_empty():
		for i in _stack_slots(id,bag_count(id)):
			sizes.append(stack_count(_stack_key(id,i)))
	var from := _stack_index(source)
	var to := _stack_index(target)
	var amount := mini(sizes[from],STACK_SIZE-sizes[to])
	sizes[to] += amount
	sizes[from] -= amount
	if sizes[from] == 0:
		var last := _stack_key(id,sizes.size()-1)
		bag_slots[source] = bag_slots[last]
		bag_slots.erase(last)
		sizes[from] = sizes[-1]
		sizes.pop_back()
	split_counts.erase(id)
	for i in range(sizes.size()-1):
		if sizes[i] < STACK_SIZE:
			split_counts[id] = sizes
			break

func move_item(id: String, index: int) -> bool:
	id=bag_key(id)
	if stack_count(id) <= 0 or index < 0 or index >= bag_size:
		return _reject("That move is unavailable.")
	var other = bag_slots.find_key(index)
	if other == id: return true
	var previous := _snapshot()
	if other != null and base_id(other) == base_id(id) and stack_limit(id)>1:
		_combine_stacks(id,other)
		return _commit(previous)
	if other != null:
		bag_slots[other] = bag_slots[id]
	bag_slots[id] = index
	return _commit(previous)

func choose_pet(id: String) -> bool:
	return set_pet_role(id,"combat")

func pet_for_role(role: String) -> String:
	return pet if role == "combat" else pet_roles.get(role,"")

# A binding remains in the save when its gear is removed. Combat and the
# character renderer both suspend it until the matching slot is filled again.
func active_pet(role: String) -> String:
	var id := pet_for_role(role)
	return id if id != "" and pet_role_error(id,role).is_empty() else ""

func pet_element(role: String) -> String:
	var id := active_pet(role)
	return PETS[pet_species(id)].element if id != "" else ""

func pet_role(id: String) -> String:
	if id == pet and id != "": return "combat"
	var slot_name = pet_roles.find_key(id)
	return "rest" if slot_name == null else slot_name

func pet_role_error(id: String, role: String) -> String:
	if id not in roster or not can_recruit(): return "You haven't discovered this companion."
	if role not in PET_ROLES: return "Unknown pet function."
	if pet_progress[id].bond < PET_ROLES[role]: return "Requires %d Bond." % PET_ROLES[role]
	if role == "arms" and not equipment.has("weapon"): return "Equip a weapon first."
	if role == "armor" and not equipment.has("chest"): return "Equip chest gear first."
	if role == "soul" and soul_cooldown(id) > 0: return "Soul recharges in %d seconds." % soul_cooldown(id)
	return ""

func pet_effect(id: String, role: String) -> int:
	return PetStats.effect(pet_stats(id),role) if id in roster else 0

func pet_effect_note(id: String, role: String) -> String:
	return PetStats.effect_note(pet_stats(id),role) if id in roster else ""

func soul_seconds_left(id: String) -> int:
	return maxi(0,pet_progress[id].soul_until - minutes) if id in pet_progress else 0

func soul_cooldown(id: String) -> int:
	return maxi(0,pet_progress[id].soul_ready - minutes) if id in pet_progress else 0

# Pets.cs:223–234,1131–1172 adds three seconds of cooldown per timer
# callback. Use Vale's five-second field pulse, including across reloads.
func _end_soul(id: String) -> void:
	var record: Dictionary = pet_progress[id]
	var elapsed := PetStats.SOUL_SECONDS - soul_seconds_left(id)
	record.soul_ready = minutes + int(elapsed / 5.0) * 3
	record.soul_until = 0
	pet_roles.erase("soul")

func _assign_pet(id: String, role: String) -> void:
	var previous := pet_role(id)
	if previous == role: return
	if role=="walk":
		life.walk_area = area
		life.walk_at = spot
		life.away = 0
	if previous == "soul": _end_soul(id)
	if role == "soul":
		if pet_roles.has("soul"): _end_soul(pet_roles.soul)
		pet_progress[id].soul_until = minutes + PetStats.SOUL_SECONDS
	if pet == id: pet = ""
	pet_roles.erase(previous)
	if role == "combat": pet = id
	elif role != "rest": pet_roles[role] = id
	if cart_pet != pet: cart_pet = ""

func set_pet_role(id: String, role: String, persist := true) -> bool:
	var reason := pet_role_error(id,role)
	if reason != "": return _reject(reason)
	if pet_role(id) == role: return true
	# Battle switches use the traveler's existing pre-battle checkpoint.
	if not persist:
		_assign_pet(id,role)
		return true
	# Pets.cs:125–135. Battle mode changes pay once in battle resolution.
	var cost: int = 0 if role in ["rest","walk"] or testing_skills() else pet_progress[id].level
	if mp < cost: return _reject("Requires %d owner MP." % cost)
	var previous := _snapshot()
	mp -= cost
	_assign_pet(id,role)
	return _commit(previous)

func can_recruit() -> bool:
	return legacy or not hatched_species.is_empty()

func can_capture() -> bool:
	# Beastlore improves the odds. The item itself is usable by every class.
	return can_recruit()

func pet_species(id: String) -> String:
	return pet_progress[id].species if id in pet_progress else ""

func first_pet(species: String) -> String:
	for id in roster:
		if pet_species(id) == species: return id
	return ""

func owned_species() -> Array:
	var found := {}
	for id in roster: found[pet_species(id)] = true
	return found.keys()

func pet_name(id: String) -> String:
	if id not in pet_progress: return ""
	var record: Dictionary = pet_progress[id]
	if not record.nickname.is_empty(): return record.nickname
	var title: String = PETS[record.species].name
	var reserved := {}
	for other in pet_progress.values():
		if other.nickname != "": reserved[other.nickname.to_lower()] = true
	var number := 0
	for other in roster:
		if pet_species(other) != record.species: continue
		number += 1
		if pet_progress[other].nickname != "": continue
		var candidate := title if number == 1 else "%s %d" % [title,number]
		while reserved.has(candidate.to_lower()):
			number += 1
			candidate = "%s %d" % [title,number]
		if other == id: return candidate
	return ""

func _add_pet(species: String, origin: String, location: String, progress: Dictionary) -> String:
	var serial := roster.size()
	var id := ""
	while id.is_empty() or id in pet_progress:
		var key := "%s/%d/%s" % [pet_key,serial,species]
		id = "pet_" + key.sha256_text().left(24)
		serial += 1
	roster.append(id)
	pet_progress[id] = PetStats.individual(species,origin,location,hero_name,id,progress)
	return id

func recruit(species: String, origin := "Captured", captured_level := 1) -> bool:
	if not can_recruit() or species not in PETS or captured_level < 1 or captured_level > PetStats.MAX_LEVEL: return false
	var hatched := origin == "Hatched"
	var id := _add_pet(species,origin,area,PetStats.starter(hatched,1 if hatched else captured_level))
	if roster.size() == 1: pet = id
	return true

func pet_stats(id: String) -> Dictionary:
	if id not in pet_progress: return {}
	var training := skill_rank("animal_training") + Formulas.school_bonus(self,"animal_training") if knows("whip") else 0
	return PetStats.sheet(pet_species(id),pet_progress[id],training)

func set_pet_hp(id: String, current: int) -> void:
	if id in pet_progress: pet_progress[id].hp = clampi(current,1,pet_progress[id].max_hp)

func pet_cart(id: String) -> Dictionary:
	if id not in pet_progress: return {}
	return PetStats.ACCESSORIES.get(pet_progress[id].accessory,{}).get("cart",{})

# Network/PacketHandlers.cs:4353–4450. One accessory per pet, held
# separately from traveler equipment. A removed item goes back to the bag.
func set_pet_accessory(id: String, key: String, return_slot := -1) -> bool:
	if id not in pet_progress: return _reject("Select a companion.")
	var record: Dictionary = pet_progress[id]
	var item := base_id(key)
	if key != "":
		if item not in PetStats.ACCESSORIES: return _reject("Unknown pet accessory.")
		if stack_count(key) < 1: return _reject("That accessory is not in your inventory.")
		var gear: Dictionary = PetStats.ACCESSORIES[item]
		if record.level < gear.level: return _reject("Requires pet level %d." % gear.level)
		return_slot = bag_slots[key]
	elif return_slot < -1 or return_slot >= bag_size or bag_slots.find_key(return_slot) != null:
		return _reject("Choose an empty inventory slot.")
	if item == record.accessory: return true
	var previous := _snapshot()
	# Reserve the exact vacated slot before removing the incoming copy.
	if record.accessory and not _store_gear(record.accessory,return_slot): return false
	if item: _take_stack(key)
	record.accessory = item
	if cart_pet == id: cart_pet = ""
	return _commit(previous)

# Pets.cs:1175–1203. A deficit of 1–4 HP costs no MP.
func heal_pet(id: String) -> bool:
	if id not in pet_progress: return _reject("Select a companion.")
	var record: Dictionary = pet_progress[id]
	var missing: int = record.max_hp - record.hp
	if missing < 1: return _reject("Pet HP is already full.")
	var cost := int(missing / 5.0)
	if mp < cost:
		cost = mp
		missing = mp * 5
	if missing == 0: return _reject("You need MP to heal this pet.")
	var previous := _snapshot()
	mp -= cost
	record.hp += missing
	return _commit(previous)

func _near_pet_teacher(teacher: String) -> bool:
	if area != PetActions.Trainers.area(teacher): return false
	if area == "south_cottage": return at_trainer("modrey")
	if area != "gion_13": return false
	var counter: Vector2 = Areas.Rooms.ROOMS[area][6]
	return spot.distance_to(counter + Areas.Rooms.APPROACH) <= 15

func begin_pet_lesson(teacher: String) -> bool:
	end_pet_lesson()
	if not _near_pet_teacher(teacher): return _reject("Speak to the teacher in person.")
	_pet_teacher = teacher
	return true

func end_pet_lesson() -> void:
	_pet_teacher = ""

func pet_lesson_error(id: String, skill: int, erase := false) -> String:
	if not _near_pet_teacher(_pet_teacher): return "Speak to the pet teacher first."
	if erase: return PetActions.erase_error(self,id,skill,_pet_teacher)
	return PetActions.teach_error(self,id,skill,_pet_teacher)

func learn_pet_skill(id: String, skill: int) -> bool:
	return _change_pet_skill(id,skill,false)

func erase_pet_skill(id: String, skill: int) -> bool:
	return _change_pet_skill(id,skill,true)

func _change_pet_skill(id: String, skill: int, erase: bool) -> bool:
	if not _near_pet_teacher(_pet_teacher): return _reject("Speak to the pet teacher first.")
	var previous := _snapshot()
	var reason: String
	if erase: reason = PetActions.erase(self,id,skill,_pet_teacher)
	else: reason = PetActions.teach(self,id,skill,_pet_teacher)
	if not reason.is_empty(): return _reject(reason)
	for i in bindings[1].size():
		var command: String = bindings[1][i]
		if command.begins_with("pet:") and not can_bind(1,command): bindings[1][i] = ""
	if not _commit(previous): return _reject("Could not save. Your pet’s skills are unchanged. Try again.")
	return true

func use_pet_skill(id: String, skill: int) -> bool:
	var previous := _snapshot()
	var reason := PetActions.field(self,id,skill)
	if not reason.is_empty(): return _reject(reason)
	return _commit(previous)

func pet_battle_xp(id: String, enemies: Array, owner_level: int) -> int:
	if id not in pet_progress: return 0
	var equipped := 0
	for role in PET_ROLES:
		if role not in ["rest","walk"] and active_pet(role) != "": equipped += 1
	if pet_role(id) == "walk" or active_pet(pet_role(id)) != id: return 0
	return PetStats.Growth.battle_xp(pet_progress[id].level,owner_level,enemies,equipped,
		Progression.pet_rate(),Formulas.extra(self,"combat_xp"))

func pet_victory(id: String, rng: RandomNumberGenerator) -> int:
	if id not in pet_progress: return 0
	var record: Dictionary = pet_progress[id]
	record.fed = false
	var charm: int = stats()[3]
	var companion: int = pet_stats(id).attributes[3]
	var factor := clampf(float(charm) / maxi(1,companion),0.5,1.0)
	var gear := maxi(1,Formulas.extra(self,"bond_victory"))
	return PetStats.intimacy(record,rng.randi_range(10,12) * 0.01 * factor * (1 + gear),"Victory")

func pet_defeat() -> void:
	# Battles/Battle.cs:1781–1801. Losing intimacy may close a support slot.
	for id in roster:
		var record: Dictionary = pet_progress[id]
		PetStats.reduce_bond(record,mini(5,int(record.bond / 20.0)),"Defeat")
		if record.bond < PET_ROLES[pet_role(id)]: _assign_pet(id,"rest")

func reward_pet(id: String, amount: int) -> bool:
	if id not in pet_progress: return false
	return PetStats.reward(pet_progress[id], amount)

func rename_pet(id: String, text: String) -> bool:
	if id not in pet_progress: return _reject("Select a companion.")
	var title := text.strip_edges()
	if title.length() > PetStats.NAME_LIMIT or title != title.strip_escapes():
		return _reject("Use up to %d characters." % PetStats.NAME_LIMIT)
	for other in roster:
		if other != id and title.nocasecmp_to(pet_name(other)) == 0:
			return _reject("Another companion has that name.")
	var previous := _snapshot()
	pet_progress[id].nickname = title
	return _commit(previous)

func favorite_pet(id: String) -> bool:
	if id not in pet_progress: return _reject("Select a companion.")
	var previous := _snapshot()
	pet_progress[id].favorite = not pet_progress[id].favorite
	return _commit(previous)

func walk_pet(distance: float, rng: RandomNumberGenerator = null) -> String:
	if distance <= 0.0 or not is_finite(distance): return ""
	var gained := PackedStringArray()
	for id in [pet]:
		if id == "": continue
		var message := _travel_bond(id,distance,rng)
		if message: gained.append(message)
	return "  ·  ".join(gained)

func _travel_bond(id: String, distance: float, rng: RandomNumberGenerator) -> String:
	var record: Dictionary = pet_progress[id]
	if record.bond >= PetStats.MAX_BOND: return ""
	record.travel += distance
	if record.travel < PetStats.WALK_DISTANCE: return ""
	var checks := floori(record.travel / PetStats.WALK_DISTANCE)
	record.travel = fmod(record.travel,PetStats.WALK_DISTANCE)
	record.fed = false
	var before: int = record.bond
	if rng == null: rng = RandomNumberGenerator.new()
	var factor := 1 + maxi(1,Formulas.extra(self,"bond_walking"))
	for i in checks:
		if record.bond >= 70: break
		PetStats.intimacy(record,(0.01 if rng.randi_range(0,1) == 0 else 0.015) * factor,"Travel")
	return bond_message(id,before) if record.bond > before else ""

func bond_message(id: String, before: int) -> String:
	var bond: int = pet_progress[id].bond
	var message := "%s gained %d Bond." % [pet_name(id),bond-before]
	var roles := PetStats.unlocks(before,bond)
	if roles != "": message += " Unlocked %s." % roles
	if bond == PetStats.MAX_BOND: message += " Inseparable!"
	return message

func xp_needed() -> int:
	return Progression.character_cost(level)

func _advance(old_level: int, rng: RandomNumberGenerator) -> Dictionary:
	var step := Growth.advance(race,feminine,old_level,stats(),rng)
	for i in ATTRIBUTES.size(): random_growth[i] += step.gains[i]
	base_hp = permanent_hp() + step.hp
	base_mp = permanent_mp() + step.mp
	step.level = old_level + 1
	return step

func _migration_rng() -> RandomNumberGenerator:
	var rolls := RandomNumberGenerator.new()
	rolls.seed = hash([local_profile.strip_edges().to_lower(),slot,hero_name,race,job])
	return rolls

func _backfill_growth(previous := 1) -> void:
	var rolls := _migration_rng()
	for lv in range(previous,level): _advance(lv,rolls)

# Keep the actual rolls with this payout. Refilling missing HP and MP must
# never inflate the permanent gains reported for a level.
func reward(amount := 12, rolls: RandomNumberGenerator = null, level_gains: Array[Dictionary] = []) -> bool:
	if amount <= 0 or level > Progression.MAX_LEVEL: return false
	var start := level
	xp += amount
	if rolls == null: rolls = RandomNumberGenerator.new()
	while level < Progression.MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level_gains.append(_advance(level,rolls))
		_level += 1
	if level == Progression.MAX_LEVEL: xp = mini(xp,xp_needed())
	if level == start: return false
	hp = max_hp()
	mp = max_mp()
	return true

# Old saves contain final growth totals, without a history of individual
# rolls or past gear. Spread earned CON/INT evenly over completed levels.
func _migrate_progress(data: Callable) -> void:
	var attrs := stats()
	var old_hp := 25 + 2 * int(attrs[5]) + (level-1)*4 + (5 if job == "Soldier" else 0) + maxi(0,level-10)*3
	var old_mp := 5 + int(attrs[2]) + (level-1)*2 + (6 if job == "Diviner" else 0) + maxi(0,level-10)*2
	var innate := _origin()
	var con: int = innate[5] + bonus[5]
	var intel: int = innate[2] + bonus[2]
	base_hp = Growth.initial_hp(con)
	base_mp = Growth.initial_mp(intel)
	var rng := _migration_rng()
	for lv in range(1,level):
		var fraction := lv / float(level-1)
		var gain := Growth.roll_pools(lv,con + floori((growth[5]+random_growth[5])*fraction),
			intel + floori((growth[2]+random_growth[2])*fraction),rng)
		base_hp += gain.hp
		base_mp += gain.mp
	base_hp = maxi(base_hp,old_hp)
	base_mp = maxi(base_mp,old_mp)
	hp = clampi(roundi(data.call("hp",old_hp) * float(base_hp) / old_hp),1,base_hp)
	mp = clampi(roundi(data.call("mp",old_mp) * float(base_mp) / old_mp),0,base_mp)
	var old_cost := level * 24
	xp = floori(clampi(data.call("xp",0),0,old_cost-1) * float(xp_needed()) / old_cost)

func file_path() -> String:
	return _profile_path(testing_skills())

func _profile_path(test_copy: bool, current_only := false) -> String:
	var profile_key := local_profile.strip_edges().to_lower().sha256_text().left(24)
	var filename := "%s_traveler_%d.cfg" % [profile_key,slot]
	if test_copy: filename = "skill_test_" + filename
	if save_root != "user://":
		return save_root.path_join(filename)
	if current_only: return OS.get_user_data_dir().path_join(filename)
	return _slot_path(OS.get_user_data_dir(), filename)

# Renaming the project moves user://. Resolve each slot independently, keeping
# the original file in place, even if it's damaged or from a later version.
static func _previous_path(directory: String, filename: String) -> String:
	return directory.get_base_dir().path_join("Bluebird Vale").path_join(filename)

static func _slot_path(directory: String, filename: String) -> String:
	var current := directory.path_join(filename)
	var previous := _previous_path(directory, filename)
	if not FileAccess.file_exists(current) and not FileAccess.file_exists(current + ".empty") and FileAccess.file_exists(previous):
		return previous
	return current

func save_profile() -> Error:
	error_message = ""
	if not Buffs.valid(buffs):
		error_message = "Invalid timed effects. The previous save has been kept."
		return ERR_INVALID_DATA
	if not _valid_affixes():
		error_message = "Invalid equipment bonuses. The previous save has been kept."
		return ERR_INVALID_DATA
	if not Mastery.valid(mastery,mastery_seed) or xp < 0 or xp > xp_needed() \
			or (xp == xp_needed() and level < Progression.MAX_LEVEL):
		error_message = "Invalid level or training progress. The previous save has been kept."
		return ERR_INVALID_DATA
	for slot_name in equipment:
		var id = equipment[slot_name]
		if not id is String or not can_equip(id) or gear_item(id,job).slot != slot_name:
			error_message = "Invalid equipment for this class. The previous save has been kept."
			return ERR_INVALID_DATA
	expire_buffs()
	var cfg := ConfigFile.new()
	cfg.set_value("traveler", "version", SAVE_VERSION)
	cfg.set_value("gion","tasks",errands)
	cfg.set_value("gion","stories",stories)
	cfg.set_value("gion","flags",story_flags)
	cfg.set_value("journal","contracts",contracts)
	cfg.set_value("journal","tracked",tracked_quest)
	cfg.set_value("gion","coins",gion_coins)
	cfg.set_value("gion","reputation",reputation)
	cfg.set_value("work","xp",work_xp)
	if not temple_lessons.is_empty(): cfg.set_value("journal","temple_lessons",temple_lessons)
	cfg.set_value("field","life",life)
	var definitions := {}
	for id in stacks.keys() + equipment.values():
		if id in CustomItems.items: definitions[id] = CustomItems.items[id]
	if not definitions.is_empty(): cfg.set_value("traveler","custom_items",definitions)
	if not split_counts.is_empty(): cfg.set_value("traveler","split_counts",split_counts)
	if not affixes.is_empty(): cfg.set_value("traveler","affixes",affixes)
	cfg.set_value("traveler","random_growth",random_growth)
	for key in FIELDS:
		cfg.set_value("traveler", key, get(key))
	cfg.set_value("traveler","base_hp",permanent_hp())
	cfg.set_value("traveler","base_mp",permanent_mp())
	var path := file_path()
	var tmp := path + ".tmp"
	var err := cfg.save(tmp)
	if err == OK and FileAccess.get_file_as_string(tmp) != cfg.encode_to_text():
		err = ERR_FILE_CANT_WRITE
	if err == OK:
		err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		error_message = "Could not write the save file. Check the save folder."
	elif FileAccess.file_exists(path + ".empty"):
		DirAccess.remove_absolute(path + ".empty")
	return err

# An empty test slot may initially show a regular character. An explicitly
# cleared slot stays empty, even when there is an older save to fall back to.
func _source_path() -> String:
	var path := file_path()
	if testing_skills() and not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".empty"):
		return _profile_path(false)
	return path

func load_slot(which: int) -> bool:
	if not load_profile(which): return false
	_selected_path = _source_path()
	_selected_hash = FileAccess.get_sha256(_selected_path)
	test_preview = testing_skills() and _selected_path != file_path()
	return true

func delete_character() -> bool:
	var path := file_path()
	if slot < 0 or slot >= 3 or _selected_hash.is_empty() or _source_path() != _selected_path \
			or FileAccess.get_sha256(_selected_path) != _selected_hash:
		return _reject("This slot changed. Check the character and try again.")
	# Suppress automatic imports without touching the other mode or a second
	# copy in the pre-rename folder. A new save replaces this empty state.
	var current := _profile_path(testing_skills(), true)
	var old := _previous_path(OS.get_user_data_dir(), path.get_file())
	var duplicate := save_root == "user://" and path != old and FileAccess.file_exists(old)
	var needs_marker := duplicate or (testing_skills() and FileAccess.file_exists(_profile_path(false)))
	if needs_marker:
		var marker := FileAccess.open(current + ".empty", FileAccess.WRITE)
		if not marker: return _reject("Could not clear this slot. Check the save folder.")
		marker.close()
	# A preview is sourced from the regular slot. Never remove its file.
	if not test_preview and DirAccess.remove_absolute(path) != OK:
		if needs_marker: DirAccess.remove_absolute(current + ".empty")
		return _reject("Could not delete this character. Check the save folder.")
	_selected_hash = ""
	return true

func load_profile(which: int) -> bool:
	end_pet_lesson()
	var previous_slot := slot
	slot = which
	error_message = ""
	_selected_hash = ""
	test_preview = false
	var cfg := ConfigFile.new()
	var path := _source_path()
	var status := cfg.load(path)
	if status == ERR_FILE_NOT_FOUND and not FileAccess.file_exists(path):
		slot = previous_slot
		return false
	if status != OK or not cfg.has_section("traveler"):
		slot = previous_slot
		return _reject("Cannot read this save. The original file has been kept.")
	var previous := _snapshot()
	if _read_traveler(cfg):
		if testing_skills():
			# The all-skills book groups rows by their catalog job, even
			# when this separate test copy came from an untrained slot.
			if job == "": job = "Soldier"
			apprentice = false
		return true
	slot = previous_slot
	for key in previous:
		set(key, previous[key])
	if error_message.is_empty():
		error_message = "Damaged or unsupported save. The original file has been kept."
	return false

# Save aliases only. Old captures used their own base stats, so keep those
# ratios here to separate the earned points from the old starting values.
const RETIRED_PETS := {"slime":"water_spider","fox":"fire_beetle","hare":"wood_rat"}
const RETIRED_RATIOS := {
	"slime":[1.1,1.0,1.4,1.3,1.2,1.3],
	"fox":[1.8,1.7,1.7,1.3,1.5,1.2],
	"hare":[1.3,1.4,1.3,1.0,1.1,1.3]
}

static func _current_collectible(id: String) -> String:
	if id.count(":") != 1 or id.get_slice(":",0) not in ["card","doll"]: return id
	var species := id.get_slice(":",1)
	if species not in RETIRED_PETS: return id
	return id.get_slice(":",0) + ":" + RETIRED_PETS[species]

func _convert_bag_collectibles() -> bool:
	# The original one-copy-per-cell layout has already been checked.
	# Append to any existing copies without moving either set of cells.
	for id in stacks.keys():
		var target := _current_collectible(id)
		if target == id: continue
		var count: int = stacks[id]
		var offset: int = stacks.get(target,0)
		if offset + count > Work.MAX_ITEM_COUNT: return false
		for i in count:
			var key := _stack_key(id,i)
			bag_slots[_stack_key(target,offset+i)] = bag_slots[key]
			bag_slots.erase(key)
		stacks[target] = offset + count
		stacks.erase(id)
	return true

func _read_album(kind: String) -> bool:
	var entries := album(kind)
	for species in entries:
		if species not in PETS and species not in RETIRED_PETS: return false
		if kind == "card" and entries.count(species) != 1: return false
	for species in RETIRED_PETS:
		if species not in entries: continue
		var target: String = RETIRED_PETS[species]
		# The book can only show one copy. Return the second unlock
		# to the bag as a tradable item if both were already filed.
		if target in entries:
			if add_stack(kind+":"+target) != 1: return false
		else:
			entries[entries.find(species)] = target
		while species in entries: entries.erase(species)
	return true

func _read_inventory(cfg: ConfigFile, version: int) -> bool:
	var saved_life = cfg.get_value("field","life",{})
	if not saved_life is Dictionary or not saved_life.get("front",false) is bool or not saved_life.get("away",0) is int or not saved_life.get("walk_at",Vector2.ZERO) is Vector2: return false
	if saved_life.has("sale"):
		var sale=saved_life.sale
		if not sale is Dictionary or not sale.get("tag") is String or not sale.get("id") is String or not sale.get("until") is int or sale.get("buyer") not in range(3): return false
		sale.id = _current_collectible(sale.id)
		if not collectible(sale.id): return false
	if not saved_life.get("receipts",[]) is Array: return false
	if not saved_life.get("cards",[]) is Array: return false
	if not saved_life.get("uses",{}) is Dictionary: return false
	for tool in saved_life.get("uses",{}):
		if not tool is String or not Work.is_work_tool(tool) or not saved_life.uses[tool] is int or not saved_life.uses[tool] in range(1,Work.DURABILITY+1): return false
	life = saved_life
	var old := version < 8
	var progress = cfg.get_value("work","xp",{})
	if cfg.has_section("work") and (not cfg.has_section_key("work","xp") or cfg.has_section_key("work","items") != old):
		return false
	var stock = cfg.get_value("work","items",{}) if old else cfg.get_value("traveler","stacks")
	if not stock is Dictionary: return false
	# Validate non-recipe goods separately. Older saves only stored recipe
	# outputs in the work catalog.
	var goods: Dictionary = stock.duplicate()
	if not old:
		CustomItems.recover(cfg.get_value("traveler","custom_items",{}))
		for id in goods.keys():
			if not id is String or not _non_recipe_stock(_current_collectible(id)): continue
			if not goods[id] is int or goods[id] < 1 or goods[id] > Work.MAX_ITEM_COUNT: return false
			goods.erase(id)
	if not Work.valid_save(goods,progress): return false
	stacks = stock
	work_xp = progress
	bag_size = BAG_SIZE if old else cfg.get_value("traveler","bag_size")
	if bag_size < BAG_SIZE or bag_size % BAG_PAGE_SIZE != 0 or bag_size > 2147483647: return false
	var saved_herbs: int = cfg.get_value("traveler","herbs",3)
	var saved_stones: int = cfg.get_value("traveler","stones",5)
	if mini(saved_herbs,saved_stones) < 0 or maxi(saved_herbs,saved_stones) > Work.MAX_ITEM_COUNT: return false
	_herbs = saved_herbs
	_stones = saved_stones
	bag_slots = cfg.get_value("traveler","bag_slots",{"egg":0,"herb":1,"stone":2})
	for id in RETIRED_GEAR: bag_slots.erase(id)
	if version == 0 and not egg: bag_slots.erase("egg")
	if bag_slots.has("egg") != egg: return false
	if old:
		if not bag_slots.has_all(["herb","stone"]): return false
		if not herbs: bag_slots.erase("herb")
		if not stones: bag_slots.erase("stone")
		for id in Loot.GEAR:
			if id in bag_slots: stacks[id] = 1

	# Validate the original layout before assigning any imported stacks.
	# For current saves the expected keys and the physical slots must match.
	var totals := stacks.duplicate()
	totals.herb = herbs
	totals.stone = stones
	var splits = cfg.get_value("traveler","split_counts",{})
	if not splits is Dictionary or (old and not splits.is_empty()): return false
	for id in splits:
		if id not in totals or stack_limit(id) == 1 or not splits[id] is Array: return false
		var sum := 0
		for n in splits[id]:
			if not n is int or n < 1 or n > STACK_SIZE: return false
			sum += n
		if sum != totals[id] or sum == 0: return false
	split_counts = splits
	var positions := {}
	var linked := 0
	for key in bag_slots:
		if not key is String or key.is_empty(): return false
		var index = bag_slots[key]
		if not index is int or index < 0 or index >= bag_size or index in positions: return false
		positions[index] = true
		var id := base_id(key)
		if old and (id != key or not Work.find_item(id).is_empty()): return false
		if id in totals:
			linked += 1
		elif id != key or is_stock(_current_collectible(id)):
			return false
	var next := 0
	for id in totals:
		var cells: int = splits[id].size() if id in splits else _stack_slots(id,totals[id])
		for i in cells:
			var key := _stack_key(id,i)
			if key in bag_slots:
				linked -= 1
				continue
			if not old: return false
			# One pass over empty slots, even for a large pre-v8 stockpile.
			while next in positions: next += 1
			if next == bag_size: bag_size += BAG_PAGE_SIZE
			bag_slots[key] = next
			next += 1
	if linked!=0 or not _convert_bag_collectibles(): return false
	if stacks.has("Apple"):
		var apples: int=stacks.Apple
		if apples+herbs>Work.MAX_ITEM_COUNT: return false
		for key in bag_slots.keys():
			if base_id(key)=="Apple": bag_slots.erase(key)
		stacks.erase("Apple")
		split_counts.erase("Apple")
		herbs+=apples
	return true

func _read_equipment(saved: Dictionary, version: int) -> bool:
	equipment = {}
	pending_gear = []
	for old_key in saved:
		var id = saved[old_key]
		if not old_key is String or not id is String: return false
		# Retire the old cosmetic without automatically equipping bag armour.
		if id in RETIRED_GEAR and (old_key in RETIRED_GEAR or old_key == "chest"): continue
		if base_id(id) != id: return false
		if id in bag_slots and (id not in stacks or (version < 8 and id in Loot.GEAR)): return false
		if not can_equip(id):
			# Up to v6 the three named weapons could be worn by any class.
			# Return these to the bag once its saved layout has been read.
			if version < 7 and old_key == "weapon" and id in WEAPONS.values():
				pending_gear.append(id)
				continue
			# Early crafted caps and fighting gloves could be worn across
			# classes. Return them to the newly merged inventory.
			var recipe := Work.find_item(id)
			if version < 8 and not recipe.is_empty():
				var old_hat: bool = recipe[0]=="hatmaking" and old_key=="head" and job in ["Diviner","Journeyman"]
				var old_gloves: bool = recipe[0]=="fightinggloves" and old_key=="hands"
				if old_hat or old_gloves:
					if not _store_gear(id): return false
					continue
			return false
		var key: String = gear_item(id,job).slot
		var renamed: bool = version < 5 and old_key == id and id in ["armour","gloves","boots"]
		if key != old_key and not renamed: return false
		if key not in GEAR or equipment.has(key): return false
		equipment[key] = id
	return true

func _read_pending_gear(cfg: ConfigFile, version: int) -> bool:
	# The one weapon returned by _read_equipment precedes any chest deliveries.
	# On a later load only that first entry may still be a restricted weapon.
	var eligible := pending_gear.duplicate()
	if version >= 5:
		pending_gear.append_array(cfg.get_value("traveler","pending_gear"))
		for id in RETIRED_GEAR:
			pending_gear.erase(id)
	if version >= 7 and not pending_gear.is_empty():
		var first = pending_gear.front()
		if first in WEAPONS.values() and not can_equip(first): eligible.append(first)
	# Only previously claimed chests qualify. Old travelers already own
	# their class weapon, armour and ring, so any of those missing is damage.
	for chest in ["armory","storeroom"]:
		if chest not in claimed and not (legacy and chest == "armory" and specialization != ""): continue
		for id in rewards_for(chest):
			if legacy and chest == "armory" and specialization != "":
				eligible.append(id)
				continue
			if id in ["weapon","armour","ring"]: continue
			eligible.append(id)
			if version < 5 and not legacy and quantity(id) == 0 and id not in pending_gear:
				pending_gear.append(id)
	if version >= 7 and quest == "complete":
		eligible.append_array(Loot.GEAR.keys())
	for id in pending_gear:
		if id not in eligible or quantity(id) > 0: return false
		eligible.erase(id)
	_deliver_pending_gear()
	return true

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
	var version = data.call("version",0)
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
	elif not version is int or version not in [2,3,4,5,6,7,8,9,10,11,12,13,SAVE_VERSION]:
		return false
	else:
		var required: Array = {2:BASE_FIELDS, 3:V3_FIELDS, 4:V3_FIELDS + ["pet_progress"], 5:V5_FIELDS,
			6:V7_FIELDS, 7:V7_FIELDS, 8:V8_FIELDS, 9:V9_FIELDS, 10:V10_FIELDS, 11:V11_FIELDS, 12:V12_FIELDS, 13:V13_FIELDS, SAVE_VERSION:FIELDS}[version]
		for key in required:
			if not cfg.has_section_key("traveler", key):
				return false
	for key in FIELDS:
		if cfg.has_section_key("traveler", key) and typeof(data.call(key,null)) != typeof(get(key)):
			return false
	race = data.call("race","")
	job = data.call("job","")
	hero_name = data.call("hero_name","").strip_edges().left(16)
	apprentice = version >= 11 and data.call("apprentice",false)
	food_ticks = data.call("food_ticks",0) if version >= 11 else 0
	food_healing = data.call("food_healing",0) if version >= 11 else 0
	food_rate = data.call("food_rate",0.) if version >= 11 else 0.
	if not is_finite(food_rate) or food_rate < 0. or absf(food_rate*food_ticks-food_healing)>1.: return false
	if food_ticks < 0 or food_ticks > 100 or food_healing < 0: return false
	if job == "" and (version < 11 or apprentice): return false
	if race not in RACES or (job != "" and job not in JOBS) or hero_name.is_empty():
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
	village_kit = data.call("village_kit",[]) if version >= 10 else []
	discarded_egg = version >= 10 and data.call("discarded_egg",false)
	if not village_kit.is_empty() and not Quiz.valid(village_kit): return false
	egg = data.call("egg",false)
	_level = clampi(int(data.call("level",1)),1,999)
	feminine = data.call("feminine",false)
	old_origin = version < 12 or data.call("old_origin",false)
	base_hp = 0
	base_mp = 0
	buffs = data.call("buffs",{}) if version >= 13 else {}
	if not Buffs.valid(buffs): return false
	Buffs.prune(buffs,int(Time.get_unix_time_from_system()))
	affixes = {}
	mastery = data.call("mastery",{}) if version >= 12 else {}
	mastery_seed = data.call("mastery_seed",1) if version >= 12 else mini(level,Progression.MAX_LEVEL)
	if not Mastery.valid(mastery,mastery_seed): return false
	if not _read_inventory(cfg,version): return false
	if not _read_equipment(data.call("equipment", {}),version): return false
	if version >= 13:
		var saved_affixes = data.call("affixes",{})
		if not saved_affixes is Dictionary: return false
		affixes = saved_affixes
		if not _valid_affixes(): return false
	var defaults = get_script().new()
	for key in CLASS_FIELDS:
		set(key,data.call(key,null) if version >= 6 else defaults.get(key))
	# Deleting a custom map retires its Rainbow Bridge marks, not the save.
	for key in waypoints.keys():
		var point = waypoints[key]
		if point is Dictionary and point.get("area") is String and point.area.begins_with("map_") and point.area not in Areas.HOME:
			waypoints.erase(key)
	if not Profession.valid(self): return false
	var lessons=cfg.get_value("journal","temple_lessons",[])
	if not lessons is Array: return false
	temple_lessons=[]
	for id in lessons:
		if not id is String or id in temple_lessons: return false
		var spell:=Skills.get_skill(id)
		if spell.is_empty() or spell.job not in [specialization,current_class()] or spell not in Skills.temple_spells(spell.element,specialization): return false
		temple_lessons.append(id)
	hatched_species = data.call("hatched_species","")
	faith = data.call("faith",{}) if version >= 14 else {}
	for element in faith:
		if element not in PetStats.TINTS or not faith[element] is int or faith[element] < 0: return false
	goodwill = data.call("goodwill",{}) if version >= 14 else {}
	if not goodwill.is_empty():
		if not goodwill.get("luck") is int or not goodwill.get("until") is int: return false
		if goodwill.luck < 10 or goodwill.luck > 560 or goodwill.until <= 0: return false
		if goodwill.until <= int(Time.get_unix_time_from_system()): goodwill.clear()
	cart_pet = data.call("cart_pet","") if version >= 14 else ""
	var legacy_ids := {}
	if not _read_pets(cfg,version,legacy_ids): return false
	if not _load_hud(cfg,version,legacy_ids): return false
	if version < 14 and pet_roles.has("soul"):
		pet_progress[pet_roles.soul].soul_until = minutes + PetStats.SOUL_SECONDS
	if cart_pet != "" and (cart_pet != pet or pet_cart(cart_pet).is_empty() or 1111 not in pet_progress[cart_pet].skills): return false
	if not _read_random_growth(cfg,version): return false
	if version < 12:
		_migrate_progress(data)
	else:
		base_hp = data.call("base_hp",0)
		base_mp = data.call("base_mp",0)
		xp = data.call("xp",0)
		if base_hp < 1 or base_mp < 1 or xp < 0 or xp > xp_needed(): return false
		if xp == xp_needed() and level < Progression.MAX_LEVEL: return false
		hp = clampi(data.call("hp",max_hp()),0 if data.call("area","")=="gion_12" else 1,max_hp())
		mp = clampi(data.call("mp",max_mp()),0,max_mp())
	area = data.call("area","village")
	nickname = str(data.call("nickname","")).left(16)
	look = clampi(int(data.call("look",0)),0,look_count()-1)
	for key in ["suit_color","hair_color","skin_color"]:
		var tint = data.call(key,get(key))
		if tint is Color: set(key,tint)
	spot = data.call("spot",START)
	legacy = unversioned or data.call("legacy",false)
	quest = data.call("quest","complete")
	var jobs = cfg.get_value("journal","contracts",{})
	var tracked = cfg.get_value("journal","tracked","")
	if not jobs is Dictionary or not tracked is String: return false
	contracts = jobs
	tracked_quest = tracked
	Quests.restore_npcs(self)
	var routes = cfg.get_value("gion","stories",{})
	var flags = cfg.get_value("gion","flags",{})
	if not routes is Dictionary or not flags is Dictionary: return false
	stories = routes
	story_flags = flags
	if not Stories.valid(self) or not Quests.valid(self): return false
	claimed.clear()
	for id in data.call("claimed",CHESTS):
		if id not in CHESTS or id in claimed:
			return false
		claimed.append(id)
	egg_roll = _roll() if unversioned and egg else data.call("egg_roll","")
	if not hatched_species.is_empty() and hatched_species != egg_roll: return false
	hatched_species = RETIRED_PETS.get(hatched_species,hatched_species)
	egg_roll = RETIRED_PETS.get(egg_roll,egg_roll)
	if not _read_pending_gear(cfg,version) or not _valid_quest(): return false
	if version < 3 and not hatched_species.is_empty():
		dolls.append(hatched_species)
	if version < 10 and area == "dungeon": spot = Areas.HOME.dungeon
	if unversioned:
		area = "town" if area == "basement" else "village"
		spot = START if area == "town" else Vector2(680,864)
		# Don't reveal a legacy egg until its one-time roll is safely on disk.
		return save_profile() == OK
	if area not in Areas.HOME or (area not in ["town","dungeon","gion_12"] and quest != "complete") or (area == "dungeon" and quest == "new"):
		area = "town"
		spot = START
	return true

static func _convert_pet(record: Dictionary) -> bool:
	var old: String = record.species
	record.species = RETIRED_PETS[old]
	if not PetActions.valid(record,true): return false
	if not PetActions.valid(record): record.inherited_lessons = true
	# Hatchlings share their starting values. Captures keep the original
	# rolled gains, HP and growth profile on top of the new species' base.
	if record.get("origin") == "Hatched": return true
	if not record.get("start_level") is int or record.start_level not in range(1,PetStats.MAX_LEVEL+1): return false
	if not record.get("attributes") is Array or record.attributes.size() != 6: return false
	var base := PetStats.Growth.starting_stats(record.species,record.start_level,false)
	for i in base.size():
		if not record.attributes[i] is int: return false
		var previous := int(2 + RETIRED_RATIOS[old][i] * record.start_level)
		if record.attributes[i] < previous: return false
		record.attributes[i] += base[i] - previous
	return true

func _read_pets(cfg: ConfigFile, version: int, legacy_ids: Dictionary) -> bool:
	var ids = cfg.get_value("traveler","roster")
	var active = cfg.get_value("traveler","pet","")
	var records = cfg.get_value("traveler","pet_progress",{})
	var roles = cfg.get_value("traveler","pet_roles",{})
	if not ids is Array or not active is String or not records is Dictionary or not roles is Dictionary: return false
	if version >= 4 and records.size() != ids.size(): return false
	roster.clear()
	pet_progress = {}
	pet_roles = {}
	var found_hatch := hatched_species.is_empty()
	if version < 9:
		pet_key = ("%s/%d/%s" % [local_profile.strip_edges().to_lower(),slot,hero_name]).sha256_text().left(32)
	else:
		pet_key = cfg.get_value("traveler","pet_key")
		if pet_key.length() != 32 or not pet_key.is_valid_hex_number(): return false
	for id in ids:
		if not id is String: return false
		if version >= 9:
			if id in pet_progress or not id.begins_with("pet_") or id.length() != 28 or not id.substr(4).is_valid_hex_number(): return false
			var record = records.get(id)
			if not record is Dictionary: return false
			if record.get("species") == hatched_species: found_hatch = true
			if version < 14 and not record.has("start_level"):
				if record.get("species") in RETIRED_PETS: record.species = RETIRED_PETS[record.species]
				if record.get("species") not in PETS: return false
				for key in ["owner","origin","location"]:
					if not record.get(key) is String: return false
				var fresh := PetStats.individual(record.species,record.origin,record.location,record.owner,id,PetStats.starter(record.origin == "Hatched"))
				record = PetStats.import_legacy(fresh,record)
			elif record.get("species") in RETIRED_PETS and not _convert_pet(record):
				return false
			if not PetStats.valid(record) or not PetActions.valid(record): return false
			roster.append(id)
			pet_progress[id] = record
		else:
			# Before v9 species names were IDs. Resolve each original key
			# separately even when two names now share a single species.
			var species: String = RETIRED_PETS.get(id,id)
			if species not in PETS: return false
			if legacy_ids.has(id):
				if version >= 4: return false
				continue
			var hatched: bool = id == hatched_species
			if hatched: found_hatch = true
			var progress = records.get(id) if version >= 4 else PetStats.starter(hatched)
			if not PetStats.valid_progress(progress): return false
			for key in progress:
				if key not in ["level","xp","bond","nickname","attributes"]: return false
			var migrated := _add_pet(species,"Hatched" if hatched else "Captured","Unknown",PetStats.starter(hatched))
			legacy_ids[id] = migrated
			pet_progress[migrated] = PetStats.import_legacy(pet_progress[migrated],progress)
			if not PetStats.valid(pet_progress[migrated]): return false
	if not found_hatch: return false
	if version < 9:
		if version >= 4 and active != "" and active not in legacy_ids: return false
		active = legacy_ids.get(active,"")
		if version < 4 and active == "" and not roster.is_empty(): active = roster[0]
	if active != "" and active not in pet_progress: return false
	pet = active
	for role in roles:
		var id = roles[role]
		if role not in PET_ROLES or role in ["combat","rest"] or not id is String: return false
		if version < 9: id = legacy_ids.get(id,"")
		if id not in pet_progress or pet_role(id) != "rest": return false
		if pet_progress[id].bond < PET_ROLES[role]: return false
		pet_roles[role] = id
	return true

func _valid_quest() -> bool:
	if not village_kit.is_empty():
		if legacy or quest == "new" or ("storeroom" in claimed and "armory" not in claimed): return false
		var kit := rewards_for("armory") + rewards_for("storeroom")
		for id in Quiz.ITEMS:
			if id not in kit and (quantity(id)>0 or id in pending_gear): return false
	if discarded_egg and (legacy or egg or quest!="active" or "hatchery" in claimed or claimed.size()!=2 or egg_roll not in PETS): return false
	if egg and (egg_roll not in PETS or not hatched_species.is_empty()):
		return false
	if not hatched_species.is_empty() and (hatched_species != egg_roll or first_pet(hatched_species).is_empty()):
		return false
	if legacy:
		return quest == "complete" and claimed.size() == CHESTS.size()
	for chest in ["armory","storeroom"]:
		for item in rewards_for(chest):
			if (quantity(item) > 0 or item in pending_gear) != (chest in claimed):
				return false
	if "hatchery" in claimed:
		if claimed.size() != CHESTS.size() or (not egg and hatched_species.is_empty()):
			return false
	elif egg or (not discarded_egg and not egg_roll.is_empty()) or not hatched_species.is_empty():
		return false
	if hatched_species.is_empty():
		return roster.is_empty() and (quest == "active" or (quest == "new" and claimed.is_empty()))
	return quest in ["ready","complete"]


func _read_random_growth(cfg: ConfigFile, version: int) -> bool:
	if not cfg.has_section_key("traveler","random_growth"):
		if version >= 12: return false
		# Pre-growth profiles never stored these points. Reproduce their
		# original slot preview (three distinct stats) exactly once.
		random_growth = [0,0,0,0,0,0]
		var pool := range(ATTRIBUTES.size())
		var rng := _migration_rng()
		for lv in range(1,level):
			for i in RANDOM_POINTS_PER_LEVEL:
				var j := rng.randi_range(i,pool.size()-1)
				var stat: int = pool[j]
				pool[j] = pool[i]
				pool[i] = stat
				random_growth[stat] += 1
		return true
	var gains = cfg.get_value("traveler","random_growth")
	if not gains is Array or gains.size() != ATTRIBUTES.size(): return false
	var total := 0
	for n in gains:
		if not n is int or n < 0 or n > (level-1) * (RANDOM_POINTS_PER_LEVEL if version >= 12 else 1): return false
		total += n
	if total != (level-1)*RANDOM_POINTS_PER_LEVEL: return false
	random_growth = gains
	return true

func _load_hud(cfg: ConfigFile,version: int,legacy_ids: Dictionary) -> bool:
	var current := version >= 3
	var defaults = get_script().new()
	for key in V3_FIELDS:
		if key in BASE_FIELDS: continue
		var value = cfg.get_value("traveler",key) if current else defaults.get(key)
		if key == "preferences":
			preferences = defaults.preferences
			for pref in value:
				if pref in ENCOUNTER_DEFAULTS:
					if not value[pref] is int or value[pref] < 0 or value[pref] > MAX_ENCOUNTER_PERCENT: return false
					preferences[pref] = value[pref]
					continue
				if not value[pref] is bool: return false
				if preferences.has(pref): preferences[pref] = value[pref]
		else: set(key,value)
	if growth.size()!=6 or satiety<0 or satiety>100 or meals<0 or minutes<0: return false
	for n in growth:
		if not n is int or n<0 or n>2994: return false
	if remaining_points()<0 or bindings.size()!=2: return false
	for bar in 2:
		if not bindings[bar] is Array or bindings[bar].size()!=8: return false
		for i in 8:
			var id = bindings[bar][i]
			if not id is String: return false
			if bar == 0 and id == "skill" and apprentice:
				bindings[bar][i] = "cast:"+Profession.APPRENTICE_SKILLS[job][-1 if job=="Diviner" else 0]
				continue
			if bar == 0 and id in ["herb","eat"]:
				bindings[bar][i] = ""
				continue
			if version < 9 and bar == 1 and (id in PETS or id in RETIRED_PETS):
				id = legacy_ids.get(id,"")
				bindings[bar][i] = id
			if bar==1 and id.begins_with("pet:") and not can_bind(bar,id):
				bindings[bar][i] = ""
				continue
			if not can_bind(bar,id):
				# An older slot could bind a spell by traveler level alone.
				# Keep the save usable until its school reaches the required rank.
				if version < 14 and bar == 0 and id.begins_with("cast:") and Profession.legacy_unlock(self,id.substr(5)):
					bindings[bar][i] = ""
					continue
				return false
	for i in friends:
		if i not in range(3): return false
	if not _read_album("card") or not _read_album("doll"): return false
	for letter in inbox:
		if not letter is Dictionary or not letter.get("sender") is String or not letter.get("text") is String: return false
		if not letter.get("kind") is String or not letter.get("unread") is bool: return false
	return true
