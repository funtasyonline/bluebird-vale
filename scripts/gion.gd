extends RefCounted
## Layout coordinates use pixels of the supplied 479-square plan, top left origin.
## Pin centers and ground-level approaches are deliberately independent.
const UNIT := 64.0 / 4.8
const TILE := Vector2(64,16)
const Species = preload("res://scripts/pet_stats.gd")
const HABITATS = {
	"wood_rat":Vector2(102,418), "metal_slug":Vector2(383,53),
	"water_spider":Vector2(320,399), "fire_beetle":Vector2(143,402),
	"earth_slime":Vector2(62,341), "light_bull":Vector2(80,202), "dark_sheep":Vector2(266,61)
}
const HOME := Vector2(37,194) * TILE
const FOUNTAIN := Vector2(240,239)
const WORK_TITLES := {
	"farming":"Sunlit Orchard", "fishing":"Lily Pond", "harvesting":"Herb Garden",
	"hunting":"Clover Meadow", "wool":"Sheepfold", "rice":"Rice Field", "woodcutting":"Crown Grove"
}
const WORK_SITES := {
	"farming":Vector2(244.8,72), "fishing":Vector2(359,352), "harvesting":Vector2(88,130),
	"hunting":Vector2(53,403), "wool":Vector2(144,120), "rice":Vector2(360,120), "woodcutting":Vector2(126,368)
}
const PINS := [
	# Pin x/y, label, model, width, approach in town coordinates where known.
	# Door openings occupy different fractions of each drawing. These widths
	# give ~92–100 units of headroom for the 76-unit standing traveler.
	[158,107,"Ahmi's House","leaf",371],
	[213,118,"Cloudie's House","leaf",371],
	[270,115,"Butcher","butcher",434,55,102],
	[303,127,"Farmhouse","farm",364,61,114],
	[327,141,"Tailor","tailor",343,67,126],
	[351,159,"Cukaroo's House","leaf",371],
	[162,155,"Kemmy's House","leaf",371],
	[205,165,"Tavern","tavern",391,43,142],
	[114,225,"Store","wares",202,24,194],
	[177,222,"Town Center","council",484,37,194],
	[301,226,"Deli","deli",379,63,194],
	[336,226,"Healer","healer",377,70,194],
	[369,226,"Ravel's House","leaf",371],
	[147,277,"Carpenter","carpenter",411,32,237],
	[170,301,"Armory","armorer",358,35,257],
	[202,317,"Blacksmith","smith",390,41,271],
	[286,281,"Seth's House","leaf",371],
	[345,314,"Fish Market","fish",356,72,265],
	[367,271,"Turkey's House","leaf",371],
	[151,460,"Southern Grassland","sign",86,34,388],
	[31,19,"Northern Grassland","sign",86,10,30],
	[444,442,"Frog Swamp","sign",86,94,373],
	[73,53,"Teleporter","portal",208,16,48],
	[432,16,"Nicholas Steppe","sign",86],
	[26,169,"Lovely Skies","portal",172]
]
const NOTES := [
	"Ahmi is tending the sheep in the pasture to the west.",
	"Cloudie left a basket of apples here for the farmhands.",
	"The butcher is taking deliveries behind the farmhouse.",
	"Rows of young seedlings run east to the orchard.",
	"Spools of dyed wool dry in the sunshine outside the tailor's shop.",
	"A little bell above the door rings in the breeze.",
	"The path east leads to the tavern. Follow the paving south for the store.",
	"The taproom smells of honey and fresh bread.",
	"Travel supplies are on display. Visit the healer east of the fountain to restock.",
	"", "The baker has put a batch of rolls in the window.", "",
	"Fishing nets hang by the door. The pond is south of here.",
	"Fresh shavings curl around the doorstep. The armorer is just down the lane.",
	"A polished helmet catches the sun. The blacksmith works just downhill.",
	"Beyond the last workshop the lane meets the south road.",
	"A path southeast leads to the fish market.",
	"The morning catch came from the lily pond just south of the market.",
	"Follow the lane southwest to reach the fish market."
]
# Half-width, then successive centerline vertices. Shared by renderer and map.
const ROADS := [
	[7, 84,238, 145,239, 240,239, 371,238, 420,239, 437,246],
	[8, 224,75, 235,88, 240,108, 240,238, 240,360, 244,398],
	[6, 31,15, 36,44, 58,47, 81,53, 112,47, 128,48, 151,36, 179,23, 207,23, 232,30, 248,44, 236,53, 218,69, 223,77],
	[7, 35,40, 26,66, 55,71, 71,80, 91,76, 105,61, 103,49], [12, 54,54, 89,58], [10, 39,55, 57,64],
	[5, 76,77, 51,92, 30,108, 50,132, 78,131, 97,145],
	[5, 24,162, 44,171, 52,191, 76,214, 84,238],
	[5, 240,107, 273,125, 304,144, 347,166, 374,185],
	[4, 239,153, 259,152, 289,133],
	[5, 240,182, 203,165, 170,147, 152,137],
	[3, 239,214, 214,205, 180,186, 148,166],
	[5, 240,290, 128,239],
	[4, 117,309, 153,290, 183,310, 204,325, 239,351], [4, 154,290, 167,278, 191,270],
	[5, 240,239, 266,250, 372,293],
	[5, 241,353, 299,329, 343,317, 376,295, 395,283, 389,265, 404,250, 422,240],
	[6, 244,398, 251,404, 228,418, 209,439, 180,453, 163,466, 149,478],
	[5, 211,436, 237,441, 262,461, 312,458], [3, 42,265, 21,281, 28,302, 42,305],
	[5, 451,452, 432,426, 426,401, 439,384, 440,363, 423,345, 429,321, 399,298, 389,272],
	[4, 434,17, 419,40, 430,54, 435,75],
	[3, 118,238, 118,224], [4, 178,240, 178,221], [3, 301,238, 301,225],
	[3, 336,238, 336,225], [3, 368,238, 368,227], [3, 240,119, 212,122],
	[3, 294,261, 286,286], [3, 365,272, 381,298], [4, 270,119, 293,105, 323,103, 364,88]
]
const SHORE := [299,370,310,357,326,353,332,337,348,335,358,343,358,351,375,359,367,366,372,373,357,382,334,380,320,373]
const GLADE := Rect2(43,389,141,51)
const ORCHARD := Rect2(332,98,49,34)
# Plan units. Follow the village fences, skirting the pasture and pond.
const TOWN := [145,94,391,94,391,312,367,331,293,331,264,350,260,387,99,387,99,179,145,161]
const MAP_SIZE := 480
const ROAD_MARGIN := 3.0
const LANDING_RADIUS := 8.0
static var _wild: Image
static var wild_overlay: ImageTexture
const CANOPIES := [
	[73,18],[190,106],[307,100],[114,151],[139,175],[171,150],[194,189],
	[365,182],[270,156],[306,176],[267,216],[320,201],[143,228],
	[108,260],[110,282],[138,295],[127,323],[158,331],[120,357],[141,363],
	[171,370],[190,353],[216,368],[263,267],[262,301],[296,314],[320,290],[346,258],[264,376]
]
const APPLES := [[69,112],[66,167],[67,285],[84,368],[72,410],[150,65],[189,51],
	[283,63],[317,78],[346,36],[393,89],[419,137],[408,195],[413,290],
	[414,363],[410,389],[376,408],[328,413],[272,440],[169,437]]
const FIELDS := [[114,143],[101,118],[141,126],[90,150],[127,102],[103,160]]
const BOUNDARY := [20,37,28,13,48,14,54,23,142,21,214,14,287,22,360,23,423,14,445,13,459,63,455,148,462,197,450,272,460,329,453,395,461,444,438,454,383,451,311,463,257,465,206,452,173,467,135,467,108,452,56,455,22,447,16,363,22,309,15,253,20,198,13,164,24,129,16,79]

static func vertices(data: Array, start := 0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(start,data.size(),2):
		result.append(Vector2(data[i],data[i+1])*UNIT)
	return result

static func key(number: int) -> String:
	return {10:"center",23:"bluebird"}.get(number,"gion_%02d"%number)

# Prepare once, after all points (including NPCs) have been placed. The same
# pixels drive field movement, flowers and the area overview.
static func prepare_wilds(points: Dictionary) -> void:
	if _wild != null: return
	_wild = Image.create(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_RGBA8)
	var boundary := vertices(BOUNDARY)
	var town := vertices(TOWN)
	var pond := vertices(SHORE)
	for y in MAP_SIZE:
		for x in MAP_SIZE:
			var pos := Vector2(x+.5,y+.5)*UNIT
			if not Geometry2D.is_point_in_polygon(pos,boundary): continue
			if Geometry2D.is_point_in_polygon(pos,town) or Geometry2D.is_point_in_polygon(pos,pond): continue
			_wild.set_pixel(x,y,Color.WHITE)
	paint_roads(_wild,1.,Color.TRANSPARENT,ROAD_MARGIN)
	for point: Dictionary in points.values():
		if point.kind == "wild": continue
		_stamp(_wild,point.pos/UNIT,LANDING_RADIUS,Color.TRANSPARENT)
		_stamp(_wild,point.landing/UNIT,LANDING_RADIUS,Color.TRANSPARENT)
	_wild.generate_mipmaps()
	wild_overlay = ImageTexture.create_from_image(_wild)

static func wild_at(position: Vector2) -> bool:
	var p := Vector2i((position / UNIT).floor())
	return _wild != null and Rect2i(0,0,MAP_SIZE,MAP_SIZE).has_point(p) and _wild.get_pixelv(p).a > .5

static func paint_roads(im: Image, ratio: float, color: Color, margin := 0.0) -> void:
	for road in ROADS:
		var pts := vertices(road,1)
		for i in range(1,pts.size()):
			var start := pts[i-1]*ratio/UNIT
			var end := pts[i]*ratio/UNIT
			var count := ceili(start.distance_to(end))
			for j in count+1:
				_stamp(im,start.lerp(end,float(j)/count),(road[0]+margin)*ratio,color)
	_stamp(im,(FOUNTAIN-Vector2(0,3))*ratio,(24+margin)*ratio,color)

static func _stamp(im: Image, p: Vector2, r: float, color: Color) -> void:
	var bounds := Rect2i(Vector2i.ZERO, im.get_size())
	for y in range(-int(r),int(r)+1):
		var w := floori(sqrt(maxf(0,r*r-y*y)))
		var rect := Rect2i(roundi(p.x)-w,roundi(p.y)+y,w*2+1,1).intersection(bounds)
		if rect.has_area(): im.fill_rect(rect,color)

static func build(a) -> void:
	a.bounds = Vector2(6396,6396)
	a.floor_outline = vertices(BOUNDARY)
	for i in PINS.size():
		var row: Array = PINS[i]
		var number := i+1
		var pin := Vector2(row[0],row[1])*UNIT
		var width: float = row[4]
		var landing := pin+Vector2(0,92)
		if row.size()>5: landing = Vector2(row[5],row[6])*TILE
		var building := number<=19
		if building:
			for side in [-1,1]:
				a._add("bush",pin.x+side*width*.44,pin.y+7,82,Vector2.ZERO,side<0)
				a._add("flowers",pin.x+side*width*.35,pin.y+23,64)
			if number in [8,9,10,11,18]:
				a._add("cedar_lantern",pin.x-width*.53,pin.y+26,68.2,Vector2(30,20))
				if number==10:
					a._add("cedar_lantern",pin.x+width*.53,pin.y+26,68.2,Vector2(30,20))
		var kind := "door" if number in [10,23] else "site"
		if number==24:
			for x in range(402,480,2):
				if x>426 and x<438: continue
				a._block(Vector2(x,11.+.38*(x-432))*UNIT,Vector2(2.1,13.6)*UNIT)
		else:
			a._add(row[3],pin.x,pin.y,width,Vector2(width*.83,width*.57) if building else Vector2(width*.7,width*.25),number in [2,6,13,19])
		a._point(key(number),row[2],pin,Vector2(width*.79,width*.79),landing-pin,kind)
		a.points[key(number)].number=number
		# Outer signposts lead through encounter territory.
		if not building and kind == "site": a.points[key(number)].overland = true
	a._add("spring",FOUNTAIN.x*UNIT,FOUNTAIN.y*UNIT,187,Vector2(183,99))
	# Horizontal collision slices follow the irregular pond shoreline.
	var bank := vertices(SHORE)
	var water_bounds := Rect2(bank[0],Vector2.ZERO)
	for point in bank: water_bounds=water_bounds.expand(point)
	for y in range(floori(water_bounds.position.y/UNIT),ceili(water_bounds.end.y/UNIT)):
		var edge := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(water_bounds.position.x-UNIT,(y+.5)*UNIT),Vector2(water_bounds.end.x+UNIT,(y+.5)*UNIT)]),bank)
		for span in edge:
			a.blocks.append(Rect2(span[0].x,y*UNIT,span[-1].x-span[0].x,UNIT+.05).abs())
	for id in Species.GION:
		a._point(id,Species.SPECIES[id].name,HABITATS[id]*UNIT,Vector2(64,52),Vector2(-52,0),"wild")
	for key in WORK_SITES:
		var at: Vector2 = WORK_SITES[key]*UNIT
		# Leave space for both nameplates. The angler stands at the water's edge.
		var approach := Vector2(-136 if key=="hunting" else 136,18)
		if key=="fishing": approach = Vector2(128,28)
		var trade := "farming" if key in ["wool","rice"] else str(key)
		a._point(key,trade.capitalize()+" · "+WORK_TITLES[key],at,Vector2(62,80),approach,"work")
		a.points[key].trade=trade
		a._block(at,Vector2(24,14))
		if key == "harvesting":
			a._add("flowers",at.x-28,at.y,77)
			a._add("flowers",at.x+35,at.y+6,64,Vector2.ZERO,true)
	var rng := RandomNumberGenerator.new()
	rng.seed=42107
	for at in CANOPIES:
		var p := Vector2(at[0],at[1])*UNIT
		a._add("crown",p.x,p.y,rng.randf_range(230,286),Vector2(68,46),rng.randf()>.5)
		a._add("flowers",p.x-66,p.y+6,48)
	for at in APPLES:
		for offset in [Vector2(-8,1),Vector2(7,2),Vector2(0,-5)]:
			var p: Vector2 = (Vector2(at[0],at[1])+offset)*UNIT
			a._add("apple",p.x,p.y,rng.randf_range(188,225),Vector2(53,39),rng.randf()>.5)
	for i in FIELDS.size():
		var at: Array=FIELDS[i]
		a._add("cow" if i%2==0 else "sheep",at[0]*UNIT,at[1]*UNIT,78 if i%2==0 else 52,Vector2(58,27),i%3==1)
	for p in [Vector2(270,185),Vector2(265,331),Vector2(144,219)]:
		a._add("farm" if p.y==185 else "cherry",p.x*UNIT,p.y*UNIT,236,Vector2(111,81))
	for p in [Vector2(175,264),Vector2(211,266),Vector2(224,283),Vector2(191,282)]:
		a._add("sign",p.x*UNIT,p.y*UNIT,67,Vector2(37,21))
	for i in bank.size():
		var here:=bank[i]
		var prev:=bank[i-1]
		for j in 6:
			var side:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(5,28)
			var at:=here.lerp(prev,j/6.0)+side
			a._add("stones" if j%3 else "bush",at.x,at.y,rng.randf_range(43,86))
	for x in range(99,391,6):
		if x<224 or x>255:
			for y in [94,387]:
				a._add("fence",x*UNIT,y*UNIT,84,Vector2(77,17))
	for x in range(331,383,6):
		a._add("fence",x*UNIT,97*UNIT,83,Vector2(81,18))
	for i in 4:
		for d in range(0,484,8):
			for layer in 2:
				var v := Vector2(d+rng.randf_range(-3,3),rng.randf_range(7,18)-layer*12)
				if i>=2: v.y=479-v.y+12
				if i%2: v=Vector2(v.y,v.x)
				if v.distance_to(Vector2(432,16))<22 or v.distance_to(Vector2(31,19))<21 or v.distance_to(Vector2(151,460))<25 or v.distance_to(Vector2(444,442))<20 or v.distance_to(Vector2(26,169))<21: continue
				a._add(["oak","pine","apple"][rng.randi_range(0,2)],v.x*UNIT,v.y*UNIT,rng.randf_range(240,308),Vector2.ZERO,i%2==0)
	for i in 90:
		var p := Vector2(rng.randf_range(22,456),rng.randf_range(22,455))
		if p.x>78 and p.x<391 and p.y>77 and p.y<395: continue
		if on_road(p) or GLADE.has_point(p): continue
		a._add("bush",p.x*UNIT,p.y*UNIT,rng.randf_range(55,105))
	for i in 1450:
		var p := Vector2(rng.randf_range(21,453),rng.randf_range(22,452))
		if p.distance_to(Vector2(432,16))<13 or p.distance_to(FOUNTAIN)<24 or ORCHARD.has_point(p) or Geometry2D.is_point_in_polygon(p*UNIT,bank): continue
		if on_road(p): continue
		a._add(["bush","stones","flowers","flowers"][i%4],p.x*UNIT,p.y*UNIT,rng.randf_range(34,72))

static func on_road(p: Vector2) -> bool:
	for road in ROADS:
		for j in range(3,road.size(),2):
			var closest := Geometry2D.get_closest_point_to_segment(p,Vector2(road[j-2],road[j-1]),Vector2(road[j],road[j+1]))
			if p.distance_to(closest)<road[0]+1: return true
	return false
