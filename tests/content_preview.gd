extends SceneTree
## godot --headless --script res://tests/content_preview.gd
const Preview = preload("res://scenes/ContentPreview.tscn")
const Data = preload("res://scripts/profile.gd")
const Draft = preload("res://scripts/editor/map_draft.gd")
const Items = Data.CustomItems
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func run() -> void:
	var original := Data.save_root
	var staff := Items.defaults("gear")
	staff.template = "willow_staff"
	var tea := Items.defaults("consumable")
	tea.mp = 2
	tea.food = 5
	Items.items = {"item_staff":staff, "item_tea":tea}
	var source := {
		"maps":{"map_hill":Draft.template("Hill", "meadow", true)},
		"links":[{"a":["map_hill",900,576], "b":["town",768,540]}]
	}
	check(Draft.Areas.install_maps(source).is_empty(), "Preview map installed")
	for flag in ["--map=town", "--map=map_hill", "--item=item_staff", "--item=item_tea"]:
		var scene = Preview.instantiate()
		scene.arguments = PackedStringArray([flag])
		root.add_child(scene)
		await process_frame
		var p: Data = scene.profile
		var folder := Data.save_root
		check(folder != original and p.file_path().get_base_dir() == folder, "Isolated save folder")
		check(p.quest == "complete" and p.spot == scene.Areas.HOME[p.area], "Start at spawn with routes available")
		if flag.begins_with("--map="):
			check(p.area == flag.trim_prefix("--map=") and scene.save(), "Preview starts on requested map")
		else:
			var item: String = flag.trim_prefix("--item=")
			check(p.area == "gion" and scene.hud.panels.item_key == item, "Selected item visible in Gion inventory")
			if item == "item_staff":
				check(p.job == "Diviner" and p.equip(item), "Wear class-specific gear")
			else:
				check(p.consume_work_item(item) and p.hp + p.food_healing == 19 and p.mp == 2 and p.satiety == 5, "Apply all effects")
		check(FileAccess.file_exists(p.file_path()), "Playtest can save")
		scene.free()
		check(Data.save_root == original and not DirAccess.dir_exists_absolute(folder), "Discard preview saves and restore original folder")
	if not failed: print("Content preview checks passed.")
	quit(int(failed))
