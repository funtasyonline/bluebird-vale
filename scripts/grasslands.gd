extends RefCounted
## The survey plans use different aspect ratios. All coordinates are in
## plan units, including the shoreline, map overlays and walking routes.
const UNIT := 7.5
const HOME := {"north":Vector2(735,335)*UNIT,"south":Vector2(550,254)*UNIT,
	"west":Vector2(511,83)*UNIT,"valley":Vector2(172,87)*UNIT}
const RETURN := {"north":"north_gion","south":"south_gion","west":"west_north","valley":"valley_south"}
const SIZE := {"north":Vector2(840,416),"south":Vector2(640,480),"west":Vector2(608,608),"valley":Vector2(352,720)}
# Place each traveler a few steps past the crossing. Returning through
# a different gate must leave them on the correct end of a long trail.
const CONNECTIONS := {
	"north_west":["north","west",HOME.west],
	"west_north":["west","north",Vector2(178,331)*UNIT],
	"south_west":["south","west",Vector2(510,531)*UNIT],
	"west_south":["west","south",Vector2(98,249)*UNIT],
	"south_valley":["south","valley",HOME.valley],
	"valley_south":["valley","south",Vector2(304,394)*UNIT]
}
# West to east, or north to south along the valley floor.
const PACKS := {
	"north":[["metal_wolf","earth_lion"],["metal_spider","earth_butterfly"],["metal_rat","earth_hedgehog"]],
	"south":[["fire_crab","mud_eagle"],["fire_bull","earth_poli"]],
	"west":[["light_sheep","night_eagle"],["evil_vulture","light_beetle"]],
	"valley":[["dark_beetle","wisp"],["black_bull","light_mouse"],["angel_butterfly","night_monkey"]]
}
const FLOOR := {
	"west":[19,43, 61,29, 122,41, 153,25, 228,34, 264,12, 301,12, 327,28, 403,21, 482,39, 548,25, 581,10, 598,12, 587,88, 569,131, 579,185, 599,191, 599,234, 587,263, 567,310, 583,388, 573,452, 590,504, 580,549, 601,588, 589,599, 559,580, 505,574, 427,591, 339,569, 255,576, 226,600, 193,598, 165,578, 83,570, 36,583, 27,532, 42,463, 20,420, 30,359, 8,328, 8,297, 29,257, 24,183, 34,141, 23,84],
	"valley":[129,18, 175,7, 203,11, 232,48, 219,79, 251,98, 256,134, 224,153, 196,193, 155,214, 155,218, 173,260, 231,286, 302,299, 314,331, 293,361, 235,359, 203,396, 227,429, 217,474, 230,508, 192,549, 214,570, 179,600, 162,636, 181,666, 143,705, 101,715, 78,693, 63,649, 35,634, 40,587, 84,573, 105,536, 48,520, 30,474, 28,424, 63,393, 98,363, 142,328, 142,323, 108,296, 56,274, 55,229, 93,210, 120,172, 113,132, 108,132, 59,148, 22,127, 46,92, 84,87, 116,107, 110,67],
	"north":[25,56, 68,42, 118,47, 165,36, 222,44, 275,40, 328,50, 409,44, 461,32, 499,39, 577,32, 625,38, 682,30, 726,41, 787,31, 826,15, 812,85, 817,133, 805,190, 817,257, 808,315, 827,384, 813,399, 777,379, 694,365, 598,374, 527,364, 449,373, 396,371, 378,402, 354,401, 355,366, 299,381, 216,373, 150,386, 118,404, 74,401, 18,377, 24,321, 37,274, 46,210, 28,179, 43,142, 28,94],
	"south":[22,43, 45,25, 112,36, 168,21, 247,28, 268,10, 289,24, 349,22, 440,31, 526,15, 583,21, 613,42, 620,120, 608,166, 626,232, 629,272, 607,323, 618,382, 599,423, 563,439, 492,444, 431,436, 361,452, 278,437, 251,468, 231,468, 209,443, 168,435, 109,427, 52,436, 19,418, 20,343, 34,289, 12,250, 12,210, 32,175, 17,95]
}
const SHORE := {
	"west":[415,357, 433,346, 457,342, 468,332, 482,344, 487,361, 513,371, 498,382, 483,381, 464,390, 439,384, 418,372],
	"valley":[229,334, 239,318, 265,314, 275,306, 290,321, 284,339, 261,346, 246,336],
	"north":[0,0,811,0, 749,13, 691,9, 641,22, 574,16, 495,24, 457,17, 402,32, 340,37, 280,22, 224,30, 172,21, 113,33, 64,26, 0,39],
	"south":[640,395,640,480,527,480, 541,459, 569,449, 579,440, 599,436, 615,425, 615,412]
}
# Half width, followed by consecutive trail vertices.
const ROADS := {
	"west":[
		[10,282,-5, 283,42, 314,68, 368,87, 412,110, 459,143, 514,163, 554,189, 612,214],
		[9,612,-6, 564,34, 511,83, 468,110, 412,110],
		[9,-6,318, 56,309, 122,309, 172,296, 239,293, 294,272, 368,267, 421,290, 453,281, 501,247, 550,241, 609,205],
		[9,424,290, 393,314, 342,336, 313,367, 265,393, 214,402, 158,372, 116,346, 82,351],
		[10,612,609, 567,571, 510,531, 464,505, 420,486, 384,455, 339,434, 309,418, 265,393],
		[7,198,614, 212,565, 195,541, 210,509, 196,478, 203,441, 214,402],
		[5,201,493, 170,495, 138,514, 96,514, 62,506],
		[6,121,308, 125,257, 104,228, 121,196, 103,162, 66,142, 66,127],
		[5,342,337, 366,363, 393,367, 407,356],
		[4,465,504, 433,524, 412,539, 354,534],
		[5,196,478, 268,506, 294,528]
	],
	"valley":[
		[20,178,-8, 181,42, 172,87, 154,118, 145,160, 122,192, 108,223, 110,246, 140,273, 163,291, 185,320, 155,348, 127,374, 113,398, 136,432, 157,450, 166,492, 150,520, 163,555, 144,591, 120,609, 100,635, 116,675, 110,727],
		[6,154,117, 120,122, 96,116, 81,132, 51,137],
		[8,182,320, 210,326, 228,328],
		[7,114,399, 98,424, 63,441],
		[6,120,609, 96,593, 73,613],
		[6,155,116, 197,104, 218,128]
	],
	"north":[
		[10,849,409, 787,365, 728,334, 654,299, 595,274, 529,238, 468,211, 418,192, 335,167, 271,126, 239,119, 212,91, 161,69, 128,70],
		[10,844,5, 791,31, 732,59, 665,90, 613,126, 555,153, 517,182, 468,211, 435,239, 395,269, 367,308, 365,357, 366,416],
		[6,370,345, 334,329, 289,324, 254,307, 272,279, 251,256, 213,244, 183,217, 120,190, 60,183, 39,191],
		[6,260,301, 207,319, 158,345, 107,389, 76,420],
		[4,465,207, 452,163, 429,134, 461,110, 456,75],
		[4,167,72, 169,103, 195,128, 185,171],
		[4,603,278, 637,254, 669,247, 715,263]
	],
	"south":[
		[9,256,-8, 264,29, 285,62, 313,72, 310,99, 279,121, 248,136, 271,153, 308,167, 331,186, 320,211, 280,239, 269,260, 288,282, 301,306, 337,337, 321,376, 299,398, 253,421, 244,480],
		[8,0,217, 66,237, 106,252, 169,266, 208,249, 259,256, 299,255, 331,239, 371,225, 423,229, 473,251, 529,264, 571,252, 599,238, 642,230],
		[6,247,136, 196,135, 154,124, 116,114, 83,110, 55,90],
		[5,304,166, 340,147, 387,129, 403,104, 393,80],
		[6,469,247, 466,201, 483,170, 525,156, 560,134, 566,111, 554,93],
		[6,335,346, 375,359, 432,373, 481,390, 528,405, 575,419, 606,420],
		[5,252,421, 218,413, 173,410, 142,399, 109,385, 88,354],
		[4,156,266, 134,289, 153,331]
	]
}
const FARMS := [Rect2(30,48,110,57),Rect2(500,40,91,71)]
const FLOWERS := [Rect2(36,329,115,77),Rect2(367,281,224,91)]
const WEST_FARMS := [Rect2(93,328,80,38),Rect2(287,504,108,54)]
const ARCHES := {"north":Vector2(184,212),"south":Vector2(397,84),"west":Vector2(66,125),"valley":Vector2(62,437)}
const TEMPLE_STEP := Vector2(0,92)
const CAVE := Vector2(25,194)
const CROSSINGS := {"north":Rect2(5610,2475,690,605),"south":Rect2(4200,1660,600,378)}
const TRAIL_GATES := {
	"north_west":Rect2(450,2663,621,457),
	"south_west":Rect2(0,1492,414,418),
	"south_valley":Rect2(1455,3180,605,420),
	"west_north":Rect2(3975,0,585,513),
	"west_south":Rect2(3990,4100,570,460),
	"valley_south":Rect2(940,0,795,448)
}
# Unbuilt destinations have a signpost and a trailhead, but no crossing.
const POSTS := {
	"north":[["north_gion","Gion",772,355,-10,-6],["forest","Smiling Forest",786,35,-10,6],
		["rainbow","Rainbow City",376,386,-9,-7],["north_west","Western Grassland",114,389,7,-7]],
	"south":[["south_gion","Gion",586,246,-12,5],["rainbow","Rainbow City",264,31,10,11],
		["south_west","Western Grassland",31,223,11,6],["south_valley","Valley of Fear",256,444,-10,-6]],
	"west":[["veggie","Veggie",295,33,-12,6],["west_north","Northern Grassland",564,47,-11,-3],
		["rainbow","Rainbow City",576,201,-12,6],["west_south","Southern Grassland",572,565,-10,5],
		["sleepy","Sleepy Lake",221,568,-12,-5],["pineapple","Pineapple Hill",30,323,9,-10]],
	"valley":[["illium","Illium",129,688,-16,-7],["valley_south","Southern Grassland",199,39,-13,6]]
}
const GROVES := {
	"west":[[97,56],[210,58],[187,104],[329,134],[392,82],[493,57],[557,117],[64,193],[191,203],[236,261],[329,214],[448,207],[512,301],[409,409],[525,456],[326,485],[248,540],[146,541],[71,477],[98,418],[247,352],[555,507],[188,421]],
	"valley":[[133,57],[202,73],[214,142],[102,260],[243,307],[162,359],[198,402],[182,523],[143,562],[88,590],[175,575],[148,635]],
	"north":[[136,80],[248,83],[265,155],[370,129],[454,74],[530,127],[625,61],[751,116],[544,223],[665,182],[735,262],[486,288],[322,275],[196,291],[320,319]],
	"south":[[182,72],[360,81],[453,138],[98,185],[243,208],[409,200],[89,303],[208,328],[359,291],[519,316],[183,375],[445,418],[295,99]]
}
const FOREST := ["old_oak","elm","fir","crown"]
const TREES := ["old_oak","elm","fir","crown","scroll_oak","coco"]
const SHRUBS := ["hedge","azalea","daisy","stones"]
const NPCS := {
	"light_sage":["Loma","Light Witch","light_temple",Vector2(768,455),"witch","elf",2],
	"cleric_ryan":["Cleric Ryan","Cleric","west",Vector2(85,151)*UNIT,"keeper","human",1],
	"darami":["Darami","Grower","west",Vector2(341,486)*UNIT,"guide","elf",1],
	"agatha":["Agatha","Shepherd","west",Vector2(69,507)*UNIT,"resident","human",2],
	"molin":["Molin","Farmer","west",Vector2(182,369)*UNIT,"merchant","dwarf",1],
	"kawana":["Kawana","Scout","west",Vector2(142,57)*UNIT,"keeper","elf",2],
	"milka":["Milka","Messenger","west",Vector2(412,59)*UNIT,"guide","human",0],
	"ronnie":["Ronnie","Traveler","west",Vector2(491,61)*UNIT,"keeper","dwarf",0],
	"servo":["Servo","Lookout","valley",Vector2(144,64)*UNIT,"keeper","human",0],
	"mysterious_elder":["Mysterious Old Man","Hermit","valley",Vector2(240,119)*UNIT,"head","dwarf",0],
	"robin_thief":["Robin the Thief","Outlaw","valley",Vector2(82,242)*UNIT,"merchant","elf",1],
	"bulow":["Bulow","Sentry","valley",Vector2(98,416)*UNIT,"keeper","dwarf",0],
	"johnny":["Johnny","Courier","valley",Vector2(163,414)*UNIT,"merchant","human",1],
	"deputy_joe":["Deputy Joe","Deputy","valley",Vector2(190,452)*UNIT,"keeper","human",0],
	"captain_ron":["Captain Ron","Captain","valley",Vector2(101,460)*UNIT,"head","human",0],
	"babo":["Babo","Boatman","valley",Vector2(133,495)*UNIT,"merchant","dwarf",2],
	"abdula":["Abdula","Archaeologist","valley",Vector2(61,618)*UNIT,"head","elf",1],
	"catol":["Catol","Scout","valley",Vector2(177,561)*UNIT,"resident","human",2],
	"fife":["Fife","Piper","valley",Vector2(144,662)*UNIT,"guide","elf",1],
	"maur":["Maur","Quartermaster","guard_house",Vector2(763,450),"keeper","dwarf",1]
}
const TALK := {
	"cleric_ryan":"Loma teaches Light Magic inside the temple. Wait until you see the sunlight come through that window.",
	"darami":"I tie a ribbon to the tallest stalk in each row. By dusk the Night Eagles have stolen every one.",
	"agatha":"The king took my dog’s crown. Now he sits here guarding the only thing he has left.",
	"molin":"The flax grows just outside the fence. Try the field to the southeast if you came for grain.",
	"kawana":"A vulture claimed the next clearing for his court. He’s been waiting all morning for someone to bow.",
	"milka":"Take the northeast road to Northern Grassland. The southeast trail leads back to Southern Grassland.",
	"ronnie":"See that flash above the pond? I thought it was a fish until a Light Beetle landed on my hat.",
	"servo":"Stay on the sand if you want a quiet walk. The trees on your left hide an old cavern.",
	"mysterious_elder":"A Wisp followed me home last night. Every time I lit a candle it tried to blow it out.",
	"robin_thief":"Looking for your purse? You left it by the trail. I only borrowed its shadow.",
	"bulow":"Keep the gate clear. The north patrol just spotted a Black Bull on the ridge.",
	"johnny":"The valley narrows here. All the letters from the south pass through my hands.",
	"deputy_joe":"No Night Monkeys in the barracks. We’re still looking for the keys.",
	"captain_ron":"Follow the trail back north for Southern Grassland. The pass to Illium is closed.",
	"babo":"Fish in the pond to the north. I used to row here, before the reeds took over.",
	"abdula":"My friend hasn’t moved an inch since I found him. He’s a wonderful listener.",
	"catol":"There’s a glade near the south bend where the butterflies shine like stars.",
	"fife":"The pass is shut, but on a still night I can hear the bells from Illium.",
	"maur":"Captain Ron asked me to keep the stores under lock and key. Has anyone seen the keys?"
}
const WORK := {
	"west":{"farming":[105,365,-1],"rice":[372,513,1],"fishing":[409,349,-1],"fishing_2":[505,392,1],"hunting":[204,176,1],"hunting_2":[480,435,1]},
	"valley":{"fishing":[222,334,-1],"mining":[66,224,1],"mining_2":[142,640,-1],"hunting":[207,136,-1],"hunting_2":[207,478,-1]}
}
static var _masks := {}

static func arrival(region: String, from: String) -> Vector2:
	for door in CONNECTIONS.values():
		if door[0]==from and door[1]==region: return door[2]
	return HOME[region]

static func ponds(region: String) -> Array:
	var result: Array=[SHORE[region]]
	if region=="valley": result.append([57,479, 77,472, 84,476, 100,474, 116,481, 112,495, 92,499, 78,492, 64,500, 54,495])
	return result

static func pool(region: String, at: Vector2) -> Array:
	if region not in PACKS: return []
	var bands: Array = PACKS[region]
	var axis:=1 if region=="valley" else 0
	var column := floori(at[axis] * bands.size() / (SIZE[region][axis] * UNIT))
	return bands[clampi(column,0,bands.size()-1)]

static func wild_at(a, at: Vector2) -> bool:
	# Reuse the exact terrain mask that paints the trails and fields.
	if not Rect2(Vector2.ZERO,a.bounds).has_point(at) or not a.walkable(at): return false
	for border in a.crossings.values():
		if border.has_point(at): return false
	if at.distance_to(HOME[a.id]) < 140.: return false
	for door in CONNECTIONS.values():
		if door[1]==a.id and at.distance_to(door[2])<140.: return false
	for point in a.points.values():
		if at.distance_to(point.landing) < 130.: return false
	return mask(a.id).get_pixelv(Vector2i(at * 2. / UNIT)) == Color.BLACK

static func vertices(row: Array, start := 0) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in range(start,row.size(),2): line.append(Vector2(row[i],row[i+1])*UNIT)
	return line

static func _stamp(image: Image, at: Vector2, radius: int) -> void:
	# A rounded cap avoids seams at each bend of a road.
	for y in range(-radius,radius+1):
		var h := roundi(sqrt(radius*radius-y*y))
		image.fill_rect(Rect2i(roundi(at.x)-h,roundi(at.y)+y,h*2+1,1),Color.RED)

static func mask(region: String) -> Image:
	if region in _masks: return _masks[region]
	var size: Vector2i=Vector2i(SIZE[region])*2
	var image:=Image.create_empty(size.x,size.y,false,Image.FORMAT_RGB8)
	if region in ["south","west"]:
		for rect in (FARMS if region=="south" else WEST_FARMS): image.fill_rect(Rect2i(rect.position*2,rect.size*2),Color.BLUE)
	for road in ROADS[region]:
		var line:=vertices(road,1)
		for i in range(1,line.size()):
			var a:=line[i-1]*2./UNIT
			var b:=line[i]*2./UNIT
			var steps:=ceili(a.distance_to(b)/5.)
			for j in steps+1: _stamp(image,a.lerp(b,float(j)/steps),road[0]*2)
	for polygon in ponds(region):
		var shore:=vertices(polygon)
		for x in size.x:
			var bank := PackedVector2Array([Vector2(x+.5,-1)*UNIT*.5,Vector2(x+.5,size.y+1)*UNIT*.5])
			var cuts:=Geometry2D.intersect_polyline_with_polygon(bank,shore)
			for cut in cuts:
				var y:=roundi(minf(cut[0].y,cut[-1].y)*2./UNIT)
				var h:=roundi(absf(cut[-1].y-cut[0].y)*2./UNIT)
				if h>0: image.fill_rect(Rect2i(x,y,1,h),Color.GREEN)
	_masks[region]=image
	return image

static func _temple(a, key: String) -> void:
	var at:Vector2=ARCHES[a.id]*UNIT
	a._point(key,a.TITLES[key],at,Vector2(334,322),TEMPLE_STEP,"door")
	a.points[key].front=at-Vector2(0,272)
	a._block(at-Vector2(0,83),Vector2(309,170))
	a.thresholds[key]=Rect2(at+Vector2(-58,6),Vector2(116,40))
	a.scenery.append({"kind":key,"pos":at,"width":384,"monument":true})
	if key!="guard_house": _frame_temple(a)

static func build(a) -> void:
	var id: String=a.id
	var north:=id=="north"
	a.bounds=SIZE[id]*UNIT
	a.floor_outline=vertices(FLOOR[id])
	for post in POSTS[id]:
		var at:=Vector2(post[2],post[3])*UNIT
		var enter: bool=post[0] in TRAIL_GATES or post[0]==RETURN[id]
		a._point(post[0],post[1],at,Vector2(95,99),Vector2(post[4],post[5])*UNIT,"door" if enter else "site")
		if not enter: a.points[post[0]].description="The road to %s is closed."%post[1]
		elif post[0] in TRAIL_GATES: a.crossings[post[0]]=TRAIL_GATES[post[0]]
		else: a.crossings[post[0]]=CROSSINGS[id]
		a._add("sign",at.x,at.y,84,Vector2(46,23),post[4]>0)
	if id in WORK:
		_frontier(a)
	elif north:
		_temple(a,"earth_temple")
		var maze:=CAVE*UNIT
		a._point("maze","Slime Maze",maze,Vector2(401,297),Vector2(271,-61),"site")
		a.points.maze.description="The cavern is sealed. A faint light glimmers between the stones."
		a.points.maze.front=maze+Vector2(117,-211)
		a._block(maze-Vector2(0,83),Vector2(360,173))
		a.scenery.append({"kind":"maze","pos":maze,"width":410,"monument":true})
		a._add("dome_hut",89*UNIT,357*UNIT,219,Vector2(155,64))
		a._add("dome_hut",434*UNIT,66*UNIT,206,Vector2(155,64))
		a._add("stores",66*UNIT,351*UNIT,111,Vector2(74,50))
		for x in [44,55,66,77,88,99,110,121,132,143]:
			a._add("curl_fence",x*UNIT,329*UNIT,86,Vector2(80,20))
		for at in [Vector2(123,343),Vector2(448,74),Vector2(651,238)]:
			a._add("cedar_lantern",at.x*UNIT,at.y*UNIT,58,Vector2(18,14))
	else:
		_temple(a,"fire_temple")
		a._add("farm",556*UNIT,86*UNIT,264,Vector2(194,102))
		a._add("fruit",53*UNIT,86*UNIT,157,Vector2(119,65))
		a._add("wares",588*UNIT,415*UNIT,155,Vector2(110,65))
		a._add("stores",605*UNIT,414*UNIT,87,Vector2(54,36))
		for plot in FARMS:
			for i in floori(plot.size.x/11.0):
				var p:Vector2=(plot.position+Vector2(6+i*11,0))*UNIT
				a._add("fence",p.x,p.y,85,Vector2(80,20))
				if absf(p.x/UNIT-(83 if plot.position.x<200 else 564))>14:
					a._add("fence",p.x,p.y+plot.size.y*UNIT,85,Vector2(80,20))
	if id in ["north","south"]: _trail_details(a)
	_grow(a)
	_rim(a)

static func _monument(a, key:String, x:float, y:float, width:float, title:="", text:="") -> void:
	var at:=Vector2(x,y)*UNIT
	a.scenery.append({"kind":key,"pos":at,"width":width,"monument":true})
	a._block(at-Vector2(0,width*.13),Vector2(width*.81,width*.31))
	if title.is_empty(): return
	var h:float=width*{"vulture_king":1.46,"skeleton":1.21}.get(key,1.0)
	var approach:=Vector2(0,72) if key=="rat_cavern" else Vector2(85,37)
	a._point(key,title,at,Vector2(width*.89,h),approach,"site")
	a.points[key].front=at-Vector2(0,h-37)
	a.points[key].description=text

static func _frontier(a) -> void:
	# The old shorelines lie outside their floor outlines. Interior ponds
	# need collision at each bank, following the same mask as the water.
	for plan in ponds(a.id):
		var poly:=vertices(plan)
		for y in range(0,int(a.bounds.y),12):
			var sample:=PackedVector2Array([Vector2(-1,y+6),Vector2(a.bounds.x+1,y+6)])
			for span in Geometry2D.intersect_polyline_with_polygon(sample,poly):
				a.blocks.append(Rect2(minf(span[0].x,span[-1].x)-4,y,absf(span[-1].x-span[0].x)+8,12.1))
	for key in WORK[a.id]:
		var row:Array=WORK[a.id][key]
		var at:=Vector2(row[0],row[1])*UNIT
		a._point(key,key.capitalize(),at,Vector2(55,55),Vector2(91*row[2],22),"work")
		a._block(at,Vector2(22,14))
	if a.id=="west":
		_temple(a,"light_temple")
		_monument(a,"shepherd_dog",106,541,93,"Evil Shepherd Dog","The dog bares his teeth. Then his tail starts wagging. A very clean bone rests beneath his paws.")
		_monument(a,"vulture_king",164,126,101,"Evil Vulture King","You may approach the royal stump. Leave one shiny thing at the foot of the throne.")
		_monument(a,"camp",193,167,181)
		a._add("dome_hut",537*UNIT,377*UNIT,242,Vector2(164,72))
		a._add("stores",553*UNIT,383*UNIT,92,Vector2(48,23))
		a._add("fruit",318*UNIT,495*UNIT,142,Vector2(93,39))
		for plot in WEST_FARMS:
			for i in floori(plot.size.x/11.):
				var p:Vector2=(plot.position+Vector2(6+i*11,0))*UNIT
				if absf(p.x/UNIT-371.)>12:
					a._add("curl_fence",p.x,p.y,88,Vector2(77,16))
				if absf(p.x/UNIT-105.)>15 and absf(p.x/UNIT-341.)>13:
					a._add("curl_fence",p.x,p.y+plot.size.y*UNIT,88,Vector2(77,16))
		a._add("hedge",73*UNIT,525*UNIT,106)
		a._add("daisy",83*UNIT,527*UNIT,74)
		a._add("azalea",185*UNIT,130*UNIT,94)
		a._add("stones",177*UNIT,127*UNIT,103)
	else:
		_temple(a,"guard_house")
		_monument(a,"rat_cavern",53,127,343,"Rat Cavern","A trail of tiny footprints vanishes beneath the rocks. The passage is sealed.")
		_monument(a,"skeleton",80,609,93,"Skeleton","The watchman has fallen asleep on duty. A sprig of mint has taken root in his helmet.")
		_monument(a,"ore_cart",57,213,129)
		_monument(a,"camp",213,464,153)
		# Close the narrow corners behind the buildings by hand. These trunks
		# sit outside the walkable contour, leaving both entrances unobstructed.
		for row in [[6,98,283],[36,86,261],[63,83,300],[89,97,245],[14,119,287],[30,104,227],[69,99,211],[10,145,227],
				[8,372,327],[38,374,322],[64,371,272],[92,366,260],[15,395,286],[47,397,281],[10,414,293],[21,433,230]]:
			a._add(FOREST[(row[0]+row[1])%4],row[0]*UNIT,row[1]*UNIT,row[2])
			a.scenery[-1].tint=Color(.82,.92,.94)
		for row in [[29,120,134],[69,108,112],[76,117,91],[43,95,162],[27,430,88],[50,451,113],[87,435,80],[97,495,77],[194,357,86]]:
			a._add("hedge" if row[0]%3 else "daisy",row[0]*UNIT,row[1]*UNIT,row[2])
		# A fortified bottleneck with a clear opening in the patrol road.
		for x in [71,82,93,104,153,164,175,186,197,208]:
			a._add("fence",x*UNIT,403*UNIT,90,Vector2(81,20))
		for x in [110,147]:
			a._add("cedar_lantern",x*UNIT,404*UNIT,47,Vector2(20,14))
		a._add("wares",195*UNIT,437*UNIT,143,Vector2(80,37))
		for row in [[29,133,103],[42,141,82],[91,119,169],[62,216,89],[60,229,112],[156,639,128],[148,643,69],[288,317,136],[242,343,80],[51,595,139],[203,549,131]]:
			a._add("stones",row[0]*UNIT,row[1]*UNIT,row[2],Vector2(row[2]*.6,row[2]*.3))
		a._add("daisy",86*UNIT,616*UNIT,61)

static func _frame_temple(a) -> void:
	var origin:Vector2=ARCHES[a.id]*UNIT
	for side in [-1,1]:
		var p:=origin+Vector2(side*254,-79)
		a._add("coco" if a.id=="south" else "scroll_oak",p.x,p.y,230 if a.id=="south" else 307,Vector2(41,27),side>0)
		a._add("azalea" if a.id=="north" else "daisy",p.x-side*40,p.y+18,111)
		a._add("stones",p.x+side*37,p.y+26,82)
		a._add("hedge",origin.x+side*171,origin.y+6,82)

static func _trail_details(a) -> void:
	if a.id=="north":
		# A broken spur of the western ridge descends into a little copse.
		# Keep the north edge of the spur below the steps and the path.
		var maze:=CAVE*UNIT
		for rock in [[86,103,157],[188,133,164],[239,201,107],[282,171,166],[365,147,77],[440,222,104],[264,429,119]]:
			a._add("stones",maze.x+rock[0],maze.y+rock[1],rock[2],Vector2(rock[2]*.52,rock[2]*.23),rock[0]%2==0)
		a._add("daisy",maze.x+353,maze.y+174,97)
		for tree in [["crown",197,325,243],["old_oak",352,407,210],["elm",143,481,213],["fir",241,497,139]]:
			a._add(tree[0],maze.x+tree[1],maze.y+tree[2],tree[3],Vector2(49,22),tree[1]%2==0)
		a._add("azalea",maze.x+371,maze.y+441,119)
		a._add("daisy",maze.x+226,maze.y+338,86)
		for pair in [[491,202],[470,236],[434,212]]:
			var p:=Vector2(pair[0],pair[1])*UNIT
			a._add("daisy",p.x,p.y,82)
			a._add("stones",p.x-41,p.y+9,62)
		a._add("sign",490*UNIT,203*UNIT,67,Vector2(39,19))
		a._add("scroll_oak",503*UNIT,207*UNIT,198,Vector2(46,30))
		a._add("scroll_oak",435*UNIT,166*UNIT,229,Vector2(56,26))
	else:
		a._add("sign",303*UNIT,236*UNIT,66,Vector2(44,19))
		a._add("daisy",319*UNIT,232*UNIT,78)
		a._add("coco",311*UNIT,230*UNIT,246,Vector2(44,17))
		a._add("coco",583*UNIT,82*UNIT,233,Vector2(52,26))
		a._add("hedge",579*UNIT,86*UNIT,108)
		a.scenery.append({"kind":"harvest","pos":Vector2(530,88)*UNIT,"width":139,"monument":true})
		a._block(Vector2(530,86)*UNIT,Vector2(106,44))
		a._add("cedar_lantern",542*UNIT,97*UNIT,42,Vector2(14,9))
		a._add("daisy",604*UNIT,406*UNIT,100)
		a._add("coco",614*UNIT,408*UNIT,213,Vector2(46,20))

static func _grow(a) -> void:
	var id:String=a.id
	var rng:=RandomNumberGenerator.new()
	rng.seed={"north":17719,"south":763311,"west":34587,"valley":85495}[id]
	var img:=mask(id)
	var layout: Array = []
	var boundary:=a.floor_outline as PackedVector2Array
	for g in GROVES[id]:
		var v:=Vector2(g[0],g[1])
		match id:
			"north","west": layout.append([v,rng.randi_range(355,503),"scroll_oak"])
			"south": layout.append([v,rng.randi_range(203,254),"coco"])
			_: layout.append([v,rng.randi_range(149,204),FOREST[rng.randi_range(0,3)]])
		for j in 5:
			var p:=v+Vector2.from_angle(j*TAU/5+rng.randf())*rng.randf_range(12,22)
			var big:=id=="north" and j in [1,4]
			layout.append([p,rng.randi_range(121,177) if big else rng.randi_range(46,98),TREES[rng.randi_range(0,3)] if big else SHRUBS[rng.randi_range(0,3)]])
	# Low foliage and isolated copses pick out the bends without fencing in
	# the open lanes. Reserve both approaches to every gate before planting.
	for i in (322 if id=="north" else 277):
		var p:=Vector2(rng.randf_range(28,SIZE[id].x-28),rng.randf_range(27,SIZE[id].y-18))
		if i%8==0 and id=="south": layout.append([p,rng.randi_range(190,261),"coco"])
		elif i%12==0 and id in ["north","west"]: layout.append([p,rng.randi_range(329,406),"scroll_oak"])
		elif i%4==0: layout.append([p,rng.randi_range(55,75),"lily_sprout"])
		else: layout.append([p,rng.randi_range(28,76),SHRUBS[rng.randi_range(0,3)]])
	var occupied: Array[Rect2]=[]
	for key in a.points:
		var point:Dictionary=a.points[key]
		occupied.append(point.hit.grow(56))
		occupied.append(Rect2(point.landing-Vector2(50,50),Vector2(100,100)))
	occupied.append(Rect2(HOME[id]-Vector2(67,67),Vector2(134,134)))
	for row in NPCS.values():
		if row[2]==id: occupied.append(Rect2(row[3]-Vector2(58,97),Vector2(116,192)))
	for route in CONNECTIONS.values():
		if route[1]==id: occupied.append(Rect2(route[2]-Vector2(78,78),Vector2(156,156)))
	for rect in a.blocks: occupied.append(rect.grow(30))
	for entry in layout:
		var p:Vector2=entry[0]
		var w:float=entry[1]
		var tree:bool=entry[2] in TREES
		if p.x<0 or p.y<0 or p.x>=SIZE[id].x or p.y>=SIZE[id].y: continue
		if img.get_pixelv(Vector2i(p*2.))!=Color.BLACK: continue
		if tree and id=="south" and p.distance_to(Vector2(580,419))<32: continue
		if tree and p.distance_to(ARCHES[id]+Vector2(0,25))<22: continue
		var at:=p*UNIT
		if not Geometry2D.is_point_in_polygon(at,boundary): continue
		var footprint:=Vector2(w*.58,w*.39)
		var rect:=Rect2(at-footprint*.5,footprint)
		if occupied.any(func(other): return other.intersects(rect)): continue
		if tree:
			var canopy:=Rect2(at-Vector2(w*.46,w*.83),Vector2(w*.92,w*.83))
			if occupied.any(func(other): return other.intersects(canopy)): continue
		occupied.append(rect)
		a._add(entry[2],at.x,at.y,w,Vector2(w*.24,w*.105) if tree else Vector2.ZERO,rng.randf()<.5)
		a.scenery[-1].tint=Color(rng.randf_range(.91,1.08),rng.randf_range(.94,1.03),rng.randf_range(.9,1.12))

# Place interlocking canopies on both sides of the tree line. The walkable
# contour already blocks movement, so these trees need no extra collision.
static func _rim(a) -> void:
	var rim_start:int=a.scenery.size()
	var rng:=RandomNumberGenerator.new()
	rng.seed=33147 if a.id=="north" else 7193
	var boundary:PackedVector2Array=a.floor_outline
	var north:bool=a.id=="north"
	for i in boundary.size():
		var start:=boundary[i-1]/UNIT
		var end:=boundary[i]/UNIT
		# Keep the shorelines clear. The northern edge is open water.
		if north and maxf(start.y,end.y)<=57: continue
		if a.id=="south" and minf(start.x,end.x)>555 and maxf(start.y,end.y)>408: continue
		var outward:=start.direction_to(end).orthogonal()
		var steps:=ceili(start.distance_to(end)/13.5)
		for j in steps:
			for row in 2:
				var p:=start.lerp(end,(j+row*.5)/steps)
				p+=outward*(row*16.+rng.randf_range(0,4))
				p.y+=rng.randf_range(1,5)
				if north and p.x<60 and p.y>159 and p.y<225: continue
				if a.id=="valley":
					if p.x<92 and (p.y>84 and p.y<171 or p.y>375 and p.y<454): continue
					if p.x>228 and p.y>307 and p.y<366: continue
				if a.id=="west" and p.x<91 and p.y>99 and p.y<142: continue
				# All signposted roads retain an opening through both ranks.
				var clear_way:=false
				for sign in POSTS[a.id]:
					var gap:=Vector2(sign[2],sign[3])
					var offset:=(p-gap).abs()
					if (offset.x<17 and offset.y<35) or (offset.x<42 and offset.y<19):
						clear_way=true
						break
				if clear_way: continue
				var width:=rng.randf_range(185,236) if row==0 else rng.randf_range(253,318)
				var key:String=FOREST[rng.randi_range(0,3)]
				if a.id in ["south","north"] and not row:
					key="grass_bluff"
					width=rng.randf_range(167,204)
				elif a.id=="south" and row:
					key="coco" if j%3==0 else "grass_bluff"
				a._add(key,p.x*UNIT,p.y*UNIT,width,Vector2.ZERO,rng.randf()<.5)
				var shade:=rng.randf_range(.78,.92) if row else rng.randf_range(.94,1.06)
				a.scenery[-1].tint=Color(shade,shade,shade+rng.randf_range(.03,.09))
	if a.id=="valley":
		# Deep woods beyond the winding trail fill the wide mountain shoulders.
		for y in range(11,735,23):
			for x in range(1,364,28):
				var at:Vector2=Vector2(x+rng.randf_range(-7,7),y+rng.randf_range(-6,6))*UNIT
				if Geometry2D.is_point_in_polygon(at,boundary): continue
				if at.x<104*UNIT and (y>65 and y<179 or y>372 and y<452): continue
				var clearance:=INF
				for j in boundary.size(): clearance=minf(clearance,Geometry2D.get_closest_point_to_segment(at,boundary[j-1],boundary[j]).distance_to(at))
				if clearance<163: continue
				a._add(FOREST[rng.randi_range(0,3)],at.x,at.y,rng.randi_range(251,334),Vector2.ZERO,rng.randf()<.5)
				var depth:=clampf(.99-clearance*.00054,.59,.84)
				a.scenery[-1].tint=Color(depth*.84,depth,depth+.11)
	_trim_rim(a,rim_start)

# A tree rooted outside the path can still hide a person or a work site
# under its crown. Only trim trees in front of the feature, never behind it.
static func _trim_rim(a, first:int) -> void:
	var clearings:Array[Rect2]=[]
	for point in a.points.values():
		clearings.append(point.hit.grow(4))
		clearings.append(Rect2(point.landing-Vector2(31,112),Vector2(62,112)))
	for npc in NPCS.values():
		if npc[2]==a.id: clearings.append(Rect2(npc[3]-Vector2(36,103),Vector2(72,155)))
	if a.id=="valley":
		clearings.append(Rect2(Vector2(49,104)*UNIT,Vector2(76,22)*UNIT))
		clearings.append(Rect2(Vector2(49,191)*UNIT,Vector2(137,165)))
	for i in range(a.scenery.size()-1,first-1,-1):
		var prop:Dictionary=a.scenery[i]
		var ratio:=1.33 if prop.kind=="fir" else 1.04
		var width:float=prop.width
		var at:Vector2=prop.pos
		for box in clearings:
			if at.y<box.end.y or at.y-box.end.y>=width*ratio: continue
			var dx:=maxf(box.position.x-at.x,at.x-box.end.x)
			width=minf(width,maxf(2*dx,(at.y-box.end.y)/ratio))
		if width<79: a.scenery.remove_at(i)
		else: prop.width=width
