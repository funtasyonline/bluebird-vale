extends RefCounted
## The whole turn resolves synchronously. Each event owns its post-impact vitals
## so the view can play the sequence without reading ahead to the final state.

const Data = preload("res://scripts/profile.gd")
const SKILL_COST := 3
var profile: Data
var species: String
var enemy_level := 1
var enemy_hp: int
var enemy_max: int
var round_no := 1
var outcome := ""
var events: Array[Dictionary] = []

func _init(traveler: Data, opponent: String):
	profile = traveler
	species = opponent
	enemy_max = Data.PETS[species].hp
	enemy_hp = enemy_max

func seal_limit() -> int:
	return floori(enemy_max * 0.5)

func unavailable(action: String) -> String:
	if not outcome.is_empty():
		return "The battle has ended."
	match action:
		"skill":
			if profile.mp < SKILL_COST:
				return "Need %d MP. You have %d." % [SKILL_COST, profile.mp]
		"herb":
			if profile.herbs <= 0:
				return "No field herbs left."
			if profile.hp >= profile.max_hp():
				return "Your HP is already full."
		"seal":
			if not profile.can_recruit():
				return "Hatch your Beast Egg first."
			if profile.stones <= 0:
				return "No seal stones left."
			if enemy_hp > seal_limit():
				return "Reduce the target to %d HP or less." % seal_limit()
		"attack", "guard", "flee", "timeout":
			pass
		_:
			return "Unknown command."
	return ""

func allowed(action: String) -> bool:
	return unavailable(action).is_empty()

func note(actor: String, target: String, message: String, amount: String = "", miss: bool = false) -> void:
	events.append({
		"actor": actor, "target": target, "text": message, "amount": amount, "miss": miss,
		"hp": profile.hp, "mp": profile.mp, "max_hp": profile.max_hp(), "max_mp": profile.max_mp(),
		"enemy_hp": enemy_hp
	})

func hurt(actor: String, amount: int, verb: String, spare: bool = false) -> void:
	var before := enemy_hp
	enemy_hp = maxi(1 if spare else 0, enemy_hp - amount)
	var dealt := before - enemy_hp
	note(actor, "enemy", "%s for %d damage." % [verb, dealt], "−%d" % dealt)

func resolve(action: String, pet_order: String) -> bool:
	if not allowed(action):
		return false
	events.clear()
	var name_of_pet: String = Data.PETS[species].name
	var attributes := profile.stats()
	var protection := 0
	match action:
		"timeout":
			# No default Guard, no resource spend, and no companion attack.
			note("hero", "hero", "Time is up. The enemy takes the turn.", "Time up")
		"flee":
			outcome = "Escaped"
			note("hero", "hero", "You slipped back to the trail.")
			return true
		"seal":
			if not profile.recruit(species):
				return false
			profile.stones -= 1
			outcome = "Sealed"
			note("hero", "enemy", "%s was recorded in your Pet Collection." % name_of_pet, "Sealed!")
		"herb":
			var healed := profile.use_herb()
			note("hero", "hero", "Used a field herb. Recovered %d HP." % healed, "+%d" % healed)
		"guard":
			protection = 4 + floori(float(attributes[1]) / 6.0)
			note("hero", "hero", "You raised your guard.", "Guard")
		"attack":
			hurt("hero", 4 + int(attributes[0] / 3.0) + profile.level, "You struck")
		"skill":
			profile.mp -= SKILL_COST
			match profile.job:
				"Soldier":
					protection = 3
					hurt("hero", 11 + profile.level, "Impact hit")
				"Diviner":
					hurt("hero", 12 + int(attributes[2] / 4.0) + profile.level, "Fire Bolt hit")
				"Journeyman":
					protection = 4
					hurt("hero", 7 + int(attributes[1] / 4.0) + profile.level, "Feint hit", true)
	if action != "timeout" and outcome.is_empty() and enemy_hp > 0 and not profile.pet.is_empty():
		var ally: Dictionary = Data.PETS[profile.pet]
		if pet_order == "Assist":
			hurt("pet", ally.power + int(attributes[3] / 8.0), "%s struck" % ally.name)
		else:
			protection += 2
			note("pet", "pet", "%s held back and guarded you." % ally.name, "Guard")
	if enemy_hp == 0:
		outcome = "Victory"
	if not outcome.is_empty():
		if outcome == "Victory" and species not in profile.dolls:
			profile.dolls.append(species)
			note("hero", "hero", name_of_pet + " doll added to your album.")
		var advanced := profile.reward()
		note("hero", "hero", "Gained 12 XP." + (" Level %d reached!" % profile.level if advanced else ""))
		if int(attributes[4]) >= 8:
			profile.herbs += 1
			note("hero", "hero", "Found a field herb in the clover.")
		return true
	var damage := maxi(1, int(Data.PETS[species].power) + (round_no % 3) - protection)
	profile.hp = maxi(0, profile.hp - damage)
	note("enemy", "hero", "%s struck for %d damage." % [name_of_pet, damage], "−%d" % damage)
	if profile.hp == 0:
		outcome = "Defeated"
		note("hero", "hero", "The Keeper will help you recover.")
	else:
		round_no += 1
	return true
