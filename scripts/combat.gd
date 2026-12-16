extends RefCounted
## Commands are staged in the arena. Only resolve() changes combat state.
## Each impact carries its own vitals so the view never shows future damage.
const Data = preload("res://scripts/profile.gd")
const Techniques = preload("res://scripts/battle_techniques.gd")
const Rewards = preload("res://scripts/foe_rewards.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const Progression = preload("res://scripts/foe_progression.gd")
const F = preload("res://scripts/foe_formulas.gd")
const EnemyCombat = preload("res://scripts/enemy_combat.gd")
const EnemyStats = preload("res://scripts/enemy_stats.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const SKILL_COST := 3
const PET_MP := Data.PetStats.BASE_MP
var profile: Data
var enemies: Array[Dictionary] = []
var party: Array[Data] = []
var pet_mana := {}
var pet_health := {}
var pet_sheets := {}
var participants: Array[String] = []
var trained_pets := {}
var pet_rewards: Array[String] = []
var pet_xp := {}
var pet_updates: Array[String] = []
var captured_ids: Array[String] = []
var round_no := 1
var outcome := ""
var bull_trial := false
var events: Array[Dictionary] = []
var rng: RandomNumberGenerator
var xp_awarded := 0
var pending_mastery := {}
var mastery_xp := {}
var mastery_levels := {}
var coins_awarded := 0
var start_level: int
var player_xp := 0
var level_gains: Array[Dictionary] = []
var growth_awarded := {}
var free_awarded := 0
var drops: Array[Dictionary] = []
var discoveries: Array[String] = []
var quest_updates: Array[String] = []
var last_roll := 0
var observed: bool:
	get: return status("hero","observed") > 0
var statuses := {}
var moves_used: Array[String] = []
var species: String:
	get: return enemies[0].species
var enemy_max: int:
	get: return enemies[0].maximum
var enemy_hp: int:
	get: return enemies[0].hp
	set(value): enemies[0].hp = value

func _init(traveler: Data, opponent: String, count := 1, allies: Array = [], extra_levels := 0, rolls: RandomNumberGenerator = null):
	rng = rolls if rolls != null else RandomNumberGenerator.new()
	profile = traveler
	profile.expire_buffs()
	start_level = traveler.level
	for other in allies.slice(0,2):
		party.append(other)
	for id in traveler.roster: _prepare_pet(id)
	# A zero count requests a wild pack. Gion has 21 equally likely
	# templates (seven species at levels 1 to 3) and one or two enemies.
	var dungeon := traveler.area == "dungeon"
	var gion := opponent in Data.PetStats.GION
	bull_trial = traveler.area=="gion" and opponent=="light_bull" and traveler.stories.get("bull")==1 and extra_levels==0
	if bull_trial: count=1
	var random_pack := count == 0
	var wild_gion := random_pack and gion
	if random_pack:
		count = rng.randi_range(1,2) if gion else rng.randi_range(1+party.size(),4+2*party.size())
	var pool := Data.PetStats.GION if gion else Data.PetStats.LEGACY
	if dungeon:
		count = 1
		pool = Data.Areas.DUNGEON_PETS.keys()
		if opponent not in pool: opponent = pool[rng.randi_range(0,pool.size()-1)]
	var ceiling := EnemyStats.MAX_WILD_LEVEL if random_pack else EnemyStats.MAX_ENCOUNTER_LEVEL
	var base := mini(ceiling,start_level)
	for i in clampi(count,1,8):
		var id := opponent
		if i > 0 and (wild_gion or rng.randf() < .42):
			id = pool[rng.randi_range(0,pool.size()-1)]
		# Vale revisits Gion through the whole campaign. Slide the original
		# three-level range up with the traveler, then apply Dark Ritual.
		var level := maxi(0,base-3) + rng.randi_range(1,3) if wild_gion else base
		if dungeon: level = 1
		if bull_trial: level=4
		var enemy := EnemyStats.sheet(id,clampi(level + (0 if dungeon else extra_levels),1,EnemyStats.MAX_ENCOUNTER_LEVEL))
		# Sprite variation must never change HP or any other combat rating.
		enemy.merge({"id":i,"key":"foe%d"%i,"species":id,"hp":enemy.maximum,
			"scale":1.0 if i == 0 else rng.randf_range(.83,1.12),
			"sealed":false,"fled":false,"boss":false})
		enemies.append(enemy)
	Mastery.collect(self)

func _prepare_pet(id: String) -> void:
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
	if profile.area == "dungeon": title = Data.Areas.DUNGEON_PETS[enemies[id].species][0]
	return title if enemies.size()==1 else "%s %d" % [title,id+1]

func seal_limit(id := 0) -> int:
	if status(enemies[id].key,"tamed"): return enemies[id].maximum
	return floori(enemies[id].maximum * (0.6 if profile.knows("ensnare") else 0.5))

func capture_chance(id: int) -> float:
	var e := enemies[id]
	return F.capture(profile,e,status(e.key,"snared") > 0,status(e.key,"tamed") > 0)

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

# Keep "seal" as the original Capsule 1 order for old shortcuts.
const CAPSULE_ORDERS := {"seal":"stone", "capsule_2":"capsule_2", "capsule_3":"capsule_3"}

func capsule_error(action: String, target: int) -> String:
	var item: String = CAPSULE_ORDERS[action]
	var limit: int = Data.CAPSULES[item]
	if not profile.can_capture(): return "Hatch your Beast Egg first."
	if profile.bag_count(item) <= 0: return "No %s left." % profile.item_name(item)
	var reason := "Choose a wild pet."
	for e in enemies:
		if e.hp <= 0 or (target != -1 and e.id != target): continue
		if e.boss: reason = "Bosses cannot be captured."
		elif e.level > limit:
			reason = "%s works up to Lv. %d." % [profile.item_name(item),limit]
		elif e.hp > seal_limit(e.id):
			reason = "Weaken a pet first." if target == -1 else "Reduce this target to %d HP." % seal_limit(target)
		else: return ""
	return reason

func action_name(action: String) -> String:
	match action:
		"skill": return Data.SKILL.get(profile.job,"Untrained")
		"magic": return borrowed_spell()
		"seal","capsule_2","capsule_3": return profile.item_name(CAPSULE_ORDERS[action])
	if action.begins_with("cast:"): return Data.Skills.get_skill(action.substr(5)).get("name","")
	return action.capitalize()

func target_mode(action: String) -> String:
	if action in CAPSULE_ORDERS or action in ["attack","skill","magic"]: return "enemy"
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
			if member.pet != "": targets[-2-i] = "%s · %s" % [member.hero_name,member.pet_name(member.pet)]
		else:
			targets[-2-i] = "%s · %d/%d HP" % [member.hero_name,member.hp,member.max_hp()]
	return targets

func coin_cost(row: Dictionary, target: int) -> int:
	if profile.testing_skills(): return 0
	return row.coins if row.coins >= 0 else -row.coins * enemies[target].level

func solo_dodge() -> bool:
	return profile.pet == "" and party.is_empty()

func battle_mana(row: Dictionary) -> int:
	if row.get("effect","") in ["play_dead","hide","invisibility"] and solo_dodge():
		return 0
	return Data.Skills.mana(profile,row)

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
		var mana := battle_mana(row)
		if profile.mp < mana: return "Need %d MP. You have %d." % [mana,profile.mp]
		var health := Data.Skills.health(profile,row)
		if profile.hp <= health: return "Need more than %d HP." % health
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
	if role == "soul" and soul_rounds_left() == 0: return ""
	return owner.active_pet(role)

func physical_element(owner: Data, effect := "") -> String:
	return Physical.element(owner,effect)

func support_bonus(owner: Data, role: String, foe: int) -> int:
	var id := active_support(owner,role)
	if id.is_empty(): return 0
	var amount := owner.pet_effect(id,role)
	# Arms already sets the attack's FOE multiplier. Its flat bonus does
	# not get an additional bonus from the legacy pet spell chart.
	if role == "arms": return amount
	var element := owner.pet_element(role)
	var opposing: String = Data.PETS[enemies[foe].species].element
	if role == "magic":
		if owner.pet_stats(id).strong_against == opposing:
			amount = roundi(amount * (1.0 + Data.PetStats.ELEMENT_BONUS / 100.0))
	elif element == opposing:
		amount = roundi(amount * 1.5)
	return amount

func wild_casts(id: int) -> bool:
	# Only species with magic in their template can cast the local moves.
	return enemies[id].magic_enabled and (round_no + id) % 2 == 0 and not status(enemies[id].key,"silenced")

func borrowed_spell() -> String:
	var id := active_support(profile,"magic")
	return Data.PETS[profile.pet_species(id)].moves[1] if id != "" and profile.job != "Diviner" else ""

func unavailable(action: String, target := -1) -> String:
	if outcome!="": return "The battle has ended."
	if action == "skill" and profile.job == "": return "Visit the class trainer in Gion."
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
		"seal","capsule_2","capsule_3": return capsule_error(action,target)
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

func mark_melee(attack: String, defense: String) -> void:
	# Snapshot the effective pair for playback. The attack may have used
	# another party member's gear, or a pet that has since changed roles.
	var event := events[-1]
	event.element = attack
	event.defense_element = defense
	event.element_multiplier = F.element(attack,defense)
	if attack != "" and defense != "" and event.effect != "miss":
		event.text += "  ·  %s vs %s ×%.1f" % [attack,defense,event.element_multiplier]

func basic_power(owner: Data) -> int:
	# Apprentices need small, predictable hits for their first captures.
	if owner.level >= 10: return 5 + Physical.rating(owner)
	var strength: int = owner.stats()[0]
	return 4 + int(strength / 3.0) + owner.level + Physical.weapon_bonus(owner)

func _dodged(actor: String, target: int) -> bool:
	var e := enemies[target]
	if status(e.key,"mirage"):
		note(actor,e.key,name_of(target)+" evaded the attack.","Mirage","miss")
		return true
	if e.level >= 10 or status(actor,"accuracy") or status(e.key,"exposed") or status(actor,"blinded"):
		var owner := profile
		if actor.begins_with("ally"): owner = party[int(actor.trim_prefix("ally"))]
		if actor.begins_with("buddy"): owner = party[int(actor.trim_prefix("buddy"))]
		var hit := float(Physical.hit_rating(owner))
		if actor == "pet" or actor.begins_with("buddy"):
			var attrs: Array = owner.pet_stats(owner.pet).attributes
			hit = 4.0 * (attrs[1] + attrs[4])
		hit = Physical.accuracy(self,actor,hit)
		if F.chance(rng,F.physical_hit(hit,Physical.evasion(self,target))): return false
	else:
		return false
	note(actor,e.key,name_of(target)+" dodged.","Miss","miss")
	return true

func _traveler_hit(owner: Data, actor: String, target: int, power: int, verb: String, spare := false, effect := "") -> bool:
	var role := "arms" if effect == "" else "magic"
	var e := enemies[target]
	var attack := physical_element(owner) if effect == "" else ""
	if effect == "" and not status(actor,"sure_hit") and _dodged(actor,target):
		mark_melee(attack,F.enemy_element(e))
		return false
	if effect == "" and owner.level >= 10 and not spare:
		power = Physical.damage(self,owner,target,power,actor)
	else:
		# Local Feint, Fire Bolt, borrowed spells and apprentice attacks.
		if effect == "":
			power = int(power * F.element(attack,F.enemy_element(e)))
			power = Physical.outgoing(self,actor,power)
			power = int(power * F.factor(self,e.key,"sundered"))
		else:
			power = F.spell_attack(self,actor,power)
		if not status(actor,"counter"): power = maxi(1,power - maxi(0,floori((e.level-9)/6.0)))
		if effect != "": power = F.spell_defense(self,e.key,power)
	var boost := support_bonus(owner,role,target)
	if boost > 0:
		verb += " (+%d %s)" % [boost,role.capitalize()]
	if actor == "hero" and effect == "" and not spare: Mastery.attack(self,power+boost)
	hurt(actor,target,power+boost,verb,spare,effect)
	if effect == "": mark_melee(attack,F.enemy_element(e))
	return true

func resolve(action: String, pet_action := "", target := 0, pet_target := 0) -> bool:
	# A player can leave the action menu open past a doll's deadline.
	profile.expire_buffs()
	for member in party: member.expire_buffs()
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
	if action != "timeout" and statuses.get("hero",{}).get("hidden",{}).get("break_on_action",false):
		statuses.hero.erase("hidden")
	var stats := profile.stats()
	var protection := 0
	var intercept := 0
	if action.begins_with("cast:"):
		var row := Data.Skills.get_skill(action.substr(5))
		if not profile.testing_skills():
			profile.mp -= battle_mana(row)
			profile.hp -= Data.Skills.health(profile,row)
			# Cash pays on hit. Area coin strikes pay once before rolling.
			if row.effect != "cash": profile.gion_coins -= coin_cost(row,target)
		moves_used.append(row.id)
		Techniques.cast(self,row,target)
		for event in events:
			event.skill_id = row.id
			if not event.has("element"): event.element = row.element
		if not outcome.is_empty(): return true
	if action.begins_with("call:"):
		if not profile.set_pet_role(companion,"combat",false): return false
		statuses.erase("pet")
		note("hero","hero","Called %s."%profile.pet_name(companion),"Switch","swap")
	match action:
		"timeout": note("hero","hero","Time is up. Both orders were cancelled.","Time up","timeout")
		"flee":
			last_roll = rng.randi_range(1,100)
			if last_roll<=escape_chance():
				outcome = "Escaped"
				note("hero","hero","You escaped safely.","Escaped")
				return true
			note("hero","hero","Could not escape this round.","Run failed","miss")
		"seal","capsule_2","capsule_3":
			var e := enemies[target]
			var success := F.chance(rng,capture_chance(target))
			if success and not profile.recruit(e.species): return false
			Mastery.capture(self,e.level,success)
			if success:
				profile._take_stack(CAPSULE_ORDERS[action])
				var captured: String = profile.roster.back()
				_prepare_pet(captured)
				captured_ids.append(captured)
				profile.sealed_count += 1
				e.sealed = true
				e.hp = 0
				note("hero",e.key,"Captured %s."%name_of(target),"Sealed","seal")
			else:
				note("hero",e.key,name_of(target) + " broke free.","Resisted","miss")
		"herb":
			var heal := profile.use_herb()
			note("hero","hero","Field herb restored %d HP."%heal,"+%d"%heal)
		"guard":
			# Battle.cs:5082 uses a one-round, 50% physical reduction.
			grant("hero","defend",1)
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
		elif action=="magic": events[-1].element=profile.pet_element("magic")
	# The pet still earns credit if the traveler's order dealt the final hit.
	if action != "timeout":
		if companion != "" and companion not in participants: participants.append(companion)
		for role in profile.pet_roles:
			var helper := active_support(profile,role)
			if helper != "" and helper not in participants: participants.append(helper)
	if action!="timeout" and companion!="" and live_count()>0:
		if pet_action=="guard":
			intercept = pet_sheets[companion].guard
			note("pet","pet","%s defended."%profile.pet_name(companion),"Defend","guard")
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
		if action=="skill": _pet_fx(owner.pet_species(owner.pet),false)
		return
	if action != "magic":
		power = int(power * F.factor(self,actor,"attack"))
		power = int(power * F.factor(self,enemies[target].key,"sundered"))
	var verb := owner.pet_name(owner.pet)
	if action != "attack":
		verb = sheet.moves[int(action == "magic")]
	if action == "magic" and Data.PETS[enemies[target].species].element == sheet.strong_against:
		power = roundi(power * (1.0 + Data.PetStats.ELEMENT_BONUS / 100.0))
		verb += " (effective)"
	if rng.randi_range(1,100) <= sheet.crit:
		power = roundi(power * 1.5)
		verb += " (critical)"
	if actor == "pet" and action != "magic": Mastery.pet_hit(self,power)
	hurt(actor,target,power,verb,false,"magic" if action=="magic" else "")
	if action in ["skill","magic"]: _pet_fx(owner.pet_species(owner.pet),action=="magic")

func _pet_fx(model: String, spell: bool) -> void:
	events[-1].pet_move=model
	events[-1].pet_magic=spell
	events[-1].element=Data.PETS[model].element

func _party_attacks() -> void:
	for i in party.size():
		var member := party[i]
		if member.hp<=0 or live_count()==0: continue
		var key := "ally%d"%i
		if status(key,"spell_power"):
			# Party members have no command phase. Channel the enchanted
			# attack as a spell while Force of Nature is active.
			_traveler_hit(member,key,first_alive(true),basic_power(member),member.hero_name+" · Force of Nature",false,"magic")
			events[-1].element = Data.Skills.get_skill("force_of_nature").element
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
			hurt("hero",e.id,status(e.key,"poison"),"Poison",false,"magic")
	for seat in range(party.size()+1):
		var key := Techniques.friend_key(seat)
		var member := profile if seat == 0 else party[seat-1]
		if member.hp <= 0 or member.hp >= member.max_hp(): continue
		var regen := status(key,"regen") + ceili(member.max_hp()*status(key,"regen_percent")*.01)
		if regen > 0: Techniques.heal(self,seat,regen,"Regeneration",key)
	for key in statuses:
		var active: Dictionary = statuses[key]
		for effect in active.keys():
			if active[effect].turns > 0:
				active[effect].turns -= 1
				var state: Dictionary = active[effect]
				if state.turns == 0:
					active.erase(effect)
				elif effect == "stun" and state.has("break_chance"):
					if state.original_turns - state.turns >= state.break_after and F.chance(rng,state.break_chance):
						active.erase(effect)

func _evaded(e: Dictionary, owner: Data, key: String) -> bool:
	if status(e.key,"sure_hit"): return false
	if status(key,"mirage"):
		if key == "hero": Mastery.dodge(self,e.level)
		note(e.key,key,"Mirage absorbed the hit.","Mirage","guard")
		return true
	var evade := EnemyCombat.evasion(self,owner,key)
	var hit := Physical.accuracy(self,e.key,e.hit)
	if not F.chance(rng,F.physical_hit(hit,evade)):
		if key == "hero": Mastery.dodge(self,e.level)
		note(e.key,key,owner.hero_name + " evaded the attack.","Miss","miss")
		return true
	return false

func _blocked(e: Dictionary, owner: Data, key: String, protecting: bool) -> bool:
	if not owner.knows("block") or owner.equipment_error("block") != "":
		return false
	var shield := owner.skill_rank("block")
	if not protecting and (status(key,"off_balance") or e.level - shield > 40): return false
	var block := minf(0.9,shield / float(shield + e.level))
	if protecting: block = minf(0.6,0.5 + 0.003 * shield)
	if not F.chance(rng,block): return false
	note(e.key,key,owner.hero_name + " blocked with a shield.","Block","guard")
	var countered := not protecting and shield >= 30
	if key == "hero": Mastery.block(self,e.level,protecting,countered)
	if countered:
		# Battle.cs Shield Strike uses the equipped shield level and shield mastery.
		var item := Data.gear_item(owner.equipment.get("offhand",""),owner.job)
		hurt(key,e.id,8 * (20 + 2 * int(item.get("equip_level",0)) + 3 * shield),"Shield Strike")
	return true

func _counter(protection: int, intercept: int) -> void:
	for e in enemies:
		if e.hp<=0: continue
		if status(e.key,"stun") or status(e.key,"bribed"):
			note(e.key,e.key,name_of(e.id)+" skipped a turn.","Stunned" if status(e.key,"stun") else "Bribed","miss")
			continue
		if status(e.key,"scared") and Techniques.Effects.fear_turn(self,e): continue
		if status(e.key,"treachery") and live_count() > 1:
			for other in enemies:
				if other.id != e.id and other.hp > 0:
					hurt(e.key,other.id,EnemyCombat.melee_power(e),"Treachery")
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
		var spell := wild_casts(e.id)
		var recipient := profile if index<0 else party[index]
		var key := Techniques.friend_key(index+1)
		# Battle.cs checks accuracy and computes damage against the original
		# target before a successful Protection sends half to the shield user.
		var base := 0
		if not spell:
			if _evaded(e,recipient,key): continue
			var protecting := index >= 0 and status(key,"protected") > 0 and profile.knows("block") \
				and profile.equipment_error("block") == "" and F.chance(rng,minf(0.4,0.22 + 0.009 * profile.skill_rank("block")))
			if protecting:
				base = maxi(1,int(EnemyCombat.incoming(self,e,recipient,key,false) / 2.0))
				index = -1
				recipient = profile
				key = "hero"
			if _blocked(e,recipient,key,protecting): continue
			if not protecting and status(key,"thorns"):
				hurt(key,e.id,status(key,"thorns"),"Flame Shield",false,"fire")
				events[-1].element = "Fire"
				continue
		var role := "soul" if spell else "armor"
		if base == 0: base = EnemyCombat.incoming(self,e,recipient,key,spell)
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
				var attrs: Array = pet_sheets[profile.pet].attributes
				var evade: float = (attrs[1] + attrs[4]) * F.factor(self,"pet","evasion")
				var hit: float = e.hit
				if not status("pet","evasion") or F.chance(rng,F.physical_hit(hit,evade)):
					pet_health[profile.pet] -= taken
				else: cover += " Pet evaded the redirected hit."
				damage -= taken
				cover += " %s guarded %d." % [profile.pet_name(profile.pet),taken]
		recipient.hp = maxi(0,recipient.hp-damage)
		var attack := name_of(e.id)
		if spell: attack += "'s " + Data.PETS[e.species].moves[1]
		if spell and e.level >= 10 and (round_no+e.id)%4 == 0:
			F.grant_factor(self,key,"weakened",3,1.25)
			cover += " Weakened for two turns."
		note(e.key,key,"%s hit %s for %d."%[attack,recipient.hero_name,damage] + cover,"−%d"%damage,"magic" if spell else "")
		if spell: _pet_fx(e.species,true)
		else: mark_melee(e.element,recipient.pet_element("armor"))
		if profile.hp<=0:
			outcome="Defeated"
			if bull_trial: Data.Stories.bull_result(profile,outcome)
			note("hero","hero","The Keeper will help you recover.")
			return

func _reward() -> void:
	if not outcome.is_empty(): return
	outcome = "Victory" if captured_ids.is_empty() else "Sealed"
	if bull_trial: Data.Stories.bull_result(profile,outcome)
	var before_coins := profile.gion_coins
	var before_growth := profile.random_growth.duplicate()
	var before_points := profile.unspent_points()
	var counts := Data.Quests.battle_counts(profile)
	# Collecting uses the rank that applied to this fight. Pet XP stays
	# on its own progression curve regardless of the player multiplier.
	var payout := Rewards.calculate(self,Progression.character_rate(),Progression.coin_rate())
	xp_awarded = payout.xp
	profile.gion_coins += payout.coins
	var collector: Data = Rewards.collector(self)
	var pet_award := 0
	for e in enemies:
		if e.fled: continue
		if not e.sealed and e.species not in profile.dolls:
			profile.dolls.append(e.species)
			discoveries.append(Data.PETS[e.species].name)
			note("hero","hero",Data.PETS[e.species].name+" doll added to your album.")
		pet_award += 12 if e.level < 10 else e.level*6
	for title in Data.Profession.complete_trials(profile,moves_used):
		quest_updates.append("Learned "+title)
		note("hero","hero","Class quest complete · Learned " + title)
	var previous_xp := profile.xp
	profile.reward(xp_awarded,null,level_gains)
	# At the level cap the traveler can absorb less XP than a training pet.
	player_xp = profile.xp - previous_xp
	for lv in range(start_level,profile.level): player_xp += Progression.character_cost(lv)
	free_awarded = profile.unspent_points() - before_points
	for i in Data.ATTRIBUTES.size():
		var increase: int = profile.random_growth[i] - before_growth[i]
		if increase: growth_awarded[Data.ATTRIBUTES[i]] = increase
	drops = Data.Loot.award(profile,enemies,rng)
	drops.append_array(Data.Loot.regional(profile,enemies,rng))
	var luck: int = profile.stats()[4]
	if not drops.is_empty() and Data.Loot.herb_roll(rng,luck,collector):
		drops.append(Data.Loot.grant(profile,"herb"))
		note("hero","hero","Found a field herb in the clover.")
	coins_awarded = profile.gion_coins - before_coins
	var journal := Data.Quests.cleared(profile,enemies,counts,participants,captured_ids)
	quest_updates.append_array(journal.lines)
	note("hero","hero","Gained %d XP and %d coins."%[player_xp,coins_awarded])
	if profile.apprentice and start_level < 10 and profile.level >= 10:
		quest_updates.append("Class advancement · Meet Orin in Bluebird")
		note("hero","hero","Visit Orin near Bluebird Town Center to choose your class.")
	for required in profile.class_options().values():
		if start_level < required and profile.level >= required:
			quest_updates.append("Class advancement available  ·  Ctrl+X")
			note("hero","hero","Class advancement ready · Press Ctrl+X in the field.")
			break
	_reward_pets(journal.pet_credit,pet_award)
	var before_ranks := {}
	for key in pending_mastery: before_ranks[key] = profile.skill_rank(key)
	mastery_xp = Mastery.award(profile,pending_mastery,Progression.skill_rate())
	for key in mastery_xp:
		var rank := profile.skill_rank(key)
		if rank > before_ranks[key]:
			mastery_levels[key] = rank
			note("hero","hero","%s reached rank %d." % [str(key).capitalize(),rank])

func _reward_pets(quest_credit: Dictionary, amount: int) -> void:
	var recipients := participants.duplicate()
	for id in quest_credit:
		if id not in recipients: recipients.append(id)
	for id in recipients:
		var old: Dictionary = profile.pet_progress[id].duplicate()
		var leveled: bool = id in participants and profile.reward_pet(id,amount)
		var trained: Dictionary = profile.pet_progress[id]
		var sources := PackedStringArray()
		if id in trained_pets and Data.PetStats.add_bond(trained,1,"Training") > 0:
			sources.append("Training")
		if id in quest_credit and Data.PetStats.add_bond(trained,2,quest_credit[id]) > 0:
			sources.append(quest_credit[id])
		var line := profile.pet_name(id)
		var trained_xp: int = trained.xp - old.xp
		for rank in range(old.level,trained.level): trained_xp += Data.PetStats.threshold(rank)
		if trained_xp > 0:
			pet_xp[id] = trained_xp
			line += "  +%d XP" % trained_xp
		var xp_line := line
		if leveled: line += "  Lv. %d → %d" % [old.level,trained.level]
		if trained.bond > old.bond:
			line += "  +%d Bond" % (trained.bond - old.bond)
			if not sources.is_empty(): line += "  ·  " + " · ".join(sources)
			var unlocked := Data.PetStats.unlocks(old.bond,trained.bond)
			if not unlocked.is_empty(): line += "  ·  Unlocked " + unlocked
		if trained_xp > 0 or trained.bond > old.bond:
			note("hero","hero",line)
			if leveled:
				line += "\n" + Data.PetStats.gains(pet_sheets[id],profile.pet_stats(id))
			pet_rewards.append(line)
			if line != xp_line: pet_updates.append(profile.pet_name(id)+line.trim_prefix(xp_line))
