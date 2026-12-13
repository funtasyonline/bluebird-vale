extends RefCounted

## The menu and combat validator use catalog ids. Shared schools can have
## different rank or price while dispatching the same effect here.
const Data = preload("res://scripts/profile.gd")
const PHYSICAL = {
	"double_combo":1.0,"triple_combo":1.0,"quadruple_combo":1.0,
	"impact":1.65,"rush":2.2,"charge":2.7,
	"windy_axe":1.85,"thunder_axe":2.55,"axe_rain":2.6,"axe_flash":3.4,"haymaker":4.0,
	"lightning_blade":1.3,"slashing_blade":1.7,"blade_wave":3.0,"air_blade":2.25,"phoenix":2.75,
	"flying_sword":2.0,"windy_sword":3.0,"quaker":3.5,"air_sword":4.0,"draco":2.7,
	"breaking_fist":1.85,"smashing_fist":1.7,"fist_bust":3.0,"fist_wave":2.0,"qi_fist":3.5,
	"cash":2.7,"cash_flow":2.5,"cash_rain":3.25,
	"merge":1.6,"synchron":2.25,"unleash":1.75,"god_of_beast_impact":5.0
}
const MAGIC = {
	"holy_word":1.65,"holy_blast":1.85,"rain_of_grace":2.5,"dimension_distortion":1.75,
	"vampirism":1.35,"life_draw":2.25,"super_burst":1.75,"life_altar":1.0,
	"spiritual_blade":1.25,"timber_strike":1.2,"avalanche":1.35,"fireball":1.3,
	"spiritual_lance":1.85,"forest_strike":1.85,"blizzard":1.65,"flame_hail":1.4,
	"inferno":1.9,"wrath_of_the_land":1.65,"metal_crush":2.6,"ares":1.0,
	"giant_mallet":3.15,"ice_spike":2.85,"ice_worm":2.9,"blood_boil":2.85,
	"hephaestus":3.05,"meteor_blast":4.5,"rock_spike":3.5,"atlas":3.45,"flame_blast":3.25
}
# Positive values are percentages except for flags, regeneration and thorns.
# A negative duration lasts until dispelled, consumed or the encounter ends.
const BUFFS = {
	"protection":[1,{"protected":1}], "counter":[3,{"counter":1,"evasion":45}],
	"sure_hit":[2,{"sure_hit":1}], "crit_hit":[2,{"crit_hit":1}],
	"acceleration":[-1,{"accuracy":30}], "illusion":[-1,{"evasion":25}],
	"mirage":[-1,{"mirage":1}], "hide":[2,{"hidden":1}], "invisibility":[4,{"hidden":1}],
	"whip":[4,{"accuracy":20,"evasion":20}], "strengthen":[4,{"attack":50}],
	"companion":[5,{"accuracy":30,"evasion":30}], "spur":[5,{"attack":75}],
	"primal":[5,{"accuracy":40,"evasion":40}], "concentration":[-1,{"accuracy":20,"evasion":20}],
	"rage":[-1,{"attack":35,"accuracy":25}], "fury":[-1,{"attack":60,"defense":35}],
	"morale":[3,{"morale":50}], "bless":[4,{"attack":20,"defense":20,"accuracy":15}],
	"holy_ghost":[5,{"attack":35,"defense":30,"accuracy":25}], "holy_light":[4,{"evasion":30}],
	"guardianship":[5,{"ward":1}], "blade_in_faith":[4,{"accuracy":30}],
	"praying_shield":[4,{"magic_defense":50}], "enchant_blade":[4,{"accuracy":25}],
	"spiritual_shield":[4,{"defense":30}], "wooden_skin":[5,{"defense":45}],
	"wave_armor":[4,{"magic_defense":35}], "burning_blade":[4,{"attack":25}],
	"deadly_glimmer":[5,{"accuracy":35}], "metallic_flash":[5,{"evasion":35}],
	"force_of_nature":[5,{"spell_power":10}], "spellsbane":[5,{"magic_defense":55}],
	"flame_shield":[4,{"thorns":1}], "pontifex_burning_blade":[5,{"attack":55}],
	"regeneration":[4,{"regen":10}], "party_regeneration":[4,{"regen":12}],
	"priest_regeneration":[4,{"regen":6}], "regeneratex":[4,{"regen":20}], "regen_party":[4,{"regen":15}]
}
const DEBUFFS = {
	"entrap":[-1,{"snared":25}], "tame":[3,{"snared":40}], "fool":[1,{"stun":1}],
	"bribe":[3,{"bribed":1}], "treachery":[3,{"treachery":1}],
	"curse":[4,{"weakened":30,"blinded":25}], "nightmare":[4,{"exposed":100}],
	"paralyzing":[5,{"stun":1}], "death_toll":[3,{"doom":1}],
	"poison":[4,{"poison":8}], "poison_cloud":[4,{"poison":14}],
	"weakness":[4,{"weakened":50}], "golden_flash":[4,{"blinded":35}],
	"silence":[4,{"silenced":1}], "dancing_ripple":[4,{"weakened":35}],
	"combustion":[4,{"sundered":30}], "pine_grove":[1,{"stun":1}], "pine_forest":[3,{"stun":1}]
}

static func cast(c, row: Dictionary, target: int) -> void:
	var effect: String = row.effect
	match effect:
		"play_dead","tunneling":
			c.outcome = "Escaped" if effect == "tunneling" else "Defeated"
			c.note("hero","hero",row.name + " · " + c.outcome,c.outcome)
		"innocent","magnet":
			c.profile.encounter_charm = effect
			c.profile.charm_until = c.profile.minutes + 180
			c.note("hero","hero",row.name + " changed the wild encounter rate.",row.name,"guard")
		"observe":
			c.observed = true
			var values := PackedStringArray()
			for e in c.enemies:
				if e.hp > 0: values.append("%s %d/%d" % [c.name_of(e.id),e.hp,e.maximum])
			c.note("hero","hero","Observe · " + ", ".join(values),"Observe","guard")
		"dryads_blessing":
			var key: String = c.enemies[target].key if target >= 0 else friend_key(-2-target)
			c.statuses.erase(key)
			c.note("hero",key,row.name + " removed all effects.","Cleansed","heal")
		"fear","whirlpool":
			var e: Dictionary = c.enemies[target]
			e.fled = true
			e.hp = 0
			c.note("hero",e.key,"%s sent %s away." % [row.name,c.name_of(target)],"Fled","magic")
		_:
			if effect in BUFFS or effect in Data.Profession.HEALS or effect in ["revive","angels_call","holy_star"]:
				_support(c,row,target)
			elif effect in DEBUFFS:
				_hinder(c,row,target)
			elif effect in PHYSICAL:
				_strike(c,row,target)
			elif effect in MAGIC:
				_spell(c,row,target)
			else:
				push_error("No battle effect for " + effect)

static func friend_key(seat: int, pet := false) -> String:
	if seat == 0: return "pet" if pet else "hero"
	return ("buddy%d" if pet else "ally%d") % (seat-1)

static func heal(c, seat: int, amount: int, title: String, actor := "hero") -> void:
	var member: Data = c.profile if seat == 0 else c.party[seat-1]
	var gained := mini(amount,member.max_hp()-member.hp)
	member.hp += gained
	c.note(actor,friend_key(seat),"%s restored %d HP to %s." % [title,gained,member.hero_name],"+%d"%gained,"heal")

static func _apply(c, key: String, spec: Array) -> void:
	for stat in spec[1]:
		c.grant(key,stat,spec[0],spec[1][stat])

static func _support(c, row: Dictionary, target: int) -> void:
	var effect: String = row.effect
	var team: Array = [c.profile] + c.party
	for i in team.size():
		var member: Data = team[i]
		match row.target:
			"ally","fallen","any_pet":
				if i != -2-target: continue
			"self","pet":
				if i != 0: continue
		if (member.hp <= 0) != (row.target in ["fallen","fallen_party"]): continue
		var pet: bool = row.target in ["pet","any_pet","pets"]
		if pet and member.pet.is_empty(): continue
		var key := friend_key(i,pet)
		if effect in Data.Profession.HEALS:
			heal(c,i,Data.Profession.healing(c.profile,effect),row.name)
		elif effect in ["revive","angels_call","holy_star"]:
			var fraction: float = {"revive":.4,"angels_call":.8,"holy_star":.6}[effect]
			heal(c,i,ceili(member.max_hp()*fraction),row.name)
		else:
			_apply(c,key,BUFFS[effect])
			if effect == "guardianship":
				for curse in ["weakened","blinded","poison","doom"]: c.statuses[key].erase(curse)
			var subject: String = Data.PETS[member.pet].name if pet else member.hero_name
			c.note("hero",key,"%s · %s" % [row.name,subject],row.name,"guard")

static func _hinder(c, row: Dictionary, target: int) -> void:
	var effect: String = row.effect
	for id in enemy_targets(c,row,target):
		var e: Dictionary = c.enemies[id]
		var chance: int = {"pine_grove":55,"pine_forest":85,"bribe":85,"treachery":80}.get(effect,100)
		if (e.boss and effect == "pine_forest") or (chance < 100 and c.rng.randi_range(1,100) > chance):
			c.note("hero",e.key,c.name_of(id) + " resisted " + row.name + ".","Resisted","miss")
			continue
		_apply(c,e.key,DEBUFFS[effect])
		if effect == "tame" and not e.boss and c.rng.randf() < .4: c.grant(e.key,"stun",3)
		c.note("hero",e.key,"%s · %s" % [row.name,c.name_of(id)],row.name,"magic" if row.kind == "spell" else "")

# The stage fills one rank up to four, then splits larger packs in two.
static func front_size(count: int) -> int:
	return count if count <= 4 else ceili(count*.5)

static func enemy_targets(c, row: Dictionary, target: int) -> Array[int]:
	var hits: Array[int] = []
	if row.target != "all": hits.append(target)
	var front := front_size(c.enemies.size())
	var extras: Array[int] = []
	for e in c.enemies:
		if e.hp <= 0 or e.id in hits: continue
		var same: bool = (e.id < front) == (target < front)
		match row.target:
			"all": hits.append(e.id)
			"row":
				if same: hits.append(e.id)
			"near":
				if (same and absi(e.id-target) == 1) or (not same and absi(e.id-target) == front): hits.append(e.id)
			"three","enemy": extras.append(e.id)
	var extra := 2 if row.target == "three" else (1 if row.effect == "smashing_fist" else 0)
	for i in mini(extra,extras.size()):
		hits.append(extras.pop_at(c.rng.randi_range(0,extras.size()-1)))
	return hits

static func _strike(c, row: Dictionary, target: int) -> void:
	var p: Data = c.profile
	var effect: String = row.effect
	var count: int = {"double_combo":2,"triple_combo":3,"quadruple_combo":4}.get(effect,1)
	var base: int = c.basic_power(p)
	if effect in ["impact","rush","charge"]: c.grant("hero","off_balance",2)
	if effect in ["synchron","merge","god_of_beast_impact","unleash"]:
		for member in [p]+c.party:
			if member.hp > 0 and member.pet != "":
				base += member.pet_stats(member.pet).attack
			if effect != "unleash": break
	if effect == "cash_rain" and p.equipment_error("abacus") == "": base = roundi(base*1.1)
	for id in enemy_targets(c,row,target):
		var key: String = c.enemies[id].key
		var accurate: bool = effect in ["axe_rain","phoenix","breaking_fist","synchron","fist_bust"] or (effect == "draco" and id == target)
		for i in count:
			if not c.living(id): break
			var hit: bool = c._traveler_hit(p,"hero",id,roundi(base*PHYSICAL[effect]),row.name,false,"",accurate,effect == "haymaker")
			if not hit and effect != "axe_flash": continue
			match effect:
				"axe_flash": c.grant(key,"stun",3)
				"windy_axe","thunder_axe": c.grant(key,"exposed",4,8 if effect == "windy_axe" else 20)
				"rush","charge":
					if c.rng.randf() < (.35 if effect == "rush" else .6): c.grant(key,"stun",1)
				"qi_fist": c.grant(key,"blinded",3,40)

static func _spell(c, row: Dictionary, target: int) -> void:
	var p: Data = c.profile
	var effect: String = row.effect
	var base: int = 10 + p.level + floori(p.stats()[2]*.6)
	var total := 0
	for id in enemy_targets(c,row,target):
		var e: Dictionary = c.enemies[id]
		var before: int = e.hp
		var power := roundi(base*MAGIC[effect]*Data.Profession.spell_multiplier(p,row.element))
		var opposing: String = Data.PETS[e.species].element
		if Data.PetStats.ADVANTAGE.get(row.element,"") == opposing or (row.element == "Light" and opposing == "Dark"):
			power = roundi(power*1.25)
		var fixed := false
		match effect:
			"ares":
				power = e.hp
				fixed = true
			"life_altar":
				power = maxi(1,floori(e.hp*(.2 if e.boss else .5)))
				fixed = true
			"blood_boil":
				if e.boss:
					power = maxi(1,floori(e.hp*.15))
					fixed = true
			"flame_blast": c.grant(e.key,"sundered",4,35)
		var projectile := "fire" if row.element == "Fire" else "magic"
		if fixed: c.hurt("hero",id,power,row.name,false,projectile)
		else: c._traveler_hit(p,"hero",id,power,row.name,false,projectile,true,effect in ["vampirism","life_draw","blood_boil"])
		total += before - e.hp
	if effect in ["vampirism","life_draw","rain_of_grace"]:
		var share := maxi(1,roundi(total*(.75 if effect == "life_draw" else .5)))
		heal(c,0,share,row.name)
		if effect == "rain_of_grace":
			for i in c.party.size():
				if c.party[i].hp > 0: heal(c,i+1,share,row.name)
