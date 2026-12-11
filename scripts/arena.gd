extends Control

signal finished
const S = preload("res://scripts/skin.gd")
const Actor = preload("res://scripts/actor.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
var fight: Combat
var busy := false
var order := "Assist"
var actors := {}
var hero_hp_bar: ProgressBar
var enemy_hp_bar: ProgressBar
var hero_text: Label
var enemy_text: Label
var round_text: Label
var log_text: Label
var commands: Array[Button] = []
var pet_button: Button
var details: Label
var history: Array[String] = []
var pace := 1.0
var action_layer: Panel
var pet_panel: Panel
var reward_panel: Panel

func _ready() -> void:
	size = Vector2(1152,768)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var p := fight.profile
	S.tex(self,Rect2(0,0,1152,768),preload("res://assets/meadow.webp"),true)
	for info in [["enemy",fight.species,Vector2(355,340),112],["hero",p.race.to_lower(),Vector2(779,456),135],["pet",p.pet,Vector2(657,493),84]]:
		if str(info[1]).is_empty():
			continue
		var unit := Actor.new()
		add_child(unit)
		unit.position = info[2]
		unit.setup(info[1],info[3],p.dye if info[0]=="hero" else -1)
		unit.face(5 if info[0]=="enemy" else -5)
		actors[info[0]] = unit
	var enemy_panel := S.panel(self,Rect2(29,29,295,90))
	S.label(enemy_panel,Rect2(14,6,270,32),Data.PETS[fight.species].name,24,S.CREAM,false,true)
	enemy_text = S.label(enemy_panel,Rect2(15,40,263,20),"",14,S.GOLD)
	enemy_hp_bar = S.bar(enemy_panel,Rect2(15,68,264,10),fight.enemy_hp,fight.enemy_max,Color("#d9705d"))
	var title := S.panel(self,Rect2(421,28,310,60),S.DEEP)
	round_text = S.label(title,Rect2(7,2,296,55),"",22,S.GOLD,true,true)
	var party := S.panel(self,Rect2(828,29,295,90))
	S.label(party,Rect2(14,6,264,32),p.hero_name,24,S.CREAM,false,true)
	hero_text = S.label(party,Rect2(15,40,270,20),"",14,S.GOLD)
	hero_hp_bar = S.bar(party,Rect2(15,68,264,10),p.hp,p.max_hp(),Color("#88b97c"))
	pet_panel = S.panel(self,Rect2(814,423,307,99),S.DEEP)
	S.label(pet_panel,Rect2(14,7,279,24),"Companion order",16,S.GOLD)
	pet_button = S.button(pet_panel,Rect2(14,40,279,43),"",toggle_order)
	pet_button.tooltip_text = "Assist attacks. Guard holds the pet back and reduces incoming damage."
	pet_panel.visible = not p.pet.is_empty()
	action_layer = S.panel(self,Rect2(25,544,1102,195))
	S.label(action_layer,Rect2(21,10,410,33),"Battle commands",25,S.GOLD,false,true)
	details = S.label(action_layer,Rect2(426,11,653,30),"",15,S.PALE)
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var titles := ["Strike",str(Data.SKILL[p.job]),"Guard","Field herb","Seal stone","Flee"]
	var actions := ["attack","skill","guard","herb","seal","flee"]
	for i in range(actions.size()):
		var b := S.button(action_layer,Rect2(20+i*178,56,169,47),titles[i],act.bind(actions[i]),i==0)
		b.set_meta("action",actions[i])
		commands.append(b)
	commands[1].tooltip_text = "Spend 3 MP. " + str(Data.DESCRIPTIONS[p.job])
	commands[3].tooltip_text = "Spend one field herb to recover up to 18 HP."
	commands[4].tooltip_text = "Weaken the wild pet to half HP or less, then spend one seal stone."
	var journal := S.panel(action_layer,Rect2(19,119,1063,58),S.DEEP,Color("#66766a"))
	log_text = S.label(journal,Rect2(12,3,1040,51),"",15,S.CREAM)
	add_log("A wild %s appeared." % Data.PETS[fight.species].name)
	refresh()

func toggle_order() -> void:
	if busy:
		return
	order = "Guard" if order == "Assist" else "Assist"
	refresh()

func add_log(message: String) -> void:
	history.append(message)
	log_text.text = "\n".join(history.slice(maxi(0,history.size()-2)))

func set_vitals(hp: int, mp: int, enemy_hp: int) -> void:
	var p := fight.profile
	hero_hp_bar.value = hp
	enemy_hp_bar.value = enemy_hp
	hero_text.text = "%s   ·   HP %d/%d   ·   MP %d/%d" % [p.job,hp,p.max_hp(),mp,p.max_mp()]
	enemy_text.text = "%s   ·   HP %d/%d" % [Data.PETS[fight.species].element,enemy_hp,fight.enemy_max]

func refresh() -> void:
	set_vitals(fight.profile.hp,fight.profile.mp,fight.enemy_hp)
	round_text.text = "Round %02d" % fight.round_no
	for b in commands:
		b.disabled = busy or not fight.allowed(b.get_meta("action"))
	pet_button.disabled = busy
	if not fight.profile.pet.is_empty():
		pet_button.text = "%s   ·   %s   ↔" % [Data.PETS[fight.profile.pet].name,order]
	details.text = "3 MP per skill    ·    Herbs %d    ·    Stones %d    ·    Seal at %d HP" % [fight.profile.herbs,fight.profile.stones,floori(fight.enemy_max/2.0)]

func act(action: String) -> void:
	if busy or not fight.resolve(action,order):
		return
	busy = true
	for b in commands:
		b.disabled = true
	pet_button.disabled = true
	for event in fight.events:
		add_log(event.text)
		set_vitals(event.hp,event.mp,event.enemy_hp)
		await animate_event(event)
	busy = false
	refresh()
	if not fight.outcome.is_empty():
		result()

func animate_event(event: Dictionary) -> void:
	var unit: Node2D = actors[event.actor]
	var target: Node2D = actors[event.target]
	if unit != target:
		var start := unit.position
		var lunge := start + start.direction_to(target.position) * 32
		var tween := create_tween()
		tween.tween_property(unit,"position",lunge,0.11*pace)
		tween.tween_property(unit,"position",start,0.16*pace)
	if not str(event.amount).is_empty():
		var word := S.label(self,Rect2(target.position.x-98,target.position.y-144,196,40),event.amount,26,S.CREAM,true,true)
		word.add_theme_constant_override("outline_size",7)
		var rise := create_tween().set_parallel(true)
		rise.tween_property(word,"position:y",word.position.y-30,0.55*pace)
		rise.tween_property(word,"modulate:a",0.0,0.23*pace).set_delay(0.32*pace)
		rise.chain().tween_callback(word.queue_free)
	await get_tree().create_timer(0.61*pace).timeout

func result() -> void:
	var p := fight.profile
	pet_panel.hide()
	action_layer.hide()
	var dim := S.shade(self,0.28,true)
	reward_panel = S.panel(dim,Rect2(293,269,566,251))
	S.label(reward_panel,Rect2(17,14,532,59),fight.outcome,39,S.GOLD,true,true)
	var msg := "Gained 12 XP."
	match fight.outcome:
		"Sealed": msg = "%s joined your pet book.  •  +12 XP" % Data.PETS[fight.species].name
		"Defeated": msg = "The keeper carries you to the village fountain."
		"Escaped": msg = "You found the path back to safety."
	S.label(reward_panel,Rect2(15,82,536,42),msg,17,S.CREAM,true)
	S.label(reward_panel,Rect2(16,127,534,28),"Level %d   ·   %d / %d XP" % [p.level,p.xp,p.level*24],15,S.PALE,true)
	S.button(reward_panel,Rect2(139,179,288,46),"Return to the field  ›",func(): finished.emit(),true)

