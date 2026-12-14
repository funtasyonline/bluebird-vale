extends "res://scripts/main.gd"
## Each playtest owns a temporary save directory for the lifetime of this scene.
var _regular_folder := Data.save_root
var _folder: DirAccess
var arguments := OS.get_cmdline_user_args()

func _ready() -> void:
	_folder = DirAccess.create_temp("funtasy-preview")
	if not _folder:
		push_error("Could not create temporary playtest saves.")
		get_tree().quit(1)
		return
	Data.save_root = _folder.get_current_dir()
	super()
	display._persistent = false
	var map_id := "gion"
	var item_id := ""
	var npc_id := ""
	for arg in arguments:
		if arg.begins_with("--map="): map_id = arg.trim_prefix("--map=")
		if arg.begins_with("--item="): item_id = arg.trim_prefix("--item=")
		if arg.begins_with("--npc="): npc_id = arg.trim_prefix("--npc=")
	var npc: Dictionary = Areas.CustomNPCs.npcs.get(npc_id,{})
	if npc_id: map_id = npc.get("area","")
	if map_id not in Areas.HOME or (item_id != "" and item_id not in Data.CustomItems.items):
		var warning := AcceptDialog.new()
		warning.title = "Playtest unavailable"
		warning.dialog_text = "Check the map, item or NPC in the content editor and save it again."
		warning.confirmed.connect(get_tree().quit)
		warning.canceled.connect(get_tree().quit)
		add_child(warning)
		warning.popup_centered()
		return
	var p := Data.new(true)
	p.local_profile = "Content Preview"
	p.hero_name = "Rowan"
	p.area = map_id
	p.spot = Areas.CustomNPCs.landing(npc) if npc else Areas.HOME[map_id]
	p.gion_coins = 10000
	var item: Dictionary = Data.CustomItems.items.get(item_id, {})
	if item.get("kind") == "gear":
		p.job = Data.GEAR_ITEMS[item.template].get("job", p.job)
	p.prepare_skill_test()
	p.rest()
	if item.get("kind") == "consumable":
		p.hp = 1
		p.mp = 0
		p.satiety = 0
	if item_id: p.add_stack(item_id)
	enter_world(p)
	if item_id: hud.panels.show_item(item_id)
	if npc: interact(npc_id)
	var title: String = npc.name if npc else item.name if item_id else Areas.TITLES[map_id]
	get_window().title = "Funtasy Online   ·   Playtest   ·   " + title
	log_line("Playtest   ·   Closing this window discards preview progress.")

# Skip the login screens from Main._ready(). Leaving the preview ends this
# process so regular travelers never share the preview's save location.
func to_entry() -> void:
	if profile: get_tree().quit()

func dispatch(key: String) -> void:
	if key == "switch" and not modal and not arena:
		dialog("End playtest", "Close this window and discard preview progress?", "End playtest", get_tree().quit)
	else:
		super(key)

func _exit_tree() -> void:
	if _folder and Data.save_root == _folder.get_current_dir(): Data.save_root = _regular_folder
