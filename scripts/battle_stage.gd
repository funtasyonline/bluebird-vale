extends Control
## Coordinates are local to the centered battlefield. The party and its pets
## face two staggered ranks of individually selectable wild creatures.
signal impact(event: Dictionary)
signal targeted(id: int)
signal inspecting(id: int)
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Combat = preload("res://scripts/combat.gd")
const Data = preload("res://scripts/profile.gd")
const Spell = preload("res://scripts/spell.gd")
const Sound = preload("res://scripts/battle_sound.gd")
const DESIGN_SIZE := Vector2(800,600)
static func _height(model: String) -> int:
	# A closer view for battle. Preserve species ratios and keep small
	# companions readable even among eight selectable creatures.
	return roundi(Actor.field_height(model) * (1.74 if model in Data.PETS else 1.34))
const HEROES = [Vector2(565,364),Vector2(668,288),Vector2(462,440)]
const PETS = [Vector2(471,307),Vector2(559,206),Vector2(368,383)]
const GOLD := Color("#ffe874")
const PEARL := Color("#fff5e4df")
var actors := {}
var bars := {}
var rings := {}
var pads := {}
var targets: Array[Button] = []
var indicator := Node2D.new()
var units := Node2D.new()
var sound := Sound.new()
var active := ""
var hovered := -1
var queued := -1
var fight: Combat
var home := {}

class Target extends Button:
	# Include the full ellipse and the body without overlapping adjacent ranks.
	func _has_point(p: Vector2) -> bool:
		var foot := p - Vector2(size.x*.5,size.y-16)
		return (foot/Vector2(size.x*.5,16)).length_squared()<=1 or (foot.y<=0 and absf(foot.x)<size.x*.44 and p.y>=0)

func _foe_spot(i: int, count: int) -> Vector2:
	if count==1: return Vector2(229,246)
	var front := mini(4,ceili(count*.5) if count>4 else count)
	var back := i>=front
	var seats := count-front if back else front
	var offset := (i-front if back else i) - (seats-1)*.5
	var center := Vector2(223,260)
	if count>4: center += Vector2(-43,-32) if back else Vector2(43,32)
	return center + Vector2(-78,58)*offset

func _fit_stage() -> void:
	# The formation, hit shapes, rings and in-flight tweens share this one
	# transform. Edge-anchored commands and chat are siblings of the stage.
	var canvas: Vector2 = get_parent().size
	var fit := canvas / DESIGN_SIZE
	scale = Vector2.ONE * minf(fit.x, fit.y)
	position = (canvas - DESIGN_SIZE * scale) * 0.5

func build(combat: Combat) -> void:
	fight = combat
	mouse_filter = MOUSE_FILTER_IGNORE
	size = DESIGN_SIZE
	get_parent().resized.connect(_fit_stage)
	_fit_stage()
	add_child(sound)
	units.y_sort_enabled = true
	add_child(units)
	for e in fight.enemies:
		var point := _foe_spot(e.id,fight.enemies.size())
		var height := roundi(_height(e.species)*e.scale)
		_spawn(e.key,e.species,point,height,e.maximum)
		var b := Target.new()
		b.flat = true
		b.modulate.a = 0
		b.accessibility_name = fight.name_of(e.id)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		S.place(self,b,Rect2(point-Vector2(41,height),Vector2(82,height+16)))
		b.pressed.connect(targeted.emit.bind(e.id))
		b.mouse_entered.connect(_hover.bind(e.id))
		b.mouse_exited.connect(_leave.bind(e.id))
		b.focus_entered.connect(highlight.bind(e.id))
		b.focus_exited.connect(_leave.bind(e.id))
		targets.append(b)
	var players := [fight.profile]+fight.party
	for i in players.size():
		var p: Data = players[i]
		var key := "hero" if i==0 else "ally%d"%(i-1)
		var model := p.race.to_lower()
		_spawn(key,model,HEROES[i],_height(model),p.max_hp(),p)
		if p.pet!="":
			_spawn("pet" if i==0 else "buddy%d"%(i-1),p.pet,PETS[i],_height(p.pet))
		if i!=0:
			S.label(actors[key],Rect2(-65,23,130,19),p.hero_name,11,S.CREAM,true).clip_text=true
	add_child(indicator)
	indicator.draw.connect(_draw_arrow)
	var glow := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	glow.tween_property(indicator,"scale",Vector2(1.12,1.22),.48)
	glow.tween_property(indicator,"scale",Vector2.ONE,.48)

func _spawn(key: String,model: String,point: Vector2,height: int,cap := 0,player: Data = null) -> void:
	home[key]=point
	var ellipse := PackedVector2Array()
	for j in 57:
		var angle := TAU*j/56.0
		ellipse.append(Vector2(cos(angle)*38,sin(angle)*13))
	var pad := Polygon2D.new()
	pad.position = point
	pad.polygon = ellipse
	pad.color = Color("#23333f42")
	add_child(pad)
	move_child(pad,0)
	pads[key] = pad
	var ring := Line2D.new()
	ring.points = ellipse
	ring.width = 1.55
	ring.antialiased = true
	ring.default_color = PEARL
	pad.add_child(ring)
	rings[key] = ring
	var unit := Actor.new()
	units.add_child(unit)
	unit.position=point
	unit.phase=actors.size()*.37
	actors[key]=unit
	unit.setup(model,height,player.dye if player else -1,player)
	unit.step_direction(Vector2(1,.63) if key.begins_with("foe") else Vector2(-1,-.63))
	if cap>0:
		var wild := key.begins_with("foe")
		bars[key]=S.bar(unit,Rect2(-30,16,60,5),cap if wild else player.hp,cap,Color("#ef6053" if wild else "#34dc77"))

func _draw_arrow() -> void:
	var tip := PackedVector2Array([Vector2(-9,-12),Vector2(0,-9),Vector2(9,-12),Vector2(0,0),Vector2(-9,-12)])
	indicator.draw_colored_polygon(tip,GOLD)
	indicator.draw_polyline(tip,Color("#74421b"),1.4,true)
	indicator.draw_circle(Vector2(0,-15),3,Color("#fffde3"),true,-1,true)

func preview_pet(id: String) -> void:
	if id=="":
		if actors.has("pet"):
			actors.pet.hide()
			pads.pet.hide()
		return
	if not actors.has("pet"): _spawn("pet",id,PETS[0],_height(id))
	actors.pet.show()
	pads.pet.show()
	actors.pet.setup(id,_height(id))

func choose(actor: String, previous := -1) -> void:
	active = actor
	queued = previous
	indicator.visible = actor!=""
	if indicator.visible:
		var offset := _height(actors[actor].model)+15
		indicator.position = home[actor]-Vector2(0,offset)
	for i in targets.size():
		var enabled := active!="" and fight.living(i)
		targets[i].disabled=not enabled
		targets[i].visible=enabled
		if targets[i].has_focus(): targets[i].release_focus()
	highlight(-1)

func _hover(id: int) -> void:
	# When a target already owns the keyboard, Enter must confirm the gold
	# ring. Passive inspection must never pull focus from chat or a menu.
	if get_viewport().gui_get_focus_owner() is Target:
		targets[id].grab_focus()
	highlight(id)

func _leave(id: int) -> void:
	if hovered==id and not targets[id].has_focus(): highlight(-1)

func highlight(id: int) -> void:
	hovered = id if active!="" and fight.living(id) else -1
	for key in rings:
		var hot: bool = hovered>=0 and key==fight.enemies[hovered].key
		var mark: bool = queued>=0 and key==fight.enemies[queued].key
		var selected: bool = key==active
		rings[key].width = 3.2 if hot else 2.4 if mark or selected else 1.55
		rings[key].default_color = GOLD if hot or selected else Color("#82f5ff") if mark else PEARL
		pads[key].color = Color("#ffe96265") if hot else Color("#47e8ff42") if mark else Color("#23333f42")
		if key.begins_with("foe") and active!="" and pads[key].visible:
			actors[key].modulate = Color(1.24,1.21,1.08) if hot else Color.WHITE
	inspecting.emit(hovered)

func projectile(start: Vector2, end: Vector2, effect: String, pace: float) -> void:
	var spell := Spell.new()
	spell.effect = effect
	spell.position = start
	spell.rotation = start.angle_to_point(end)
	add_child(spell)
	var launch := create_tween().set_parallel()
	launch.tween_property(spell, "position", end, .36*pace)
	launch.tween_property(spell, "progress", 1., .36*pace)
	await launch.finished
	spell.queue_free()

func burst(point: Vector2, effect: String, pace: float) -> void:
	var spark := Spell.new()
	spark.effect = effect
	spark.position = point
	add_child(spark)
	var rise := create_tween()
	rise.tween_property(spark,"progress",1.,(.53 if effect=="swirl" else .16)*pace)
	rise.tween_callback(spark.queue_free)

func floating_word(target: Actor,value: String,pace: float) -> void:
	var color := Color("#98ffb0") if value.begins_with("+") else S.CREAM
	var word := S.label(self,Rect2(target.position+Vector2(-78,-111),Vector2(156,32)),value,21,color,true,true)
	word.add_theme_constant_override("outline_size",5)
	var rise := create_tween().set_parallel()
	rise.tween_property(word,"position:y",word.position.y-21,.46*pace)
	rise.tween_property(word,"modulate:a",0.,.17*pace).set_delay(.29*pace)
	rise.chain().tween_callback(word.queue_free)

func play_event(event: Dictionary, pace: float) -> void:
	var unit: Actor = actors[event.actor]
	var target: Actor = actors[event.target]
	var start := unit.position
	var facing := unit.facing
	var ranged: bool = event.effect in ["seal","fire","magic"]
	var center := target.position+Vector2.UP*target._height*.5
	if unit!=target:
		unit.step_direction(target.position-start)
		if ranged:
			unit.strike()
			await projectile(start+Vector2.UP*unit._height*.54,center,"stone" if event.effect=="seal" else event.effect,pace)
		else:
			var end := target.position+target.position.direction_to(start)*54
			unit.walk=true
			var charge := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			charge.tween_property(unit,"position",end,.31*pace)
			await charge.finished
			unit.walk=false
			unit.strike()
	impact.emit(event)
	for key in bars:
		bars[key].value=event.vitals[key]
	if unit!=target:
		if event.effect=="seal":
			sound.cue("seal")
			burst(target.position,"swirl",pace)
		else:
			sound.cue("fire" if ranged else "hit")
			burst(center,"hit",pace)
			target.recoil()
		target.modulate=Color(1.55,1.25,.94)
		var fallen: bool = event.vitals.get(event.target,1)<=0
		create_tween().tween_property(target,"modulate",Color.TRANSPARENT if fallen else Color.WHITE,.27*pace)
		if fallen:
			pads[event.target].hide()
			# Stop updating the miniature once its fade has completed.
			create_tween().tween_callback(target.hide).set_delay(.28*pace)
			if event.target.begins_with("ally"):
				var buddy: String = "buddy"+event.target.trim_prefix("ally")
				if actors.has(buddy):
					actors[buddy].hide()
					pads[buddy].hide()
	elif event.amount!="":
		sound.cue(event.effect if event.effect in ["miss","guard","timeout"] else "heal")
	if event.amount!="": floating_word(target,event.amount,pace)
	if unit!=target and not ranged:
		await get_tree().create_timer(.18*pace).timeout
		unit.walk=true
		var retreat := create_tween()
		retreat.tween_property(unit,"position",start,.24*pace)
		await retreat.finished
		unit.walk=false
	elif event.amount!="":
		await get_tree().create_timer(.56*pace).timeout
	unit.facing=facing
