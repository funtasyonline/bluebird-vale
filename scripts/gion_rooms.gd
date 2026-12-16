extends RefCounted
## A room shares its outdoor building key. Both villages use the same south
## doorway and furniture plans. Gion attendants keep their numbered sites.
const SPAWN := Vector2(768,622)
const DOOR := "courtyard"
const APPROACH := Vector2(0,65)
# Name, persona, race, outfit, carpet, furniture plan, position at the counter.
const ROOMS := {
	"orchard_cottage":["Orchard keeper","resident","dwarf",1,"94522f","orchard",Vector2(815,445)],
	"gion_01":["Ahmi","resident","dwarf",1,"925851","spinner",Vector2(753,435)],
	"gion_02":["Cloudie","resident","elf",2,"61927d","orchard",Vector2(846,455)],
	"gion_03":["Butcher","merchant","dwarf",0,"9c4d33","provisions",Vector2(702,419)],
	"gion_04":["Farmer","resident","human",1,"68874b","orchard",Vector2(787,435)],
	"gion_05":["Tailor","guide","elf",0,"894967","spinner",Vector2(683,455)],
	"gion_06":["Cukaroo","keeper","dwarf",1,"a6683a","study",Vector2(799,438)],
	"gion_07":["Kemmy","resident","human",0,"58618c","cottage",Vector2(712,493)],
	"gion_08":["Deeca","merchant","human",0,"873f45","tavern",Vector2(787,437)],
	"gion_09":["Shopkeeper","merchant","dwarf",2,"417482","market",Vector2(782,428)],
	"gion_11":["Deli grandmother","keeper","dwarf",2,"a9523e","tavern",Vector2(729,453)],
	"gion_12":["Healer","guide","elf",1,"c89136","infirmary",Vector2(818,474)],
	"gion_13":["Ravel","resident","human",1,"407678","study",Vector2(737,427)],
	"gion_14":["Carpenter","keeper","dwarf",0,"896443","joinery",Vector2(750,452)],
	"gion_15":["Armorer","merchant","human",0,"304978","forge",Vector2(826,441)],
	"gion_16":["Blacksmith","keeper","dwarf",0,"863932","forge",Vector2(713,434)],
	"gion_17":["Seth","keeper","human",2,"596a84","study",Vector2(803,478)],
	"gion_18":["Fishmonger","resident","elf",1,"397b8e","provisions",Vector2(840,449)],
	"gion_19":["Turkey","resident","dwarf",2,"437069","cottage",Vector2(774,436)]
}

static func build(a) -> void:
	var data:Array=ROOMS[a.id]
	furnish(a,"Gion",data[4],data[5])
	var pos:Vector2=data[6]
	a._point(a.id,data[0],pos,Vector2(57,90),APPROACH,"site")
	a.points[a.id].number=a.id.right(2).to_int()
	a._block(pos,Vector2(39,25))

static func furnish(a, outside: String, rug: String, plan: String) -> void:
	a.rug_tint = Color(rug)
	a.bounds=Vector2(1536,960)
	a.floor_outline=PackedVector2Array([Vector2(365,475),Vector2(703,275),Vector2(835,275),Vector2(1171,475),
		Vector2(1171,536),Vector2(840,733),Vector2(696,733),Vector2(365,536)])
	a._point(DOOR,outside,Vector2(768,711),Vector2(135,63),Vector2(0,-64),"door")
	a.thresholds[DOOR] = Rect2(716,660,104,52)
	a._add("lamp",634,657,39,Vector2(27,21))
	a._add("lamp",902,657,39,Vector2(27,21))
	var west:=Vector2(572,426)
	var east:=Vector2(958,428)
	var plans:Array
	match plan:
		"infirmary": plans=[["books",701,323,110],["desk",736,392,233],["plant",589,406,75],["plant",898,386,51],["bed",1012,493,136],["lamp",869,350,47],["chair",529,565,55],["table",542,499,101]]
		"cottage": plans=[["bed",997,518,155],["books",636,378,99],["books",731,323,107],["plant",892,373,66],["lamp",550,426,47],["table",553,528,113],["chair",630,526,44],["closed",890,585,57]]
		"study": plans=[["books",609,401,92],["books",697,348,97],["books",845,337,102],["desk",770,383,200],["chair",520,506,41],["table",573,552,87],["plant",1006,527,70],["lamp",959,407,43]]
		"tavern": plans=[["books",735,328,93],["desk",762,380,272],["lamp",586,435,51],["lamp",951,427,51],["table",564,531,119],["chair",493,515,46],["chair",638,538,46],["table",966,524,116],["chair",1035,504,46],["chair",902,543,46]]
		"forge": plans=[["lamp",621,400,63],["lamp",924,378,63],["desk",769,366,245],["closed",525,465,79],["closed",544,519,76],["table",961,490,151],["chair",921,548,43]]
		"joinery": plans=[["desk",732,384,255],["lamp",898,360,55],["table",556,499,139],["chair",519,568,46],["chair",940,484,52],["chair",1001,522,52],["chair",1058,485,52]]
		"market": plans=[["desk",762,364,252],["closed",597,440,77],["closed",527,477,77],["table",946,490,136],["lamp",880,335,41],["books",985,439,109],["plant",603,579,58]]
		"spinner": plans=[["books",750,323,129],["desk",892,417,175],["chair",881,481,46],["closed",1015,513,62],["table",546,493,117],["lamp",599,401,48],["plant",642,588,45]]
		"orchard": plans=[["plant",626,388,67],["plant",725,330,62],["plant",952,421,72],["table",562,505,130],["chair",533,560,49],["closed",974,527,55],["lamp",864,341,41]]
		_: plans=[["desk",768,374,254],["closed",568,431,79],["closed",485,487,82],["lamp",895,360,48],["lamp",641,376,44],["table",951,513,116]]
	for item in plans:
		var w:float=item[3]
		a._add(item[0],item[1],item[2],w,Vector2(w*.86,w*(.55 if item[0]=="bed" else .35)),item[1]>768 and item[0]=="chair")
	if a.id in ["gion_01","gion_04","gion_08","gion_13","gion_16"]:
		a._add("plant",east.x+94,east.y+68,51,Vector2(28,20))
	if a.id in ["gion_06","gion_12","gion_19"]:
		a._add("plant",west.x-114,west.y+81,65,Vector2(38,24))

static func greeting(key:String) -> String:
	match key:
		"orchard_cottage": return "The apple trees are north of the fountain. Follow the road through the north gate and watch for wild pets."
		"gion_01": return "One skein takes a whole morning. If you fancy helping, look for the sheepfold west of my house."
		"gion_02": return "I keep the best apple in every basket for Goldie. She waits by the north road."
		"gion_05": return "Try a robe or jerkin, or pick out a hat, gloves and shoes."
		"gion_06": return "When the evening lamps come on, you can see the entire street from my window."
		"gion_07": return "The old tree behind Lars keeps whispering to me. I wonder if the archivist knows why."
		"gion_08": return "Find a seat by the fire. For a brewing lesson, bring ten measures of rice."
		"gion_11": return "Today's first tray is for the orchard workers. Ken is always looking for help with lunch."
		"gion_13": return "I teach Boost, Super Boost and Berserk. Other pet teachers visit me here."
		"gion_14": return "I carve wands and staves for Diviners. My wooden rings and pendants fit anyone."
		"gion_16": return "I outfit Soldiers with swords, axes, blades and armor. Once you choose a specialty, match your weapon to your skills."
		"gion_17": return "Deeca and Agnes used to meet by the lilies. They still ask after each other."
		"gion_19": return "I keep notes on every trail out of Gion. The southeast path leads to the swamp guard."
	return "Welcome to my workshop. Pick a trade to see the lesson and the supplies you will need."
