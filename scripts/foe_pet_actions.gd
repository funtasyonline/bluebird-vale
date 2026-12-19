extends RefCounted
## Teaching and command rules for Vale species. Numeric FOE IDs are
## saved per pet. The final digit is the rank within each teaching chain.
const F = preload("res://scripts/foe_formulas.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const PetStats = preload("res://scripts/pet_stats.gd")
const Trainers = preload("res://scripts/foe_pet_trainers.gd")

# mob_data.Pet_Skill_Slots and mob_petskill_map, joined by MobID.
const SLOTS := {"earth_slime":4,"wood_rat":3,"water_spider":3,"fire_beetle":3,
	"light_bull":2,"metal_slug":2,"dark_sheep":3,
	"metal_rat":3,"earth_hedgehog":3,"metal_spider":3,"earth_butterfly":3,"metal_wolf":3,
	"earth_lion":3,"fire_bull":2,"earth_poli":3,"fire_crab":3,"mud_eagle":3,
	"dark_beetle":3,"angel_butterfly":3,"light_mouse":3,"black_bull":2,"night_monkey":3,
	"wisp":3,"evil_vulture":3,"light_beetle":3,"light_sheep":3,"night_eagle":4}
const CHAINS := {
	"earth_slime":[103,105,106,107,122,123],
	"wood_rat":[104,106,109,110,113,116,117],
	"water_spider":[104,106,108,109,110,113],
	"fire_beetle":[104,106,107,110,112,120,121],
	"light_bull":[102,103,105,106,111,112],
	"metal_slug":[103,105,106,107,109,114,115],
	"dark_sheep":[105,106,107,109,112,126,127],
	"metal_rat":[104,106,109,110,113,114,115],
	"earth_hedgehog":[102,103,105,106,108,113],
	"metal_spider":[104,106,108,109,110,113],
	"earth_butterfly":[104,106,107,109,110,122,123],
	"metal_wolf":[102,104,106,108,110,111],
	"earth_lion":[102,103,104,106,108,111],
	"fire_bull":[102,103,105,106,111,112],
	"earth_poli":[106,107,108,109,110,113],
	"fire_crab":[102,103,104,106,108,112],
	"mud_eagle":[102,104,106,108,110,113],
	"dark_beetle":[104,106,107,110,112,126,127],
	"angel_butterfly":[104,106,107,109,110,124,125],
	"light_mouse":[104,106,109,110,113,124,125],
	"black_bull":[102,103,105,106,111,112],
	"night_monkey":[104,106,107,109,111,113],
	"wisp":[104,106,107,108,124,125],
	"evil_vulture":[102,104,106,108,110,113],
	"light_beetle":[104,106,107,110,112,124,125],
	"light_sheep":[105,106,107,109,112,124,125],
	"night_eagle":[104,106,107,110,112,126,127]
}
# PetSkillTeachingNPCs.cs:250–301 and LittleNinjaPeach.cs:481.
# Name, required pet level, owner MP, target, player-facing effect.
const MOVES := {
	1021:["Boost",5,15,"friendly","Boost physical damage for 4 turns."],
	1022:["Super Boost",15,20,"friendly","Boost physical damage for 5 turns."],
	1023:["Berserk",30,25,"friendly","Boost physical damage for 6 turns."],
	1031:["Heal",15,25,"self","Restore at least half this pet's maximum HP, up to full."],
	1032:["Full Heal",35,30,"self","Restore this pet to full HP."],
	1041:["Combo",1,15,"enemy","Strike twice for 85% of basic damage each. A successful opener guarantees the follow-up."],
	1051:["Mischief",1,15,"enemy","Reduce spell damage dealt for 5 turns."],
	1052:["Stupidity",10,20,"enemy","Reduce spell damage dealt for 6 turns."],
	1053:["Fool",30,25,"enemy","Reduce spell damage dealt for 7 turns."],
	1061:["Play Dead",1,15,"self","65% chance to hide until attacking or using another skill."],
	1062:["Hide",25,25,"self","70% chance to hide until using another skill. Basic attacks keep you hidden."],
	1063:["Invisibility",40,40,"self","75% chance to stay hidden for the battle."],
	1071:["Goodwill",30,10,"self","Increase your LUK by 10 plus one third of pet INT for a time."],
	1081:["Frighten",10,10,"enemy","65% chance to frighten the foe for 4–7 turns."],
	1082:["Intimidate",35,15,"enemy","80% chance to frighten the foe for 4–7 turns."],
	1091:["Transfer HP",15,0,"ally","Convert this pet's HP into healing based on Bond. Leave 1 HP and withdraw in battle."],
	1101:["Vampirism",25,20,"enemy","72% hit chance. Recover 80% of damage dealt."],
	1102:["Infest",45,30,"enemy","78% hit chance. Recover 80% of damage and drain HP on later hits."],
	1111:["Cart Pulling",5,0,"self","Start or stop pulling the equipped cart. Requires 25 MP."],
	1121:["Sacrifice",10,0,"auto","At 50 Bond or higher, a Bond% chance to leave battle and revive the owner."],
	1131:["Desperate Strike",15,10,"enemy","Requires 80 Bond. Deal current pet HP on hit, leaving 1 HP and losing 10 Bond."],
	1141:["Enchant Blade",10,10,"friendly","Raise accuracy for 3–6 turns."],
	1142:["Greater Enchant Blade",35,15,"friendly","Raise accuracy further for 3–6 turns."],
	1151:["Shaker",5,15,"enemy","Strike one foe with Metal magic."],
	1152:["Slasher",30,20,"enemy","Strike one foe with stronger Metal magic."],
	1153:["Golden Needle Shoot",75,100,"enemy","Strike a row with powerful Metal magic."],
	1161:["Timber Strike",10,10,"enemy","Strike one foe with Wood magic."],
	1162:["Forest Strike",35,20,"enemy","Strike one foe with stronger Wood magic."],
	1171:["Silence",5,10,"enemy","Prevent spells for 3 turns."],
	1172:["Deadly Silence",30,15,"enemy","Prevent spells for 5 turns."],
	1181:["Dancing Ripple",5,10,"enemy","Reduce physical damage dealt for 3–6 turns."],
	1182:["Dancing Fountain",30,15,"enemy","Further reduce physical damage dealt for 3–6 turns."],
	1191:["Ice Blade",10,15,"enemy","Strike one foe with Water magic."],
	1192:["Ice Slash",35,25,"enemy","Strike one foe with stronger Water magic."],
	1201:["Liquefy",5,10,"enemy","Increase physical damage taken for 3–6 turns."],
	1202:["Molten",30,15,"enemy","Further increase physical damage taken for 3–6 turns."],
	1211:["Fire Missile",10,20,"enemy","Strike a row with Fire magic."],
	1212:["Fireball",35,30,"enemy","Strike a row with stronger Fire magic."],
	1221:["Regeneration",5,15,"friendly","Recover HP each turn for 6–7 turns."],
	1222:["Greater Regeneration",30,25,"friendly","Recover more HP each turn for 6–7 turns."],
	1231:["Avalanche",10,25,"enemy","Strike a row with Earth magic."],
	1232:["Meteor Shower",35,35,"auto","Strike all foes with Earth magic."],
	1261:["Curse",5,10,"enemy","Apply the Hit Decrease effect for 3–6 turns."],
	1262:["Weaken",30,15,"enemy","Apply a stronger Hit Decrease effect for 3–6 turns."],
	1271:["Poison",10,10,"enemy","Poison for 4–6 turns, leaving at least 1 HP."],
	1272:["Lethal Poison",35,20,"enemy","Apply stronger poison for 4–6 turns, leaving at least 1 HP."],
	1301:["La La Dance",75,100,"friendly","Raise physical damage based on pet INT and LUK for 5–7 turns."]
}
const ELEMENT := {114:"Metal",115:"Metal",116:"Wood",117:"Wood",118:"Water",119:"Water",
	120:"Fire",121:"Fire",122:"Earth",123:"Earth",126:"Dark",127:"Dark"}
const FIELD := [1031,1032,1071,1091,1111]

static func slots(species: String) -> int:
	return SLOTS.get(species,0)

static func row(skill: int) -> Dictionary:
	if not MOVES.has(skill): return {}
	var move: Array = MOVES[skill]
	var kind := "skill"
	if skill == 1121: kind = "passive"
	elif skill >= 1141 and skill < 1301: kind = "magic"
	var result := {"id":skill,"name":move[0],"level":move[1],"cost":move[2],"target":move[3],
		"description":move[4],"kind":kind,"field":skill in FIELD,"battle":kind != "passive" and (skill not in FIELD or skill == 1091)}
	if _chain(skill) in ELEMENT: result.element = ELEMENT[_chain(skill)]
	return result

static func _chain(skill: int) -> int:
	return int(skill / 10.0)

# Only for lessons already learned by a converted companion. New lessons
# always use the live species' chains and slot count, including after erasure.
const INHERITED_CHAINS := {
	"water_spider":[103,105,106,107,118,119],
	"wood_rat":[104,105,107,109,111,116,117],
	"fire_beetle":[102,104,106,107,108,110,111,120,121,130]
}

static func valid(record: Dictionary, converting := false) -> bool:
	var species = record.get("species")
	if not species is String or not CHAINS.has(species) or not record.get("level") is int: return false
	var skills = record.get("skills")
	var inherited = record.get("inherited_lessons",false)
	if not skills is Array or not inherited is bool: return false
	var allowed: Array = CHAINS[species]
	if converting or inherited:
		if species not in INHERITED_CHAINS or skills.size() > 4: return false
		# Four slots can only come from the original set. After forgetting
		# a move the ordinary three-slot limit applies to the trainer.
		allowed = INHERITED_CHAINS[species] if converting or skills.size() == 4 else allowed + INHERITED_CHAINS[species]
	elif skills.size() > slots(species): return false
	var seen := []
	for skill in skills:
		if not skill is int or not MOVES.has(skill): return false
		var chain := _chain(skill)
		if chain not in allowed or chain in seen or record.get("level",0) < MOVES[skill][1]: return false
		seen.append(chain)
	return true

static func offered(p, id: String) -> Array[int]:
	var ids: Array[int] = []
	if id not in p.pet_progress: return ids
	var eligible: Array = CHAINS.get(p.pet_progress[id].species,[])
	for skill in MOVES:
		if _chain(skill) in eligible: ids.append(skill)
	return ids

# PetSkillTeachingNPCs.cs:680–801 checks new slots only for first ranks.
# Upgrades replace the previous action in its existing slot.
static func learn_error(p, id: String, skill: int) -> String:
	if skill not in offered(p,id): return "This pet cannot learn that ability."
	var record: Dictionary = p.pet_progress[id]
	var skills: Array = record.skills
	if skill in skills: return "Already learned."
	for known in skills:
		if _chain(known) == _chain(skill) and known > skill: return "Already upgraded."
	if skill % 10 > 1 and skill - 1 not in skills: return "Learn %s first." % MOVES[skill-1][0]
	if record.level < MOVES[skill][1]: return "Requires pet level %d." % MOVES[skill][1]
	if skill % 10 == 1 and skills.size() >= slots(record.species): return "No free learning slots."
	return ""

# Recheck the teacher and pet at confirmation. Upgrades still work with
# no empty slots. The profile owns saving and rollback of these mutations.
static func teach_error(p, id: String, skill: int, teacher: String) -> String:
	if id not in p.pet_progress: return "Select a companion."
	if skill not in Trainers.skills(teacher): return "This trainer cannot teach that skill."
	var reason := learn_error(p,id,skill)
	if not reason.is_empty(): return reason
	if skill != Trainers.next_skill(p.pet_progress[id],teacher): return "Choose the next rank."
	return ""

static func teach(p, id: String, skill: int, teacher: String) -> String:
	var reason := teach_error(p,id,skill,teacher)
	if not reason.is_empty(): return reason
	var skills: Array = p.pet_progress[id].skills
	if skill % 10 == 1: skills.append(skill)
	else: skills[skills.find(skill-1)] = skill
	return ""

# PetSkillTeachingNPCs.cs:889–1028 removes the current rank entirely.
static func erase_error(p, id: String, skill: int, teacher: String) -> String:
	if id not in p.pet_progress: return "Select a companion."
	if skill not in Trainers.skills(teacher): return "This trainer cannot erase that skill."
	if skill != Trainers.current_skill(p.pet_progress[id],teacher): return "This pet hasn't learned that skill."
	return ""

static func erase(p, id: String, skill: int, teacher: String) -> String:
	var reason := erase_error(p,id,skill,teacher)
	if not reason.is_empty(): return reason
	p.pet_progress[id].skills.erase(skill)
	if skill == 1111 and p.cart_pet == id: p.cart_pet = ""
	return ""

static func field_error(p, id: String, skill: int) -> String:
	if id not in p.pet_progress or skill not in FIELD: return "Unavailable in the field."
	var pet: Dictionary = p.pet_progress[id]
	if skill not in pet.skills: return "This pet hasn't learned that ability."
	if skill in [1031,1032] and pet.hp >= pet.max_hp: return "Pet HP is already full."
	if skill == 1091 and p.hp >= p.max_hp(): return "Your HP is already full."
	if skill == 1111:
		if id != p.pet: return "Assign this pet to combat first."
		if p.cart_pet != id and p.pet_cart(id).is_empty(): return "Equip a cart first."
	var required: int = 25 if skill == 1111 else MOVES[skill][2]
	if p.mp < required: return "Requires %d owner MP." % required
	return ""

# Scripts/Skills/PetSkills/MapRelated. The caller commits or rolls back.
static func field(p, id: String, skill: int) -> String:
	var error := field_error(p,id,skill)
	if not error.is_empty(): return error
	var pet: Dictionary = p.pet_progress[id]
	p.mp -= MOVES[skill][2]
	match skill:
		1031:
			# Heal.cs:37–44 jumps to full if half would leave a gap of
			# at least two. The profile caps the other branch at max HP.
			var healed: int = pet.hp + int(pet.max_hp / 2.0)
			p.set_pet_hp(id,pet.max_hp if pet.max_hp - healed >= 2 else healed)
		1032: p.set_pet_hp(id,pet.max_hp)
		1071:
			var intel: int = p.pet_stats(id).attributes[2]
			p.goodwill = {"luck":10 + mini(550,int(intel / 3.0)),
				"until":int(Time.get_unix_time_from_system()) + (10 + intel) * 500}
		1091:
			p.hp = mini(p.max_hp(),p.hp + int(pet.hp * (pet.bond * 0.01)))
			p.set_pet_hp(id,1)
		1111: p.cart_pet = "" if p.cart_pet == id else id
	return ""

# -1 is an untargeted menu preview. A queued Call may select a pet that
# will only become active when the traveler's preceding action resolves.
static func battle_error(c, id: String, skill: int, target := -1) -> String:
	var p = c.profile
	var move := row(skill)
	if id not in p.pet_progress or id in c.withdrawn or not move.get("battle",false): return "Unavailable in battle."
	var pet: Dictionary = p.pet_progress[id]
	if p.testing_skills():
		if skill not in offered(p,id): return "This pet cannot learn that ability."
	elif skill not in pet.skills:
		return "This pet hasn't learned that ability."
	if id == p.pet and move.kind == "magic" and c.status("pet","silenced"): return "Your pet is silenced."
	if skill == 1131 and pet.bond < 80 and not p.testing_skills(): return "Requires 80 Bond."
	if target != -1:
		if move.target == "enemy" and not c.living(target): return "Choose a living foe."
		if move.target in ["ally","friendly"] and target not in c.friendly_targets("pet:%d"%skill,id):
			return "Choose a living ally."
		if skill == 1091 and not p.testing_skills():
			var recipient = p if target == -2 else c.party[-target-3]
			if recipient.hp >= recipient.max_hp(): return "That ally already has full HP."
	return ""

static func poison_damage(c, key: String) -> int:
	var effect: Dictionary = c.statuses.get(key,{}).get("poison",{})
	if effect.is_empty(): return 0
	# LethalPoison.cs:150–165 increments the turn number before multiplying.
	return effect.power * (effect.get("original_turns",effect.turns) - effect.turns + 1)

# Battle.cs:4119–4147,5025–5060. Ordinary hits check the remaining HP
# after impact. Several named moves instead use max HP on overkill.
static func leech(c, id: int, damage: int, named := false) -> void:
	var e: Dictionary = c.enemies[id]
	var pet: String = c.statuses.get(e.key,{}).get("infested",{}).get("pet_id","")
	if pet.is_empty() or pet != c.profile.pet or damage <= 0: return
	if damage > e.hp: damage = e.maximum if named else e.hp
	var hp: int = c.pet_hp(c.profile)
	if hp > 0 and damage >= 3: c.set_pet_hp(c.profile,pet,hp + int(damage / 3.0))

# Battle.cs:6621–6668. Use the active pet, including for a party member.
static func sacrifice(c, owner, key: String) -> bool:
	var id: String = owner.pet
	if owner.hp > 0 or id.is_empty() or c.pet_hp(owner) <= 0: return false
	var record: Dictionary = owner.pet_progress[id]
	if 1121 not in record.skills or record.bond < 50: return false
	if not F.chance(c.rng,record.bond * 0.01): return false
	owner.hp = mini(owner.max_hp(),1 + (record.level + 1) * 5)
	if record.bond >= 70: PetStats.reduce_bond(record,4,"Sacrifice")
	var pet_hp: int = c.pet_hp(owner)
	var actor := "pet" if key == "hero" else key.replace("ally","buddy")
	c.withdraw_pet(owner)
	c.set_pet_hp(owner,id,pet_hp)
	c.note(actor,key,"%s used Sacrifice and saved %s." % [owner.pet_name(id),owner.hero_name],"+%d"%owner.hp,"heal")
	return true

# Battle.cs:8769–8817. Hide survives basic attacks, Invisibility survives both.
static func _reveal(c, actor: String, using_skill: bool) -> void:
	var hidden: Dictionary = c.statuses.get(actor,{}).get("hidden",{})
	var source: int = hidden.get("pet_skill",0)
	if source == 1061 or (source == 1062 and using_skill):
		c.statuses[actor].erase("hidden")

# Battle.cs:4816–4838,7922–8023. Pets use a different hit coefficient,
# a single resistance breakpoint and no Counter bypass. Normal encounters
# seat pets in 11–20 and mobs in 1–10, satisfying the first row test.
static func hit_chance(c, actor: String, hit: int, target: int) -> float:
	return F.physical_hit(Physical.accuracy(c,actor,hit),Physical.evasion(c,target),1.6)

static func physical_damage(c, actor: String, element: String, target: int, power: int) -> int:
	var e: Dictionary = c.enemies[target]
	power = int(power * F.element(element,F.enemy_element(e)))
	power = int(power * 1.2)
	if e.level > 50: power = int(power * 0.6)
	power = Physical.received(c,e.key,Physical.outgoing(c,actor,power))
	return maxi(1,Physical.subtract_defense(c,F.EnemyStats.defense(F.target_stats(e)),power))

static func _miss(c, actor: String, target: int, title: String) -> void:
	c.note(actor,c.enemies[target].key,"%s missed %s." % [title,c.name_of(target)],"Miss","miss")

static func basic(c, owner, actor: String, target: int) -> void:
	if not c.living(target) or owner.pet.is_empty(): return
	_reveal(c,actor,false)
	var pet: Dictionary = owner.pet_stats(owner.pet)
	var element: String = owner.pet_element("combat")
	var e: Dictionary = c.enemies[target]
	var name: String = owner.pet_name(owner.pet)
	if c.status(e.key,"mirage") or not F.chance(c.rng,hit_chance(c,actor,pet.hit,target)):
		_miss(c,actor,target,name)
	else:
		var power := physical_damage(c,actor,element,target,5 + pet.damage)
		if actor == "pet": Mastery.pet_hit(c,power)
		c.hurt(actor,target,power,name)
		if actor == "pet": leech(c,target,power)
	c.mark_melee(element,F.enemy_element(e))

static func _combo(c, pet: Dictionary, target: int, element: String) -> void:
	var e: Dictionary = c.enemies[target]
	var chance := hit_chance(c,"pet",pet.hit,target)
	var landed: bool = not c.status(e.key,"mirage") and F.chance(c.rng,chance)
	var total := 0
	for i in 2:
		if not c.living(target): break
		# ComboPet.cs:77–112 rerolls only a miss, even after FullEvade.
		if i == 1 and not landed: landed = F.chance(c.rng,chance)
		if landed:
			# Vale splits 1.7× basic damage across both hits, after each defense roll.
			var power := maxi(1,int(physical_damage(c,"pet",element,target,5 + pet.damage) * 0.85))
			if total == 0: Mastery.pet_hit(c,power)
			total += power
			c.hurt("pet",target,power,"Combo")
		else: _miss(c,"pet",target,"Combo")
		c.mark_melee(element,F.enemy_element(e))
	leech(c,target,total,true)

static func _drain(c, id: String, pet: Dictionary, skill: int, target: int, element: String) -> void:
	var e: Dictionary = c.enemies[target]
	var infest := skill == 1102
	var title: String = MOVES[skill][0]
	if c.status(e.key,"mirage") or not F.chance(c.rng,0.78 if infest else 0.72):
		_miss(c,"pet",target,title)
		return
	var raw := int(pet.damage * c.rng.randi_range(120,130) * 0.01) if infest else int(pet.damage * (c.rng.randi_range(90,110) * 0.01))
	var power := physical_damage(c,"pet",element,target,raw)
	Mastery.pet_hit(c,power)
	var healed := int(mini(power,e.hp) * 0.8)
	c.set_pet_hp(c.profile,id,c.pet_hp(c.profile) + healed)
	c.hurt("pet",target,power,title)
	c.mark_melee(element,F.enemy_element(e))
	if infest and not c.status(e.key,"infested"):
		c.grant(e.key,"infested",-1)
		c.statuses[e.key].infested.pet_id = id

static func _desperate(c, id: String, pet: Dictionary, target: int) -> void:
	var e: Dictionary = c.enemies[target]
	# DesperateStrike.cs:71–77 uses raw hit twice in the denominator.
	var chance := clampf(pet.hit * 1.6 / maxf(1.0,2 * pet.hit + e.dodge),0.7,0.98)
	if c.status(e.key,"mirage") or not F.chance(c.rng,chance):
		_miss(c,"pet",target,"Desperate Strike")
		return
	var power: int = c.pet_hp(c.profile)
	if not c.profile.testing_skills():
		c.set_pet_hp(c.profile,id,1)
		PetStats.reduce_bond(c.profile.pet_progress[id],10,"Desperate Strike")
	c.hurt("pet",target,power,"Desperate Strike")
	leech(c,target,power,true)

# Scripts/Skills/PetSpells. Base, INT coefficient, initial damage cap.
const SPELLS := {
	1151:[40,5.5,2000000],1152:[80,10.5,3500000],1153:[5000,75,20000000],
	1161:[40,5.5,2000000],1162:[80,10.5,3500000],
	1191:[40,5.5,2000000],1192:[80,10.5,3500000],
	1211:[40,4,2000000],1212:[80,8,3500000],1231:[35,4,2000000],1232:[80,6.5,2000000]
}
const AREA := [1153,1211,1212,1231,1232]
const TRAINING := {
	1021:2,1022:3,1023:3,1051:2,1052:3,1053:3,1061:2,1062:3,1063:5,
	1081:2,1082:2,1141:2,1142:2,1151:2,1152:3,1153:13,1161:2,1162:3,
	1171:2,1172:2,1181:2,1182:2,1191:2,1192:3,1201:2,1202:2,1211:3,
	1212:4,1221:2,1222:3,1231:3,1232:4,1301:7
}

static func _train(c, skill: int) -> void:
	if skill in TRAINING and c.profile.knows("whip"):
		Mastery._record(c,"animal_training",TRAINING[skill])

# Vale gives direct spells a 3:1 STR/INT floor on physical pets.
# Support effects and conditions still use their original attributes.
static func spell_stat(stats: Array) -> int:
	return maxi(stats[2],int((3 * stats[0] + stats[2]) * 0.25))

# SkillUtils.cs:652–784,787–895 with Vale's 85% single-target hit ceiling.
static func spell_hit(skill: int, intel: int, e: Dictionary) -> float:
	var attrs := F.target_stats(e)
	var miss: float = 0.25 * attrs[2] + 0.5 * attrs[4]
	var chance := 0.95 if miss <= 0 else clampf(0.7 * (intel / miss),0.05,0.95)
	return maxf(0.5,chance) if skill in AREA else minf(0.85,chance)

static func effect_hit(intel: int, e: Dictionary) -> float:
	var attrs := F.target_stats(e)
	var hit := 0.25 * intel
	var miss: float = 0.14 * attrs[2] + 0.05 * attrs[4]
	if hit + miss <= 0: return 0.25
	return clampf(hit / (hit + miss),0.25,0.98)

static func spell_damage(c, skill: int, intel: int, target: int, primary: int, roll: int) -> int:
	var data: Array = SPELLS[skill]
	var e: Dictionary = c.enemies[target]
	# Fire and Earth area attacks read the selected foe's element on every
	# impact. GoldenNeedleShoot.cs:85 instead reads each recipient's element.
	var against: Dictionary = c.enemies[primary] if skill in [1211,1212,1231,1232] else e
	var power := mini(data[2],int((data[0] + intel * data[1]) * (roll * 0.01)))
	power = int(power * F.element(ELEMENT[_chain(skill)],F.enemy_element(against)))
	power = F.spell_attack(c,"pet",power)
	power = int(power - power * minf(0.12,F.resistance(intel,e)))
	return maxi(1,F.spell_defense(c,e.key,power))

static func _spell(c, skill: int, intel: int, target: int) -> void:
	if skill == 1232: target = c.first_alive()
	var shape := "all" if skill == 1232 else ("row" if skill in AREA else "enemy")
	var hits: Array[int] = c.Techniques.enemy_targets(c,{"target":shape,"effect":"pet_spell"},target)
	var title: String = MOVES[skill][0]
	for id in hits:
		var e: Dictionary = c.enemies[id]
		if not F.chance(c.rng,spell_hit(skill,intel,e)):
			_miss(c,"pet",id,title)
			continue
		var damage := spell_damage(c,skill,intel,id,target,c.rng.randi_range(90,105))
		if skill in AREA: leech(c,id,damage,true)
		c.hurt("pet",id,damage,title,false,"magic")
		if skill not in AREA:
			leech(c,id,damage,true)
			_train(c,skill)
	if skill in AREA: _train(c,skill)

# Modifier curves for ordinary battles. The third number caps the factor.
const CURVES := {
	1021:[1.6,500,12],1022:[2.1,450,18],1023:[2.6,400,25],
	1051:[1.6,650,30],1052:[1.7,550,30],1053:[2.0,480,36],
	1141:[1.4,125,8],1142:[1.6,95,10],1181:[1.5,125,8],1182:[1.7,90,10],
	1201:[1.5,500,3],1202:[1.8,400,4],1261:[1.5,125,8],1262:[1.7,90,10],
	1301:[1.4,400,3]
}
const MODIFIERS := {102:"attack",105:"spell_weakened",114:"accuracy",118:"weakened",
	120:"sundered",126:"blinded",130:"attack"}
const OPPOSITES := {"attack":"weakened","spell_weakened":"spell_power","accuracy":"blinded",
	"weakened":"attack","sundered":"defense","blinded":"accuracy"}

static func multiplier(skill: int, stats: Array, other_int: int) -> float:
	var curve: Array = CURVES[skill]
	var chain := _chain(skill)
	var intel: int = stats[2]
	var stat: int = stats[0] if chain == 102 else intel
	var value: float = curve[0] + stat * (1.0 / curve[1])
	if chain == 130: value += stats[4] * (1.0 / 480)
	if chain in [114,118,126] and value > 2.0 and intel < other_int:
		value = maxf(2.0,value * intel / other_int)
	return minf(curve[2],value)

static func _modifier(c, skill: int, stats: Array, key: String, other_int: int, target: int) -> bool:
	var chain := _chain(skill)
	var stat: String = MODIFIERS[chain]
	var intel: int = stats[2]
	# Boost, La La Dance and Dancing Ripple check the caster first.
	var checked := "pet" if chain in [102,130] or skill == 1181 else key
	if c.status(checked,stat) or (stat == "attack" and c.status(checked,"morale")): return false
	var chance := minf(0.96,0.8 + intel * 0.002)
	match chain:
		102: chance = minf(0.96,0.8 + stats[0] * 0.1)
		105: chance = effect_hit(intel,c.enemies[target])
		126: chance = minf(0.96,0.8 + intel * 0.001)
		130: chance = 1.0
	if not F.chance(c.rng,chance):
		if skill == 1023: _train(c,skill) # Berserk grants XP on a failed roll.
		return false
	var opposite: String = OPPOSITES[stat]
	if opposite == "attack" and c.status(key,"morale"): opposite = "morale"
	if c.status(key,opposite):
		c.statuses[key].erase(opposite)
		if chain in [102,105,130]: _train(c,skill)
		return true
	# Only the first matching FOE effect contributes to damage.
	if c.status(key,stat) or (stat == "attack" and c.status(key,"morale")): return false
	var turns: int
	match chain:
		102: turns = 3 + skill % 10
		105: turns = 4 + skill % 10
		130: turns = c.rng.randi_range(5,7)
		_: turns = c.rng.randi_range(3,6)
	F.grant_factor(c,key,stat,turns,multiplier(skill,stats,other_int))
	_train(c,skill)
	return true

static func _condition(c, skill: int, intel: int, target: int, key: String) -> bool:
	match skill:
		1081,1082:
			if c.status("pet","scared") or c.status(key,"scared"): return false
			if not F.chance(c.rng,0.65 if skill == 1081 else 0.8): return false
			var power := (0.5 if skill == 1081 else 0.6) + intel * 0.0006
			var other: int = F.target_stats(c.enemies[target])[2]
			c.grant(key,"scared",c.rng.randi_range(4,7))
			c.statuses[key].scared.chance = clampf(power * (intel / maxf(1.0,other)),0.15,0.95)
		1171,1172:
			if c.status(key,"silenced") or not F.chance(c.rng,minf(0.96,0.8 + intel * 0.002)): return false
			c.grant(key,"silenced",3 if skill == 1171 else 5)
		1221,1222:
			if c.status(key,"regen"): return false
			var regen := mini(20000,int(30 + 1.25 * intel)) if skill == 1221 else mini(40000,int(70 + 2.3 * intel))
			c.grant(key,"regen",c.rng.randi_range(6,7),regen)
		1271,1272:
			if c.status(key,"poison"): return false
			var chance := maxf(0.72 if skill == 1271 else 0.75,effect_hit(intel,c.enemies[target]))
			if not F.chance(c.rng,chance): return false
			var poison := mini(30000,int(30 + 1.1 * intel)) if skill == 1271 else mini(80000,int(60 + 1.4 * intel))
			var turns: int = c.rng.randi_range(4,6)
			c.grant(key,"poison",turns,poison)
			c.statuses[key].poison.pet_source = true
			if skill == 1272: c.statuses[key].poison.original_turns = turns
		_: return false
	_train(c,skill)
	return true

static func _others_hidden(c) -> bool:
	for seat in range(1 + c.party.size()):
		var member = c.profile if seat == 0 else c.party[seat - 1]
		if member.hp <= 0: continue
		if not c.status(c.Techniques.friend_key(seat),"hidden"): return false
		if seat > 0 and c.pet_hp(member) > 0 and not c.status(c.Techniques.friend_key(seat,true),"hidden"):
			return false
	return true

static func _hide(c, skill: int, move: Dictionary) -> void:
	# PlayDeadPet.cs:55–76, HidePet.cs:55–76 and InvisiblePet.cs:54–75
	# end the encounter before charging mana if no party member is visible.
	if _others_hidden(c):
		if not c.profile.testing_skills(): c.profile.mp += move.cost
		c.outcome = "Escaped"
		c.note("pet","pet",move.name + " · Escaped","Escaped")
		return
	if F.chance(c.rng,{1061:0.65,1062:0.70,1063:0.75}[skill]):
		c.grant("pet","hidden",-1)
		c.statuses.pet.hidden.pet_skill = skill
		_train(c,skill)
		c.note("pet","pet",move.name + " · Hidden","Hidden","guard")
	else:
		c.note("pet","pet",move.name + " failed.","Miss","miss")

static func _support(c, skill: int, pet: Dictionary, move: Dictionary, target: int) -> void:
	var key: String
	var other_int: int
	if target >= 0:
		key = c.enemies[target].key
		other_int = F.target_stats(c.enemies[target])[2]
	else:
		var on_pet := target <= -5
		var seat := -target - (5 if on_pet else 2)
		var owner = c.profile if seat == 0 else c.party[seat-1]
		key = c.Techniques.friend_key(seat,on_pet)
		other_int = owner.pet_stats(owner.pet).attributes[2] if on_pet else owner.stats()[2]
	var applied: bool
	if skill in CURVES: applied = _modifier(c,skill,pet.attributes,key,other_int,target)
	else: applied = _condition(c,skill,pet.attributes[2],target,key)
	if applied: c.note("pet",key,move.name + " took effect.",move.name,"guard" if target < 0 else "magic")
	else: c.note("pet",key,move.name + " had no effect.","Miss","miss")

static func cast(c, id: String, skill: int, target: int) -> void:
	var p = c.profile
	var move := row(skill)
	if not move.get("battle",false) or id != p.pet: return
	_reveal(c,"pet",true)
	var pet: Dictionary = p.pet_stats(id)
	if skill in SPELLS:
		_spell(c,skill,spell_stat(pet.attributes),target)
		return
	match skill:
		1041: _combo(c,pet,target,p.pet_element("combat"))
		1061,1062,1063: _hide(c,skill,move)
		1091:
			var amount := maxi(1,int(c.pet_hp(p) * pet.bond * 0.01))
			c.withdraw_pet(p)
			c.Techniques.heal(c,-target-2,amount,move.name,"pet")
		1101,1102: _drain(c,id,pet,skill,target,p.pet_element("combat"))
		1131: _desperate(c,id,pet,target)
		_: _support(c,skill,pet,move,target)
