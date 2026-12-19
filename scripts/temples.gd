extends Node2D
## The hall and its stained glass share the same floor coordinates. Names
## follow the temple residents in docs/fl1/index/npcs.jsonl.
const REGIONS := {"earth_temple":"north","fire_temple":"south","light_temple":"west","guard_house":"valley"}
const TEACHERS := {"earth_sage":"Earth","fire_sage":"Fire","light_sage":"Light"}
const ALTAR := Vector2(768,455)
const Icons = preload("res://scripts/skill_icons.gd")
const BRASS := Color("#f6ce79")
const BRONZE := Color("#79462e")
var earth := false
var light := false
var barracks := false
var silk: Color
var glow: Color

static func title(key: String) -> String:
	return key.capitalize()

static func build(a, exit: String, outside: String) -> void:
	if a.id=="guard_house":
		preload("res://scripts/gion_rooms.gd").furnish(a,outside,"31527d","forge")
		a._add("bed",605,600,112,Vector2(94,53))
		return
	var garden:bool=a.id=="earth_temple"
	a.bounds=Vector2(1536,960)
	a.rug_tint=Color("#327360") if garden else Color("#a13d30")
	if a.id=="light_temple": a.rug_tint=Color("3d78a4")
	a.floor_outline=PackedVector2Array([Vector2(355,457),Vector2(625,289),Vector2(689,289),
		Vector2(689,246),Vector2(847,246),Vector2(847,289),Vector2(911,289),Vector2(1181,457),
		Vector2(1181,530),Vector2(840,733),Vector2(696,733),Vector2(355,530)])
	a._point(exit,outside,Vector2(768,711),Vector2(140,68),Vector2(0,-64),"door")
	a.thresholds[exit]=Rect2(710,659,116,54)
	a._add("desk",768,330,236,Vector2(206,74))
	for side in [-1,1]:
		a._add("lamp",768+side*93,298,43,Vector2(35,20))
		a._add("books",768+side*179,372,92,Vector2(77,35),side>0)
		a._add("plant" if garden else "lamp",768+side*302,464,76 if garden else 74,Vector2(43,32))
		a._add("plant" if garden else "closed",768+side*232,556,54 if garden else 76,Vector2(51,33))
		a._add("lamp",768+side*116,663,42,Vector2(27,21))

func _init(key: String):
	earth=key=="earth_temple"
	light=key=="light_temple"
	barracks=key=="guard_house"
	silk=Color("#276352") if earth else Color("#892738")
	glow=Color("#aff37f") if earth else Color("#ff993f")
	if light:
		silk=Color("#47669c")
		glow=Color("#fff6d8")
	elif barracks:
		silk=Color("#213f63")
		glow=Color("#aad9fc")
	z_index=-3

func _draw() -> void:
	var window:=Vector2(768,176)
	if barracks:
		var shield:=preload("res://assets/gion/trail_landmarks.png")
		for s in [-1,1]: _pennant(Vector2(768+s*115,162),0)
		var outline:=PackedVector2Array([Vector2(941,276),Vector2(958,287),Vector2(987,294),Vector2(982,347),Vector2(973,370),Vector2(941,395),Vector2(909,370),Vector2(900,347),Vector2(895,294),Vector2(922,287)])
		var uv:=PackedVector2Array()
		var crest:=PackedVector2Array()
		for point in outline:
			uv.append(point/shield.get_size())
			crest.append(window+(point-Vector2(941,335))*.95)
		draw_colored_polygon(crest,Color.WHITE,uv,shield)
		crest.append(crest[0])
		draw_polyline(crest,BRONZE,3,true)
		return
	# Leaded glass set in a stepped bronze surround.
	draw_circle(window+Vector2(1,3),75,Color("#321e28a6"))
	for ring in [[73,BRONZE],[71,BRASS],[67,silk.darkened(.5)],[65,silk],[51,BRONZE],[48,BRASS],[46,silk.darkened(.25)]]:
		draw_circle(window,ring[0],ring[1],true,-1,true)
	for i in 16:
		var radial:=Vector2.from_angle(TAU*i/16.)
		var glass:=PackedVector2Array([window+radial*53,window+radial.rotated(.16)*59,window+radial*65,window+radial.rotated(-.16)*59])
		draw_colored_polygon(glass,glow if i%2 else BRASS)
		draw_line(window+radial*30,window+radial*47,BRASS,1,true)
	draw_texture_rect(Icons.texture("holy_light" if light else ("avalanche" if earth else "fireball")),Rect2(window-Vector2(38,38),Vector2(76,76)),false)
	for side in [-1,1]:
		_pennant(Vector2(768+side*110,155),0)
		_pennant(Vector2(768+side*277,239),side)
	# Inlaid compass with the geometry of the carpet and tiled floor.
	var center:=Vector2(768,523)
	var axes:=Vector2(1,.615)
	for r in [79.,85.,191.]:
		var points:=PackedVector2Array()
		for i in 65: points.append(center+Vector2.from_angle(TAU*i/64.)*axes*r)
		draw_polyline(points,Color("#fbdf9899") if r<100 else Color("#835a384d"),1.8,true)
	for i in 8:
		var ray:=Vector2.from_angle(TAU*i/8.)
		draw_colored_polygon(PackedVector2Array([center+ray*axes*82,center+ray.rotated(.24)*axes*27,center+ray*axes*11,center+ray.rotated(-.24)*axes*27]),Color("#f9cb7166"))

func _pennant(top: Vector2, side: int) -> void:
	var incline:=Vector2(1,side*.62)
	var tip:=top+Vector2(0,111)
	var edge:=incline*26.
	for offset in [Vector2(3,5),Vector2.ZERO]:
		var shape:=PackedVector2Array([top-edge+offset,top+edge+offset,tip+edge+offset,tip+offset+Vector2(0,20),tip-edge+offset,top-edge+offset])
		draw_colored_polygon(shape,silk if offset==Vector2.ZERO else Color("#26162559"))
		if offset==Vector2.ZERO: draw_polyline(shape,BRASS,2,true)
	for x in [-21.,21.]:
		draw_line(top+x*incline,tip+x*incline,BRASS,1,true)
	for x in [-31.,31.]:
		draw_circle(top+x*incline,5,BRASS)
	draw_line(top-incline*31,top+incline*31,BRONZE,5,true)
	draw_line(top-incline*31,top+incline*31,BRASS,2,true)
	var center:=top+Vector2(0,59)
	for s in [1.,.62]:
		draw_colored_polygon(PackedVector2Array([center+Vector2(0,-31)*s,center+incline*15*s,center+Vector2(0,31)*s,center-incline*15*s]),BRASS if s==1. else silk)
	draw_circle(center,5,glow)
