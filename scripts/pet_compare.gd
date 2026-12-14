extends Control

signal closed

const Data = preload("res://scripts/profile.gd")
const Actor = preload("res://scripts/actor.gd")
const S = preload("res://scripts/skin.gd")
const ROLES = ["arms","armor","magic","soul"]

var _profile: Data
var _others: Array[String]
var _index: int
var _right: Control
var _counter: Label

func setup(profile: Data, id: String) -> void:
	_profile = profile
	_others = profile.roster.duplicate()
	_index = _others.find(id)
	_others.remove_at(_index)
	for i in Data.ATTRIBUTES.size():
		var row := S.plate(self,Rect2(0,84+i*21,502,21),"glass" if i%2 == 0 else "inset")
		S.label(row,Rect2(222,0,58,21),Data.ATTRIBUTES[i],12,S.GOLD,true,true)
		row.tooltip_text = "Growth shows the gain in a full six-level block, starting at level 1, 7, 13 and so on."
	_column(id,0)
	_counter = S.label(self,Rect2(316,255,96,30),"",13,S.PALE,true)
	var back := S.button(self,Rect2(0,256,136,28),"Back to list",closed.emit,true)
	back.focus_mode = FOCUS_ALL
	for step in [-1,1]:
		var caption := "Previous" if step == -1 else "Next"
		var button := S.button(self,Rect2(222 if step == -1 else 412,256,90,28),caption,_cycle.bind(step))
		button.accessibility_name = caption + " companion"
		button.focus_mode = FOCUS_ALL
		button.disabled = _others.size() == 1
	_cycle(0)

func _cycle(step: int) -> void:
	_index = posmod(_index + step,_others.size())
	if _right:
		remove_child(_right)
		_right.queue_free()
	_right = _column(_others[_index],254)
	_counter.text = "%d of %d" % [_index+1,_others.size()]

func _column(id: String, x: int) -> Control:
	var stats := _profile.pet_stats(id)
	var species := _profile.pet_species(id)
	var left := x == 0
	var col := Control.new()
	S.place(self,col,Rect2(x,0,248,252))
	col.mouse_filter = MOUSE_FILTER_IGNORE
	var card := S.plate(col,Rect2(0,0,248,62),"jade" if left else "slot")
	var actor := Actor.new()
	card.add_child(actor)
	actor.position = Vector2(35,52)
	actor.preview = true
	actor.setup(species, minf(Actor.field_height(species),44.0))
	var title := S.label(card,Rect2(74,2,167,22),_profile.pet_name(id),15,S.GOLD,false,true)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var info: Dictionary = Data.PETS[species]
	card.tooltip_text = "%s  ·  %s  ·  %s" % [title.text,info.name,info.element]
	var description: String = info.element if title.text == info.name else info.name
	S.label(card,Rect2(74,23,167,18),"%s  ·  Lv. %d" % [description,stats.level],12,S.CREAM)
	S.label(card,Rect2(74,40,167,18),"Bond %d  ·  %s" % [stats.bond,_profile.pet_role(id).capitalize()],12,S.PALE)
	var now_x := 148 if left else 26
	S.label(col,Rect2(now_x,62,74,22),"Current",12,S.CREAM,true)
	S.label(col,Rect2(2 if left else 100,62,146,22),"Growth / 6 levels",12,S.PALE,true)
	for i in Data.ATTRIBUTES.size():
		var y := 84 + i * 21
		var gain: int = stats.potential[i]
		var color := S.GOLD if Data.ATTRIBUTES[i] == stats.growth else Color("#82d6c1")
		S.label(col,Rect2(now_x,y,74,21),str(stats.attributes[i]),14,S.CREAM,true,true)
		S.label(col,Rect2(108 if left else 100,y,40,21),"+%d" % gain,13,color,true)
		var track := ColorRect.new()
		S.place(col,track,Rect2(12 if left else 144,y+8,92,5))
		track.mouse_filter = MOUSE_FILTER_IGNORE
		track.color = Color("#38516b")
		var bar := ColorRect.new()
		S.place(track,bar,Rect2(0,0,roundi(92.0*gain/13.0),5))
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.color = color
	for i in ROLES.size():
		var role: String = ROLES[i]
		var value := _profile.pet_effect(id,role)
		var reason := _profile.pet_role_error(id,role)
		var cell := S.plate(col,Rect2(i*63,214,59,38),"jade" if reason.is_empty() else "slot")
		cell.tooltip_text = "%s bonus at this level. %s" % [role.capitalize(),"Available" if reason.is_empty() else reason]
		S.label(cell,Rect2(0,1,59,17),role.capitalize(),11,S.PALE,true)
		S.label(cell,Rect2(0,17,59,19),"+%d" % value,13,S.GOLD if reason.is_empty() else S.CREAM,true,true)
	return col
