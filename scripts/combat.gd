extends RefCounted
## Commands are staged in the arena. Only resolve() changes combat state.
## Each impact carries its own vitals so the view never shows future damage.
const Data = preload("res://scripts/profile.gd")
const Techniques = preload("res://scripts/battle_techniques.gd")
const SKILL_COST := 3
const PET_MP := Data.PetStats.BASE_MP
var profile: Data
var enemies: Array[Dictionary] = []
var party: Array[Data] = []
var pet_mana := {}
var pet_health := {}
var pet_sheets := {}
var participants: Array[String] = []
var pet_rewards: Array[String] = []
var captures: Array[String] = []
var round_no := 1
var outcome := ""
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var xp_awarded := 0
var coins_awarded := 0
var start_level: int
var player_xp := 0
var growth_awarded := {}
var free_awarded := 0
var drops: Array[Dictionary] = []
var discoveries: Array[String] = []
var quest_updates: Array[String] = []
var last_roll := 0
var observed := false
var statuses := {}
var moves_used: Array[String] = []
var species: String:
	get: return enemies[0].species
var enemy_max: int:
	get: return enemies[0].maximum
var enemy_hp: int:
	get: return enemies[0].hp
	set(value): enemies[0].hp = value

func _init(traveler: Data, opponent: String, count := 1, allies: Array = [], extra_levels := 0):
	profile = traveler
	start_level = traveler.level
	for other in allies.slice(0,2):
		party.append(other)
	for id in traveler.roster: _prepare_pet(id)
	# Zero rolls a wild pack. Explicit counts are used for authored fights.
	if count == 0:
		count = rng.randi_range(1+party.size(), 4+2*party.size())
	for i in clampi(count,1,8):
		var id := opponent
		if i>0 and rng.randf()<.42:
			var pool := Data.PetStats.GION if opponent in Data.PetStats.GION else Data.PetStats.LEGACY
			id = pool[rng.randi_range(0,pool.size()-1)]
		var scale := 1.0 if i==0 else rng.randf_range(.83,1.12)
		var level := traveler.level + extra_levels
		var cap := roundi((Data.PETS[id].hp + maxi(0,level-9)*5) * scale)
		enemies.append({"id":i,"key":"foe%d"%i,"species":id,"hp":cap,"maximum":cap,"scale":scale,
			"level":level,"sealed":false,"fled":false,"boss":false})

func _prepare_pet(id: String) -> void:
	# A switch or duplicate seal must not replenish an existing pool.
	if pet_health.has(id): return
	var sheet := profile.pet_stats(id)
	pet_sheets[id] = sheet
	pet_health[id] = sheet.max_hp
	pet_mana[id] = sheet.max_mp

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
	var fraction := .6 if profile.knows("ensnare") else .5
	return floori(enemies[id].maximum * minf(1.0,fraction + status(enemies[id].key,"snared")*.01))

func status(key: String, effect: String) -> int:
	return statuses.get(key,{}).get(effect,{}).get("power",0)

func grant(key: String, effect: String, turns: int, power := 1) -> void:
	if key not in statuses: statuses[key] = {}
	statuses[key][effect] = {"turns":turns,"power":power}

func status_text(key: String) -> String:
	var lines := PackedStringArray()
	for effect in statuses.get(key,{}):
		var turns: int = statuses[key][effect].turns
		lines.append(effect.capitalize() + (" · %d" % turns if turns > 0 else ""))
	return "\n".join(lines)

func available_skills(kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in profile.skill_book():
		if row.kind == kind and row.use in ["battle","both"] and profile.knows(row.id):
			result.append(row)
	return result

func action_name(action: String) -> String:
	match action:
		"skill": return Data.SKILL[profile.job]
		"magic": return borrowed_spell()
		"seal": return "Seal stone"
	if action.begins_with("cast:"): return Data.Skills.get_skill(action.substr(5)).get("name","")
	return action.capitalize()

func target_mode(action: String) -> String:
	if action in ["attack","skill","magic","seal"]: return "enemy"
	if action.begins_with("cast:"):
		match Data.Skills.get_skill(action.substr(5)).get("target",""):
			"enemy","row","near","three": return "enemy"
			"ally","fallen","any_pet": return "friend"
			"any": return "any"
	return "auto"

# -1 means no selection. -2 is the hero and -3/-4 identify party seats.
func friendly_targets(action: String) -> Dictionary:
	var targets := {}
	var row := Data.Skills.get_skill(action.trim_prefix("cast:"))
	if row.is_empty(): return targets
	for i in range(party.size()+1):
		var member := profile if i == 0 else party[i-1]
		if (member.hp <= 0) != (row.target in ["fallen","fallen_party"]): continue
		if row.effect in Data.Profession.HEALS and not profile.testing_skills() and member.hp >= member.max_hp(): continue
		if row.target in ["any_pet","pets"]:
			if member.pet != "": targets[-2-i] = "%s · %s" % [member.hero_name,Data.PETS[member.pet].name]
		else:
			targets[-2-i] = "%s · %d/%d HP" % [member.hero_name,member.hp,member.max_hp()]
	return targets

func coin_cost(row: Dictionary, target: int) -> int:
	if profile.testing_skills(): return 0
	return row.coins if row.coins >= 0 else -row.coins * enemies[target].level

func _basic_cost() -> int:
	# Apprentice attacks, borrowed spells and pet commands share one cost.
	return 0 if profile.testing_skills() else SKILL_COST

func _cast_error(action: String, target: int) -> String:
	var id := action.substr(5)
	var reason := profile.skill_lock(id)
	if not reason.is_empty(): return reason
	var row := Data.Skills.get_skill(id)
	if row.use not in ["battle","both"]: return "Not a battle action."
	reason = profile.equipment_error(id)
	if reason != "": return reason
	if not profile.testing_skills():
		if profile.mp < row.mp: return "Need %d MP. You have %d." % [row.mp,profile.mp]
		if profile.hp <= row.hp: return "Need more than %d HP." % row.hp
		if row.target == "self" and row.effect in Data.Profession.HEALS and profile.hp >= profile.max_hp(): return "Your HP is full."
	if (row.target == "pet" or id in ["merge","synchron","god_of_beast_impact"]) and profile.pet == "":
		return "Call a Combat pet first."
	if row.target == "pets" or id == "unleash":
		if profile.pet == "" and not party.any(func(member): return member.hp > 0 and member.pet != ""):
			return "Call a Combat pet first."
	if row.target == "fallen_party" or (row.target == "party" and row.effect in Data.Profession.HEALS):
		if friendly_targets(action).is_empty(): return "No eligible party members."
	if id == "treachery" and live_count() < 2: return "Needs two living enemies."
	var mode := target_mode(action)
	if mode == "friend" or (mode == "any" and target < -1):
		var friends := friendly_targets(action)
		if friends.is_empty(): return "No eligible party members."
		if target != -1 and target not in friends: return "Choose an eligible ally."
	elif mode in ["enemy","any"]:
		if target == -1:
			for e in enemies:
				if living(e.id) and _cast_error(action,e.id).is_empty(): return ""
			return _cast_error(action,first_alive()) if first_alive() >= 0 else "No living enemies."
		if not living(target): return "Choose a living enemy."
		if enemies[target].boss and id in ["ares","paralyzing","death_toll","fear","whirlpool","priest_whirlpool"]:
			return "Cannot target a boss."
		var cost := coin_cost(row,target)
		if profile.gion_coins < cost: return "Need %d coins. You have %d." % [cost,profile.gion_coins]
	elif profile.gion_coins < coin_cost(row,target): return "Need %d coins." % row.coins
	return ""

func escape_chance() -> int:
	return clampi(38 + 4 * int(profile.stats()[4]),10,95)

func following(action: String) -> String:
	return action.trim_prefix("call:") if action.begins_with("call:") else profile.pet

func soul_rounds_left() -> int:
	return maxi(0, Data.PetStats.SOUL_ROUNDS - round_no + 1)

func active_support(owner: Data, role: String) -> String:
	var id := owner.pet_for_role(role)
	if role == "soul" and soul_rounds_left() == 0: return ""
	if id == "" or owner.pet_role_error(id,role) != "": return ""
	return id

func support_bonus(owner: Data, role: String, foe: int) -> int:
	var id := active_support(owner,role)
	if id.is_empty(): return 0
	var amount := owner.pet_effect(id,role)
	var element: String = Data.PETS[id].element
	var opposing: String = Data.PETS[enemies[foe].species].element
	if role in ["arms","magic"]:
		if owner.pet_stats(id).strong_against == opposing:
			amount = roundi(amount * (1.0 + Data.PetStats.ELEMENT_BONUS / 100.0))
	elif element == opposing:
		amount = roundi(amount * 1.5)
	return amount

func wild_casts(id: int) -> bool:
	# Stagger the pack's spells while preserving its original damage budget.
	return (round_no + id) % 2 == 0 and not status(enemies[id].key,"silenced")

func borrowed_spell() -> String:
	var id := active_support(profile,"magic")
	return Data.PETS[id].moves[1] if id != "" and profile.job != "Diviner" else ""

func unavailable(action: String, target := -1) -> String:
	if outcome!="": return "The battle has ended."
	if action == "skill" and profile.job == "Soldier": action = "cast:impact"
	if action.begins_with("cast:"): return _cast_error(action,target)
	if target!=-1 and not living(target): return "Choose a living enemy."
	if action.begins_with("call:"):
		var id := following(action)
		if id not in profile.roster or not profile.can_recruit(): return "Companion unavailable."
		if id==profile.pet: return "Already fighting."
		return ""
	match action:
		"skill","magic":
			if action == "magic" and borrowed_spell() == "": return "Assign a pet to Magic first."
			if profile.mp<_basic_cost(): return "Need %d MP. You have %d." % [SKILL_COST,profile.mp]
		"herb":
			if profile.herbs<=0: return "No field herbs left."
			if profile.hp>=profile.max_hp(): return "Your HP is already full."
		"seal":
			if not profile.can_capture(): return "Only Beastmasters and Beastlords can capture pets."
			if not profile.can_recruit(): return "Hatch your Beast Egg first."
			if profile.stones<=0: return "No seal stones left."
			for e in enemies:
				if (target<0 or target==e.id) and e.hp>0 and e.hp<=seal_limit(e.id): return ""
			return "Weaken a target first." if target<0 else "Reduce this target to %d HP."%seal_limit(target)
		"attack","guard","flee","timeout": pass
		_: return "Unknown command."
	return ""

func allowed(action: String) -> bool:
	return unavailable(action).is_empty()

func pet_error(id: String, action: String) -> String:
	if id not in profile.roster: return "Companion unavailable."
	if action not in ["attack","guard","skill","magic"]: return "Choose an action for your pet."
	if action in ["skill","magic"] and pet_mana.get(id,0)<_basic_cost(): return "Your pet needs 3 MP."
	return ""

func note(actor: String, target: String, text: String, amount := "", effect := "") -> void:
	var vitals: Dictionary = {"hero":profile.hp}
	for e in enemies: vitals[e.key] = e.hp
	for i in party.size(): vitals["ally%d"%i] = party[i].hp
	events.append({"actor":actor,"target":target,"text":text,"amount":amount,"effect":effect,
		"pet":profile.pet,"pet_hp":pet_health.get(profile.pet,0),"pet_mp":pet_mana.get(profile.pet,0),
		"hp":profile.hp,"mp":profile.mp,"max_hp":profile.max_hp(),"max_mp":profile.max_mp(),"vitals":vitals})

func hurt(actor: String, id: int, power: int, verb: String, spare := false, effect := "") -> void:
	var foe := enemies[id]
	var before: int = foe.hp
	foe.hp = maxi(1 if spare else 0,before-power)
	var dealt: int = before-foe.hp
	note(actor,foe.key,"%s hit %s for %d." % [verb,name_of(id),dealt],"−%d"%dealt,effect)

func basic_power(owner: Data) -> int:
	var base := 4 + int(owner.stats()[0]/3.0) + owner.level
	for passive in ["axe_skill","blade_skill","sword_skill","whip_skill","abacus","magic_wand","fist","beastmaster_fist","trader_fist"]:
		if owner.knows(passive) and owner.equipment_error(passive) == "":
			return roundi(base * 1.2)
	return base

func _dodged(actor: String, target: int) -> bool:
	var e := enemies[target]
	var chance := mini(15,maxi(0,e.level-9)) - status(actor,"accuracy") - status(e.key,"exposed") + status(actor,"blinded")
	if chance <= 0 or status(e.key,"stun") or rng.randi_range(1,100)>chance: return false
	note(actor,e.key,name_of(target)+" dodged.","Miss","miss")
	return true

func _traveler_hit(owner: Data, actor: String, target: int, power: int, verb: String, spare := false, effect := "", accurate := false, pierce := false) -> bool:
	var role := "arms" if effect == "" else "magic"
	var e := enemies[target]
	if effect == "" and not accurate and not status(actor,"sure_hit") and _dodged(actor,target): return false
	var bonus := status(actor,"spell_power") if effect != "" else status(actor,"attack") + status(actor,"morale")
	bonus += status(e.key,"sundered") - status(actor,"weakened")
	if status(actor,"crit_hit"): bonus += 100
	power = roundi(power*(1.0 + bonus*.01))
	if not pierce: power = maxi(1,power - maxi(0,floori((e.level-9)/6.0)))
	var boost := support_bonus(owner,role,target)
	if boost > 0:
		verb += " (+%d %s)" % [boost,Data.PETS[owner.pet_for_role(role)].element]
	hurt(actor,target,power+boost,verb,spare,effect)
	return true

func resolve(action: String, pet_action := "", target := 0, pet_target := 0) -> bool:
	# Validate both orders before charging items or mana. A timeout throws out both.
	if action == "skill" and profile.job == "Soldier": action = "cast:impact"
	var aimed := target_mode(action) != "auto"
	if not unavailable(action,target if aimed else -1).is_empty(): return false
	if aimed and target == -1: return false
	var companion := following(action)
	if action!="timeout" and companion!="":
		if pet_error(companion,pet_action)!="": return false
		if pet_action!="guard" and not living(pet_target): return false
	events.clear()
	var stats := profile.stats()
	var protection := 0
	var intercept := 0
	if action.begins_with("cast:"):
		var row := Data.Skills.get_skill(action.substr(5))
		if not profile.testing_skills():
			profile.mp -= row.mp
			profile.hp -= row.hp
			profile.gion_coins -= coin_cost(row,target)
		moves_used.append(row.id)
		Techniques.cast(self,row,target)
		for event in events:
			event.skill_id = row.id
			event.element = row.element
		if not outcome.is_empty(): return true
	if action.begins_with("call:"):
		if not profile.set_pet_role(companion,"combat",false): return false
		statuses.erase("pet")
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
			_prepare_pet(e.species)
			profile.stones-=1
			profile.sealed_count+=1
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
		"attack": _traveler_hit(profile,"hero",target,basic_power(profile),profile.hero_name)
		"magic":
			profile.mp -= _basic_cost()
			_traveler_hit(profile,"hero",target,7 + int(stats[2]/3.0) + profile.level,borrowed_spell(),false,"magic")
		"skill":
			profile.mp -= _basic_cost()
			match profile.job:
				"Diviner":
					var base := 12 + int(stats[2]/4.0) + profile.level
					_traveler_hit(profile,"hero",target,roundi(base*Data.Profession.spell_multiplier(profile,"Fire")),"Fire Bolt",false,"fire")
				"Journeyman":
					protection = 4
					_traveler_hit(profile,"hero",target,7 + int(stats[1]/4.0) + profile.level,"Feint",true)
	if action in ["skill","magic"] and not events.is_empty():
		events[-1].basic_fx="ember" if events[-1].effect=="fire" else "nova" if action=="magic" else "slash"
		if events[-1].effect=="fire": events[-1].element="Fire"
	# The pet still earns credit if the traveler's order dealt the final hit.
	if action != "timeout":
		if companion != "" and companion not in participants: participants.append(companion)
		for role in profile.pet_roles:
			var helper := active_support(profile,role)
			if helper != "" and helper not in participants: participants.append(helper)
	if action!="timeout" and companion!="" and live_count()>0:
		if pet_action=="guard":
			intercept = pet_sheets[companion].guard
			note("pet","pet","%s defended."%Data.PETS[companion].name,"Defend","guard")
		else:
			if not living(pet_target): pet_target = first_alive()
			if pet_action in ["skill","magic"]:
				pet_mana[companion] -= _basic_cost()
				if pet_action=="skill": protection+=1
			_pet_attack(profile,"pet",pet_target,pet_action)
	if action!="timeout": _party_attacks()
	if live_count()>0: _counter(protection,intercept)
	if outcome == "" and live_count()>0: _tick_effects()
	if outcome == "" and live_count() == 0: _reward()
	elif outcome == "": round_no += 1
	return true

func _pet_attack(owner: Data, actor: String, target: int, action: String) -> void:
	var sheet: Dictionary = pet_sheets[owner.pet] if owner == profile else owner.pet_stats(owner.pet)
	var power: int = sheet[action]
	if action != "magic" and _dodged(actor,target):
		if action=="skill": _pet_fx(owner.pet,false)
		return
	power = roundi(power*(1.0 + .01*(status(actor,"attack")+status(enemies[target].key,"sundered"))))
	var verb: String = Data.PETS[owner.pet].name
	if action != "attack":
		verb = sheet.moves[int(action == "magic")]
	if action == "magic" and Data.PETS[enemies[target].species].element == sheet.strong_against:
		power = roundi(power * (1.0 + Data.PetStats.ELEMENT_BONUS / 100.0))
		verb += " (effective)"
	if rng.randi_range(1,100) <= sheet.crit:
		power = roundi(power * 1.5)
		verb += " (critical)"
	hurt(actor,target,power,verb,false,"magic" if action=="magic" else "")
	if action in ["skill","magic"]: _pet_fx(owner.pet,action=="magic")

func _pet_fx(id: String, spell: bool) -> void:
	events[-1].pet_move=id
	events[-1].pet_magic=spell
	events[-1].element=Data.PETS[id].element

func _party_attacks() -> void:
	for i in party.size():
		var member := party[i]
		if member.hp<=0 or live_count()==0: continue
		var key := "ally%d"%i
		if status(key,"spell_power"):
			# Party members have no command phase. Channel the enchanted
			# attack as a spell while Force of Nature is active.
			_traveler_hit(member,key,first_alive(true),basic_power(member),member.hero_name+" · Force of Nature",false,"magic")
		else:
			_traveler_hit(member,key,first_alive(true),basic_power(member),member.hero_name)
		if member.pet!="" and live_count()>0:
			_pet_attack(member,"buddy%d"%i,first_alive(true),"attack")

func _tick_effects() -> void:
	for e in enemies:
		if not living(e.id): continue
		if status(e.key,"doom") and statuses[e.key].doom.turns == 1:
			hurt("hero",e.id,e.hp,"Death Toll",false,"magic")
		elif status(e.key,"poison"):
			hurt("hero",e.id,ceili(e.maximum*status(e.key,"poison")*.01),"Poison",false,"magic")
	for seat in range(party.size()+1):
		var key := Techniques.friend_key(seat)
		var member := profile if seat == 0 else party[seat-1]
		if member.hp > 0 and member.hp < member.max_hp() and status(key,"regen"):
			Techniques.heal(self,seat,ceili(member.max_hp()*status(key,"regen")*.01),"Regeneration",key)
	for key in statuses:
		var active: Dictionary = statuses[key]
		for effect in active.keys():
			if active[effect].turns > 0:
				active[effect].turns -= 1
				if active[effect].turns == 0: active.erase(effect)

func _avoided(e: Dictionary, owner: Data, key: String, protecting: bool) -> bool:
	var unsteady := status(key,"off_balance") > 0
	var dodge := status(key,"evasion") + status(e.key,"blinded")
	if unsteady: dodge -= 25
	if status(key,"counter"):
		hurt(key,e.id,basic_power(owner),"Counter")
		if e.hp <= 0: return true
	if dodge > 0 and rng.randi_range(1,100) <= dodge:
		note(e.key,key,owner.hero_name + " evaded the attack.","Miss","miss")
		return true
	if status(key,"mirage"):
		statuses[key].erase("mirage")
		note(e.key,key,"Mirage absorbed the hit.","Mirage","guard")
		return true
	if not unsteady and owner.knows("block") and owner.equipment_error("block") == "":
		if rng.randi_range(1,100) <= (80 if protecting else 25):
			note(e.key,key,owner.hero_name + " blocked with a shield.","Block","guard")
			if protecting or owner.knows("shield_strike"):
				hurt(key,e.id,ceili(basic_power(owner)*.7),"Shield Strike")
			return true
	return false

func _counter(protection: int, intercept: int) -> void:
	for e in enemies:
		if e.hp<=0: continue
		if status(e.key,"stun") or status(e.key,"bribed"):
			note(e.key,e.key,name_of(e.id)+" skipped a turn.","Stunned" if status(e.key,"stun") else "Bribed","miss")
			continue
		if status(e.key,"treachery") and live_count() > 1:
			for other in enemies:
				if other.id != e.id and other.hp > 0:
					hurt(e.key,other.id,e.level+Data.PETS[e.species].power,"Treachery")
					break
			continue
		var recipients := []
		if not status("hero","hidden"): recipients.append(-1)
		for i in party.size():
			if party[i].hp>0: recipients.append(i)
		if recipients.is_empty():
			note(e.key,e.key,name_of(e.id)+" could not find a target.","Hidden","miss")
			continue
		var index: int = recipients[(round_no+e.id-1)%recipients.size()]
		var protecting := status(Techniques.friend_key(index+1),"protected") > 0
		if protecting: index = -1
		var recipient := profile if index<0 else party[index]
		var key := Techniques.friend_key(index+1)
		if _avoided(e,recipient,key,protecting): continue
		# Packs share the attack budget, keeping early solo fights survivable.
		var pressure := maxf(1.0,enemies.size()/float(1+party.size()))
		var level_power := .45*maxi(0,mini(e.level,recipient.level+5)-9)
		var base := ceili((Data.PETS[e.species].power+round_no%3+level_power)/pressure)
		var spell := wild_casts(e.id)
		var role := "soul" if spell else "armor"
		var mitigation := status(key,"magic_defense" if spell else "defense")
		base = roundi(base*(1.0-.01*mitigation)*(1.0-.01*status(e.key,"weakened")))
		var unblocked := maxi(1,base-(protection if index<0 else 0))
		var reduced := mini(unblocked-1,support_bonus(recipient,role,e.id))
		var damage := unblocked - reduced
		var cover := ""
		if reduced > 0: cover = " %s blocked %d." % [role.capitalize(),reduced]
		if index < 0 and intercept > 0:
			# Only transfer damage that would actually land. A tired pet can
			# always hold its attack for a capture, even at its last HP.
			var taken := mini(intercept, mini(damage-1, pet_health[profile.pet]-1))
			if taken > 0:
				var evade := status("pet","evasion")
				if evade == 0 or rng.randi_range(1,100)>evade: pet_health[profile.pet] -= taken
				else: cover += " Pet evaded the redirected hit."
				damage -= taken
				cover += " %s guarded %d." % [Data.PETS[profile.pet].name,taken]
		recipient.hp = maxi(0,recipient.hp-damage)
		var attack := name_of(e.id)
		if spell: attack += "'s " + Data.PETS[e.species].moves[1]
		if spell and e.level >= 10 and (round_no+e.id)%4 == 0:
			if status(key,"ward"): cover += " Guardianship prevented a curse."
			else:
				grant(key,"weakened",3,20)
				cover += " Weakened for two turns."
		note(e.key,key,"%s hit %s for %d."%[attack,recipient.hero_name,damage] + cover,"−%d"%damage,"magic" if spell else "")
		if spell: _pet_fx(e.species,true)
		if status(key,"thorns"): hurt(key,e.id,recipient.level+damage,"Flame Shield",false,"fire")
		if profile.hp<=0:
			outcome="Defeated"
			note("hero","hero","The Keeper will help you recover.")
			return

func _reward() -> void:
	if not outcome.is_empty(): return
	outcome = "Victory" if captures.is_empty() else "Sealed"
	var before_coins := profile.gion_coins
	var before_growth := profile.random_growth.duplicate()
	var before_points := profile.unspent_points()
	var counts := Data.Quests.battle_counts(profile)
	var coins := 0
	for e in enemies:
		if e.fled: continue
		if not e.sealed and e.species not in profile.dolls:
			profile.dolls.append(e.species)
			discoveries.append(Data.PETS[e.species].name)
			note("hero","hero",Data.PETS[e.species].name+" doll added to your album.")
		xp_awarded += 12 if e.level < 10 else e.level*6
		coins += e.level*12
	if xp_awarded == 0:
		note("hero","hero","The pack fled. No rewards.")
		return
	for title in Data.Profession.complete_trials(profile,moves_used):
		quest_updates.append("Learned "+title)
		note("hero","hero","Class quest complete · Learned " + title)
	var team: Array = [profile]+party
	if team.any(func(p): return p.knows("fortuna")): coins = roundi(coins*1.5)
	profile.gion_coins += coins
	var previous_xp := profile.xp
	profile.reward(xp_awarded)
	# At the level cap the traveler can absorb less XP than a training pet.
	player_xp = profile.xp - previous_xp
	for lv in range(start_level,profile.level): player_xp += lv*24
	free_awarded = profile.unspent_points() - before_points
	for i in Data.ATTRIBUTES.size():
		var increase: int = profile.random_growth[i] - before_growth[i]
		if increase: growth_awarded[Data.ATTRIBUTES[i]] = increase
	drops = Data.Loot.award(profile,enemies,rng)
	if not drops.is_empty() and (profile.stats()[4]>=8 or (team.any(func(p): return p.knows("looting")) and rng.randf()<.5)):
		drops.append(Data.Loot.grant(profile,"herb"))
		note("hero","hero","Found a field herb in the clover.")
	coins_awarded = profile.gion_coins - before_coins
	quest_updates.append_array(Data.Quests.cleared(profile,enemies,counts,participants))
	note("hero","hero","Gained %d XP and %d coins."%[player_xp,coins_awarded] + (" Level %d reached!"%profile.level if profile.level>start_level else ""))
	for required in profile.class_options().values():
		if start_level < required and profile.level >= required:
			quest_updates.append("Class advancement available  ·  Ctrl+X")
			note("hero","hero","Class advancement ready · Press Ctrl+X in the field.")
			break
	for id in participants:
		var old: Dictionary = profile.pet_progress[id].duplicate()
		var leveled := profile.reward_pet(id,xp_awarded)
		var trained: Dictionary = profile.pet_progress[id]
		var line: String = Data.PETS[id].name
		var trained_xp: int = trained.xp - old.xp
		for rank in range(old.level,trained.level): trained_xp += Data.PetStats.threshold(rank)
		if trained_xp > 0: line += "  +%d XP" % trained_xp
		if leveled: line += "  Lv. %d" % trained.level
		if trained.bond > old.bond: line += "  +%d Bond" % (trained.bond - old.bond)
		if trained != old:
			pet_rewards.append(line)
			note("hero","hero",line)
