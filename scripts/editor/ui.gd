extends RefCounted

const TEXT := Color("#edf1f5")
const MUTED := Color("#9cabbc")
const GOLD := Color("#f1c579")
const TEAL := Color("#67d7c0")
const BG := Color("#10161f")
const SURFACE := Color("#19222e")
const DEEP := Color("#111a24")
const EDGE := Color("#303f50")
const RED := Color("#f4978a")

static func box(fill: Color, border: Color, x := 10, y := 6, radius := 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style

static func theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 15
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
	face.font_weight = 500
	result.default_font = face
	var focus := box(Color.TRANSPARENT, TEAL)
	for type in ["Button","OptionButton","CheckBox","LineEdit","TextEdit"]:
		result.set_color("font_color",type,TEXT)
		result.set_color("font_disabled_color",type,Color("6f8093"))
		result.set_color("font_placeholder_color",type,MUTED)
		result.set_color("font_pressed_color",type,TEAL)
		result.set_color("font_hover_pressed_color",type,TEAL)
		result.set_stylebox("focus",type,focus)
		if type == "CheckBox": continue
		if type in ["LineEdit","TextEdit"]:
			result.set_stylebox("normal",type,box(DEEP,EDGE))
			result.set_stylebox("read_only",type,box(BG,EDGE))
			result.set_color("selection_color",type,Color("35655f"))
		else:
			result.set_stylebox("normal",type,box(Color("223040"),EDGE))
			result.set_stylebox("hover",type,box(Color("2d3f53"),Color("53697f")))
			result.set_stylebox("pressed",type,box(Color("193d40"),Color("3c857d")))
			result.set_stylebox("hover_pressed",type,box(Color("22474c"),TEAL))
			result.set_stylebox("disabled",type,box(Color("192431"),Color("273444")))
	result.set_stylebox("panel","PopupMenu",box(SURFACE,EDGE,6,6))
	result.set_stylebox("hover","PopupMenu",box(Color("29444b"),Color("396765")))
	result.set_constant("v_separation","PopupMenu",9)
	result.set_stylebox("panel","PopupPanel",box(SURFACE,EDGE,12,12))
	result.set_stylebox("panel","AcceptDialog",box(SURFACE,EDGE,18,16))
	result.set_constant("buttons_separation","AcceptDialog",16)
	var border := box(Color("243446"),EDGE,6,6)
	border.expand_margin_top = 32
	border.shadow_size = 14
	border.shadow_color = Color("00000066")
	result.set_stylebox("embedded_border","Window",border)
	return result

static func label(caption: String, size := 15, color := TEXT) -> Label:
	var l := Label.new()
	l.text = caption
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

static func heading(caption: String) -> Label:
	var l := label(caption.to_upper(),12,MUTED)
	var face := FontVariation.new()
	face.variation_embolden = 0.4
	face.spacing_glyph = 1
	l.add_theme_font_override("font",face)
	return l

static func hint(caption: String) -> Label:
	var l := label(caption,14,MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(caption: String, action: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 34
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if action.is_valid(): b.pressed.connect(action)
	if accent:
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			var color := GOLD if state == "normal" else GOLD.darkened(.13) if state == "pressed" else GOLD.lightened(.18)
			b.add_theme_stylebox_override(state,box(color,color))
			b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",BG)
	return b

static func line(placeholder := "") -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.custom_minimum_size.y = 34
	edit.select_all_on_focus = true
	edit.text_submitted.connect(func(_s): edit.release_focus())
	return edit

static func number(value: float, low: int, high: int, action: Callable) -> SpinBox:
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.value = value
	field.select_all_on_focus = true
	field.value_changed.connect(func(v): action.call(int(v)))
	# Godot normally applies the text later in the frame. A Save button or
	# Ctrl+S must see the value that was just typed, even without Enter.
	field.get_line_edit().focus_exited.connect(field.apply)
	field.tooltip_text = "Enter %d to %d" % [low, high]
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return field

static func panel(inner: Control, padding := 16, color := SURFACE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",box(color,EDGE,padding,padding,9))
	p.add_child(inner)
	return p

static func row(gap := 8) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	return c

static func column(gap := 10) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation",gap)
	return c

static func expand(control: Control, vertical := false) -> Control:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical: control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return control

static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

# Display names can contain punctuation, non-Latin characters or duplicates.
# Keep the generated key ASCII and leave room for a numeric suffix.
static func next_id(title: String, existing: Dictionary, prefix: String, fallback: String, limit: int) -> String:
	var slug := ""
	for c in title.to_lower():
		if c in "abcdefghijklmnopqrstuvwxyz0123456789": slug += c
		elif not slug.is_empty() and not slug.ends_with("_"): slug += "_"
	slug = slug.trim_suffix("_")
	var stem := (prefix + (fallback if slug.is_empty() else slug)).left(limit)
	var key := stem
	var suffix := 2
	while key in existing:
		var ending := "_" + str(suffix)
		key = stem.left(limit - ending.length()) + ending
		suffix += 1
	return key

static func scroll(inner: Control) -> ScrollContainer:
	var c := ScrollContainer.new()
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.add_child(expand(inner))
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.follow_focus = true
	return c
