extends RefCounted

## The menu and combat validator use catalog ids. Shared schools can have
## different rank or price while dispatching the same effect here.
const Data = preload("res://scripts/profile.gd")
const F = preload("res://scripts/foe_formulas.gd")
const Mastery = preload("res://scripts/foe_mastery.gd")
const Physical = preload("res://scripts/foe_physical.gd")
const Spells = preload("res://scripts/foe_spells.gd")
const Effects = preload("res://scripts/foe_effects.gd")

static func cast(c, row: Dictionary, target: int) -> void:
	var effect: String = row.effect
	var hits: Array[int] = []
	if row.target in ["all","enemy","row","near","three"]:
		hits = enemy_targets(c,row,target)
	if effect in Physical.EFFECTS:
		Physical.strike(c,row,target,hits)
		return
	if effect in Spells.EFFECTS:
		Spells.cast(c,row,target,hits)
		return
	match effect:
		"tunneling":
			Mastery.cast(c,row)
			if F.chance(c.rng,F.tunneling(c.profile,c.enemies)):
				c.outcome = "Escaped"
				c.note("hero","hero","Tunneling · Escaped","Escaped")
			else:
				c.note("hero","hero","Could not tunnel out.","Escape failed","miss")
		"play_dead":
			if c.solo_dodge():
				c.outcome = "Escaped"
				c.note("hero","hero","Play Dead · Escaped","Escaped")
			elif F.chance(c.rng,0.5 + 0.0025 * (F.rank(c.profile,row.id) + F.school_bonus(c.profile,"dodge"))):
				Mastery.applied(c,row.id)
				c.grant("hero","hidden",-1)
				c.statuses.hero.hidden.break_on_action = true
				c.note("hero","hero","Playing dead until the next action.","Hidden","guard")
			else:
				c.note("hero","hero","The foes saw through Play Dead.","Miss","miss")
		"innocent","magnet":
			c.profile.encounter_charm = effect
			c.profile.charm_until = c.profile.minutes + F.CHARM_DURATION
			c.note("hero","hero",row.name + " changed the wild encounter rate.",row.name,"guard")
		"observe":
			Mastery.cast(c,row)
			if not c.observed: c.grant("hero","observed",10)
			var values := PackedStringArray()
			for e in c.enemies:
				if e.hp > 0: values.append("%s %d/%d" % [c.name_of(e.id),e.hp,e.maximum])
			c.note("hero","hero","Observe · " + ", ".join(values),"Observe","guard")
		_:
			Effects.cast(c,row,target,hits)

static func friend_key(seat: int, pet := false) -> String:
	if seat == 0: return "pet" if pet else "hero"
	return ("buddy%d" if pet else "ally%d") % (seat-1)

static func heal(c, seat: int, amount: int, title: String, actor := "hero") -> void:
	var member: Data = c.profile if seat == 0 else c.party[seat-1]
	var gained := mini(amount,member.max_hp()-member.hp)
	member.hp += gained
	c.note(actor,friend_key(seat),"%s restored %d HP to %s." % [title,gained,member.hero_name],"+%d"%gained,"heal")

static func front_size(count: int) -> int:
	return count if count <= 4 else ceili(count*.5)

static func enemy_targets(c, row: Dictionary, target: int) -> Array[int]:
	var hits := Physical.targets(c,row,target)
	if not hits.is_empty(): return hits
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
