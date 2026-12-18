extends RefCounted
const Progression = preload("res://scripts/foe_progression.gd")
## One journal across the existing tutorial, town errands and data-driven hunts.
## New contracts store an objective count, or CLAIMED after the hand-in.
## Delivery quantities come from the inventory, never a second item counter.
const CLAIMED := -1
const INTRO := "first_companion"
const DELIVERY := "delivery:"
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
		"description":"Call a companion from your Pet List and win a battle in Gion. Each participating pet gains 2 extra Bond for this quest.",
		"kind":"train","species":"earth_slime","total":1,"goal":"Win with a pet",
		"xp":24,"coins":25,"item":"herb","amount":3,
		"thanks":"Your companion knows it can trust you. Take these Apples for the next stretch of road."
	},
	"beastlore":{
		"title":"A Second Companion","category":"Beastlore","giver":"ranger","requires":["companion"],
		"description":"Use a capsule on a weakened pet in Gion and win the battle. The first pet you seal gains 2 extra Bond for this quest.",
		"kind":"capture","species":"earth_slime","total":1,"goal":"Seal a wild pet",
		"xp":24,"coins":25,"item":"stone","amount":3,
		"thanks":"A gentle hand goes a long way. Take these capsules for the companions you’ll meet on the road."
	},
	"nets":{
		"title":"Thread for the Nets","category":"Delivery","giver":"angler",
		"description":"The fishing boats tore their nets. Defeat Water Spiders south of the fishing pond for two Silk Cocoons, or bring your own from Inventory.",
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

# A delivery is tied to the NPC's stable ID. The title, dialogue and location
# can all change without starting another copy of a completed contract.
static func _job(p, id: String) -> Dictionary:
	if id in JOBS: return JOBS[id]
	if not id.begins_with(DELIVERY): return {}
	var key := id.trim_prefix(DELIVERY)
	var row: Dictionary = p.Areas.CustomNPCs.npcs.get(key,{})
	var request: Dictionary = row.get("delivery",{})
	if request.is_empty(): return {}
	return {"title":request.title,"description":request.description,"category":"Delivery",
		"kind":"delivery","giver":key,"material":request.item,"total":int(request.count),
		"goal":"Bring " + p.item_name(request.item),"item":request.reward,
		"xp":int(request.xp),"coins":int(request.coins)}

static func restore_npcs(p) -> void:
	# Drop retired objectives, but keep paid IDs so restoring the NPC cannot
	# award its quest twice. Leave unrelated invalid save entries to valid().
	for id in p.contracts.keys():
		if id is String and id.begins_with(DELIVERY+"npc_") and p.contracts[id]==0 and _job(p,id).is_empty():
			p.contracts.erase(id)
	if p.tracked_quest.begins_with(DELIVERY+"npc_") and _job(p,p.tracked_quest).is_empty():
		p.tracked_quest = ""

static func unlocked(p, id: String) -> bool:
	if p.quest != "complete": return false
	var job := _job(p,id)
	if job.is_empty() or (job.kind == "capture" and p.specialization != "Beastmaster"): return false
	for required in job.get("requires",[]):
		if p.contracts.get(required) != CLAIMED: return false
	return true

static func valid(p) -> bool:
	for key in p.contracts:
		if not key is String or not p.contracts[key] is int: return false
		var value = p.contracts[key]
		if key.begins_with(DELIVERY+"npc_") and value==CLAIMED and p.quest=="complete": continue
		if not unlocked(p,key): return false
		var job := _job(p,key)
		if value < CLAIMED or value > job.total: return false
		if job.kind == "delivery" and value > 0: return false
	return p.tracked_quest == "" or (p.quest == "complete" and (
		(p.tracked_quest in p.Stories.ROUTES and p.Stories.requirement(p,p.tracked_quest)=="") or
		(p.tracked_quest in p.Errands.JOBS and p.errands.get(p.tracked_quest,0) < 3) or
		(unlocked(p,p.tracked_quest) and p.contracts.get(p.tracked_quest) != CLAIMED)))

static func progress(p, id: String) -> int:
	if id not in p.contracts: return 0
	var job := _job(p,id)
	if job.is_empty(): return 0
	if p.contracts[id] == CLAIMED: return job.total
	if job.kind == "delivery": return mini(job.total,p.bag_count(job.material))
	return p.contracts[id]

static func ready(p, id: String) -> bool:
	return id in p.contracts and p.contracts[id] != CLAIMED and progress(p,id) == _job(p,id).get("total",-1)

static func active(p) -> String:
	if p.quest == "new": return ""
	if p.quest != "complete": return INTRO
	var tracked: String=p.tracked_quest
	if tracked!="" and (tracked in p.contracts or p.errands.get(tracked,0)>0 or p.stories.get(tracked,0)>0): return tracked
	for id in p.stories:
		if p.stories[id]>0: return id
	for id in p.errands:
		if p.errands[id] < 3: return id
	for id in p.contracts:
		if p.contracts[id] != CLAIMED: return id
	return ""

# Shared quests have one journal entry. Prefer a local contact, with the
# original giver in Gion as the fallback when the traveler changes maps.
static func _contact(p, field: String, value: String, fallback: String) -> String:
	var result := fallback
	var nearest := INF
	if fallback in NPC and p.area=="gion":
		nearest = p.spot.distance_squared_to(p.Areas.NPCS[fallback][3])
	for key in p.Areas.CustomNPCs.npcs:
		var npc: Dictionary = p.Areas.CustomNPCs.npcs[key]
		if npc.area != p.area or value not in npc[field]: continue
		var distance: float = p.spot.distance_squared_to(p.Areas.CustomNPCs.landing(npc))
		if distance < nearest:
			result = key
			nearest = distance
	return result

static func _giver(p,id: String) -> String:
	if id in JOBS: return _contact(p,"quests",id,JOBS[id].giver)
	return id.trim_prefix(DELIVERY)

static func _name(p,key: String) -> String:
	if key in NPC: return NPC[key]
	return p.Areas.CustomNPCs.npcs[key].name

static func _target(p, id: String) -> String:
	if id in p.Errands.JOBS:
		return p.Errands.JOBS[id].to if p.errands.get(id) == 1 else id
	if id not in p.contracts or ready(p,id): return _giver(p,id)
	if id in JOBS: return JOBS[id].species
	return _contact(p,"shop",_job(p,id).material,"gion_09")

static func _destination(p, key: String) -> String:
	return p.Areas.CustomNPCs.npcs.get(key,{}).get("area","gion")

static func target(p) -> String:
	var id := active(p)
	if p.area in p.Areas.ROOM_PARENTS:
		if id in p.Stories.ROUTES and p.Stories.destination(p,id)==p.area: return p.area
		return p.Rooms.DOOR
	if id == "" or id == INTRO: return ""
	if id in p.Stories.ROUTES:
		if p.area in p.Areas.CustomMaps.exits: return p.Areas.route_to(p.area,"gion")
		return p.Stories.target(p,id)
	var key := _target(p,id)
	var area := _destination(p,key)
	return key if p.area == area else p.Areas.route_to(p.area,area)

static func objective(p) -> String:
	var id := active(p)
	if id == "" or id == INTRO: return ""
	if id in p.Stories.ROUTES:
		if p.area in p.Areas.CustomMaps.exits: return "Return to Gion"
		return p.Stories.goal(p,id)
	var key := _target(p,id)
	var area := _destination(p,key)
	if p.area != area:
		if area != "gion": return "Travel to " + p.Areas.TITLES[area]
		return "Climb back to Town Center" if p.area == "dungeon" else "Return to Gion"
	if id in p.Errands.JOBS: return "Find " + _target(p,id).capitalize()
	return _goal(p,id)

static func _goal(p, id: String, contact := "") -> String:
	var job := _job(p,id)
	var giver := _name(p,_giver(p,id) if contact=="" else contact)
	if id not in p.contracts: return "Find " + giver
	if p.contracts[id] == CLAIMED: return "Reported to " + giver
	if ready(p,id): return "Report to " + giver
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

static func _at_giver(p,id: String,npc: String) -> bool:
	if npc.is_empty(): return id in JOBS and p.area=="gion"
	var row: Dictionary = p.Areas.CustomNPCs.npcs.get(npc,{})
	if row.is_empty() or row.area!=p.area: return false
	if id != DELIVERY+npc and id not in row.quests: return false
	return p.spot.distance_to(p.Areas.CustomNPCs.landing(row))<=15

static func accept(p, id: String, npc := "") -> bool:
	if not _at_giver(p,id,npc) or not unlocked(p,id) or id in p.contracts:
		return p._reject("This quest is unavailable.")
	var previous: Dictionary = p._snapshot()
	p.contracts[id] = 0
	p.tracked_quest = id
	return p._commit(previous)

static func turn_in(p, id: String, npc := "", level_gains: Array[Dictionary] = []) -> Dictionary:
	if not _at_giver(p,id,npc) or not unlocked(p,id) or not ready(p,id):
		p._reject("This quest is not ready for turn-in.")
		return {}
	var previous: Dictionary = p._snapshot()
	var job := _job(p,id)
	var consumed: int = job.total if job.get("material")==job.item else 0
	if job.item and p.bag_count(job.item) - consumed + job.get("amount",1) > p.Work.MAX_ITEM_COUNT:
		p._reject("Make room for the reward before turning in this quest.")
		return {}
	if job.kind == "delivery": p._take_stack(job.material,job.total,false)
	p.contracts[id] = CLAIMED
	if p.tracked_quest == id: p.tracked_quest = ""
	p.gion_coins += job.coins
	p.reward(Progression.quest_xp(job.xp),null,level_gains)
	var drop: Dictionary = p.Loot.grant(p,job.item,job.get("amount",1)) if job.item else {"note":"Completed"}
	if not p._commit(previous): return {}
	return drop

## Called once for a cleared Gion pack. Crediting the actual enemies avoids
## giving kill credit for a seal, a fleeing foe or an interrupted encounter.
static func battle_counts(p) -> Dictionary:
	var counts := {}
	if p.area == "gion":
		for id in p.contracts:
			if id in JOBS and p.contracts[id] != CLAIMED: counts[id] = progress(p,id)
	return counts

static func cleared(p, enemies: Array, before: Dictionary, participants: Array, captures: Array) -> Dictionary:
	var lines: Array[String] = []
	var pet_credit := {}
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
			if ready(p,id):
				if job.kind == "train":
					for pet in participants: pet_credit[pet] = job.title
				elif job.kind == "capture":
					pet_credit[captures.front()] = job.title
	return {"lines":lines,"pet_credit":pet_credit}

# The mark is derived from live save state, including current inventory.
# Prefer a hand-in over another job the same resident can offer.
static func marker(p,key:String) -> String:
	if p.quest!="complete":
		if p.area!="town" or key!="head": return ""
		return "?" if p.quest=="ready" else "!" if p.quest=="new" else ""
	if key in p.Areas.CustomNPCs.npcs:
		var npc:Dictionary=p.Areas.CustomNPCs.npcs[key]
		if npc.area!=p.area: return ""
		var available:=false
		for id in _assignments(key,npc):
			if not unlocked(p,id): continue
			if ready(p,id): return "?"
			if id not in p.contracts: available=true
		return "!" if available else ""
	if p.area not in ["gion","town"] and p.area!=key: return ""
	if p.area=="gion":
		if p.errands.get(key,0)==2: return "?"
		for id in JOBS:
			if JOBS[id].giver==key and ready(p,id): return "?"
	for id in p.Stories.ROUTES:
		if p.Stories.contact(p,id)==key and p.Stories.can_report(p,id): return "?"
	if p.area=="gion" and key in p.Errands.JOBS and p.errands.get(key,0)==0: return "!"
	if has_offer(p,key) or p.Stories.has_offer(p,key): return "!"
	return ""

static func has_offer(p, key: String) -> bool:
	if key in p.Areas.CustomNPCs.npcs:
		var row: Dictionary = p.Areas.CustomNPCs.npcs[key]
		if p.area != row.area or p.quest != "complete": return false
		for id in _assignments(key,row):
			if unlocked(p,id) and (id not in p.contracts or ready(p,id)): return true
		return false
	if p.area != "gion" or key not in NPC: return false
	for id in JOBS:
		if JOBS[id].giver == key and id not in p.contracts and unlocked(p,id): return true
	return false

static func _reward(p, job: Dictionary) -> String:
	if job.item.is_empty(): return "%d XP  ·  %d coins" % [Progression.quest_xp(job.xp),job.coins]
	var quantity := " × %d" % job.amount if job.get("amount",1)>1 else ""
	return "%d XP  ·  %d coins  ·  %s%s" % [Progression.quest_xp(job.xp),job.coins,p.item_name(job.item),quantity]

static func _assignments(key: String, row: Dictionary) -> Array:
	var ids: Array = row.quests.duplicate()
	if not row.delivery.is_empty(): ids.append(DELIVERY+key)
	return ids

static func _entry(p, id: String, selected: String, npc := "") -> Dictionary:
	var job := _job(p,id)
	var state := "Available" if id not in p.contracts else "Completed" if p.contracts[id]==CLAIMED else "Active"
	var contact := _giver(p,id) if npc.is_empty() else npc
	var giver := _name(p,contact)
	var goal := _goal(p,id,contact)
	var action := "" if state=="Completed" else "Find "+giver if state=="Available" else "Track & walk"
	var complete := ready(p,id)
	if npc:
		if state=="Available":
			action = "Accept quest"
			goal = "%s  × %d" % [job.goal,job.total]
		elif complete: action = "Collect reward"
		elif state=="Active" and _target(p,id)==npc: action = ""
	return {"id":id,"title":job.title,"category":job.category,"giver":giver,
		"description":job.description,"objective":goal,"reward":_reward(p,job),
		"count":progress(p,id),"total":job.total,"state":state,"tracked":id==selected,
		"ready":complete,"action":action}

static func for_npc(p, key: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var row: Dictionary = p.Areas.CustomNPCs.npcs.get(key,{})
	if row.is_empty() or p.area!=row.area or p.quest!="complete": return rows
	var selected := active(p)
	for id in _assignments(key,row):
		if unlocked(p,id): rows.append(_entry(p,id,selected,key))
	return rows

static func entries(p) -> Array[Dictionary]:
	var done: bool = p.quest == "complete"
	var intro_count: int = 6 if done else int(p.quest != "new")+p.claimed.size()+int(p.quest=="ready")
	var rows: Array[Dictionary] = [{
		"id":INTRO,"title":"Defend Gion","category":"Story","giver":p.Quiz.HEADS[p.race],
		"description":"Answer the Village Head, then visit the upper, middle and lower chests. Right-click the egg in Inventory and report back.",
		"objective":"Reported to the Village Head" if done else p.objective(),
		"reward":"Starter gear, a companion and access to Gion","count":intro_count,"total":6,
		"state":"Completed" if done else "Available" if p.quest=="new" else "Active",
		"tracked":not done,"action":"" if done else "Go to objective"
	}]
	if p.quest=="new": rows.clear()
	if not done: return rows
	var selected := active(p)
	for id in JOBS:
		if unlocked(p,id): rows.append(_entry(p,id,selected))
	for key in p.Areas.CustomNPCs.npcs:
		if not p.Areas.CustomNPCs.npcs[key].delivery.is_empty():
			rows.append(_entry(p,DELIVERY+key,selected))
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
	return rows.filter(func(row): return row.state in ["Active","Completed"])

static func talk(game, key: String) -> bool:
	var p = game.profile
	var options:=JOBS.keys()
	for id in JOBS:
		if JOBS[id].giver==key and ready(p,id):
			options.erase(id)
			options.push_front(id)
			break
	for id in options:
		var job: Dictionary = JOBS[id]
		if key != job.giver or not unlocked(p,id) or p.contracts.get(id) == CLAIMED: continue
		var title: String = NPC[key]+"  ·  "+job.title
		if id not in p.contracts:
			game.dialog(title,job.description+"\n"+_reward(p,job),"Accept quest",_change.bind(game,id,false),key)
		elif ready(p,id):
			game.dialog(title,job.thanks+"\n"+_reward(p,job),"Collect reward",_change.bind(game,id,true),key)
		else:
			game.dialog(title,job.description+"\n"+_goal(p,id,key),"Track & walk",game._follow_quest.bind(id),key)
		game.add_local_advice(key)
		return true
	return false

static func _change(game, id: String, claim: bool) -> void:
	var p = game.profile
	var level_gains: Array[Dictionary] = []
	var line: String = JOBS[id].title
	if claim:
		var drop := turn_in(p,id,"",level_gains)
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
	game.notify_level(level_gains)
