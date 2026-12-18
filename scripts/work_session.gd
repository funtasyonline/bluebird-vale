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

func setup(field, id: String, recipe: int, icon := Callable()) -> void:
	world = field
	skill = id
	index = recipe
	item = Work.RECIPES[skill][index][0]
	add_theme_stylebox_override("panel",S.bevel("azure"))
	size = Vector2(280,152)
	get_viewport().size_changed.connect(_fit)
	_fit()
	S.titlebar(self,"Work in progress",stopped.emit)
	var badge := S.plate(self,Rect2(11,37,56,56),"paper")
	if icon.is_valid(): S.tex(badge,Rect2(4,4,48,48),icon.call(item))
	heading = S.label(self,Rect2(76,30,192,22),"",14,S.GOLD,false,true)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail = S.label(self,Rect2(76,52,192,21),"",13,S.CREAM)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tool_label = S.label(self,Rect2(76,74,192,18),Work.tool(skill,index),12,S.PALE)
	tool_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	timer_label = S.label(self,Rect2(12,102,168,20),"",12,S.CREAM)
	stop_button = S.button(self,Rect2(189,106,80,34),"Stop",stopped.emit,true)
	progress = Art.meter(self,Rect2(12,126,165,11),"green")
	progress.step = 0
	progress.max_value = Work.SECONDS
	progress.value = 0
	_status()

func _fit() -> void:
	position = Vector2(18,clampf(get_viewport_rect().size.y*.32,82,236))

func _status() -> void:
	heading.text = "%s   Lv. %d" % [Work.NAMES[skill],Work.level(world.profile,skill)]
	if heading.get_theme_font("font").get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x > 192:
		heading.add_theme_font_size_override("font_size",12)
	detail.text = item
	timer_label.text = "Working…"
	tooltip_text = item


func _pause(reason: String) -> void:
	# The traveler stays put until Stop even after running out of materials.
	paused = true
	timer_label.text = "Paused"
	world.put_away_tools()
	progress.value = 0
	heading.text = Work.NAMES[skill]
	tool_label.text = item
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
	_status()
	var message := "Received "+item+"."
	var level := Work.level(p,skill)
	if level > before: message += "   ·   %s Lv. %d" % [Work.NAMES[skill],level]
	var reason := Work.work_error(p,world.area,skill,index)
	if reason!="": _pause(reason)
	updated.emit(message)
