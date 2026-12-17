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

var timer_label: Label
var history_label: Label
var log_lines := PackedStringArray()

func setup(field, id: String, recipe: int, icon := Callable()) -> void:
	world = field
	skill = id
	index = recipe
	item = Work.RECIPES[skill][index][0]
	add_theme_stylebox_override("panel",S.bevel("azure"))
	size = Vector2(280,222)
	get_viewport().size_changed.connect(_fit)
	_fit()
	S.titlebar(self,"Work in progress",stopped.emit)
	var badge := S.plate(self,Rect2(11,34,49,49),"paper")
	if icon.is_valid(): S.tex(badge,Rect2(4,4,41,41),icon.call(item))
	heading = S.label(self,Rect2(67,33,202,22),"",14,S.GOLD,false,true)
	tool_label = S.label(self,Rect2(67,57,202,20),Work.tool(skill,index),12,Color("#93efd0"))
	var paper := S.plate(self,Rect2(10,90,260,80),"paper")
	detail = S.label(paper,Rect2(10,3,240,23),"",13,S.INK,false,true)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	history_label = S.label(paper,Rect2(10,26,240,48),"",11,S.INK)
	timer_label = S.label(self,Rect2(12,174,168,18),"",12,S.CREAM)
	stop_button = S.button(self,Rect2(189,177,80,34),"Stop",stopped.emit,true)
	stop_button.tooltip_text = "Stop working and move again"
	progress = Art.meter(self,Rect2(12,196,165,11),"green")
	progress.step = 0
	progress.max_value = Work.SECONDS
	progress.value = 0
	_status()

func _fit() -> void:
	position = Vector2(18,clampf(get_viewport_rect().size.y*.32,82,236))

func _status() -> void:
	heading.text = "%s  ·  Lv. %d" % [Work.NAMES[skill],Work.level(world.profile,skill)]
	if heading.get_minimum_size().x > 202: heading.add_theme_font_size_override("font_size",12)
	detail.text = "+%d   %s" % [completed,item] if completed else item
	history_label.text = "\n".join(log_lines) if completed else "Items go into your inventory."
	timer_label.text = "Working…"
	tooltip_text = "%s  ·  %d in inventory" % [item,world.profile.bag_count(item)]

func _pause(reason: String) -> void:
	# The traveler stays put until Stop even after running out of materials.
	paused = true
	timer_label.text = "Paused"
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
		timer_label.text = "Working%s   %d s" % [".".repeat(1+int(elapsed*3)%3),ceili(Work.SECONDS-elapsed)]
		world.hero.work_time = elapsed

func _complete_cycle() -> void:
	var p = world.profile
	var before := Work.level(p,skill)
	if not p.complete_work(world.area,skill,index):
		_pause(p.error_message)
		updated.emit(p.error_message)
		return
	completed += 1
	log_lines.insert(0,"+1 %s    ·    +%d XP" % [item,Work.gain(skill)])
	if log_lines.size() > 3: log_lines.resize(3)
	_status()
	var message := "%s  × 1   ·   %d in inventory" % [item,p.bag_count(item)]
	var level := Work.level(p,skill)
	if level > before: message += "   ·   %s Lv. %d" % [Work.NAMES[skill],level]
	var reason := Work.work_error(p,world.area,skill,index)
	if reason!="": _pause(reason)
	updated.emit(message)
