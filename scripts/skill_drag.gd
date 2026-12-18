extends RefCounted
## A drag carries an assignment, never a command to execute. The receiving
## bar checks this profile and revalidates the skill before writing anything.
const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Icons = preload("res://scripts/skill_icons.gd")

var profile: Data
var action: String
var bar := 0

static func attach(source: Control, traveler: Data, row: Dictionary) -> void:
	var command: String = row.action if row.has("action") else "cast:" + row.id
	var start := Callable()
	if traveler.can_bind(0,command):
		start = _start.bind(source,traveler,row,command)
	# The battle detail card is reused when the focused row changes.
	source.set_drag_forwarding(start,Callable(),Callable())
	if source is Panel:
		source.tooltip_text = "Drag to a traveler shortcut (1–8)." if start.is_valid() else ""
		source.mouse_default_cursor_shape = Control.CURSOR_ARROW

static func attach_pet(source: Control, traveler: Data, row: Dictionary, id: int) -> void:
	var command := "pet:%d"%id
	if not traveler.can_bind(1,command): return
	source.mouse_default_cursor_shape = Control.CURSOR_ARROW
	source.set_drag_forwarding(_start.bind(source,traveler,row,command,1),Callable(),Callable())

static func _start(_position: Vector2, source: Control, traveler: Data, row: Dictionary, command: String, side := 0) -> Variant:
	if not traveler.can_bind(side,command): return null
	var drag := new()
	drag.profile = traveler
	drag.action = command
	drag.bar = side
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image: Texture2D = Icons.texture(row.get("id","")) if side==0 else Icons.pet_texture(row)
	if not image:
		image = S.emblem("orange flame" if row.get("kind","") in ["magic","spell"] else "red fist")
	Icons._square(preview,Rect2(-21,-21,42,42),image,row.get("kind","") in ["magic","spell"])
	source.set_drag_preview(preview)
	return drag
