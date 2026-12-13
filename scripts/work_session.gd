extends Panel
## Session state is deliberately transient. Only completed cycles are saved.
signal stopped
signal updated(message: String)

const Work = preload("res://scripts/work_skills.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
var world
var skill: String
var index: int
var item: String
var elapsed := 0.0
var completed := 0
var paused := false
var heading: Label
var tool_label: Label
var detail: Label
var progress: ProgressBar
var stop_button: Button

func setup(field, id: String, recipe: int) -> void:
	world = field
	skill = id
	index = recipe
	item = Work.RECIPES[skill][index][0]
	add_theme_stylebox_override("panel",S.frame("rim"))
	size = Vector2(312,81)
	get_viewport().size_changed.connect(_fit)
	_fit()
	heading = S.label(self,Rect2(10,3,212,22),"",14,S.GOLD,false,true)
	tool_label = S.label(self,Rect2(10,24,216,18),Work.tool(skill,index),12,Color("#93efd0"))
	detail = S.label(self,Rect2(10,42,216,18),"",12,S.CREAM)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stop_button = S.button(self,Rect2(230,15,74,33),"Stop",stopped.emit,true)
	stop_button.tooltip_text = "Stop working and move again"
	progress = Art.meter(self,Rect2(9,64,294,9),"green")
	progress.step = 0
	progress.max_value = Work.SECONDS
	progress.value = 0
	_status()

func _fit() -> void:
	# Leave the inventory tabs exposed at 800 × 600.
	var width := get_viewport_rect().size.x
	var x := minf(roundf((width-size.x)*.5),width-282-size.x)
	position = Vector2(x,72 if width<880 else 66)

func _status() -> void:
	heading.text = "%s  ·  Lv. %d" % [Work.NAMES[skill],Work.level(world.profile,skill)]
	if heading.get_minimum_size().x > 212: heading.add_theme_font_size_override("font_size",12)
	detail.text = "+%d   %s" % [completed,item] if completed else item
	tooltip_text = "%s  ·  %d in pouch" % [item,world.profile.work_items.get(item,0)]

func _pause(reason: String) -> void:
	# The traveler stays put until Stop even after running out of materials.
	paused = true
	world.put_away_tools()
	progress.value = 0
	heading.text = "Paused  ·  Stop to move"
	tool_label.text = Work.NAMES[skill]
	detail.text = reason
	tooltip_text = reason

func advance(delta: float) -> void:
	if paused: return
	elapsed += delta
	while not paused and elapsed >= Work.SECONDS:
		elapsed -= Work.SECONDS
		_complete_cycle()
	if not paused:
		progress.value = elapsed
		world.hero.work_time = elapsed

func _complete_cycle() -> void:
	var p = world.profile
	var before := Work.level(p,skill)
	if not p.complete_work(world.area,skill,index):
		_pause(p.error_message)
		updated.emit(p.error_message)
		return
	completed += 1
	_status()
	var message := "%s  × 1   ·   %d in work pouch" % [item,p.work_items[item]]
	var level := Work.level(p,skill)
	if level > before: message += "   ·   %s Lv. %d" % [Work.NAMES[skill],level]
	var reason := Work.work_error(p,world.area,skill,index)
	if reason!="": _pause(reason)
	updated.emit(message)
