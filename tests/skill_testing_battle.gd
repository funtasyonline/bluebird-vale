extends SceneTree
## godot --headless --script res://tests/skill_testing_battle.gd
## Fresh level-one travelers exercise the whole battle catalog without a save.
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const Menu = preload("res://scripts/battle_menu.gd")
var failures := 0

func _check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error("FAIL: " + message)

func _fight(testing := true) -> Combat:
	var p := Data.new(testing)
	p.job = "Soldier"
	p.hatched_species = "dark_sheep"
	p.recruit("dark_sheep")
	p.rest()
	p.mp = 0
	p.gion_coins = 0
	var fallen := Data.new()
	fallen.hp = 0
	var c := Combat.new(p,"fire_beetle",3,[fallen])
	c.rng.seed = 42
	for e in c.enemies:
		e.hp = 1_000_000 # Keep victories and their rewards out of cost checks.
		e.maximum = e.hp
	return c

func _menus() -> Array[String]:
	var menu := Menu.new()
	root.add_child(menu)
	var commands: Array[String] = []
	menu.selected.connect(func(action, _round, _pet): commands.append(action))
	var fight := _fight()
	for key in ["skills","magic"]:
		menu.show_list(key,fight,"")
		var kind := "skill" if key == "skills" else "spell"
		for button in menu.choices:
			_check(not button.disabled,"Selectable at zero MP: " + button.text)
			button.pressed.emit()
			var id: String = commands.back().trim_prefix("cast:")
			_check(Data.Skills.get_skill(id).get("kind") == kind,"Correct menu for " + id)
	menu.free()
	return commands

func _catalog() -> void:
	var commands := _menus()
	var casts := 0
	for row in Data.Skills.all().values():
		var c := _fight()
		var p := c.profile
		var action: String = "cast:" + row.id
		if row.use not in ["battle","both"]:
			_check(action not in commands and not c.allowed(action),"Exclude " + row.id)
			continue
		_check(action in commands and c.allowed(action),"Menu access for " + row.id)
		var target := -1
		match row.target:
			"enemy","near","row","three","any": target = 0
			"ally","any_pet": target = -2
			"fallen": target = -3
		var hp := p.hp
		if not c.resolve(action,"pet:1261",target):
			_check(false,"Cast %s: %s" % [row.id,c.unavailable(action,target)])
			continue
		casts += 1
		_check(not c.events.is_empty() and c.events[0].get("skill_id") == row.id and c.events[0].hp == hp,
			"First impact costs no HP for " + row.id)
		_check(p.mp == 0 and p.gion_coins == 0,"Free cast and pet order for " + row.id)
	_check(casts == commands.size(),"Every menu command executes once")
	print("Battle testing mode: %d catalog actions at zero MP and coins" % casts)

func _limits() -> void:
	var c := Combat.new(Data.new(true),"fire_beetle")
	for action in ["cast:unknown","cast:prayer","cast:revive","cast:whip","cast:merge","cast:treachery","magic"]:
		_check(not c.allowed(action),"Keep target and context requirements for " + action)
	_check(not c.resolve("cast:fireball","",-2) and not c.resolve("cast:recovery","",0),"Reject wrong side")
	c.enemies[0].boss = true
	_check(not c.allowed("cast:ares"),"Keep boss immunity")
	c = _fight()
	c.profile.gion_coins = 2000
	c.profile.mp = 15
	_check(c.resolve("cast:cash","pet:1051") and c.profile.gion_coins == 2000 and c.profile.mp == 15,"A free cast leaves existing balances intact")
	for job in ["Soldier","Journeyman","Diviner"]:
		c = _fight()
		c.profile.job = job
		_check(c.resolve("skill","pet:1051") and c.profile.mp == 0,"Free starter for " + job)
	c = _fight()
	c.profile.recruit("wood_rat")
	var wood_rat := c.profile.first_pet("wood_rat")
	c.profile.pet_progress[wood_rat].bond = 100
	_check(c.profile.set_pet_role(wood_rat,"magic",false) and c.resolve("magic","guard") and c.profile.mp == 0,"Free borrowed spell")
	c = _fight(false)
	_check(not c.allowed("skill") and not c.allowed("cast:fireball") and c.pet_error(c.profile.pet,"pet:1051") != "","Normal costs and class locks")
	_check(Combat.PetActions.teach(c.profile,c.profile.pet,1051,"Corea") == "","Learn a level-one pet skill")
	c.profile.mp = 24
	_check(not c.resolve("skill","pet:1051") and c.profile.mp == 24 and c.round_no == 1,"Reject the combined bill atomically")
	c.profile.mp = 25
	_check(c.resolve("skill","pet:1051") and c.profile.mp == 0,"Normal MP deductions")
	c = _fight(false)
	c.profile.job = "Diviner"
	c.profile.specialization = "Acolyte of Light"
	c.profile.level = 10
	c.profile.rest()
	_check(not c.allowed("cast:recovery"),"Normal healing requires a wounded target")
	c.profile.hp -= 1
	_check(c.allowed("cast:recovery"),"Wounded travelers remain valid")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_catalog()
	_limits()
	print("Battle testing mode: %d failures" % failures)
	quit(1 if failures else 0)
