extends RefCounted
## A drag carries an assignment, never a command to execute. The receiving
## bar checks this profile and revalidates the skill before writing anything.
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Icons = preload("res://scripts/skill_icons.gd")

var profile: Data
var action: String

static func attach(source: Control, traveler: Data, row: Dictionary) -> void:
	var command: String = row.action if row.has("action") else "cast:" + row.id
	var start := Callable()
	if traveler.can_bind(0,command):
		start = _start.bind(source,traveler,row,command)
	# The battle detail card is reused when the focused row changes.
	source.set_drag_forwarding(start,Callable(),Callable())
	if source is Panel:
		source.tooltip_text = "Drag to a traveler shortcut (1–8)." if start.is_valid() else ""
		source.mouse_default_cursor_shape = Control.CURSOR_DRAG if start.is_valid() else Control.CURSOR_ARROW

static func _start(_position: Vector2, source: Control, traveler: Data, row: Dictionary, command: String) -> Variant:
	if not traveler.can_bind(0,command): return null
	var drag := new()
	drag.profile = traveler
	drag.action = command
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the pointer and the destination visible along the bottom edge.
	var tag := S.plate(preview,Rect2(0,-68,0,40),"indigo")
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := S.label(tag,Rect2(9,0,0,40),row.name,13,S.GOLD)
	tag.size.x = title.get_combined_minimum_size().x + 54
	tag.position.x = 20 - tag.size.x
	var rect := Rect2(tag.size.x-36,4,32,32)
	if not Icons.place(tag,rect,row.get("id","")):
		var spell: bool = row.get("kind","") == "spell" or (command == "skill" and traveler.job == "Diviner")
		S.tex(tag,rect,S.texture("magic" if spell else "skills"))
	source.set_drag_preview(preview)
	return drag
