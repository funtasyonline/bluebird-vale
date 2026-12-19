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
const COTTAGE := Vector2(270,185)*UNIT
const COTTAGE_STEP := COTTAGE+Vector2(0,112)
const WORK_TITLES := {
	"farming":"Apple · Peach", "fishing":"Fish · Carp", "harvesting":"Ginger · Pinellia · Yellow Herb",
	"hunting":"Chicken · Meat", "wool":"Sheep Wool", "rice":"Rice", "woodcutting":"Bamboo · Rattan · Poplar", "mining":"Coal · Ore"
}
const WORK_SITES := {
	"farming":Vector2(244.8,72), "fishing":Vector2(359,352), "harvesting":Vector2(88,130),
	"hunting":Vector2(53,403), "wool":Vector2(116,115), "rice":Vector2(360,120), "woodcutting":Vector2(126,368), "mining":Vector2(300,67)
}
const PINS := [
	# Pin x/y, label, model, width, approach in town coordinates where known.
	# Widths keep door openings in scale with the 76-unit standing traveler.
	[158,107,"Ahmi's House","leaf",371],
	[213,118,"Cloudie's House","rose",371],
	[270,115,"Butcher","butcher",434,55,102],
	[303,127,"Farmhouse","farm",364,61,114],
	[327,141,"Tailor","tailor",343,67,126],
	[351,159,"Cukaroo's House","dome_hut",330],
	[162,155,"Kemmy's House","moss",371],
	[205,165,"Tavern","tavern",391,43,142],
	[114,225,"Store","store",320,24,194],
	[177,226,"Town Center","council",484,37,194],
	[301,226,"Deli","deli",379,63,194],
	[336,226,"Hospital","healer",377,70,194],
	[369,226,"Ravel's House","willow",371],
	[147,277,"Carpenter","carpenter",411,32,237],
	[170,301,"Armory","armorer",358,35,257],
	[202,317,"Blacksmith","smith",390,41,271],
	[286,281,"Seth's House","straw_hut",348],
	[345,314,"Fish Market","fish",356,72,265],
	[367,271,"Turkey's House","rose",371],
	[151,460,"Southern Grassland","sign",86,34,388],
	[31,19,"Northern Grassland","sign",86,10,30],
	[444,442,"Frog Swamp","sign",86,94,373],
	[73,53,"Bluebird Village","portal",228,16,48],
	[432,16,"Nicholas Steppe","sign",86]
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
	"The hospital is east of the fountain. Visit the nurse to recover.",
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
	[5, 240,109, 253,119, 268,124, 304,144, 347,166, 374,185],
	[4, 239,153, 259,152, 289,133],
	[5, 240,182, 206,172, 191,171, 185,157, 184,144, 168,136, 151,133],
	[3, 239,214, 214,205, 180,186, 151,166, 142,157, 143,141, 151,133],
	[5, 240,290, 128,239],
	[4, 117,309, 150,290, 154,302, 160,307, 168,308, 184,315, 197,325, 239,351],
	[4, 150,290, 167,278, 191,270, 218,280],
	[5, 240,239, 266,250, 372,293],
	[5, 241,353, 299,329, 345,319, 356,320, 365,313, 376,295, 395,283, 389,265, 404,250, 422,240],
	[6, 244,398, 251,404, 228,418, 209,439, 180,453, 163,466, 149,478],
	[5, 211,436, 237,441, 262,461, 312,458], [3, 42,265, 21,281, 28,302, 42,305],
	[5, 451,452, 432,426, 426,401, 439,384, 440,363, 423,345, 429,321, 399,298, 389,272],
	[4, 434,17, 419,40, 430,54, 435,75],
	# Front walks start just under the visible steps and join the street
	# through the arrival point. The door is often well off the pin center.
	[3, 157,106, 158,114, 156,125, 151,133], [3, 216,117, 215,125, 193,136, 184,144],
	[2.5, 157,116, 149,117, 138,116, 128,116],
	[3, 215,125, 230,123, 240,119], [3, 269,114, 264,123],
	[3, 301,126, 293,137], [3, 326,140, 322,151, 321,153],
	[3, 344,158, 348,166], [3, 161,154, 162,162, 157,170],
	[3, 206,160, 206,172], [3, 268,184, 261,190, 240,191],
	[3, 370,132, 370,151, 364,164, 355,172], [2, 370,132, 370,121, 360,120],
	[3, 117,224, 115,238], [4, 177,225, 178,232, 178,240],
	[3, 303,225, 302,233, 301,238], [3, 337,225, 336,233, 336,238],
	[3, 367,225, 369,233, 370,238],
	[3, 153,275, 154,284, 150,290], [3, 169,300, 168,308],
	[3, 209,315, 206,322, 197,325],
	[3, 287,280, 288,288, 298,288, 308,281, 315,270],
	[3, 353,312, 353,315, 346,319], [3, 365,270, 367,278, 376,295]
]
const SHORE := [299,370,310,357,326,353,332,337,348,335,358,343,358,351,375,359,367,366,372,373,357,382,334,380,320,373]
const GLADE := Rect2(43,389,141,51)
const ORCHARD := Rect2(332,98,49,34)
# Plan units. Follow the village fences, skirting the pasture and pond.
const WEST := 99.
const EAST := 391.
const NORTH := 94.
const SOUTH := 387.
const GATE_X := 240.
const GATE_Y := 239.
const OPENING := 10.
const TOWN := [WEST,NORTH,EAST,NORTH,EAST,SOUTH,WEST,SOUTH]
const SHEEPFOLD := Rect2(WEST,NORTH,138.-WEST,129.-NORTH)
const FOLD_GATE := Vector2(111,122) # North and south posts on the east side.

static func sheltered(at: Vector2) -> bool:
	var v := at/UNIT
	return v.x>=WEST and v.x<=EAST and v.y>=NORTH and v.y<=SOUTH

# Each run has one collision strip. Each bay owns the post at its start,
# so we can lay rails from an opening towards an existing corner post.
static func _fence_run(a, start: Vector2, end: Vector2) -> void:
	var span := (end-start)*UNIT
	a._block((start+end)*.5*UNIT,span.abs()+Vector2(24,24))
	var count:=ceili(span.length()/(55. if span.y!=0 else 85.))
	for i in count:
		var at:=start*UNIT+span*i/count
		a.scenery.append({"kind":"palisade","pos":at,"span":span/count,"width":84,"flip":false})

static func _perimeter(a) -> void:
	for vertical in [false,true]:
		var gate := GATE_Y if vertical else GATE_X
		for edge in ([WEST,EAST] if vertical else [NORTH,SOUTH]):
			for side in [-1,1]:
				var low:float=(NORTH if vertical else WEST) if side<0 else gate+OPENING
				var high:float=gate-OPENING if side<0 else (SOUTH if vertical else EAST)
				var start:=Vector2(edge,low) if vertical else Vector2(low,edge)
				var end:=Vector2(edge,high) if vertical else Vector2(high,edge)
				if start==SHEEPFOLD.position:
					var joint:=Vector2(WEST,SHEEPFOLD.end.y) if vertical else Vector2(SHEEPFOLD.end.x,NORTH)
					_fence_run(a,start,joint)
					start=joint
				_fence_run(a,start,end)
				var pillar:=end if side<0 else start
				a._add("cedar_lantern",pillar.x*UNIT,pillar.y*UNIT,73)

const MAP_SIZE := 480
const ROAD_MARGIN := 3.0
const LANDING_RADIUS := 8.0
static var _wild: Image
static var wild_overlay: ImageTexture
# Doors face the approach from the square, including the eastern shops.
const MIRRORED := [6,18,19]
const DOOR_OFFSET_RATIO := {
	"dome_hut":.135,"straw_hut":0.,
	"leaf":.21, "rose":.20, "moss":.21, "acorn":.21, "willow":.21,
	"butcher":-.025, "farm":-.03, "tailor":-.025, "tavern":.22,
	"store":.23, "council":0., "deli":.16, "healer":.16, "carpenter":.29,
	"armorer":-.02, "smith":.26, "fish":.22
}
# Offset the building, collision and click area together. Keep the map pin
# and arrival coordinates fixed, including on the return trip from a room.
const FRONT_OFFSETS := {
	1:Vector2(-6,0), 2:Vector2(-6,0), 6:Vector2(6,0), 7:Vector2(-6,0), 8:Vector2(-6,-4),
	9:Vector2(5,0), 11:Vector2(-4,0), 12:Vector2(-4,0), 13:Vector2(-6,0),
	14:Vector2(-3,0), 17:Vector2(-5,0), 18:Vector2(6,0), 19:Vector2(6,0)
}
# Trunks stand on the verge, with room for the canopy above each one.
const CANOPIES := [
	[90,25,"fir"], [186,110,"curl_tree"], [322,104,"elm"], [125,154,"old_oak"],
	[133,181,"curl_tree"], [180,130,"sakura"], [205,192,"scroll_elm"], [384,176,"elm"],
	[280,155,"scroll_oak"], [303,178,"curl_tree"], [267,215,"sakura"], [326,197,"scroll_elm"],
	[140,224,"sakura"], [108,260,"elm"], [110,282,"fir"], [123,289,"curl_tree"],
	[127,331,"old_oak"], [158,337,"elm"], [117,358,"fir"], [144,363,"crown"],
	[171,370,"old_oak"], [190,353,"crown"], [216,369,"fir"], [258,270,"curl_tree"],
	[262,301,"elm"], [293,313,"sakura"], [321,292,"curl_tree"], [341,260,"scroll_elm"],
	[264,376,"old_oak"], [265,331,"sakura"]
]
const SHRUBS := ["hedge", "azalea", "daisy"]
const APPLES := [[69,112],[66,167],[67,285],[84,368],[72,410],[150,65],[189,51],
	[283,63],[317,78],[346,36],[393,89],[419,137],[408,195],[413,290],
	[414,363],[410,389],[376,408],[334,413],[272,440],[169,437]]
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
	return not sheltered(position) and _wild != null and Rect2i(0,0,MAP_SIZE,MAP_SIZE).has_point(p) and _wild.get_pixelv(p).a > .5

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

static func _building(a, id: String, model: String, front: Vector2, width: float, flip := false) -> void:
	var door := front + Vector2(width*DOOR_OFFSET_RATIO[model]*(-1 if flip else 1),0)
	a._building(id,model,front,width,Vector2(width*.83,width*.485),door,flip)
	a.points[id].front = front
	a.points[id].hit.position += front-a.points[id].pos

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
		var front: Vector2 = pin + FRONT_OFFSETS.get(number,Vector2.ZERO)*UNIT
		var kind := "door" if number in [10,20,21,23] else "site"
		a._point(key(number),row[2],pin,Vector2(width*.79,width*.79),landing-pin,kind)
		if number==21:
			# Place the sign beside the trail where it clears the corner map.
			front=pin+Vector2(127,126)
			a.points[key(number)].sign=front
			a.points[key(number)].hit=Rect2(front-Vector2(44,102),Vector2(88,110))
			a.crossings[key(number)]=Rect2(230,115,446,327)
		elif number==20:
			a.crossings[key(number)]=Rect2(1770,6005,382,300)
		if building:
			_front_garden(a,number,front,width)
			_building(a,key(number),row[3],front,width,number in MIRRORED)
		elif number==24:
			for x in range(402,480,2):
				if x>426 and x<438: continue
				a._block(Vector2(x,11.+.38*(x-432))*UNIT,Vector2(2.1,13.6)*UNIT)
		else:
			a._add(row[3],front.x,front.y,width,Vector2(width*.7,width*.25))
		a.points[key(number)].number=number
		# Outer signposts lead through encounter territory.
		if not building and number!=23: a.points[key(number)].overland = true
	a._add("spring",FOUNTAIN.x*UNIT,FOUNTAIN.y*UNIT,275,Vector2(255,139))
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
	for site in WORK_SITES:
		var at: Vector2 = WORK_SITES[site]*UNIT
		# Leave space for both nameplates. The angler stands at the water's edge.
		var approach := Vector2(-136 if site in ["hunting","harvesting"] else 136,18)
		if site=="fishing": approach = Vector2(128,28)
		var trade := "farming" if site in ["wool","rice"] else str(site)
		a._point(site,WORK_TITLES[site],at,Vector2(62,80),approach,"work")
		a.points[site].trade=trade
		a._block(at,Vector2(24,14))
		if site == "harvesting":
			a._add("flowers",at.x-28,at.y,77)
			a._add("flowers",at.x+35,at.y+6,64,Vector2.ZERO,true)
	var rng := RandomNumberGenerator.new()
	rng.seed=42107
	for at in CANOPIES:
		var p := Vector2(at[0],at[1])*UNIT
		var w := rng.randf_range(230,286)
		var flip := rng.randf()>.5
		a._add(at[2],p.x,p.y,w,Vector2(68,46),flip)
		var verge := p+Vector2((-1 if flip else 1)*w*.27,10)
		if not on_road(verge/UNIT,3):
			a._add("lily_sprout" if at[2] in ["scroll_elm","scroll_oak"] else SHRUBS[at[0]%3],verge.x,verge.y,74,Vector2.ZERO,flip)
			a._add("flowers",verge.x+38,verge.y+9,46)
	for at in APPLES:
		for offset in [Vector2(-8,1),Vector2(7,2),Vector2(0,-5)]:
			var p: Vector2 = (Vector2(at[0],at[1])+offset)*UNIT
			if on_road(p/UNIT,3): continue
			a._add("apple",p.x,p.y,rng.randf_range(188,225),Vector2(53,39),rng.randf()>.5)
	# The second farmhouse is scenery on the reference legend. Give it a
	# doorway without shifting the original map numbers.
	a._point("orchard_cottage","Orchard Cottage",COTTAGE,Vector2(264,262),COTTAGE_STEP-COTTAGE,"site")
	_building(a,"orchard_cottage","farm",COTTAGE,336)
	a._add("azalea",281*UNIT,186*UNIT,91)
	for p in [Vector2(175,264),Vector2(224,274)]:
		a._add("sign",p.x*UNIT,p.y*UNIT,67,Vector2(37,21))
	_perimeter(a)
	_sheepfold(a)
	for i in 4:
		for d in range(0,484,8):
			for layer in 2:
				var v := Vector2(d+rng.randf_range(-3,3),rng.randf_range(7,18)-layer*12)
				if i>=2: v.y=479-v.y+12
				if i%2: v=Vector2(v.y,v.x)
				if v.distance_to(Vector2(432,16))<22 or v.distance_to(Vector2(31,19))<21 or v.distance_to(Vector2(151,460))<25 or v.distance_to(Vector2(444,442))<20: continue
				if on_road(v,3): continue
				a._add(["old_oak","fir","elm"][rng.randi_range(0,2)],v.x*UNIT,v.y*UNIT,rng.randf_range(240,308),Vector2.ZERO,i%2==0)

static func _sheepfold(a) -> void:
	# The town perimeter supplies the north and west sides.
	var corner := SHEEPFOLD.end
	_fence_run(a,Vector2(corner.x,FOLD_GATE.x),Vector2(corner.x,NORTH))
	_fence_run(a,Vector2(corner.x,FOLD_GATE.y),corner)
	_fence_run(a,corner,Vector2(WEST,corner.y))
	# Livestock idle in place. Only the ground under their hooves is solid.
	for animal in [["cow",109,106,89,true],["cow",128,109,96,false],
			["sheep",107,121,64,false],["sheep",116,125,59,true],["sheep",130,125,54,true]]:
		var width: float=animal[3]
		a._add(animal[0],animal[1]*UNIT,animal[2]*UNIT,width,Vector2(.75,.32)*width,animal[4])
	a._add("daisy",103*UNIT,99*UNIT,76)
	a._add("flowers",134*UNIT,105*UNIT,62)
	a._add("flowers",110*UNIT,124*UNIT,46,Vector2.ZERO,true)

# Place the low, non-blocking greenery last, once residents and their
# approaches are known. Even a small bush can hide a quest or work sign.
static func scatter(a) -> void:
	var reserved: Array[Rect2] = [Rect2(SHEEPFOLD.position*UNIT,SHEEPFOLD.size*UNIT).grow(2*UNIT)]
	for point: Dictionary in a.points.values():
		reserved.append(Rect2(point.landing,Vector2.ZERO).grow(70))
		if not point.has("front"): reserved.append(point.hit.grow(44))
	# Keep stray plants from appearing to sprout out of roofs or treetops.
	# Exclude the two dense rows of background trees outside the play area.
	var interior := Rect2(Vector2.ZERO,a.bounds).grow(-19*UNIT)
	for prop: Dictionary in a.scenery:
		if prop.width < 170: reserved.append(Rect2(prop.pos,Vector2.ZERO).grow(74))
		if prop.width < 170 or not interior.has_point(prop.pos): continue
		var extent: Vector2 = Vector2.ONE * prop.width
		reserved.append(Rect2(prop.pos-extent*Vector2(.5,1),extent).grow(48))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42108
	var bank := vertices(SHORE)
	for i in bank.size():
		var here:=bank[i]
		var prev:=bank[i-1]
		# Let stones break the waterline, but plant shrubs on the dry bank.
		var outward := prev.direction_to(here).orthogonal()
		for j in 6:
			var at := prev.lerp(here,(j+.5)/6.0)
			if j%3:
				at += outward*rng.randf_range(-14,16)
				if _clear(at,reserved):
					a._add("stones",at.x,at.y,rng.randf_range(43,86))
			else:
				at += outward*rng.randf_range(28,44)
				if _clear(at,reserved) and not Geometry2D.is_point_in_polygon(at,bank):
					a._add("lily_sprout" if i%3==1 and j==0 else SHRUBS[(i+floori(j/3.0))%3],at.x,at.y,rng.randf_range(66,102))
	for i in 90:
		var p := Vector2(rng.randf_range(22,456),rng.randf_range(22,455))
		if p.x>78 and p.x<391 and p.y>77 and p.y<395: continue
		if on_road(p,4) or GLADE.has_point(p) or not _clear(p*UNIT,reserved): continue
		a._add(SHRUBS[i%3],p.x*UNIT,p.y*UNIT,rng.randf_range(72,112))
	for i in 1080:
		var p := Vector2(rng.randf_range(21,453),rng.randf_range(22,452))
		if p.distance_to(Vector2(432,16))<13 or p.distance_to(FOUNTAIN)<24 or ORCHARD.has_point(p) or Geometry2D.is_point_in_polygon(p*UNIT,bank): continue
		if on_road(p,2.5) or not _clear(p*UNIT,reserved): continue
		reserved.append(Rect2(p*UNIT,Vector2.ZERO).grow(84))
		if i%4==0:
			a._add(SHRUBS[i%3],p.x*UNIT,p.y*UNIT,rng.randf_range(49,76))
		else:
			a._add("stones" if i%4==1 else "flowers",p.x*UNIT,p.y*UNIT,rng.randf_range(34,66))

static func _clear(at: Vector2, reserved: Array[Rect2]) -> bool:
	for rect in reserved:
		if rect.has_point(at): return false
	return true

static func _front_garden(a,number:int,pin:Vector2,width:float) -> void:
	# One intentional feature at each entrance, with room for the painted
	# shop displays and wall lights. Only the public hall has twin lamps.
	if number==10:
		for side in [-1,1]:
			a._add("cedar_lantern",pin.x+side*width*.52,pin.y+22,68,Vector2(30,20))
		return
	var gardens := {1:"daisy",2:"azalea",5:"hedge",7:"lily_sprout",8:"azalea",
		9:"daisy",12:"flowers",13:"lily_sprout",14:"stones",17:"azalea",19:"daisy"}
	if not gardens.has(number): return
	var corner := pin+Vector2(width*(.42 if number in [5,14,19] else -.42),6)
	if not on_road(corner/UNIT,3): a._add(gardens[number],corner.x,corner.y,82)

static func on_road(p: Vector2, margin := 1.0) -> bool:
	for road in ROADS:
		for j in range(3,road.size(),2):
			var closest := Geometry2D.get_closest_point_to_segment(p,Vector2(road[j-2],road[j-1]),Vector2(road[j],road[j+1]))
			if p.distance_to(closest)<road[0]+margin: return true
	return false
