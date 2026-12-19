extends Control
## Coordinates are local to the centered battlefield. The party and its pets
## face two staggered ranks of individually selectable wild creatures.
signal impact(event: Dictionary)
signal cast_changed(skill_id: String)
signal targeted(id: int)
signal inspecting(id: int)
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Combat = preload("res://scripts/combat.gd")
const Data = preload("res://scripts/profile.gd")
const Spell = preload("res://scripts/spell.gd")
const Technique = preload("res://scripts/technique_fx.gd")
const Warrior = preload("res://scripts/warrior_cast.gd")
const MageCast = preload("res://scripts/mage_cast.gd")
const Sound = preload("res://scripts/battle_sound.gd")
const DESIGN_SIZE := Vector2(800,600)
static func _height(model: String) -> int:
	# The new field silhouettes are large enough to share one battle zoom.
	return roundi(Actor.field_height(model) * 1.34)
const HEROES = [Vector2(565,364),Vector2(668,288),Vector2(462,440)]
const PETS = [Vector2(471,307),Vector2(559,206),Vector2(368,383)]
const GOLD := Color("#ffe874")
const PEARL := Color("#fff5e4df")
var actors := {}
var bars := {}
var captions := {}
var rings := {}
var pads := {}
var targets: Array[Button] = []
var falls := {}
var transitions := {}
var friends := {}
var hover_friend := ""
var indicator := Node2D.new()
var units := Node2D.new()
var sound := Sound.new()
var active := ""
var hovered := -1
var queued := -1
var queued_friend := ""
var aiming := {}
var fight: Combat
var home := {}
var pet_places := PETS.duplicate()

class Target extends Button:
	# Include the full ellipse and the body without overlapping adjacent ranks.
	func _has_point(p: Vector2) -> bool:
		var foot := p - Vector2(size.x*.5,size.y-16)
		return (foot/Vector2(size.x*.5,16)).length_squared()<=1 or (foot.y<=0 and absf(foot.x)<size.x*.44 and p.y>=0)

func _foe_spot(i: int, count: int) -> Vector2:
	if count==1: return Vector2(229,246)
	var front := Combat.Techniques.front_size(count)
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
	# The two upper front seats normally sit right over the next traveler's
	# head. Leave a clear column for the floating pet and the turn marker.
	if players.size() > 1 and fight.profile.active_pet("magic") != "":
		pet_places[1] = Vector2(503,206)
	if players.size() == 3 and players[2].active_pet("magic") != "":
		pet_places[0] = Vector2(401,303)
	for i in players.size():
		var p: Data = players[i]
		var key := "hero" if i==0 else "ally%d"%(i-1)
		var model := p.race.to_lower()
		var seat: Vector2 = HEROES[i]
		if p.front_row():
			seat=pet_places[i]
			pet_places[i]=HEROES[i]
		_spawn(key,model,seat,_height(model),p.max_hp(),p)
		if p.pet!="":
			var species := p.pet_species(p.pet)
			_spawn("pet" if i==0 else "buddy%d"%(i-1),species,pet_places[i],_height(species))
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
	unit.running=true
	unit.position=point
	unit.phase=actors.size()*.37
	unit.show_magic_orb=player!=null
	actors[key]=unit
	unit.setup(model,height,player.dye if player else -1,player)
	unit.step_direction(Vector2(1,.63) if key.begins_with("foe") else Vector2(-1,-.63))
	if cap>0:
		var wild := key.begins_with("foe")
		bars[key]=S.bar(unit,Rect2(-30,16,60,5),cap if wild else player.hp,cap,Color("#ef6053" if wild else "#34dc77"))
	var caption := S.label(unit,Rect2(-50,39 if key.begins_with("ally") else 22,100,18),"",11,GOLD,true)
	caption.clip_text=true
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.add_theme_constant_override("outline_size",3)
	captions[key]=caption

func _draw_arrow() -> void:
	var tip := PackedVector2Array([Vector2(-9,-12),Vector2(0,-9),Vector2(9,-12),Vector2(0,0),Vector2(-9,-12)])
	indicator.draw_colored_polygon(tip,GOLD)
	indicator.draw_polyline(tip,Color("#74421b"),1.4,true)
	indicator.draw_circle(Vector2(0,-15),3,Color("#fffde3"),true,-1,true)

func preview_pet(id: String) -> void:
	# An order can temporarily call a support pet. Preview the equipment and
	# orb without changing the assignment until the order actually resolves.
	var p := fight.profile
	var hero: Actor = actors.hero
	hero.setup(hero.model,hero._height,p.dye,p,id)
	if id=="":
		if actors.has("pet"):
			actors.pet.hide()
			pads.pet.hide()
		return
	var species := p.pet_species(id)
	if not actors.has("pet"): _spawn("pet",species,pet_places[0],_height(species))
	actors.pet.modulate=Color.WHITE
	actors.pet.show()
	pads.pet.show()
	actors.pet.setup(species,_height(species))

func choose(actor: String, previous := -1, friend := "") -> void:
	active = actor
	queued = previous
	queued_friend = friend
	indicator.visible = actor!=""
	if indicator.visible:
		var offset := roundi(actors[actor].overhead_height())+15
		indicator.position = home[actor]-Vector2(0,offset)
	for i in targets.size():
		var enabled := active!="" and fight.living(i)
		targets[i].disabled=not enabled
		targets[i].visible=enabled
		if targets[i].has_focus(): targets[i].release_focus()
	# The model has already resolved the whole turn during playback. Reveal
	# new statuses and observed HP only when the next decision starts.
	for key in captions:
		var label: Label = captions[key]
		label.visible = active!=""
		if active=="": continue
		var status := fight.status_text(key)
		if key.begins_with("foe"):
			var id := int(key.trim_prefix("foe"))
			targets[id].tooltip_text = status
			if fight.observed:
				label.text = "%d / %d HP" % [fight.enemies[id].hp,fight.enemies[id].maximum]
				continue
		else:
			label.tooltip_text = status
			label.mouse_filter = Control.MOUSE_FILTER_PASS if status!="" else Control.MOUSE_FILTER_IGNORE
		label.text = status.replace("\n",", ")
	highlight(-1)

func clear_friends() -> void:
	for b: Button in friends.values():
		b.hide()
		b.queue_free()
	friends.clear()
	hover_friend=""

func aim_friends(action: String, companion: String) -> void:
	clear_friends()
	var pet_cast := action.begins_with("pet:")
	var pets: bool = action.begins_with("cast:") and fight.profile.Skills.get_skill(action.substr(5)).target=="any_pet"
	for id: int in fight.friendly_targets(action,companion):
		var animal := pets or (pet_cast and id<=-5)
		var key := Combat.Techniques.friend_key((-5 if pet_cast and animal else -2)-id,animal)
		if not actors.has(key): continue
		var unit: Actor = actors[key]
		var b := Button.new()
		b.name="Aim_"+key
		b.flat=true
		b.modulate.a=0
		b.focus_mode=Control.FOCUS_NONE
		b.mouse_default_cursor_shape=CURSOR_CROSS
		b.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(targeted.emit.bind(id))
		b.mouse_entered.connect(_friend_hover.bind(key))
		b.mouse_exited.connect(_friend_hover.bind(""))
		var hitbox:=Rect2(home[key]-Vector2(34,unit._height),Vector2(68,unit._height+10))
		if key in falls: hitbox=Rect2(home[key]-Vector2(58,42),Vector2(116,67))
		S.place(self,b,hitbox)
		friends[key]=b
	highlight(-1)

func _friend_hover(key: String) -> void:
	hover_friend=key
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
	# Preview only deterministic groups. Random follow-up targets are rolled
	# once by combat after both orders commit.
	var group: Array[int] = []
	if hovered>=0 and aiming.get("target","") in ["row","near"]:
		group = Combat.Techniques.enemy_targets(fight,aiming,hovered)
	for key in rings:
		var hot: bool = key==hover_friend or (hovered>=0 and key==fight.enemies[hovered].key)
		var mark: bool = key==queued_friend or (queued>=0 and key==fight.enemies[queued].key)
		if not group.is_empty() and key.begins_with("foe"):
			mark = int(key.trim_prefix("foe")) in group
		var selected: bool = key not in falls and key==active and friends.is_empty() and aiming.is_empty()
		rings[key].width = 3.2 if hot else 2.4 if mark or selected else 1.55
		rings[key].default_color = GOLD if hot or selected else Color("#82f5ff") if mark else PEARL
		pads[key].color = Color("#ffe96265") if hot else Color("#47e8ff42") if mark else Color("#23333f42")
		if key.begins_with("foe") and active!="" and pads[key].visible:
			actors[key].modulate = Color(1.24,1.21,1.08) if hot else Color.WHITE
	inspecting.emit(hovered)

func projectile(start: Vector2, end: Vector2, effect: String, pace: float, element := "") -> void:
	var spell := Spell.new()
	spell.effect = effect
	spell.element = element
	spell.position = start
	spell.rotation = start.angle_to_point(end)
	add_child(spell)
	var launch := create_tween().set_parallel()
	launch.tween_property(spell, "position", end, .36*pace)
	launch.tween_property(spell, "progress", 1., .36*pace)
	await launch.finished
	spell.queue_free()

func burst(point: Vector2, effect: String, pace: float, element := "") -> void:
	var spark := Spell.new()
	spark.effect = effect
	spark.element = element
	spark.position = point
	add_child(spark)
	var rise := create_tween()
	rise.tween_property(spark,"progress",1.,(.53 if effect=="swirl" else .16)*pace)
	rise.tween_callback(spark.queue_free)

func floating_word(target: Actor,value: String,pace: float,offset := Vector2.ZERO) -> void:
	var color := Color("#98ffb0") if value.begins_with("+") else S.CREAM
	var top := -target.overhead_height()-30 if target.magic_orb else -111.
	if target.down>.5: top=-70.
	var word := S.label(self,Rect2(target.position+offset+Vector2(-78,top),Vector2(156,32)),value,21,color,true,true)
	word.add_theme_constant_override("outline_size",5)
	var rise := create_tween().set_parallel()
	rise.tween_property(word,"position:y",word.position.y-21,.46*pace)
	rise.tween_property(word,"modulate:a",0.,.17*pace).set_delay(.29*pace)
	rise.chain().tween_callback(word.queue_free)

func _show_life(key: String, alive: bool, pace: float) -> void:
	# The same ally slot may fall and return in a later round. Its companion
	# leaves and returns with it. This also covers a foe felled by poison.
	var target: Actor = actors[key]
	if key=="hero" or key.begins_with("ally"):
		if (key in falls)==alive:
			var transition: Tween=transitions.get(key)
			if transition and transition.is_valid(): transition.kill()
			target.modulate=Color.WHITE
			target.walk=false
			if alive: falls.erase(key)
			else: falls[key]=true
			if target.magic_orb: target.magic_orb.visible=alive
			var animation:=create_tween()
			transitions[key]=animation
			animation.tween_property(target,"down",0. if alive else 1.,(.46 if alive else .36)*pace).set_trans(Tween.TRANS_SINE)
			var buddy := "pet" if key=="hero" else "buddy"+key.trim_prefix("ally")
			if actors.has(buddy):
				actors[buddy].visible=alive
				pads[buddy].visible=alive
		return
	if pads[key].visible==alive: return
	pads[key].visible = alive
	if alive:
		target.modulate = Color.WHITE
		target.show()
	else:
		var fade := create_tween()
		fade.tween_property(target,"modulate",Color.TRANSPARENT,.27*pace)
		fade.tween_callback(target.hide)

func celebrate() -> void:
	choose("")
	for key: String in actors:
		var actor: Actor = actors[key]
		if key.begins_with("foe") or key in falls or not pads[key].visible or not actor.visible:
			continue
		pads[key].hide()
		if bars.has(key): bars[key].hide()
		if key=="hero" or key.begins_with("ally"):
			if actor._gesture != "Cheer": actor.perform("Cheer")
		else:
			# Bounce the pet above its own shadow, keeping its formation spot.
			var hop := actor.create_tween().set_loops().set_trans(Tween.TRANS_QUAD)
			hop.tween_property(actor.art,"position:y",-12.,.23).set_ease(Tween.EASE_OUT)
			hop.tween_property(actor.art,"position:y",0.,.23).set_ease(Tween.EASE_IN)
			hop.tween_interval(.17)

func play_events(events: Array[Dictionary], pace: float) -> void:
	var index := 0
	while index < events.size():
		var event := events[index]
		var id: String = event.get("skill_id","")
		index += 1
		if id.is_empty():
			if event.has("pet_move") or event.has("basic_fx"):
				var style: String=event.get("basic_fx","")
				if event.has("pet_move"):
					style=Technique.PET_STYLES[event.pet_move][int(event.pet_magic)]
				await _technique([event],{"effect":event.get("pet_move",style),"visual":style,"element":event.get("element","")},pace)
			else:
				await play_event(event,pace)
			continue
		# A single spell supplies one snapshot per foe. Never merge later
		# actions, including another caster using the same school of magic.
		var hits: Array[Dictionary] = [event]
		while index < events.size():
			var next := events[index]
			if next.get("skill_id","")!=id or next.actor!=event.actor: break
			hits.append(next)
			index += 1
		if Warrior.supports(Data.Skills.get_skill(id)):
			await _melee(hits,pace)
		elif MageCast.supports(id):
			await _play_cast(hits,pace)
		else:
			await _technique(hits,Data.Skills.get_skill(id),pace)

	for transition: Tween in transitions.values():
		if transition.is_valid() and transition.is_running(): await transition.finished
	transitions.clear()

func _melee(hits: Array[Dictionary], pace: float) -> void:
	var row := Data.Skills.get_skill(hits[0].skill_id)
	var actor: Actor = actors[hits[0].actor]
	var victims: Array[Actor] = []
	for event in hits: victims.append(actors[event.target])
	var cast := Warrior.new()
	add_child(cast)
	cast.setup(actor,row,victims)
	cast.contact.connect(func(i: int):
		# If the enemy fell early the resolver stopped rolling damage.
		# Hold its final snapshot for the finishing swing, never retarget.
		var last := hits.size()-1
		var event := hits[mini(last,i)]
		if event.actor!=event.target and event.effect not in ["guard","miss"]:
			sound.cue("hit")
		if i < last or i == cast.beats.size()-1:
			# Three labels can coexist between consecutive combo impacts.
			var offset := Vector2.ZERO
			if row.effect in Warrior.Physical.COMBOS:
				offset = Vector2((i%3-1)*53.,9.*absf(i%3-1))
			_show_impact(event,pace,true,offset)
		else:
			victims[last].recoil()
	)
	cast_changed.emit(row.id)
	await cast.play(pace)
	cast.queue_free()
	cast_changed.emit("")

func _technique(hits: Array[Dictionary],row: Dictionary,pace: float) -> void:
	var actor: Actor=actors[hits[0].actor]
	var facing:=actor.facing
	var source:=actor.position
	var points: Array[Vector2]=[]
	var fx:=Technique.new()
	for event in hits:
		var target: Actor=actors[event.target]
		points.append(target.position+Vector2.UP*target._height*(.14 if target.down>0. else .49))
		fx.heals.append(event.effect=="heal")
	# A physical technique can inherit the Arms element for this cast only.
	var element: String = hits[0].get("element","")
	if element != "" and row.get("element","") == "":
		row = row.merged({"element":element},true)
	fx.setup(row,source+Vector2.UP*actor._height*.58,points)
	var first: Actor=actors[hits[0].target]
	var lunge:=first!=actor and fx.family in ["slash","beast","shock","web"]
	if actor!=first: actor.step_direction(first.position-source)
	actor.channel(lunge,Technique.CHARGE*pace)
	if lunge:
		var toward:=source.direction_to(first.position)
		var distance:=minf(94.,source.distance_to(first.position)*.46)
		var step:=create_tween().set_trans(Tween.TRANS_QUAD)
		step.tween_property(actor,"position",source-toward*8.,.13*pace)
		step.tween_property(actor,"position",source+toward*distance,.24*pace)
		step.tween_property(actor,"position",source,.32*pace).set_ease(Tween.EASE_OUT)
		fx.source+=toward*distance*.63
	fx.released.connect(actor.strike,CONNECT_ONE_SHOT)
	fx.hit.connect(func(i: int):
		var e:=hits[i]
		if i>0 and lunge: actor.strike()
		if e.actor!=e.target and e.effect not in ["heal","guard","miss"]:
			sound.cue("hit" if lunge else "fire")
		_show_impact(e,pace,true)
	)
	add_child(fx)
	if row.has("id"): cast_changed.emit(row.id)
	await fx.play(pace)
	fx.queue_free()
	actor.facing=facing
	actor.position=source
	if row.has("id"): cast_changed.emit("")

func _play_cast(hits: Array[Dictionary], pace: float) -> void:
	var id: String = hits[0].skill_id
	var caster: Actor = actors[hits[0].actor]
	var facing := caster.facing
	var feet: Array[Vector2] = []
	for event in hits: feet.append(actors[event.target].position)
	caster.step_direction(feet[0]-caster.position)
	var cast := MageCast.new()
	cast.released.connect(caster.strike,CONNECT_ONE_SHOT)
	cast.released.connect(sound.cue.bind(id,pace),CONNECT_ONE_SHOT)
	cast.hit.connect(func(index: int): _show_impact(hits[index],pace,true))
	add_child(cast)
	cast.setup(id,caster.position+Vector2.UP*caster._height*.6,feet)
	cast_changed.emit(id)
	await cast.play(pace)
	cast.queue_free()
	caster.facing = facing
	cast_changed.emit("")

func _run(event: Dictionary, pace: float) -> void:
	var escaped: bool = event.effect == "escape"
	var hero: Actor = actors.hero
	var start := hero.position
	var facing := hero.facing
	var run := create_tween().set_parallel()
	for key in ["hero","pet"]:
		if key == "pet" and (not escaped or not actors.has(key) or not actors.pet.visible or event.pet_hp <= 0): continue
		var runner: Actor = actors[key]
		var motion := Vector2(214,123) if escaped else Vector2(52,30)
		runner.step_direction(motion)
		runner.walk = true
		pads[key].hide()
		run.tween_property(runner,"position",runner.position+motion,(.72 if escaped else .31)*pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if escaped:
			run.tween_property(runner,"modulate:a",0.,.31*pace).set_delay(.41*pace)
	if escaped: sound.cue("escape",pace)
	await run.finished
	hero.walk = false
	if escaped:
		if actors.has("pet"): actors.pet.walk = false
		impact.emit(event)
		return
	# Rotate the rig forward about its feet, then push up and retreat.
	var fall := create_tween()
	fall.tween_property(hero,"trip",1.,.15*pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	sound.cue("miss",pace)
	impact.emit(event)
	var recover := create_tween()
	recover.tween_property(hero,"trip",0.,.25*pace).set_delay(.23*pace)
	await recover.finished
	hero.facing = facing
	hero.walk = true
	var back := create_tween()
	back.tween_property(hero,"position",start,.3*pace)
	await back.finished
	hero.walk = false
	pads.hero.show()

func play_event(event: Dictionary, pace: float) -> void:
	if event.effect in ["escape","stumble"]:
		await _run(event,pace)
		return
	var unit: Actor = actors[event.actor]
	var target: Actor = actors[event.target]
	var start := unit.position
	var facing := unit.facing
	if event.has("capsule"):
		unit.step_direction(target.position-start)
		unit.strike()
		var fx:=preload("res://scripts/capsule_fx.gd").new()
		add_child(fx)
		fx.setup(units,start+Vector2.UP*unit._height*.54,target.position+Vector2.UP*target._height*.52,target._height,event.capsule,event.effect=="seal")
		var duration:=1.9*pace
		var spin:=create_tween()
		spin.tween_property(fx,"progress",fx.IMPACT,duration*fx.IMPACT)
		spin.tween_callback(_show_impact.bind(event,pace,true))
		spin.tween_property(fx,"progress",1.,duration*(1.-fx.IMPACT))
		await spin.finished
		fx.queue_free()
		unit.facing=facing
		return
	var ranged: bool = event.effect in ["heal","guard","fire","magic","miss"]
	if unit!=target:
		unit.step_direction(target.position-start)
		if ranged:
			unit.strike()
			var style := "fire" if event.effect=="fire" else "magic"
			var center := target.position+Vector2.UP*target._height*(.14 if target.down>0. else .5)
			await projectile(start+Vector2.UP*unit._height*.54,center,style,pace,event.get("element",""))
		else:
			var end := target.position+target.position.direction_to(start)*54
			unit.walk=true
			var charge := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			charge.tween_property(unit,"position",end,.31*pace)
			await charge.finished
			unit.walk=false
			unit.strike()
	_show_impact(event,pace)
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

func _show_impact(event: Dictionary, pace: float, cast_fx := false, word_offset := Vector2.ZERO) -> void:
	var target: Actor = actors[event.target]
	var element: String = event.get("element","")
	impact.emit(event)
	for key in bars:
		bars[key].value=event.vitals[key]
	var fallen: bool = event.vitals.get(event.target,1)<=0
	if event.effect in ["heal","guard","miss"]:
		sound.cue(event.effect)
		if event.effect!="miss" and not cast_fx: burst(target.position,"swirl",pace,element)
	elif event.actor!=event.target:
		if event.effect=="seal":
			sound.cue("seal")
		else:
			if not cast_fx:
				sound.cue("fire" if event.effect in ["fire","magic"] else "hit")
				burst(target.position+Vector2.UP*target._height*.5,"hit",pace,element)
			target.recoil()
		target.modulate=Color(1.55,1.25,.94)
		if not fallen: create_tween().tween_property(target,"modulate",Color.WHITE,.27*pace)
	elif event.amount!="":
		sound.cue("timeout" if event.effect=="timeout" else "heal")
	if bars.has(event.target): _show_life(event.target,not fallen,pace)
	# Withdrawals can happen during an owner heal (Sacrifice) or a
	# Transfer HP animation, as well as when the pet itself is struck.
	for key in ["pet","buddy0","buddy1"]:
		if actors.has(key) and event.vitals.get(key,1) <= 0: _show_life(key,false,pace)
	if event.amount!="": floating_word(target,event.amount,pace,word_offset)
