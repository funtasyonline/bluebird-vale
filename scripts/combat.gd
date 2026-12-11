extends RefCounted

const Data = preload("res://scripts/profile.gd")
var profile: Data
var species: String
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

func allowed(action: String) -> bool:
	if not outcome.is_empty():
		return false
	match action:
		"skill": return profile.mp >= 3
		"herb": return profile.herbs > 0 and profile.hp < profile.max_hp()
		"seal": return profile.stones > 0 and enemy_hp * 2 <= enemy_max
		_: return action in ["attack", "guard", "flee"]

func note(actor: String, target: String, message: String, amount: String = "") -> void:
	events.append({"actor":actor, "target":target, "text":message, "amount":amount, "hp":profile.hp, "mp":profile.mp, "enemy_hp":enemy_hp})

func hurt(actor: String, amount: int, verb: String, spare: bool = false) -> void:
	var before := enemy_hp
	enemy_hp = maxi(1 if spare else 0, enemy_hp - amount)
	var dealt := before - enemy_hp
	note(actor, "enemy", "%s for %d damage." % [verb,dealt], "−%d" % dealt)

func resolve(action: String, pet_order: String) -> bool:
	if not allowed(action):
		return false
	events.clear()
	var name_of_pet: String = Data.PETS[species].name
	var attributes := profile.stats()
	var protection := 0
	match action:
		"flee":
			outcome = "Escaped"
			note("hero","hero","You slipped back to the trail.")
			return true
		"seal":
			profile.stones -= 1
			profile.recruit(species)
			outcome = "Sealed"
			note("hero","enemy","%s was sealed and recorded in your pet book." % name_of_pet,"Sealed!")
		"herb":
			var healed := profile.use_herb()
			note("hero","hero","Used a field herb. Recovered %d HP." % healed,"+%d" % healed)
		"guard":
			protection = 4 + floori(float(attributes[1])/6.0)
			note("hero","hero","You raised your guard.","Guard")
		"attack":
			hurt("hero", 4 + int(attributes[0] / 3.0) + profile.level,"You struck")
		"skill":
			profile.mp -= 3
			match profile.job:
				"Soldier":
					protection = 3
					hurt("hero",11 + profile.level,"Impact hit")
				"Diviner":
					hurt("hero",12 + int(attributes[2] / 4.0) + profile.level,"Fire Bolt hit")
				"Journeyman":
					protection = 4
					hurt("hero",7 + int(attributes[1] / 4.0) + profile.level,"Feint hit",true)
	if outcome.is_empty() and enemy_hp > 0 and not profile.pet.is_empty():
		var ally: Dictionary = Data.PETS[profile.pet]
		if pet_order == "Assist":
			hurt("pet", ally.power + int(attributes[3] / 8.0), "%s struck" % ally.name)
		else:
			protection += 2
			note("pet","pet","%s held back and guarded you." % ally.name,"Guard")
	if enemy_hp == 0:
		outcome = "Victory"
	if not outcome.is_empty():
		var advanced := profile.reward()
		note("hero","hero","Gained 12 XP." + (" Level %d reached!" % profile.level if advanced else ""))
		if int(attributes[4]) >= 8:
			profile.herbs += 1
			note("hero","hero","Found a field herb in the clover.")
		return true
	var damage := maxi(1, int(Data.PETS[species].power) + (round_no % 3) - protection)
	profile.hp = maxi(0,profile.hp-damage)
	note("enemy","hero","%s struck for %d damage." % [name_of_pet,damage],"−%d" % damage)
	if profile.hp == 0:
		outcome = "Defeated"
		note("hero","hero","The village keeper will bring you back to the fountain.")
	else:
		round_no += 1
	return true

