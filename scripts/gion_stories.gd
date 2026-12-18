extends RefCounted
const Progression = preload("res://scripts/foe_progression.gd")
## Steps are ordered handoffs. A contact prefixed by its region is a future
## encounter, never payment for clicking the signpost on this side of the gate.
const S = preload("res://scripts/skin.gd")
const GATES = {
	"north":["Northern Grassland","gion_21"], "south":["Southern Grassland","gion_20"],
	"rainbow":["Rainbow City","bluebird"], "west":["Western Grassland","gion_21"],
	"greenville":["Greenville","bluebird"], "swamp":["Frog Swamp","gion_22"],
	"cave":["Mysterious Cave","gion_22"]
}
const NAMES = {
	"head":"Jeff", "clerk":"Garbon", "stranger":"Strange old man", "granny":"Old woman",
	"fruit":"Goldie", "tree":"Old Tree", "light_bull":"Wild Bull",
	"gion_02":"Cloudie", "gion_08":"Deeca", "gion_11":"Deli grandmother", "gion_17":"Seth",
	"gion_22":"Swamp guard", "bluebird":"Moore", "bobo":"Bobo’s trail"
}
# Title, first request, route, experience, fame, coins, item rewards.
const ROUTES = {
	"apple_message":["The Mysterious Red Apple","An old traveler by the southern workshops needs a courier. Take his red apple north and tell Jeff who received it.",
		["head","stranger","granny","head"],0,0,0,{"Lesser Healing Potion":3}],
	"winter_gloves":["The Gloves","Jeff has packed gloves for Vins. Find him in the northern fields and bring his return parcel home.",
		["head","north:Vins (55, 41)","head"],0,0,0,{"Woolen Gloves":1}],
	"granddaughter":["Bern's Granddaughter","Find Goldie near the north road. Learn a trade before you carry her advice back to Bern.",
		["bern","fruit","bern"],0,0,100,{}],
	"rainbow_pass":["To the City of Rainbow","Moore needs supplies before he can attune a travel pass. Bring the requested goods back to the northwestern gate.",
		["moore","moore"],0,0,0,{}],
	"supper":["Fried Chicken","Fanny has kept a plate warm for Rob. Take it to him on the north road and bring back his empty basket.",
		["fanny","rob","fanny"],500,0,0,{"Assorted Bun":3}],
	"bull":["Al's Bull","A bull has slipped its tether. Use Track & walk to challenge the level 4 bull northwest of the fountain. Al pays even if it wins.",
		["al","light_bull","al"],0,0,0,{}],
	"secret":["Sepp's Secret","Carry Sepp's letter to Hillary at the Temple of Fire. His reply explains who may enter the swamp.",
		["bern","sepp","south:Mage Hillary (65, 77)","sepp"],0,0,2500,{}],
	"amy_herbs":["Amy's Request","Amy needs a remedy. Gather two ginger roots, a shell herb and a jar of honey.",
		["amy","amy"],2000,50,0,{}],
	"birthday":["Letter From Family","Claire forgot a birthday. Deliver her letter and gift to Nicky outside the Temple of Earth, then come home.",
		["claire","north:Nicky (30, 115)","claire"],1000,30,0,{}],
	"mother":["Mother's Request","Linda wants news from Roos. Follow the north road and bring word back to the farm.",
		["linda","north:Roos (88, 23)","linda"],2000,0,500,{}],
	"honesty":["Reward for Honesty","Someone lost a purse. Sepp thinks the man at the south gate may know the owner.",
		["sepp","kirk","sepp"],700,30,0,{}],
	"bread":["Special Bread","Fro has an order waiting at the Deli. Ask the grandmother at the counter for the loaf.",
		["fro","gion_11","fro"],0,0,0,{"Assorted Bun":5}],
	"burger":["Meat Burger","Ken is serving lunch for the orchard crew. Bring two portions of meat and one assorted bun.",
		["ken","ken"],0,50,1000,{}],
	"deeca":["What's Troubling Deeca?","Deeca needs a discreet messenger. Follow the leads from the tavern and return there to choose your payment.",
		["gion_08","agnes","gion_02","gion_08"],0,0,0,{}],
	"old_tree":["The Old Tree","A voice stirs among the branches behind Lars. Speak with the village head and the archivist about the tree's lost song.",
		["tree","head","clerk","rainbow:Sandy (306, 486)","tree","head","rainbow:Joeli (88, 507)","tree"],2000,50,0,{}],
	"power":["Power","Katz needs ten rattan stems to weave a frame. Give him five minutes to bind it before taking the frame to Lars.",
		["fanny","katz","katz","lars","katz","fanny","rob","fanny","katz","lars","katz","rob","katz","lars","rob","lars","katz"],0,100,0,{"stone":1}],
	"roy":["Amy and Roy","Take Amy's message to Roy. Defeat the Vulture King and return with the seaweed paste.",
		["amy","greenville:Roy (48, 184)","amy","west:Vulture King (28, 88)","west:Collect seaweed paste","amy","greenville:Roy (48, 184)"],2000,100,2000,{}],
	"puppy":["Bobo the Puppy","A lost puppy’s collar hangs from this sign. Show it to Melanie, then follow the trail to the city tavern. The tavern keeper accepts six bottles of white wine or 80,000 coins.",
		["bobo","melanie","rainbow:Wevan (171, 344)","rainbow:Wevan (171, 344)","rainbow:Wett"],2000,30,0,{}],
	"shoots":["Bamboo Shoot","Bernard is cooking for five. Bring him five tender bamboo shoots.",
		["bernard","bernard"],2000,50,0,{}],
	"chest_key":["The Treasure Chest","Take Hunter's Delight to the southeast swamp guard. Defeat the Frog Soul, recover its key and open the cave door.",
		["bernard","swamp:Cave guard","cave:Frog Soul (69, 274)","cave:Treasure door"],0,0,0,{}]
}
# Interior exchanges belong to a particular stage, even when several stories
# share a speaker. Keep travel directions in the journal after the line closes.
const LINES := {
	"apple_message": {1:"This little apple is from the last tree my sister and I planted. She lives beyond the northern orchard. Tell her it still bears fruit.",2:"My brother remembered! I saved a seed from the very first harvest. Tell Jeff we’ll plant it in the square.",3:"She sent a seed back? Then we’d better save it a sunny spot. These will help on your next journey."},
	"winter_gloves": {2:"Vins knitted a second pair? Keep them. He was always quicker with a needle than I was."},
	"granddaughter": {1:"A good trade gives you a reason to come back from every journey. Tell Grandfather I’ve finally found mine.",2:"Goldie always did bring home pockets full of useful things. Take this for your first tools."},
	"rainbow_pass": {1:"That’s the last of my supplies. Your name is on the Rainbow City passenger list. I’ll call you when the crossing opens."},
	"supper": {1:"Fanny remembered my night watch. Here’s her basket. Could you tell her I ate every crumb?",2:"He even sent the napkin back this time. Take a few buns for the north road."},
	"secret": {1:"The swamp guard won’t tell me why the old road closed. Hillary at the Temple of Fire may know. Take this sealed letter.",3:"So the guard has been watching over us all along. Keep this between us."},
	"amy_herbs": {1:"I’ll steep the ginger first and stir in the honey once it cools. This should last the whole household a week."},
	"birthday": {2:"Nicky kept the ribbon? I’ll use the same color next year. Thank you for getting there in time."},
	"mother": {2:"I’ve been watching that bend in the road all day. Just knowing Roos is safe is enough."},
	"honesty": {1:"That’s my purse. I’ve counted the coins twice and every one’s there. Tell Sepp he can stop looking.",2:"Most people would have kept walking. Kirk can pay his carpenter now."},
	"bread": {1:"It’s still hot. Hold it by the cloth and mind you don’t squash the crust on the way back.",2:"You got here just as the kettle boiled. These are for your trouble."},
	"burger": {1:"One bun, two cuts of meat. That’ll keep our busiest picker going till dusk."},
	"deeca": {1:"I last saw Agnes by the lilies. She was waiting for someone from the orchard.",2:"Cloudie took the note up to the apple trees. Try the little house beside the pasture.",3:"The ink ran in the rain, but I could still make out the name. Tell Deeca the letter arrived safely.",4:"I should have asked you sooner. Would you prefer the coins or a bundle of potions?"},
	"old_tree": {1:"That oak is older than the village register. Garbon keeps a record of its first spring in the archive.",2:"The page is here, but only Sandy in Rainbow City can read the old notation. Bring 500 coins for the lesson.",4:"The branches lift. An engraving beneath the bark shows the village seal.",5:"Joeli keeps the other half of that seal at Calira’s house in Rainbow City.",7:"A new shoot breaks through the bark. For the first time in years the old tree is flowering."},
	"power": {1:"I can make the frame, but I need ten lengths of rattan. Look for the woodcutting marker.",2:"I’ll soak these before I bend them. Give me five minutes, then speak to Lars.",3:"It holds! Tell Katz the north gate can take another load."},
	"puppy": {1:"That collar came from the tavern in Rainbow City. Wevan will remember who paid for it."},
	"shoots": {1:"Five shoots, five bowls. The youngest always wants hers sliced thin."}
}

static func exchange(p,id:String,n:int) -> String:
	if id=="bull" and n==2:
		return "You got knocked down, but you drew him away from the flock. That still deserves a reward." if p.story_flags.get("lost",0) else "The flock is back in its pen. You’ve earned every coin."
	var line:=n
	if id=="deeca" and not p.feminine: line+=1
	if id=="power" and n==3 and Time.get_unix_time_from_system()<p.story_flags.get("ready_at",0): return goal(p,id)
	return LINES.get(id,{}).get(line,goal(p,id)+".")

const PAIRS = {"supper":30,"honesty":50,"bread":50,"burger":30,"deeca":50,"power":3000}
const LEVELS = {"winter_gloves":5,"bull":3,"mother":4,"roy":25}
const NEED = {"winter_gloves":"apple_message","granddaughter":"winter_gloves","roy":"amy_herbs","chest_key":"shoots"}
const PARCEL = {"amy_herbs":{"Ginger":2,"Shell Herb":1,"Honey":1},"burger":{"Meat":2,"Assorted Bun":1},"shoots":{"Bamboo Shoot":5}}
const TOLLS = ["Apple","Chicken","Fish","Ginger","Bamboo"]
const DONE := -1

static func route(p,id: String) -> Array:
	if id=="deeca" and p.feminine: return ["gion_08","gion_17","agnes","gion_02","gion_08"]
	return ROUTES[id][2]

static func step(p,id: String) -> int:
	return p.stories.get(id,0)

static func valid(p) -> bool:
	for id in p.stories:
		if id not in ROUTES or not p.stories[id] is int: return false
		var n := step(p,id)
		if n!=DONE and (n<1 or n>=route(p,id).size()): return false
	for key in p.story_flags:
		if key not in ["request","ready_at","lost","absent","cave_key","potions"]: return false
		var value = p.story_flags[key]
		if not value is int or value<0: return false
		if key=="request" and value>=TOLLS.size(): return false
		if key not in ["request","ready_at"] and value>1: return false
	return true

static func requirement(p,id: String) -> String:
	if p.quest!="complete": return "Finish Defend Gion."
	if step(p,id)==DONE: return "Completed"
	if step(p,id)>0: return ""
	if id in ["apple_message","winter_gloves","granddaughter"] and p.race!="Human": return "Human story"
	if id in NEED and step(p,NEED[id])!=DONE: return "Finish "+ROUTES[NEED[id]][0]
	if id=="secret" and p.race=="Human":
		if step(p,"granddaughter")!=DONE: return "Finish Bern's Granddaughter"
		if p.reputation<50: return "Requires 50 fame"
	if id in LEVELS and p.level<LEVELS[id]: return "Requires level %d"%LEVELS[id]
	if id in PAIRS and p.reputation<PAIRS[id]: return "Requires %d fame"%PAIRS[id]
	if id=="power" and (step(p,"supper")!=DONE or p.errands.get("katz")!=3): return "Finish Fried Chicken and Bamboo Rice"
	if id=="roy" and not p.story_flags.get("absent",0): return "Finish Absentminded in Greenville"
	if id=="chest_key" and p.bag_count("Hunter's Delight")==0: return "Bring Hunter's Delight to Bernard"
	if id=="shoots" and p.Work.level(p,"farming")<40: return "Requires Farming 40"
	return ""

static func contact(p,id: String) -> String:
	var n:=step(p,id)
	return "" if n==DONE else route(p,id)[n]

static func destination(p,id: String) -> String:
	var who:=contact(p,id)
	if ":" in who: return GATES[who.get_slice(":",0)][1]
	return who

static func target(p,id: String) -> String:
	var key:=destination(p,id)
	if p.area in p.Areas.Grasslands.RETURN:
		if p.area=="north" and id=="birthday" and key=="gion_21": return "earth_temple"
		if p.area=="south" and id=="secret" and key=="gion_20": return "fire_temple"
		return p.Areas.Grasslands.RETURN[p.area]
	if p.area=="dungeon": return "up"
	if p.area=="village": return "hall"
	var inside:=key in ["head","clerk"]
	if p.area=="town": return key if inside else "street"
	return "center" if inside else key

static func materials(p,id: String) -> Dictionary:
	var n:=step(p,id)
	if n<1: return {}
	if id in PARCEL: return PARCEL[id]
	if id=="rainbow_pass": return {TOLLS[p.story_flags.get("request",0)]:1}
	if id=="power" and n==2: return {"Rattan":10}
	if id=="chest_key" and n==1: return {"Hunter's Delight":1}
	if id=="puppy" and n==4 and p.bag_count("White Wine")>=6: return {"White Wine":6}
	return {}

static func cost(p,id: String) -> int:
	if id=="old_tree" and step(p,id)==3: return 500
	if id=="puppy" and step(p,id)==4 and materials(p,id).is_empty(): return 80000
	return 0

static func goods(items: Dictionary) -> String:
	var names:=PackedStringArray()
	for key in items: names.append("%d × %s"%[items[key],"Capsule 1" if key=="stone" else key])
	return ", ".join(names)

static func who_name(key: String) -> String:
	return NAMES.get(key,key.capitalize())

static func goal(p,id: String) -> String:
	var n:=step(p,id)
	if n==DONE: return "Completed"
	var key:=contact(p,id)
	if ":" in key:
		var tip: String="%s  ·  %s"%[GATES[key.get_slice(":",0)][0],key.get_slice(":",1)]
		if cost(p,id)>0: tip+="  ·  %d coins"%cost(p,id)
		if not materials(p,id).is_empty(): tip+="  ·  "+goods(materials(p,id))
		return tip
	if key=="light_bull": return "Track & walk to challenge the wild bull"
	if id=="power" and n==3:
		var seconds := maxi(0,p.story_flags.get("ready_at",0)-int(Time.get_unix_time_from_system()))
		if seconds>0: return "Katz is weaving. Return to Lars in %d:%02d"%[floori(seconds/60.0),seconds%60]
	var items:=materials(p,id)
	if not items.is_empty(): return "Bring "+goods(items)+" to "+who_name(key)
	if id=="granddaughter" and n==1 and p.work_xp.is_empty(): return "Learn a trade, then visit Goldie"
	return "Visit "+who_name(key)

static func payout(p,id: String,choice := 0) -> Array:
	if id=="bull": return [0,0,300 if p.story_flags.get("lost",0) else 500,{}]
	if id=="deeca": return [0,0,1000,{}] if choice==0 else [0,0,0,{"Healing Potion":15}]
	var result: Array = ROUTES[id].slice(3)
	result[0] = Progression.quest_xp(result[0])
	return result

static func reward(p,id: String) -> String:
	if id=="bull" and step(p,id) in [0,1]: return "Victory 500 coins  ·  Defeat 300 coins"
	if id=="deeca":
		if step(p,id)==DONE: return "15 healing potions" if p.story_flags.get("potions",0) else "1,000 coins"
		return "1,000 coins or 15 healing potions"
	if id=="rainbow_pass": return "Rainbow City travel pass"
	if id=="chest_key": return "Cave key and access to the treasure room"
	var r:=payout(p,id)
	var parts:=PackedStringArray()
	for i in 3:
		if r[i]>0: parts.append("%d %s"%[r[i],["XP","fame","coins"][i]])
	if not r[3].is_empty(): parts.append(goods(r[3]))
	return "  ·  ".join(parts)

static func entries(p,selected: String) -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for id in ROUTES:
		var job:Array=ROUTES[id]
		var n:=step(p,id)
		var blocked:=requirement(p,id)
		var giver:=who_name(job[2][0])
		var info:String=job[1]
		if ":" in contact(p,id): info+=" This leg continues beyond Gion. Your progress is saved until that region opens."
		var total:=route(p,id).size()
		result.append({"id":id,"title":job[0],"category":"Gion","giver":giver,"description":info,
			"objective":goal(p,id) if blocked.is_empty() else blocked,"reward":reward(p,id),
			"count":total if n==DONE else n,"total":total,"tracked":selected==id,
			"state":"Completed" if n==DONE else "Active" if n else "Available" if blocked=="" else "Locked",
			"action":"" if blocked!="" else "Track & walk" if n else "Find "+giver})
	return result

static func advance(p,id: String,n: int,key: String,choice := 0,level_gains: Array[Dictionary] = []) -> bool:
	if id not in ROUTES or n<0 or step(p,id)!=n or contact(p,id)!=key or requirement(p,id)!="": return false
	if key=="light_bull": return false
	if ":" in key:
		if p.area!=key.get_slice(":",0): return false
	elif p.area in p.Rooms.ROOMS:
		if p.area!=key: return false
	elif p.area!=("town" if key in ["head","clerk"] else "gion"): return false
	if n==1 and id=="granddaughter" and p.work_xp.is_empty(): return p._reject("Goldie wants you to learn a trade first.")
	if n==3 and id=="power" and Time.get_unix_time_from_system()<p.story_flags.get("ready_at",0): return p._reject(goal(p,id))
	var items:=materials(p,id)
	var coins:=cost(p,id)
	if p.gion_coins<coins: return p._reject("You need %d coins."%coins)
	for item in items:
		if p.bag_count(item)<items[item]: return p._reject("Still needed: "+goods(items))
	var final:=n+1==route(p,id).size()
	if id=="rainbow_pass":
		if choice<0 or choice>=TOLLS.size(): return false
	elif choice not in [0,1] or (choice==1 and id not in ["deeca","roy"]): return false
	var r:=payout(p,id,choice)
	if final:
		for item in r[3]:
			if p.bag_count(item)+r[3][item]>p.Work.MAX_ITEM_COUNT: return p._reject("Make room for the reward first.")
	var old:Dictionary=p._snapshot()
	for item in items: p._take_stack(item,items[item],false)
	p.gion_coins-=coins
	if id=="power" and n==2: p.story_flags.ready_at=int(Time.get_unix_time_from_system())+300
	if id=="rainbow_pass" and n==0: p.story_flags.request=choice
	if id=="roy" and n==0 and choice==1: p.reputation=maxi(0,p.reputation-10)
	if id=="chest_key" and n==2: p.story_flags.cave_key=1
	if final:
		p.stories[id]=DONE
		if id=="deeca": p.story_flags.potions=choice
		if p.tracked_quest==id: p.tracked_quest=""
		if r[0]>0: p.reward(r[0],null,level_gains)
		p.reputation+=r[1]
		p.gion_coins+=r[2]
		for item in r[3]: p.add_stack(item,r[3][item])
	else:
		p.stories[id]=n+1
		p.tracked_quest=id
	return p._commit(old)

static func bull_result(p,result: String) -> void:
	if step(p,"bull")!=1 or result not in ["Victory","Defeated","Sealed"]: return
	p.story_flags.lost=int(result=="Defeated")
	p.stories.bull=2
	p.tracked_quest="bull"

# Only the last conversation can pay out. An empty bag, pending story
# stage or unfinished regional handoff must not advertise a turn-in.
static func can_report(p,id:String) -> bool:
	var n:=step(p,id)
	if n<=0 or n+1!=route(p,id).size(): return false
	if ":" in contact(p,id) or cost(p,id)>p.gion_coins: return false
	var items:=materials(p,id)
	for item in items:
		if p.bag_count(item)<items[item]: return false
	return true

static func has_offer(p,key: String) -> bool:
	for id in ROUTES:
		if step(p,id)==0 and contact(p,id)==key and requirement(p,id)=="": return true
	return false

static func talk(game,key: String,asked:=false) -> bool:
	var p=game.profile
	if p.quest!="complete" or (p.area not in ["town","gion"] and p.area!=key): return false
	var selected: String=p.tracked_quest
	if selected in ROUTES and destination(p,selected)==key and ":" in contact(p,selected):
		if key in ["gion_20","gion_21"]:
			var visit:=func():
				game.close_modal()
				game._travel(key)
			game.dialog(ROUTES[selected][0],goal(p,selected)+". You can explore the grassland. This quest is on hold until the next contact arrives.","Visit grassland",visit)
			return true
		game.dialog(ROUTES[selected][0],goal(p,selected)+". This road continues beyond the prototype. Your place in the quest is saved.")
		if key=="bluebird": S.button(game.modal.get_child(0),Rect2(20,127,221,31),"Visit Bluebird",game._take_portal)
		return true
	if p.area=="gion" and p.errands.get(key,0)==2: return false
	var options: Array=[]
	for id in ROUTES:
		if key!=contact(p,id) or requirement(p,id)!="": continue
		if can_report(p,id):
			options.push_front(id)
			break
		if selected==id or (step(p,id)>0 and selected not in options): options.push_front(id)
		else: options.append(id)
	if options.is_empty(): return false
	var id: String=options[0]
	var n:=step(p,id)
	if selected!=id and not can_report(p,id) and (key in ["katz","lars","kirk"] and p.Errands.JOBS.has(selected)): return false
	if n==0 and key=="gion_08" and not asked and selected!=id: return false
	var final:=n+1==route(p,id).size()
	var message: String=ROUTES[id][1] if n==0 else exchange(p,id,n)
	if final: message+="  "+reward(p,id)
	elif n>0:
		var next:String=route(p,id)[n+1]
		message+="  Next stop: "+(GATES[next.get_slice(":",0)][0] if ":" in next else who_name(next))+"."
	var request:=0
	if id=="rainbow_pass" and n==0:
		request=randi_range(0,TOLLS.size()-1)
		message="The gate needs one %s. Bring it to Moore for a Rainbow City pass. Come back later if you want a different request."%TOLLS[request]
	var button: String="Accept quest" if n==0 else "Collect reward" if final else "Deliver" if not materials(p,id).is_empty() else "Continue quest"
	var portrait:=key if key not in ["tree","bobo"] and game.Areas.NPCS.has(key) else ""
	if final and id=="deeca": button="1,000 coins"
	game.dialog(ROUTES[id][0],message,button,_submit.bind(game,key,id,n,request),portrait)
	if final and id=="deeca":
		S.button(game.modal.get_child(0),Rect2(13,127,117,31),"15 potions",_submit.bind(game,key,id,n,1))
	if n==0 and id=="roy":
		S.button(game.modal.get_child(0),Rect2(13,127,117,31),"Tease (-10)",_submit.bind(game,key,id,n,1))
	return true

static func _submit(game,key: String,id: String,n: int,choice: int) -> void:
	var p=game.profile
	if game.arena or not game.world.area.points.has(key) or game.world.hero.position.distance_to(game.world.area.points[key].landing)>15: return
	var level_gains: Array[Dictionary] = []
	if not advance(p,id,n,key,choice,level_gains):
		game.dialog(ROUTES[id][0],p.error_message if p.error_message!="" else "Check the quest journal.")
		return
	game.close_modal()
	game._changed(ROUTES[id][0]+"  ·  "+(reward(p,id) if step(p,id)==DONE else goal(p,id)))
	game.notify_level(level_gains)
