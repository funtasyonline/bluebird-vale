extends SceneTree
## godot --headless --script res://tests/item_editor.gd
## For UI previews, omit --headless and append -- --shots=path
const Editor = preload("res://scripts/editor/item_editor.gd")
const Items = Editor.Items
var editor := Editor.new()
var shots := ""
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		push_error(label)

func _layout(title: String) -> void:
	for _frame in 3: await process_frame
	check(editor.size.x <= root.size.x and editor.size.y <= root.size.y, "Editor fits the window at " + title)
	if shots:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots.path_join(title + ".png"))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	if shots and DirAccess.make_dir_recursive_absolute(shots) != OK:
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1088,545)
	editor.theme = Editor.UI.theme()
	editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(editor)
	await _layout("starter")
	check(editor.data.is_empty() and editor.preview_id().is_empty(), "Opening the picker leaves data unchanged")
	for row in editor._templates():
		check(Items.validate({"item_example":row}).is_empty(), "Valid template for " + row.name)
	for icon in Items.ICONS: check(Items.icon(icon) != null, "Inventory icon " + icon)
	editor._create(Items.defaults("consumable"))
	editor._name_field.text_changed.emit("Moon Tea")
	editor._set_value("hp",0)
	check(editor._validation.visible, "Show missing effect")
	editor._set_value("mp",25)
	check(not editor._validation.visible and editor.preview_id()=="item_moon_tea", "Valid consumable with a readable ID")
	editor._duplicate(editor.data.item_moon_tea)
	editor._name_field.text_changed.emit("Moon Tea")
	check(editor.preview_id()=="item_moon_tea_2", "Handle duplicate names")
	editor._remove()
	check(editor.data.size()==1, "Discard a new item")
	editor._create(Items.defaults("material"))
	editor._change_kind(Editor.KINDS.find("gear"))
	editor._change_model(Editor.Profile.GEAR_ITEMS.keys().find("willow_staff"))
	editor._name_field.text = "Willow Branch"
	editor._name_field.text_changed.emit(editor._name_field.text)
	editor._set_value("attribute",2)
	editor._set_value("description","Cut from a willow on the bank of Lily Pond.")
	check(editor.data.item_willow_branch.icon=="staff", "Use the gear model's icon")
	editor.refresh()
	check(editor._list.item_count==2, "All items visible with an empty search")
	await _layout("gear")
	editor.saved = JSON.parse_string(JSON.stringify(editor.data))
	editor.data = editor.saved.duplicate(true)
	editor.after_save()
	editor._change_kind(Editor.KINDS.find("material"))
	editor._change_model(0)
	editor._name_field.text_changed.emit("Silver Branch")
	check(editor.data.item_willow_branch.kind=="gear" and editor.data.item_willow_branch.template=="willow_staff", "Preserve saved IDs, types and models")
	editor._remove()
	check(editor.data.item_willow_branch.archived, "Keep saved items when archived")
	editor._remove()
	check(not editor.data.item_willow_branch.archived, "Restore stock")
	editor._search.text = "silver"
	editor._search.text_changed.emit(editor._search.text)
	check(editor._list.item_count==1, "Find a renamed item")
	check(Items.validate(editor.data).is_empty(), "Edits match runtime schema")
	root.size = Vector2i(1408,765)
	await _layout("wide")
	editor.free()
	if not failed: print("Item editor checks passed.")
	quit(int(failed))
