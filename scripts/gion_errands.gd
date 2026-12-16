extends RefCounted
const Progression = preload("res://scripts/foe_progression.gd")
## Town errands are optional and independent of the companion tutorial.
## Each route uses an offer, handoff, and return. Only the final step pays.
const JOBS := {
	"stein":{
		"name":"Why Can't We Be Friends?", "to":"kirk", "xp":500, "reputation":10, "coins":0,
		"offer":"Kirk and I argued over a broken cart. Will you tell him I'll mend it if he'll come home? He's by the southern trail.",
		"handoff":"He said that? Tell Stein I'll bring the wheels. We can fix it together.",
		"report":"I was worried he'd never speak to me again. Thank you for finding him."
	},
	"angie":{
		"name":"A Peach for an Apple", "to":"mark", "xp":300, "reputation":10, "coins":0,
		"offer":"Mark always saves me the first peach. Take him this red apple and ask if his crop is ripe.",
		"handoff":"An apple from Angie! Here, take this peach back to her before it bruises.",
		"report":"Just ripe enough for the pie. I knew Mark would remember!"
	},
	"katz":{
		"name":"Bamboo Rice", "to":"lars", "xp":500, "reputation":0, "coins":100,
		"offer":"Lars is on watch near the north gate. Could you take him this warm bamboo rice?",
		"handoff":"Still warm! Let Katz know the rice arrived and the northern road is quiet.",
		"report":"I'm glad he had a hot meal. Here is your payment."
	}
}
static func talk(game,key: String) -> bool:
	var p=game.profile
	for source in JOBS:
		var job: Dictionary=JOBS[source]
		if key!=source and key!=job.to: continue
		var stage: int=p.errands.get(source,0)
		if stage==3:
			game.dialog(job.name,"Thank you for helping. This errand is complete.","Continue",game.close_modal,key)
		elif key==source and stage==0:
			game.dialog(job.name,job.offer,"Accept quest",advance.bind(game,source,stage),key)
		elif key==job.to and stage==1:
			game.dialog(job.name,job.handoff,"Deliver",advance.bind(game,source,stage),key)
		elif key==source and stage==2:
			game.dialog(job.name,job.report+"  "+reward_text(job),"Collect reward",advance.bind(game,source,stage),key)
		else:
			var next: String=job.to if stage==1 else source
			game.dialog(job.name,"Look for "+next.capitalize()+" in Gion. The NPC Guide can take you there.","Continue",game.close_modal,key)
		return true
	return false

static func reward_text(job: Dictionary) -> String:
	var amount: String = "%d coins"%job.coins if job.coins else "%d reputation"%job.reputation
	return "+%d XP, +%s"%[Progression.quest_xp(job.xp),amount]

static func advance(game,source: String,stage: int) -> void:
	var p=game.profile
	if p.area!="gion" or p.errands.get(source,0)!=stage: return
	var job: Dictionary=JOBS[source]
	var previous: Dictionary=p._snapshot()
	var level_gains: Array[Dictionary] = []
	p.errands[source]=stage+1
	if stage < 2: p.tracked_quest = source
	elif p.tracked_quest == source: p.tracked_quest = ""
	var line: String=job.name+"  ·  "
	if stage==2:
		p.reward(Progression.quest_xp(job.xp),null,level_gains)
		p.gion_coins+=job.coins
		p.reputation+=job.reputation
		line+=reward_text(job)
	else:
		line+="Find "+(job.to if stage==0 else source).capitalize()
	if not p._commit(previous):
		game.dialog("Quest not saved",p.error_message)
		return
	game.close_modal()
	game._changed(line)
	game.notify_level(level_gains)
