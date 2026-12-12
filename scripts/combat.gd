extends RefCounted
## Commands are staged in the arena. Only resolve() changes combat state.
## Each impact carries its own vitals so the view never shows future damage.
const Data = preload("res://scripts/profile.gd")
const SKILL_COST := 3
const PET_MP := 9
const PET_MOVES = {
	"slime":["Bounce","Tidal Bell"],
	"fox":["Pounce","Ember Arc"],
	"hare":["Double Kick","Briar Star"]
}
var profile: Data
var enemies: Array[Dictionary] = []
var party: Array[Data] = []
var pet_mana := {}
var captures: Array[String] = []
var round_no := 1
var outcome := ""
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var xp_awarded := 0
var last_roll := 0
var species: String:
	get: return enemies[0].species
var enemy_max: int:
	get: return enemies[0].maximum
var enemy_hp: int:
	get: return enemies[0].hp
	set(value): enemies[0].hp = value

func _init(traveler: Data, opponent: String, count := 1, allies: Array = []):
	profile = traveler
	for other in allies.slice(0,2):
		party.append(other)
	for id in traveler.roster: pet_mana[id] = PET_MP
	# Zero rolls a wild pack. Explicit counts are used for authored fights.
	if count == 0:
		count = rng.randi_range(1+party.size(), 4+2*party.size())
	for i in clampi(count,1,8):
		var id := opponent
		if i>0 and rng.randf()<.42: id = ["fox","hare","slime"][rng.randi_range(0,2)]
		var scale := 1.0 if i==0 else rng.randf_range(.83,1.12)
		var cap := roundi(Data.PETS[id].hp * scale)
		enemies.append({"id":i,"key":"foe%d"%i,"species":id,"hp":cap,"maximum":cap,"scale":scale,"sealed":false})

func living(id: int) -> bool:
	return id>=0 and id<enemies.size() and enemies[id].hp>0

func live_count() -> int:
	var count := 0
	for e in enemies:
		if e.hp>0: count+=1
	return count

func first_alive(strongest := false) -> int:
	var best := -1
	for e in enemies:
		if e.hp>0 and (best<0 or (strongest and e.hp>enemies[best].hp)):
			best = e.id
	return best

func name_of(id: int) -> String:
	var title: String = Data.PETS[enemies[id].species].name
	return title if enemies.size()==1 else "%s %d" % [title,id+1]

func seal_limit(id := 0) -> int:
	return floori(enemies[id].maximum * .5)

func escape_chance() -> int:
	return clampi(38 + 4 * int(profile.stats()[4]),10,95)

func following(action: String) -> String:
	return action.trim_prefix("call:") if action.begins_with("call:") else profile.pet

func unavailable(action: String, target := -1) -> String:
	if outcome!="": return "The battle has ended."
	if target!=-1 and not living(target): return "Choose a living enemy."
	if action.begins_with("call:"):
		var id := following(action)
		if id not in profile.roster or not profile.can_recruit(): return "Companion unavailable."
		if id==profile.pet: return "Already fighting."
		return ""
	match action:
		"skill":
			if profile.mp<SKILL_COST: return "Need %d MP. You have %d." % [SKILL_COST,profile.mp]
		"herb":
			if profile.herbs<=0: return "No field herbs left."
			if profile.hp>=profile.max_hp(): return "Your HP is already full."
		"seal":
			if not profile.can_recruit(): return "Hatch your Beast Egg first."
			if profile.stones<=0: return "No seal stones left."
			for e in enemies:
				if (target<0 or target==e.id) and e.hp>0 and e.hp<=seal_limit(e.id): return ""
			return "Weaken a target to half HP first." if target<0 else "Reduce this target to %d HP."%seal_limit(target)
		"attack","guard","flee","timeout": pass
		_: return "Unknown command."
	return ""

func allowed(action: String) -> bool:
	return unavailable(action).is_empty()

func pet_error(id: String, action: String) -> String:
	if id not in profile.roster: return "Companion unavailable."
	if action not in ["attack","guard","skill","magic"]: return "Choose an action for your pet."
	if action in ["skill","magic"] and pet_mana.get(id,0)<SKILL_COST: return "Your pet needs 3 MP."
	return ""

func note(actor: String, target: String, text: String, amount := "", effect := "") -> void:
	var vitals: Dictionary = {"hero":profile.hp}
	for e in enemies: vitals[e.key] = e.hp
	for i in party.size(): vitals["ally%d"%i] = party[i].hp
	events.append({"actor":actor,"target":target,"text":text,"amount":amount,"effect":effect,
		"hp":profile.hp,"mp":profile.mp,"max_hp":profile.max_hp(),"max_mp":profile.max_mp(),"vitals":vitals})

func hurt(actor: String, id: int, power: int, verb: String, spare := false, effect := "") -> void:
	var foe := enemies[id]
	var before: int = foe.hp
	foe.hp = maxi(1 if spare else 0,before-power)
	var dealt: int = before-foe.hp
	note(actor,foe.key,"%s hit %s for %d." % [verb,name_of(id),dealt],"−%d"%dealt,effect)

func resolve(action: String, pet_action := "", target := 0, pet_target := 0) -> bool:
	# Validate both orders before charging items or mana. A timeout throws out both.
	if not unavailable(action,target if action in ["attack","skill","seal"] else -1).is_empty(): return false
	if action in ["attack","skill","seal"] and not living(target): return false
	var companion := following(action)
	if action!="timeout" and companion!="":
		if pet_error(companion,pet_action)!="": return false
		if pet_action!="guard" and not living(pet_target): return false
	events.clear()
	var stats := profile.stats()
	var protection := 0
	if action.begins_with("call:"):
		profile.pet = companion
		note("hero","hero","Called %s."%Data.PETS[companion].name,"Switch","swap")
	match action:
		"timeout": note("hero","hero","Time is up. Both orders were cancelled.","Time up","timeout")
		"flee":
			last_roll = rng.randi_range(1,100)
			if last_roll<=escape_chance():
				outcome = "Escaped"
				note("hero","hero","You escaped safely.","Escaped")
				return true
			note("hero","hero","Could not escape this round.","Run failed","miss")
		"seal":
			var e := enemies[target]
			if not profile.recruit(e.species): return false
			# A capture can be called on the next round of this same pack.
			# Repeated captures share the existing species' remaining MP.
			if not pet_mana.has(e.species):
				pet_mana[e.species]=PET_MP
			profile.stones-=1
			e.sealed=true
			e.hp=0
			captures.append(e.species)
			note("hero",e.key,"Captured %s."%name_of(target),"Sealed","seal")
		"herb":
			var heal := profile.use_herb()
			note("hero","hero","Field herb restored %d HP."%heal,"+%d"%heal)
		"guard":
			protection = 4 + floori(stats[1]/6.0)
			note("hero","hero","You defended.","Defend","guard")
		"attack": hurt("hero",target,4 + int(stats[0]/3.0) + profile.level,profile.hero_name)
		"skill":
			profile.mp-=SKILL_COST
			match profile.job:
				"Soldier":
					protection = 3
					hurt("hero",target,11+profile.level,"Impact")
				"Diviner": hurt("hero",target,12 + int(stats[2]/4.0) + profile.level,"Fire Bolt",false,"fire")
				"Journeyman":
					protection = 4
					hurt("hero",target,7 + int(stats[1]/4.0) + profile.level,"Feint",true)
	if action!="timeout" and companion!="" and live_count()>0:
		if pet_action=="guard":
			protection+=2
			note("pet","pet","%s defended."%Data.PETS[companion].name,"Defend","guard")
		else:
			if not living(pet_target): pet_target = first_alive()
			var power: int = Data.PETS[companion].power + int(stats[3]/8.0)
			var verb: String = Data.PETS[companion].name
			if pet_action in ["skill","magic"]:
				pet_mana[companion]-=SKILL_COST
				verb = PET_MOVES[companion][int(pet_action=="magic")]
				power += 5 if pet_action=="magic" else 4
				if pet_action=="skill": protection+=1
			hurt("pet",pet_target,power,verb,false,"magic" if pet_action=="magic" else "")
	if action!="timeout": _party_attacks()
	if live_count()==0: _reward()
	else: _counter(protection)
	return true

func _party_attacks() -> void:
	for i in party.size():
		var member := party[i]
		if member.hp<=0 or live_count()==0: continue
		hurt("ally%d"%i,first_alive(true),4 + int(member.stats()[0]/3.0) + member.level,member.hero_name)
		if member.pet!="" and live_count()>0:
			hurt("buddy%d"%i,first_alive(true),Data.PETS[member.pet].power,Data.PETS[member.pet].name)

func _counter(protection: int) -> void:
	for e in enemies:
		if e.hp<=0: continue
		var recipients := [-1]
		for i in party.size():
			if party[i].hp>0: recipients.append(i)
		var index: int = recipients[(round_no+e.id-1)%recipients.size()]
		var recipient := profile if index<0 else party[index]
		var key := "hero" if index<0 else "ally%d"%index
		# Packs share the attack budget, keeping early solo fights survivable.
		var pressure := maxf(1.0,enemies.size()/float(1+party.size()))
		var base := ceili((Data.PETS[e.species].power+round_no%3)/pressure)
		var damage := maxi(1,base-(protection if index<0 else 0))
		recipient.hp = maxi(0,recipient.hp-damage)
		note(e.key,key,"%s hit %s for %d."%[name_of(e.id),recipient.hero_name,damage],"−%d"%damage)
		if profile.hp<=0:
			outcome="Defeated"
			note("hero","hero","The Keeper will help you recover.")
			return
	round_no+=1

func _reward() -> void:
	outcome = "Victory" if captures.is_empty() else "Sealed"
	var before := profile.level
	for e in enemies:
		if not e.sealed and e.species not in profile.dolls:
			profile.dolls.append(e.species)
			note("hero","hero",Data.PETS[e.species].name+" doll added to your album.")
		profile.reward()
		xp_awarded+=12
	if profile.stats()[4]>=8:
		profile.herbs+=1
		note("hero","hero","Found a field herb in the clover.")
	note("hero","hero","Gained %d XP."%xp_awarded + (" Level %d reached!"%profile.level if profile.level>before else ""))
