extends RefCounted
## The two survey plans use different aspect ratios. All coordinates are in
## plan units, including the shoreline, map overlays and walking routes.
const UNIT := 7.5
const HOME := {"north":Vector2(735,335)*UNIT,"south":Vector2(550,254)*UNIT}
const RETURN := {"north":"north_gion","south":"south_gion"}
const SIZE := {"north":Vector2(840,416),"south":Vector2(640,480)}
const FLOOR := {
	"north":[25,56, 68,42, 118,47, 165,36, 222,44, 275,40, 328,50, 409,44, 461,32, 499,39, 577,32, 625,38, 682,30, 726,41, 787,31, 826,15, 812,85, 817,133, 805,190, 817,257, 808,315, 827,384, 813,399, 777,379, 694,365, 598,374, 527,364, 449,373, 396,371, 378,402, 354,401, 355,366, 299,381, 216,373, 150,386, 118,404, 74,401, 18,377, 24,321, 37,274, 46,210, 28,179, 43,142, 28,94],
	"south":[22,43, 45,25, 112,36, 168,21, 247,28, 268,10, 289,24, 349,22, 440,31, 526,15, 583,21, 613,42, 620,120, 608,166, 626,232, 629,272, 607,323, 618,382, 599,423, 563,439, 492,444, 431,436, 361,452, 278,437, 251,468, 231,468, 209,443, 168,435, 109,427, 52,436, 19,418, 20,343, 34,289, 12,250, 12,210, 32,175, 17,95]
}
const SHORE := {
	"north":[0,0,811,0, 749,13, 691,9, 641,22, 574,16, 495,24, 457,17, 402,32, 340,37, 280,22, 224,30, 172,21, 113,33, 64,26, 0,39],
	"south":[640,395,640,480,527,480, 541,459, 569,449, 579,440, 599,436, 615,425, 615,412]
}
# Half width, followed by consecutive trail vertices.
const ROADS := {
	"north":[
		[10,849,409, 787,365, 728,334, 654,299, 595,274, 529,238, 468,211, 418,192, 335,167, 271,126, 239,119, 212,91, 161,69, 128,70],
		[10,844,5, 791,31, 732,59, 665,90, 613,126, 555,153, 517,182, 468,211, 435,239, 395,269, 367,308, 365,357, 366,416],
		[6,370,345, 334,329, 289,324, 254,307, 272,279, 251,256, 213,244, 183,217, 120,190, 60,183],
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
const ARCHES := {"north":Vector2(184,212),"south":Vector2(397,84)}
# Roads beyond the two playable regions are signposted only.
const POSTS := {
	"north":[["north_gion","Gion",772,355,-10,-6],["forest","Smiling Forest",786,35,-10,6],
		["rainbow","Rainbow City",376,386,-9,-7],["west","Western Grasslands",114,389,7,-7]],
	"south":[["south_gion","Gion",586,246,-12,5],["rainbow","Rainbow City",264,31,10,11],
		["west","Western Grasslands",31,223,11,6],["valley","Valley of Fear",256,444,-10,-6]]
}
const GROVES := {
	"north":[[136,80],[248,83],[265,155],[370,129],[454,74],[530,127],[625,61],[751,116],[544,223],[665,182],[735,262],[486,288],[322,275],[196,291],[320,319]],
	"south":[[182,72],[360,81],[453,138],[98,185],[243,208],[409,200],[89,303],[208,328],[359,291],[519,316],[183,375],[445,418],[295,99]]
}
const TREES := ["old_oak","elm","fir","crown"]
const SHRUBS := ["hedge","azalea","daisy","stones"]
static var _masks := {}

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
	if region=="south":
		for rect in FARMS: image.fill_rect(Rect2i(rect.position*2,rect.size*2),Color.BLUE)
	for road in ROADS[region]:
		var line:=vertices(road,1)
		for i in range(1,line.size()):
			var a:=line[i-1]*2./UNIT
			var b:=line[i]*2./UNIT
			var steps:=ceili(a.distance_to(b)/5.)
			for j in steps+1: _stamp(image,a.lerp(b,float(j)/steps),road[0]*2)
	var shore:=vertices(SHORE[region])
	for x in size.x:
		var bank := PackedVector2Array([Vector2(x+.5,-1)*UNIT*.5,Vector2(x+.5,size.y+1)*UNIT*.5])
		var cuts:=Geometry2D.intersect_polyline_with_polygon(bank,shore)
		for cut in cuts:
			var y:=roundi(minf(cut[0].y,cut[-1].y)*2./UNIT)
			var h:=roundi(absf(cut[-1].y-cut[0].y)*2./UNIT)
			if h>0: image.fill_rect(Rect2i(x,y,1,h),Color.GREEN)
	_masks[region]=image
	return image

static func _landmark(a, key: String, title: String, where: Vector2, width: float, height: float, message: String) -> void:
	var at:=where*UNIT
	a._point(key,title,at,Vector2(width,height),Vector2(0,64),"site")
	a.points[key].description=message
	a.points[key].front=at-Vector2(0,height-50)
	a._block(at-Vector2(0,33),Vector2(width*.89,92))
	a.scenery.append({"kind":key,"pos":at,"width":width,"monument":true})

static func build(a) -> void:
	var id: String=a.id
	var north:=id=="north"
	a.bounds=SIZE[id]*UNIT
	a.floor_outline=vertices(FLOOR[id])
	for post in POSTS[id]:
		var at:=Vector2(post[2],post[3])*UNIT
		var enter: bool=post[0]==RETURN[id]
		a._point(post[0],post[1],at,Vector2(95,99),Vector2(post[4],post[5])*UNIT,"door" if enter else "site")
		if not enter: a.points[post[0]].description="The road to %s is closed."%post[1]
		else: a.thresholds[post[0]]=Rect2(a.points[post[0]].landing-Vector2(32,24),Vector2(64,48))
		a._add("sign",at.x,at.y,84,Vector2(46,23),post[4]>0)
		if enter: a._add("cedar_lantern",at.x+55,at.y-7,56,Vector2(16,14))
	if north:
		_landmark(a,"earth_temple","Earth Temple",ARCHES[id],242,259,"The carved leaves catch the morning dew. A trail winds south toward the old orchard.")
		_landmark(a,"maze","Slime Maze",Vector2(56,182),238,211,"The cavern is sealed. A faint light glimmers between the stones.")
		a._add("wares",89*UNIT,357*UNIT,182,Vector2(126,63))
		a._add("stores",66*UNIT,351*UNIT,111,Vector2(74,50))
		for x in [44,55,66,77,88,99,110,121,132,143]:
			a._add("fence",x*UNIT,329*UNIT,85,Vector2(80,20))
		for at in [Vector2(123,343),Vector2(448,74),Vector2(651,238)]:
			a._add("cedar_lantern",at.x*UNIT,at.y*UNIT,58,Vector2(18,14))
	else:
		_landmark(a,"fire_temple","Fire Temple",ARCHES[id],270,257,"The brazier burns day and night. The fields below grow warm in its light.")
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
	_frame_temple(a)
	_trail_details(a)
	_grow(a)

static func _frame_temple(a) -> void:
	var north:bool=a.id=="north"
	var origin:Vector2=ARCHES[a.id]*UNIT
	for side in [-1,1]:
		var p:=origin+Vector2(side*203,-79)
		a._add("old_oak" if north else "sakura",p.x,p.y,218,Vector2(41,27),side>0)
		a._add("azalea" if north else "daisy",p.x-side*40,p.y+18,111)
		a._add("stones",p.x+side*37,p.y+26,82)
		a._add("hedge",origin.x+side*144,origin.y+6,82)

static func _trail_details(a) -> void:
	if a.id=="north":
		var maze:=Vector2(56,182)*UNIT
		for i in 7:
			var at:=maze+Vector2(-178+i*59,-85+16*absf(3-i))
			a._add("stones",at.x,at.y,106+20*(i%2))
			a._add("hedge",at.x-12,at.y-40,85)
		for side in [-1,1]:
			a._add("fir",maze.x+side*158,maze.y-22,178,Vector2(28,18),side>0)
			a._add("azalea",maze.x+side*115,maze.y+2,76)
		for pair in [[491,202],[470,236],[434,212]]:
			var p:=Vector2(pair[0],pair[1])*UNIT
			a._add("daisy",p.x,p.y,82)
			a._add("stones",p.x-41,p.y+9,62)
		a._add("sign",490*UNIT,203*UNIT,67,Vector2(39,19))
		a._add("crown",503*UNIT,207*UNIT,192,Vector2(46,30))
		a._add("old_oak",450*UNIT,177*UNIT,229,Vector2(56,26))
	else:
		a._add("sign",294*UNIT,236*UNIT,66,Vector2(44,19))
		a._add("daisy",287*UNIT,236*UNIT,78)
		a._add("sakura",300*UNIT,234*UNIT,160,Vector2(44,17))
		a._add("old_oak",583*UNIT,82*UNIT,233,Vector2(52,26))
		a._add("hedge",579*UNIT,86*UNIT,108)
		a.scenery.append({"kind":"harvest","pos":Vector2(530,88)*UNIT,"width":139,"monument":true})
		a._block(Vector2(530,86)*UNIT,Vector2(106,44))
		a._add("cedar_lantern",542*UNIT,97*UNIT,42,Vector2(14,9))
		a._add("daisy",604*UNIT,406*UNIT,100)
		a._add("old_oak",614*UNIT,408*UNIT,155,Vector2(46,20))

static func _grow(a) -> void:
	var id:String=a.id
	var rng:=RandomNumberGenerator.new()
	rng.seed=17719 if id=="north" else 763311
	var img:=mask(id)
	var layout: Array = []
	var boundary:=a.floor_outline as PackedVector2Array
	for i in boundary.size():
		var from:=boundary[i-1]/UNIT
		var to:=boundary[i]/UNIT
		if id=="north" and maxf(from.y,to.y)<=57: continue
		if id=="south" and from.x>=599 and from.y>380: continue
		var n:=ceili(from.distance_to(to)/19.)
		for j in n:
			var p:=from.lerp(to,float(j)/n)+Vector2(rng.randf_range(-4,4),rng.randf_range(-5,5))
			layout.append([p,rng.randi_range(175,271),TREES[rng.randi_range(0,3)]])
	for g in GROVES[id]:
		var v:=Vector2(g[0],g[1])
		layout.append([v,rng.randi_range(171,238),["sakura","crown","elm","old_oak"][rng.randi_range(0,3)]])
		for j in 5:
			var p:=v+Vector2.from_angle(j*TAU/5+rng.randf())*rng.randf_range(12,22)
			var big:=id=="north" and j in [1,4]
			layout.append([p,rng.randi_range(121,177) if big else rng.randi_range(46,98),TREES[rng.randi_range(0,3)] if big else SHRUBS[rng.randi_range(0,3)]])
	# Low foliage and isolated copses pick out the bends without fencing in
	# the open lanes. Reserve both approaches to every gate before planting.
	for i in (322 if id=="north" else 277):
		var p:=Vector2(rng.randf_range(28,SIZE[id].x-28),rng.randf_range(27,SIZE[id].y-18))
		var tall:=i%8==0
		layout.append([p,rng.randi_range(107,167) if tall else rng.randi_range(28,76),TREES[rng.randi_range(0,3)] if tall else SHRUBS[rng.randi_range(0,3)]])
	var occupied: Array[Rect2]=[]
	for key in a.points:
		var point:Dictionary=a.points[key]
		occupied.append(point.hit.grow(56))
		occupied.append(Rect2(point.landing-Vector2(50,50),Vector2(100,100)))
	occupied.append(Rect2(HOME[id]-Vector2(67,67),Vector2(134,134)))
	for rect in a.blocks: occupied.append(rect.grow(30))
	for entry in layout:
		var p:Vector2=entry[0]
		var w:float=entry[1]
		var tree:bool=entry[2] in TREES
		if p.x<0 or p.y<0 or p.x>=SIZE[id].x or p.y>=SIZE[id].y: continue
		if img.get_pixelv(Vector2i(p*2.))!=Color.BLACK: continue
		if tree and id=="south" and p.distance_to(Vector2(580,419))<32: continue
		var at:=p*UNIT
		if not tree and not Geometry2D.is_point_in_polygon(at,boundary): continue
		var footprint:=Vector2(w*.58,w*.39)
		var rect:=Rect2(at-footprint*.5,footprint)
		if occupied.any(func(other): return other.intersects(rect)): continue
		occupied.append(rect)
		a._add(entry[2],at.x,at.y,w,Vector2(w*.24,w*.105) if tree else Vector2.ZERO,rng.randf()<.5)
		a.scenery[-1].tint=Color(rng.randf_range(.91,1.08),rng.randf_range(.94,1.03),rng.randf_range(.9,1.12))
