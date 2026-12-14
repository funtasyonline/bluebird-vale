extends Panel
## A read-only receipt. Retrying a disk write never resolves combat or rolls
## loot again. Keep the totals and return button visible even for large packs.
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const WIDTH := 486
const MINT := Color("#94e4c9")
const MUTED := Color("#bad0df")
var _details := ScrollContainer.new()
var _content := Control.new()
var _footer := Control.new()
var _back: Button
var _spend: Button
var _error: Label
var _save: Callable
var _return: Callable
var _saved := false
var _leaving := false
var _top := 0
var _y := 0

func setup(fight: Combat, icon: Callable, save_result: Callable, leave: Callable) -> void:
	name = "BattleRewards"
	add_theme_stylebox_override("panel",S.frame("indigo"))
	_save = save_result
	_return = leave
	_header(fight)
	add_child(_details)
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.follow_focus = true
	_details.add_child(_content)
	_breakdown(fight,icon)
	_content.custom_minimum_size = Vector2(WIDTH-48,_y)
	add_child(_footer)
	_back = S.button(_footer,Rect2(0,0,181,33),"Return to field",_exit.bind(false),true)
	_back.focus_mode = Control.FOCUS_ALL
	if fight.free_awarded > 0:
		_spend = S.button(_footer,Rect2(0,0,188,33),"Spend attribute points",_exit.bind(true))
		_spend.focus_mode = Control.FOCUS_ALL
	_error = S.label(_footer,Rect2(0,0,285,33),"Progress unsaved. Retry to keep rewards.",12,Color("#ffb491"))
	ensure_saved()
	get_parent().resized.connect(_fit)
	_back.grab_focus()

func _header(fight: Combat) -> void:
	var p := fight.profile
	var band := Art.plate(self,Rect2(7,7,WIDTH-14,51),"pearl")
	var emblem := "sun" if fight.xp_awarded>0 else "flee" if fight.outcome=="Escaped" else "moon"
	S.tex(band,Rect2(11,4,42,42),S.texture(emblem))
	var title := "Battle rewards" if fight.xp_awarded else "Battle results"
	S.label(band,Rect2(64,0,218,51),title,23,S.GOLD,false,true)
	var rounds := "%s   ·   Round %02d" % [fight.outcome, fight.round_no]
	var heading := S.label(band,Rect2(275,0,180,51),rounds,14,S.CREAM)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var stats := S.plate(self,Rect2(13,66,WIDTH-26,70),"inset")
	S.label(stats,Rect2(13,4,195,27),"Experience    +%d XP" % fight.player_xp,15,MINT)
	S.tex(stats,Rect2(309,6,23,23),S.texture("money"))
	S.label(stats,Rect2(337,4,118,27),"+%d coins" % fight.coins_awarded,15,S.GOLD)
	var rank := "Lv. %d" % p.level
	S.label(stats,Rect2(13,32,77,28),rank,14,S.CREAM,false,true)
	var gauge := Art.meter(stats,Rect2(79,39,367,15),"xp")
	gauge.max_value = p.level*24
	gauge.value = p.xp
	var xp := S.label(stats,Rect2(79,32,367,28),"%d / %d XP" % [p.xp,p.level*24],12,Color.WHITE,true)
	xp.add_theme_constant_override("outline_size",3)
	_top = 141
	if fight.free_awarded > 0:
		var growth := S.plate(self,Rect2(13,_top+2,WIDTH-26,56),"jade")
		S.label(growth,Rect2(12,2,214,25),"Level up   %d → %d" % [fight.start_level,p.level],16,S.GOLD,false,true)
		var free := S.label(growth,Rect2(208,2,239,25),"+%d points to spend" % fight.free_awarded,14,MINT)
		free.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var earned := PackedStringArray()
		for stat: String in fight.growth_awarded:
			earned.append("%s +%d" % [stat,fight.growth_awarded[stat]])
		S.label(growth,Rect2(12,26,438,24),"Random gains     "+"    ".join(earned),12,S.CREAM)
		_top += 62

func _section(title: String) -> void:
	S.label(_content,Rect2(2,_y,427,27),title,14,S.GOLD,false,true)
	_y += 27

func _line(value: String, tint := MUTED) -> void:
	var label := S.label(_content,Rect2(4,_y,430,23),"",13,tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	label.size.x = 430
	_y += maxi(23,ceili(label.get_combined_minimum_size().y)) + 1

func _breakdown(fight: Combat, icon: Callable) -> void:
	if fight.outcome=="Defeated":
		_line("The Keeper will help you recover.")
	elif fight.outcome=="Escaped":
		_line("You escaped safely.")
	elif fight.xp_awarded==0:
		_line("The pack fled before you could earn a reward.")
	if not fight.drops.is_empty():
		_section("Loot received")
		for drop in fight.drops:
			var tile := S.plate(_content,Rect2(0,_y,436,36),"glass")
			var tint := Data.Loot.color(drop.rarity)
			S.tex(tile,Rect2(5,3,30,30),icon.call(drop.id))
			var item := S.label(tile,Rect2(44,0,169,36),"%s ×%d" % [drop.name,drop.count],13,tint)
			item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			S.label(tile,Rect2(211,0,81,36),drop.rarity,12,tint,true)
			var where := S.label(tile,Rect2(293,0,134,36),"",11,MUTED)
			where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			where.text = drop.note
			tile.tooltip_text = drop.name + "  ·  " + drop.note
			_y += 39
	if not fight.quest_updates.is_empty():
		_section("Quest progress")
		for line in fight.quest_updates: _line(line,MINT)
	if not fight.captured_ids.is_empty() or not fight.pet_rewards.is_empty():
		_section("Companions")
		var captured := PackedStringArray()
		for id in fight.captured_ids: captured.append(fight.profile.pet_name(id))
		if not captured.is_empty(): _line("Sealed    " + ", ".join(captured),MINT)
		for line in fight.pet_rewards: _line(line,S.CREAM)
	if not fight.discoveries.is_empty():
		_section("Doll album")
		_line("New    " + ", ".join(fight.discoveries))
	_y += 5

func _fit() -> void:
	var bounds: Vector2 = get_parent().size
	var height := mini(_top + _y + 57,mini(660,int(bounds.y)-22))
	size = Vector2(WIDTH,height)
	position = ((bounds-size)*.5).round()
	_details.position = Vector2(19,_top)
	_details.size = Vector2(WIDTH-33,height-_top-57)
	_footer.position = Vector2(13,height-46)
	_error.visible = not _saved
	_back.text = "Return to field" if _saved else "Retry save"
	_back.position.x = (WIDTH-26-181)*.5
	if _spend:
		_spend.visible = _saved
		_spend.position.x = 39
		_back.position.x = 240
	if not _saved: _back.position.x = 279

func ensure_saved() -> bool:
	if not _saved:
		_saved = not _save.is_valid() or _save.call()
		_fit()
	return _saved

func _exit(spend: bool) -> void:
	if _leaving: return
	if not _saved:
		ensure_saved()
		return
	_leaving = true
	_return.call(spend)
