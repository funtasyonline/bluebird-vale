extends RefCounted
## One journal across the existing tutorial, town errands and data-driven hunts.
## New contracts store an objective count, or CLAIMED after the hand-in.
## Delivery quantities come from the inventory, never a second item counter.
const CLAIMED := -1
const INTRO := "first_companion"
const NPC := {"host":"Mika","ranger":"Taro","angler":"Lio"}
const JOBS := {
	"orchard":{
		"title":"Trouble in the Orchard","category":"Story","giver":"host",
		"description":"Wood Rats are chewing through the orchard baskets. Follow the tracks to the southwest meadow and drive them off.",
		"kind":"hunt","species":"wood_rat","total":2,"goal":"Defeat Wood Rats",
		"xp":36,"coins":45,"item":"orchard_ring",
		"thanks":"The harvest is safe. Angie sent you her old ring. There’s more trouble near the southern trail."
	},
	"companion":{
		"title":"Better Together","category":"Companion","giver":"ranger",
		"description":"Call a companion from your Pet List. Win a battle together anywhere in Gion. Even a well-timed guard can turn the tide.",
		"kind":"train","species":"earth_slime","total":1,"goal":"Win with a pet",
		"xp":24,"coins":25,"item":"herb","amount":3,
		"thanks":"Your companion knows it can trust you. Take these herbs for the next stretch of road."
	},
	"beastlore":{
		"title":"A Second Companion","category":"Beastlore","giver":"ranger","requires":["companion"],
		"description":"Seal a wild pet in Gion and finish the battle. Check the target’s capture limit, use a Seal Stone and have your pet defend.",
		"kind":"capture","species":"earth_slime","total":1,"goal":"Seal a wild pet",
		"xp":24,"coins":25,"item":"stone","amount":3,
		"thanks":"A gentle hand goes a long way. Take these stones for the companions you’ll meet on the road."
	},
	"nets":{
		"title":"Thread for the Nets","category":"Delivery","giver":"angler",
		"description":"The fishing boats tore their nets. Defeat Water Spiders south of Lily Pond for two Silk Cocoons, or bring your own from Inventory.",
		"kind":"delivery","species":"water_spider","material":"Silk Cocoon","total":2,"goal":"Bring Silk Cocoons",
		"xp":32,"coins":35,"item":"tide_charm",
		"thanks":"Two good lengths of silk will hold through the season. Wear this charm on the water."
	},
	"sparks":{
		"title":"Sparks in the Meadow","category":"Hunt","giver":"host","requires":["orchard"],
		"description":"Wagon drivers have spotted sparks in the tall grass. Defeat three Fire Beetles in the southern meadow before the next cart sets out.",
		"kind":"hunt","species":"fire_beetle","total":3,"goal":"Defeat Fire Beetles",
		"xp":54,"coins":60,"item":"lucky_ring",
		"thanks":"The carts made it through. The driver found this four-leaf clover among the ashes."
	},
	"lantern":{
		"title":"A Lantern for Home","category":"Story","giver":"host","requires":["sparks","nets","companion"],
		"description":"We can light the night ferry again. Bring two pieces of Coal from the Fire Beetles in the southern meadow to fuel the lantern.",
		"kind":"delivery","species":"fire_beetle","material":"Coal","total":2,"goal":"Bring Coal",
		"xp":72,"coins":100,"item":"moon_charm",
		"thanks":"Look for the lantern on the water at dusk. Every boat will find its way home tonight."
	}
}

static func unlocked(p, id: String) -> bool:
	if p.quest != "complete" or id not in JOBS: return false
	if JOBS[id].kind == "capture" and not p.can_capture(): return false
	for required in JOBS[id].get("requires",[]):
		if p.contracts.get(required) != CLAIMED: return false
	return true

static func valid(p) -> bool:
	for key in p.contracts:
		if not key is String or not unlocked(p,key): return false
		var value = p.contracts[key]
		var job: Dictionary = JOBS[key]
		if not value is int or value < CLAIMED or value > job.total: return false
		if job.kind == "delivery" and value > 0: return false
	return p.tracked_quest == "" or (p.quest == "complete" and (
		(p.tracked_quest in p.Stories.ROUTES and p.Stories.requirement(p,p.tracked_quest)=="") or
		(p.tracked_quest in p.Errands.JOBS and p.errands.get(p.tracked_quest,0) < 3) or
		(unlocked(p,p.tracked_quest) and p.contracts.get(p.tracked_quest) != CLAIMED)))

static func progress(p, id: String) -> int:
	var job: Dictionary = JOBS[id]
	if id not in p.contracts: return 0
	if p.contracts[id] == CLAIMED: return job.total
	if job.kind == "delivery": return mini(job.total,p.bag_count(job.material))
	return p.contracts[id]

static func ready(p, id: String) -> bool:
	return p.contracts.get(id) != CLAIMED and progress(p,id) == JOBS[id].total

static func active(p) -> String:
	if p.quest != "complete": return INTRO
	if p.tracked_quest != "": return p.tracked_quest
	for id in p.stories:
		if p.stories[id]>0: return id
	for id in p.errands:
		if p.errands[id] < 3: return id
	for id in p.contracts:
		if p.contracts[id] != CLAIMED: return id
	# Suggest a first stop without accepting anything on the player's behalf.
	if p.area == "gion":
		for id in JOBS:
			if unlocked(p,id) and id not in p.contracts: return id
	return ""

static func _target(p, id: String) -> String:
	if id in p.Errands.JOBS:
		return p.Errands.JOBS[id].to if p.errands.get(id) == 1 else id
	var job: Dictionary = JOBS[id]
	return job.giver if id not in p.contracts or ready(p,id) else job.species

static func target(p) -> String:
	var id := active(p)
	if p.area in p.Rooms.ROOMS:
		if id in p.Stories.ROUTES and p.Stories.destination(p,id)==p.area: return p.area
		return p.Rooms.DOOR
	if id == "" or id == INTRO: return ""
	if id in p.Stories.ROUTES: return p.Stories.target(p,id)
	if p.area != "gion":
		return {"town":"street","dungeon":"up","village":"hall"}.get(p.area,"")
	return _target(p,id)

static func objective(p) -> String:
	var id := active(p)
	if id == "" or id == INTRO: return ""
	if id in p.Stories.ROUTES: return p.Stories.goal(p,id)
	if p.area != "gion":
		return "Climb back to Town Center" if p.area == "dungeon" else "Return to Gion"
	if id in p.Errands.JOBS: return "Find " + _target(p,id).capitalize()
	return _goal(p,id)

static func _goal(p, id: String) -> String:
	var job: Dictionary = JOBS[id]
	if id not in p.contracts: return "Find " + NPC[job.giver]
	if p.contracts[id] == CLAIMED: return "Reported to " + NPC[job.giver]
	if ready(p,id): return "Report to " + NPC[job.giver]
	return "%s  ·  %d / %d" % [job.goal,progress(p,id),job.total]

static func track(p, id: String) -> bool:
	if id == INTRO: return p.quest != "complete"
	if p.quest != "complete": return false
	if id in p.Errands.JOBS:
		if p.errands.get(id) == 3: return false
	elif id in p.Stories.ROUTES:
		if p.Stories.requirement(p,id)!="": return false
	elif not unlocked(p,id) or p.contracts.get(id) == CLAIMED:
		return false
	if id == p.tracked_quest: return true
	var previous: Dictionary = p._snapshot()
	p.tracked_quest = id
	return p._commit(previous)

static func accept(p, id: String) -> bool:
	if p.area != "gion" or not unlocked(p,id) or id in p.contracts:
		return p._reject("This quest is unavailable.")
	var previous: Dictionary = p._snapshot()
	p.contracts[id] = 0
	p.tracked_quest = id
	return p._commit(previous)

static func turn_in(p, id: String) -> Dictionary:
	if p.area != "gion" or not unlocked(p,id) or not ready(p,id):
		p._reject("This quest is not ready for turn-in.")
		return {}
	var previous: Dictionary = p._snapshot()
	var job: Dictionary = JOBS[id]
	if p.bag_count(job.item) + job.get("amount",1) > p.Work.MAX_ITEM_COUNT:
		p._reject("Make room for the reward before turning in this quest.")
		return {}
	if job.kind == "delivery": p._take_stack(job.material,job.total,false)
	p.contracts[id] = CLAIMED
	if p.tracked_quest == id: p.tracked_quest = ""
	p.gion_coins += job.coins
	p.reward(job.xp)
	var drop: Dictionary = p.Loot.grant(p,job.item,job.get("amount",1))
	if not p._commit(previous): return {}
	return drop

## Called once for a cleared Gion pack. Crediting the actual enemies avoids
## giving kill credit for a seal, a fleeing foe or an interrupted encounter.
static func battle_counts(p) -> Dictionary:
	var counts := {}
	if p.area == "gion":
		for id in p.contracts:
			if p.contracts[id] != CLAIMED: counts[id] = progress(p,id)
	return counts

static func cleared(p, enemies: Array, before: Dictionary, participants: Array) -> Array[String]:
	var lines: Array[String] = []
	for id in before:
		var job: Dictionary = JOBS[id]
		if job.kind == "train":
			if not participants.is_empty(): p.contracts[id] = mini(job.total,p.contracts[id]+1)
		elif job.kind != "delivery":
			for foe in enemies:
				if foe.fled or p.contracts[id] >= job.total: continue
				if (job.kind == "capture" and foe.sealed) or (
						job.kind == "hunt" and not foe.sealed and foe.hp <= 0 and foe.species == job.species):
					p.contracts[id] += 1
		if progress(p,id) > before[id]:
			lines.append(job.title+"  ·  "+_goal(p,id))
	return lines

static func has_offer(p, key: String) -> bool:
	if p.area != "gion" or key not in NPC: return false
	for id in JOBS:
		if JOBS[id].giver == key and id not in p.contracts and unlocked(p,id): return true
	return false

static func _reward(p, job: Dictionary) -> String:
	var quantity := " × %d" % job.amount if job.get("amount",1)>1 else ""
	return "%d XP  ·  %d coins  ·  %s%s" % [job.xp,job.coins,p.item_name(job.item),quantity]

static func entries(p) -> Array[Dictionary]:
	var done: bool = p.quest == "complete"
	var intro_count: int = 6 if done else int(p.quest != "new")+p.claimed.size()+int(p.quest=="ready")
	var rows: Array[Dictionary] = [{
		"id":INTRO,"title":"Defend Gion","category":"Story","giver":"Jeff",
		"description":"Meet the Village Head, open three chests in the Newbie Dungeon and hatch your Beast Egg. Return to the hall to introduce your companion.",
		"objective":"Reported to the Village Head" if done else p.objective(),
		"reward":"Class gear, a companion and access to Gion","count":intro_count,"total":6,
		"state":"Completed" if done else "Available" if p.quest=="new" else "Active",
		"tracked":not done,"action":"" if done else "Go to objective"
	}]
	if not done: return rows
	var selected := active(p)
	for id in JOBS:
		if not unlocked(p,id): continue
		var job: Dictionary = JOBS[id]
		var state := "Available" if id not in p.contracts else "Completed" if p.contracts[id]==CLAIMED else "Active"
		var giver: String = NPC[job.giver]
		rows.append({"id":id,"title":job.title,"category":job.category,"giver":giver,
			"description":job.description,"objective":_goal(p,id),"reward":_reward(p,job),
			"count":progress(p,id),"total":job.total,"state":state,"tracked":id==selected,
			"action":"" if state=="Completed" else "Find "+giver if state=="Available" else "Track & walk"})
	for id in p.Errands.JOBS:
		var job: Dictionary = p.Errands.JOBS[id]
		var step: int = p.errands.get(id,0)
		var giver: String = id.capitalize()
		rows.append({"id":id,"title":job.name,"category":"Errand","giver":giver,
			"description":job.offer,"objective":"Reported to "+giver if step==3 else "Find "+_target(p,id).capitalize(),
			"reward":p.Errands.reward_text(job),"count":step,"total":3,
			"state":["Available","Active","Active","Completed"][step],"tracked":id==selected,
			"action":"" if step==3 else "Find "+giver if step==0 else "Track & walk"})
	rows.append_array(p.Stories.entries(p,selected))
	return rows

static func talk(game, key: String) -> bool:
	var p = game.profile
	for id in JOBS:
		var job: Dictionary = JOBS[id]
		if key != job.giver or not unlocked(p,id) or p.contracts.get(id) == CLAIMED: continue
		var title: String = NPC[key]+"  ·  "+job.title
		if id not in p.contracts:
			game.dialog(title,job.description+"\n"+_reward(p,job),"Accept quest",_change.bind(game,id,false),key)
		elif ready(p,id):
			game.dialog(title,job.thanks+"\n"+_reward(p,job),"Collect reward",_change.bind(game,id,true),key)
		else:
			game.dialog(title,job.description+"\n"+_goal(p,id),"Track & walk",game._follow_quest.bind(id),key)
		game.add_local_advice(key)
		return true
	return false

static func _change(game, id: String, claim: bool) -> void:
	var p = game.profile
	var old_level: int = p.level
	var line: String = JOBS[id].title
	if claim:
		var drop := turn_in(p,id)
		if drop.is_empty():
			game.dialog("Quest not saved",p.error_message)
			return
		line += "  ·  "+_reward(p,JOBS[id])+"  ·  "+drop.get("note","")
	else:
		if not accept(p,id):
			game.dialog("Quest not saved",p.error_message)
			return
		line += "  ·  "+_goal(p,id)
	game.close_modal()
	game._changed(line)
	game.hud.panels.refresh()
	if p.level > old_level: game.notify_level(old_level)
