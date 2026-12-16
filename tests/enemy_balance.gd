extends SceneTree
## Deterministic Gion encounters with real commands, costs and advancement.
## godot --headless --script res://tests/enemy_balance.gd
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const PATHS := {"Soldier":"Swordsman", "Diviner":"Mage", "Journeyman":"Martial Artist"}
const MOVES := {
	"Soldier":["draco","quaker","charge","rush","impact"],
	"Diviner":["ares","metal_crush","spiritual_lance","spiritual_blade"],
	"Journeyman":["qi_fist","fist_wave","smashing_fist","breaking_fist"]
}
const SAMPLES := 16

func traveler(job: String, level: int) -> Data:
	var p := Data.new()
	p.job = job
	p.level = level
	if level >= 10: p.specialization = PATHS[job]
	p.advanced = level >= 60
	p.area = "gion"
	p.quest = "complete"
	p.claimed.assign(Data.CHESTS)
	p.equipment = p.starter_equipment()
	if p.specialization == "Martial Artist": p.equipment.erase("weapon")
	for id in Data.Profession.TRIALS:
		var row := Data.Skills.get_skill(id)
		if row.job == p.current_class() and row.rank <= level: p.trials.append(id)
	p.growth[2 if job == "Diviner" else 0] = 2 * (level-1)
	p.growth[1] = level-1
	p.hatched_species = "metal_slug"
	p.egg_roll = p.hatched_species
	p.recruit(p.hatched_species,"Hatched")
	var rank := mini(level,Data.PetStats.MAX_LEVEL)
	p.pet_progress[p.pet].seed = 32111
	for i in range(1,rank):
		p.reward_pet(p.pet,Data.PetStats.threshold(i))
	assert(p.pet_stats(p.pet).level == rank)
	p.rest()
	return p

func command(c: Combat) -> String:
	var p := c.profile
	if p.job == "Journeyman" and c.round_no == 1:
		if c.allowed("cast:fury"): return "cast:fury"
		if c.allowed("cast:rage"): return "cast:rage"
	for id in MOVES[p.job]:
		if c.allowed("cast:"+id): return "cast:"+id
	if c.allowed("skill"): return "skill"
	return "attack"

func _initialize() -> void:
	var failures := 0
	var total := 0
	var trials := SAMPLES * Data.PetStats.GION.size()
	for level in [1,3,6,9,10,24,50,80,81,100,150,195,200,999]:
		for job in PATHS:
			var wins := 0
			var sweeps := 0
			var opening_losses := 0
			var rounds := 0
			var withdrawals := 0
			var mp_spent := 0
			for i in trials:
				var p := traveler(job,level)
				var rolls := RandomNumberGenerator.new()
				rolls.seed = 32111 + 1777*i + level*13053
				var opponent: String = Data.PetStats.GION[i % Data.PetStats.GION.size()]
				var c := Combat.new(p,opponent,0,[],0,rolls)
				var turns := 0
				while c.outcome.is_empty() and turns < 60:
					var target := c.first_alive(true)
					var action := command(c)
					var cost := c.order_cost(action)
					if not c.resolve(action,"attack",target,target): break
					mp_spent += cost
					turns += 1
				if c.outcome == "Victory":
					wins += 1
					if turns == 1: sweeps += 1
				elif c.outcome == "Defeated":
					if turns == 1: opening_losses += 1
				else:
					push_error("Invalid command or stalled fight at %s %s, sample %d" % [job,level,i])
					quit(1)
					return
				if not c.withdrawn.is_empty(): withdrawals += 1
				rounds += turns
				total += 1
			print("L%d %s wins %d/%d, first-turn wins %d, first-turn losses %d, mean rounds %.2f, mean owner MP %.2f, pet withdrawals %d" % [
				level,job,wins,trials,sweeps,opening_losses,float(rounds)/trials,float(mp_spent)/trials,withdrawals])
			if opening_losses or wins * 2 < trials:
				push_error("Check opening damage and available attacks for %s at level %d" % [job,level])
				failures += 1
	print("Enemy balance: %d fights, %d failures" % [total,failures])
	quit(1 if failures else 0)
