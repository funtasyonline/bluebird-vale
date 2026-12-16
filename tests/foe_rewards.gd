extends SceneTree
## godot --headless --script res://tests/foe_rewards.gd
const Rewards = preload("res://scripts/foe_rewards.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")

# Control the exact cash samples independently of combat and loot rolls.
class Rolls:
	var values: Array = []
	func randi_range(low: int, high: int) -> int:
		assert(low == 1000 and high == 2000)
		return values.pop_front()

class Trader:
	var equipment := {}
	var affixes := {}
	var level := 10
	var gion_coins := 0
	var rank: int
	func _init(collecting: int) -> void:
		rank = collecting
	func active_pet(_role: String) -> String:
		return ""
	func knows(id: String) -> bool:
		return id == "fortuna" and rank > 0
	func skill_rank(id: String) -> int:
		assert(id == "fortuna")
		return rank

var checks := 0
var failures := 0

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(reason)

func _initialize() -> void:
	_experience()
	_equipment()
	_payout()
	_party()
	_cash_limits()
	print("FOE rewards: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func _experience() -> void:
	# Battles/Battle.cs:95–142,2083–2093,2143–2151.
	check(Rewards.mob_xp(50,50,1.2,1.0) == 1110,"Same-level XP before battle bonus")
	check(Rewards.mob_xp(75,50,1.2,1.0) == 1110,"No reduction at a 25-level gap")
	check(Rewards.mob_xp(76,50,1.2,1.0) == 1057,"First reduction at a 26-level gap")
	check(Rewards.mob_xp(76,50,1.2,1.8,2,true) == 760,"Truncate penalty, rate, equipped pet share, then flee")
	check(Rewards.mob_xp(90,90,1.2,1.0) == 1974,"No high-level boost at 90")
	check(Rewards.mob_xp(91,91,1.2,1.0) == 2487,"High-level boost at 91")
	check(Rewards.mob_xp(200,200,1.4,10000.0) == 15_000_000,"Per-mob cap")
	check(Rewards.mob_xp(1,3,1.4,7.0,1) == 661,"Truncate base before multiplying by the rate")

func _equipment() -> void:
	var p := Data.new()
	p.level = 50
	p.legacy = true
	p.equipment = {"weapon":"weapon","chest":"armour"}
	var c := Combat.new(p,"wood_rat")
	c.enemy_hp = 0
	c.outcome = "Victory"
	check(Rewards.calculate(c,1.0,0.0).xp == 1115,"Level 50 worked example")
	check(Rewards.calculate(c,7.0,0.0).xp == 7775,"Full-dump rate with the +5 outside the multiplier")
	for i in 5:
		p.recruit(Data.PetStats.GION[i])
		var role: String = ["combat","arms","armor","magic","soul"][i]
		var id: String = p.roster[i]
		p.pet_progress[id].bond = 100
		check(p.set_pet_role(id,role,false),"Assign " + role)
	c.round_no = 5
	check(c.participants.is_empty() and Rewards.equipped_count(p) == 5,"Current roles include the spent Soul")
	check(Rewards.calculate(c,1.0,0.0).xp == 560,"Five equipped pets halve mob XP")
	p.equipment.erase("chest")
	check(Rewards.calculate(c,1.0,0.0).xp == 671,"Paused Armor no longer counts")
	c.participants.append(p.pet)
	p.set_pet_role(p.pet,"rest",false)
	check(Rewards.equipped_count(p) == 3,"Former combat pet stays in history only")

func _fight(rank := 0, allies := []) -> Dictionary:
	var rolls := Rolls.new()
	rolls.values = [1000,2000]
	return {"profile":Trader.new(rank),"rng":rolls,"party":allies,"outcome":"Victory",
		"enemies":[{"level":10,"species":"fire_beetle","fled":false,"sealed":false},
			{"level":20,"species":"light_bull","fled":false,"sealed":false}]}

func _payout() -> void:
	# 210 XP for a beetle, 534 for a bull, then one +5.
	var c := _fight()
	check(Rewards.calculate(c,1.0,1.0) == {"xp":749,"coins":50},"Two enemies, one battle bonus")
	check(c.profile.gion_coins == 0 and c.rng.values.is_empty(),"The calculator only consumes the expected rolls")
	c = _fight()
	c.enemies[0].sealed = true
	c.enemies[1].fled = true
	check(Rewards.calculate(c,1.0,1.0) == {"xp":272,"coins":20},"Skip seals, half XP and full coins for fleeing mobs")
	check(c.rng.values == [2000],"A sealed foe takes no roll")
	c.enemies[1].sealed = true
	c.outcome = "Sealed"
	check(Rewards.calculate(c,7.0,7.0) == {"xp":5,"coins":0},"The bonus survives a seal-only win")
	check(Rewards.calculate(c,0.0,7.0).xp == 0,"Disabling XP also disables the bonus")
	c = _fight()
	c.enemies[1].species = "unknown"
	check(Rewards.calculate(c,1.0,0.0) == {"xp":677,"coins":0},"Default CON ratio and no cash")
	check(Rewards.calculate(c,0.0,7.0) == {"xp":0,"coins":350},"Coin rate is independent of XP")
	check(Rewards.calculate(c,99999.0,0.0).xp == 1_500_000,"Cap the entire encounter")
	for result in ["Defeated","Escaped"]:
		c.outcome = result
		check(Rewards.calculate(c,7.0,7.0) == {"xp":0,"coins":0},"No victory reward after " + result)

func _party() -> void:
	var c := _fight(10)
	# Pay 3 x 10, then 3 x 50, then the ordinary 50.
	check(Rewards.calculate(c,1.0,1.0).coins == 230,"Pay the collector from each running subtotal")
	c = _fight(1)
	c.profile.equipment = {"necklace":"Chain of Dragon","weapon":"World No.1 Abacus"}
	c.profile.affixes = {"@Chain of Dragon":{"better_loot":50},"@World No.1 Abacus":{"collecting":25}}
	# Base cash 15 + 60, then floor(15 × 1.25) + floor(75 × 1.25).
	check(Rewards.calculate(c,1.0,1.0).coins == 186,"Cash gear applies per enemy, Collecting bonuses apply to each subtotal")
	c = _fight(25,[Trader.new(1)])
	c.party[0].equipment.weapon = "World No.1 Abacus"
	c.party[0].affixes["@World No.1 Abacus"] = {"collecting":25}
	check(Rewards.collector(c)==c.party[0],"Collecting gear also contributes to party selection")
	c = _fight(2,[Trader.new(2)])
	check(Rewards.collector(c) == c.profile,"A tied ally keeps the first collector")
	check(Rewards.calculate(c,1.0,1.0).coins == 85,"Two shares of 5 and 25, plus base 25")
	c = _fight(2,[Trader.new(3),Trader.new(1)])
	check(Rewards.collector(c) == c.party[0],"Highest Collecting rank wins")
	check(Rewards.calculate(c,1.0,1.0) == {"xp":749,"coins":35},"Thirds paid as 3 + 13, plus 3 + 16")
	c = _fight(0,[Trader.new(0)])
	c.rng.values = [1499,1999]
	check(Rewards.calculate(c,1.0,1.4).coins == 37,"Floor each party share separately after the rate")

func _cash_limits() -> void:
	var c := _fight(3)
	c.profile.gion_coins = 1_999_999_995
	check(Rewards.calculate(c,1.0,1.0).coins == 30,"First collector deposit crosses the limit and blocks later ones")
	c = _fight()
	c.profile.gion_coins = 2_000_000_000
	check(Rewards.calculate(c,1.0,1.0).coins == 0,"Reject a balance already at the cash limit")
	c = _fight()
	c.profile.gion_coins = 1_999_999_999
	check(Rewards.calculate(c,1.0,4_000_000.0).coins == 0,"Reject signed int overflow")
