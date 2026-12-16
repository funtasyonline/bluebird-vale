extends SceneTree
## godot --headless --script res://tests/foe_buffs.gd
const Buffs = preload("res://scripts/foe_buffs.gd")
const Work = preload("res://scripts/work_recipes.gd")
const NOW := 1_700_000_000
var checks := 0
var failures := 0

# Each individual OnUse handler names the timers that block this item.
# The same item always blocks a refresh and is omitted from these lists.
const BLOCKED_BY := {
	"Strength Booster":["Enhanced Strength Boost","Potion of Hero"],
	"Accelerator":["Enhanced Accelerator","Potion of Hero","Witch Essence"],
	"Enhanced Strength Boost":["Strength Booster","Potion of Hero"],
	"Enhanced Accelerator":["Accelerator","Potion of Hero","Witch Essence"],
	"Millennium Elixir":[],
	"Potion of Hero":["Strength Booster","Enhanced Strength Boost","Accelerator","Enhanced Accelerator","Witch Essence"],
	"Factor of Ocean":["Enchantress Ration","Spicy Hot Pot","Witch Herb Drink"],
	"Witch Essence":["Accelerator","Enhanced Accelerator","Potion of Hero","John's Stamina Drink","Spicy Hot Pot","Witch Herb Drink"],
	"Enchantress Ration":["Factor of Ocean","Spicy Hot Pot","Witch Herb Drink"],
	"John's Stamina Drink":["Witch Essence","Spicy Hot Pot","Witch Herb Drink"],
	"Spicy Hot Pot":["Factor of Ocean","Witch Essence","Enchantress Ration","John's Stamina Drink","Witch Herb Drink"],
	"Witch Herb Drink":["Factor of Ocean","Witch Essence","Enchantress Ration","John's Stamina Drink","Spicy Hot Pot"],
	"Life Doll":[],
	"Advanced Life Doll":["Life Doll","Lonely Life Doll"],
	"Lonely Life Doll":["Life Doll","Advanced Life Doll"],
	"Magic Doll":[],
	"Advanced Magic Doll":["Magic Doll","Lonely Magic Doll"],
	"Lonely Magic Doll":["Magic Doll","Advanced Magic Doll"],
	"Bumper Doll":["Lonely Bumper Doll"],
	"Lonely Bumper Doll":["Bumper Doll"]
}

func _initialize() -> void:
	_timers()
	_pairs()
	_attributes()
	_dolls()
	_validation()
	print("FOE timed buffs: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	push_error(message)

func _timers() -> void:
	_check(Buffs.ITEMS.size()==20,"All timed items")
	_check(Buffs.bundle_price("Bumper Doll")==3000 and Buffs.ITEMS["Bumper Doll"].uses==6 and Buffs.bundle_price("Lonely Bumper Doll")==500,"One use of a six-use tool")
	for id in ["Bumper Doll","Lonely Bumper Doll"]:
		_check(Buffs.bumper_damage(101,{id:NOW+1},NOW)==50 and Buffs.bumper_damage(101,{id:NOW},NOW)==101,
			id+" truncates odd hits until expiry")
	for id in BLOCKED_BY:
		var active := {}
		var duration := 3600 if id.ends_with("Doll") else (600 if id in ["Strength Booster","Accelerator"] else 900)
		_check(Buffs.activate(active,id,NOW) and active[id]==NOW+duration and Buffs.valid(active),id + " starts its timer")
		_check("%d min" % (duration / 60) in Buffs.description(id),id + " shows its duration")
		_check(Buffs.remaining(active,id,NOW+duration-1)==1 and not Buffs.prune(active,NOW+duration-1),id + " still active one second before expiry")
		_check(not Buffs.activate(active,id,NOW+duration-1) and active[id]==NOW+duration,id + " cannot refresh early")
		_check(Buffs.remaining(active,id,NOW+duration)==0 and Buffs.error(active,id,NOW+duration)=="",id + " available at expiry")
		_check(Buffs.prune(active,NOW+duration) and active.is_empty() and not Buffs.prune(active,NOW+duration),id + " expires once")

func _pairs() -> void:
	for first in BLOCKED_BY:
		for second in BLOCKED_BY:
			var active := {}
			Buffs.activate(active,first,NOW)
			var before := active.duplicate()
			var allowed: bool = first!=second and first not in BLOCKED_BY[second]
			var preview := Buffs.error(active,second,NOW+1)
			var applied := Buffs.activate(active,second,NOW+1)
			_check(preview.is_empty()==allowed and applied==allowed and Buffs.valid(active)
				and (active.size()==2 if allowed else active==before),first + " followed by " + second)
	var expired := {"Accelerator":NOW}
	_check(Buffs.activate(expired,"Potion of Hero",NOW) and expired=={"Potion of Hero":NOW+900},"An expired conflict cannot block a new timer")

func _attributes() -> void:
	var expected := {
		"Strength Booster":[10,0,0,0,0,0],"Accelerator":[0,10,0,0,0,0],
		"Enhanced Strength Boost":[60,0,0,0,0,0],"Enhanced Accelerator":[0,60,0,0,0,0],
		"Millennium Elixir":[0,0,0,0,0,70],"Potion of Hero":[75,75,0,0,0,0],
		"Factor of Ocean":[75,0,75,0,0,0],"Witch Essence":[0,90,0,0,90,0],
		"Enchantress Ration":[0,0,70,0,0,0],"John's Stamina Drink":[0,0,0,0,70,0],
		"Spicy Hot Pot":[0,0,75,0,75,0],"Witch Herb Drink":[0,0,90,0,90,0]
	}
	for id in expected:
		var active := {}
		var stats := [0,0,0,0,0,0]
		var trade := "cooking" if id in ["Enchantress Ration","John's Stamina Drink","Spicy Hot Pot","Witch Herb Drink"] else "apothecary"
		_check(Work.RECIPES[trade].any(func(recipe): return recipe[0]==id),"Existing recipe for " + id)
		Buffs.activate(active,id,NOW)
		Buffs.apply_stats(stats,active,NOW)
		_check(stats==expected[id] and Buffs.ITEMS[id].uses==1,id + " grants exactly its listed stats")
		for i in stats.size():
			if stats[i]>0:
				_check("%s +%d" % [Buffs.ATTRIBUTES[i],stats[i]] in Buffs.description(id),id + " describes its bonus")
		Buffs.apply_stats(stats,active,active[id])
		_check(stats==expected[id],id + " stops affecting stats before explicit cleanup")
	var timers := {}
	for id in ["Potion of Hero","Factor of Ocean","Millennium Elixir","John's Stamina Drink"]:
		_check(Buffs.activate(timers,id,NOW),"Combine " + id)
	var totals := [7,7,7,7,5,7]
	Buffs.apply_stats(totals,timers,NOW)
	_check(totals==[157,82,82,7,75,77],"Ocean and Hero both contribute STR on top of base attributes")
	_check(Buffs.max_hp(85,timers,NOW)==85 and Buffs.max_mp(60,timers,NOW)==60,"CON and INT do not directly change current maxima")

func _dolls() -> void:
	for id in ["Life Doll","Magic Doll","Advanced Life Doll","Advanced Magic Doll","Lonely Life Doll","Lonely Magic Doll"]:
		var active := {}
		Buffs.activate(active,id,NOW)
		var hp: bool = "Life" in id
		var regular: bool = not id.begins_with("Lonely") and not id.begins_with("Advanced")
		var boosted := 108 if regular else 123
		_check(Buffs.max_hp(99,active,NOW)==(boosted if hp else 99) and Buffs.max_mp(99,active,NOW)==(99 if hp else boosted),id + " affects only its own maximum")
		_check(Buffs.ITEMS[id].uses==(1 if id.begins_with("Lonely") else 10),id + " initial durability")
		_check(("Max HP" if hp else "Max MP") in Buffs.description(id) and ("+10%" if regular else "+25%") in Buffs.description(id),id + " tooltip")
	var active := {}
	Buffs.activate(active,"Advanced Life Doll",NOW)
	Buffs.activate(active,"Life Doll",NOW+5)
	Buffs.activate(active,"Lonely Magic Doll",NOW+5)
	Buffs.activate(active,"Magic Doll",NOW+5)
	# 99 → 108 → 135. A single combined multiplier would yield 136.
	_check(Buffs.max_hp(99,active,NOW+5)==135 and Buffs.max_mp(99,active,NOW+5)==135,"Truncate after each doll, regular first")
	_check(Buffs.prune(active,NOW+3600) and Buffs.max_hp(99,active,NOW+3600)==108 and Buffs.max_mp(99,active,NOW+3600)==135,"Only the first doll expires")
	_check(Buffs.max_hp(99,active,NOW+3605)==99 and Buffs.max_mp(99,active,NOW+3605)==99,"Expired dolls no longer increase maxima")

func _validation() -> void:
	for invalid in [null,[],0,{"unknown":NOW},{1:NOW},{"Accelerator":"future"},{"Accelerator":1.25},
			{"Accelerator":0},{"Accelerator":-1},{"Life Doll":true},{"Spicy Hot Pot":NOW,"Witch Essence":NOW},
			{"Advanced Life Doll":NOW,"Lonely Life Doll":NOW}]:
		_check(not Buffs.valid(invalid),"Reject malformed or conflicting timers")
	var active := {"Accelerator":NOW-1}
	_check(Buffs.valid(active),"Expired timers may be loaded for cleanup")
	_check(not Buffs.error(active,"unknown",NOW).is_empty() and not Buffs.activate(active,"unknown",NOW)
		and active=={"Accelerator":NOW-1},"Invalid item leaves the input untouched")
