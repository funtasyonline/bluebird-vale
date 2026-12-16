extends Panel
## A read-only receipt. Retrying a disk write never resolves combat or rolls
## loot again. Keep the totals and return button visible even for large packs.
const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const WIDTH := 332
var _paper: Panel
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
	size.x = WIDTH
	add_theme_stylebox_override("panel",S.frame("indigo"))
	_save = save_result
	_return = leave
	_paper = S.plate(self,Rect2(),"paper")
	add_child(_details)
	_details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details.follow_focus = true
	_details.add_child(_content)
	_header(fight)
	_breakdown(fight,icon)
	_content.custom_minimum_size = Vector2(WIDTH-48,_y)
	add_child(_footer)
	_back = S.button(_footer,Rect2(0,0,109,33),"Continue",_exit.bind(false),true)
	_back.focus_mode = Control.FOCUS_ALL
	if fight.free_awarded > 0:
		_spend = S.button(_footer,Rect2(0,0,188,33),"Spend attribute points",_exit.bind(true))
		_spend.focus_mode = Control.FOCUS_ALL
	_error = S.label(_footer,Rect2(0,0,191,33),"Unsaved. Retry to keep rewards.",12,Color("#ffb491"))
	ensure_saved()
	get_parent().resized.connect(_fit)
	_back.grab_focus()

func _header(fight: Combat) -> void:
	var p := fight.profile
	S.titlebar(self,"Fight Result   ·   " + fight.outcome,_exit.bind(false),false)
	var rows := [[p.hero_name,fight.player_xp,"sun"]]
	for id in fight.pet_xp:
		rows.append([p.pet_name(id),fight.pet_xp[id],"egg"])
	for i in maxi(5,rows.size()):
		var strip := S.plate(self,Rect2(11,30+i*24,WIDTH-22,23),"paper")
		if i >= rows.size():
			strip.modulate.a = .74
			continue
		var row: Array = rows[i]
		S.tex(strip,Rect2(5,1,21,21),S.texture(row[2]))
		var name_tag := S.label(strip,Rect2(32,1,162,21),row[0],14,S.INK,false,true)
		name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var xp := S.label(strip,Rect2(195,1,101,21),"+ %d XP" % row[1],13,S.INK)
		xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_top = 32+maxi(rows.size(),5)*24
	S.label(self,Rect2(10,_top,WIDTH-20,23),"Lv. %d   ·   %d / %d XP     ·     Round %d" % [p.level,p.xp,p.xp_needed(),fight.round_no],12,S.GOLD,true)
	_top += 25
	if fight.free_awarded > 0:
		_line("Level up   %d → %d     +%d points to spend" % [fight.start_level,p.level,fight.free_awarded])
		var earned := PackedStringArray()
		for stat: String in fight.growth_awarded:
			earned.append("%s +%d" % [stat,fight.growth_awarded[stat]])
		_line("Random gains    "+"    ".join(earned))
		var hp_gain := 0
		var mp_gain := 0
		for step in fight.level_gains:
			hp_gain += step.hp
			mp_gain += step.mp
		_line("Max HP +%d    ·    Max MP +%d" % [hp_gain,mp_gain])
	if fight.coins_awarded > 0:
		S.tex(_content,Rect2(3,_y,23,23),S.texture("money"))
		S.label(_content,Rect2(34,_y,238,23),"You receive %d coins." % fight.coins_awarded,14,S.INK)
		_y += 25

func _section(title: String) -> void:
	S.label(_content,Rect2(3,_y,WIDTH-52,23),title,14,S.INK,false,true)
	_y += 23

func _line(value: String) -> void:
	var label := S.label(_content,Rect2(4,_y,WIDTH-56,21),"",13,S.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	label.size.x = WIDTH-56
	_y += maxi(21,ceili(label.get_combined_minimum_size().y)) + 1

func _breakdown(fight: Combat, icon: Callable) -> void:
	if fight.outcome=="Defeated":
		_line("The Keeper will help you recover.")
	elif fight.outcome=="Escaped":
		_line("You escaped safely.")
	if not fight.mastery_xp.is_empty():
		_section("Skill training")
		for key in fight.mastery_xp:
			var line := "%s  +%d XP" % [str(key).capitalize(),fight.mastery_xp[key]]
			if key in fight.mastery_levels: line += "  ·  Rank %d" % fight.mastery_levels[key]
			_line(line)
	if not fight.drops.is_empty():
		for drop in fight.drops:
			var tile := S.plate(_content,Rect2(1,_y,WIDTH-49,29),"glass")
			var tint := Data.Loot.color(drop.rarity)
			S.tex(tile,Rect2(3,2,25,25),icon.call(drop.id))
			var item := S.label(tile,Rect2(34,0,241,29),"%s ×%d" % [drop.name,drop.count],13,tint)
			item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			tile.tooltip_text = drop.name + "  ·  " + drop.rarity + "\n" + drop.note
			if drop.note != "Inventory":
				item.text += "  ·  " + drop.note
			_y += 31
	if not fight.quest_updates.is_empty():
		_section("Quest progress")
		for line in fight.quest_updates: _line(line)
	if not fight.captured_ids.is_empty() or not fight.pet_updates.is_empty():
		_section("Companions")
		var captured := PackedStringArray()
		for id in fight.captured_ids: captured.append(fight.profile.pet_name(id))
		if not captured.is_empty(): _line("Sealed    " + ", ".join(captured))
		for line in fight.pet_updates: _line(line)
	if not fight.discoveries.is_empty():
		_line("New doll    " + ", ".join(fight.discoveries))
	_y += 5

func _fit() -> void:
	var bounds: Vector2 = get_parent().size
	var height := mini(_top + maxi(_y,128) + 66,mini(456,int(bounds.y)-22))
	size = Vector2(WIDTH,height)
	position = ((bounds-size)*.5).round()
	_paper.position = Vector2(11,_top)
	_paper.size = Vector2(WIDTH-22,height-_top-56)
	_details.position = Vector2(17,_top+5)
	_details.size = Vector2(WIDTH-33,height-_top-66)
	_footer.position = Vector2(13,height-46)
	_error.visible = not _saved
	_back.text = "Continue" if _saved else "Retry save"
	_back.position.x = WIDTH-26-_back.size.x
	if _spend:
		_spend.visible = _saved
		_spend.position.x = 0
		_back.position.x = 197
	if not _saved: _back.position.x = 197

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
