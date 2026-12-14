extends SceneTree
## godot --headless --script res://tests/skill_catalog.gd
const Skills = preload("res://scripts/class_skills.gd")
# Per-class totals from the guide tables, plus the local Priest Town Portal
# and Pontifex Flame Blast. The four magic disciplines belong to their paths.
const EXPECTED = {
	"Soldier":9, "Axeman":3, "Bladesman":3, "Swordsman":3,
	"Berserker":4, "Blade Master":4, "Swordsage":4,
	"Journeyman":6, "Beastmaster":8, "Martial Artist":9, "Trader":8,
	"Beastlord":7, "Kung Fu Master":6, "Merchant Prince":6,
	"Diviner":2, "Acolyte of Light":13, "Acolyte of Dark":10, "Mage":19, "Priest":19,
	"Architect of Light":8, "Schemer of Darkness":6, "Archmage":11, "Pontifex":12
}
const TARGETS = ["enemy","row","all","near","three","self","ally","party",
	"fallen","fallen_party","pet","any_pet","pets","any"]

var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func _initialize() -> void:
	var classes := {}
	for base in Skills.PATHS:
		classes[base] = 0
		for path in Skills.PATHS[base]:
			classes[path] = 0
			classes[Skills.PATHS[base][path]] = 0
	var skills := Skills.all()
	_check(skills.is_read_only(), "Shared catalog cannot be modified")
	_check(Skills.get_skill("missing").is_empty(), "Unknown actions stay unavailable")
	for id in skills:
		var row := Skills.get_skill(id)
		_check(row.id == id and row.is_read_only(), "Stable entry for " + id)
		_check(row.job in classes, "Reachable class for " + id)
		classes[row.job] = classes.get(row.job,0) + 1
		_check(row.name != "" and row.description != "" and row.group != "", "Display information for " + id)
		_check(row.rank > 0 and row.mp >= 0 and row.hp >= 0, "Valid rank and resources for " + id)
		_check(row.target in TARGETS and row.use in ["field","battle","both","passive"], "Valid context for " + id)
		_check(row.kind in ["skill","spell","passive"] and (row.kind == "passive") == (row.use == "passive"), "Kind for " + id)
		if row.kind == "passive":
			_check(row.mp == 0 and row.hp == 0 and row.coins == 0, "No activation cost for " + id)
		if row.kind == "spell":
			_check(row.element in ["Light","Dark","Metal","Wood","Water","Fire","Earth"], "Element for " + id)
		_check(row.effect in skills and skills[row.effect].effect == row.effect, "Known effect for " + id)
		if row.requires != "":
			_check(row.requires in skills and skills[row.requires].rank <= row.rank, "Prerequisite for " + id)
	_check(classes == EXPECTED, "All class entries accounted for. Found %s" % classes)
	_check(skills.whip_skill.kind == "passive" and skills.whip.target == "pet", "Whip training and pet action are distinct")
	_check(skills.god_of_beast_impact.hp == 250 and skills.god_of_beast_impact.mp == 60
		and skills.god_of_beast_impact.requires == "merge" and skills.god_of_beast_impact.whip_rank == 50, "Beastlord costs and prerequisites")
	_check(skills.chaos_gate.captures == 10 and skills.weakness.requires == "poison_cloud", "Dark magic quests")
	_check(skills.regeneration.mp == 40 and skills.priest_regeneration.mp == 40, "Both regeneration paths cost 40 MP")
	_check(skills.ice_spike.rank == 56 and skills.pontifex_ice_spike.rank == 47, "Class-specific Ice Spike ranks")
	_check(skills.priest_town_portal.effect == "town_portal" and skills.flame_blast.target == "row", "Additional local scripts")
	_check(skills.cash.coins == 100 and skills.cash_flow.coins == 500 and skills.cash_rain.coins == 1000, "Coin Strike costs")
	_check(skills.bribe.coins == -20 and skills.treachery.coins == -40, "Level-scaled trading costs")
	print("Skill catalog: %d entries, %d classes, %d failures" % [skills.size(),classes.size(),failures])
	quit(1 if failures else 0)
