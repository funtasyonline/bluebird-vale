extends "res://scripts/main.gd"
## F6 on Gion.tscn. Isolate this traveler from the normal save slots.
var preview_folder := OS.get_user_data_dir().path_join("gion_preview")
var _regular_folder := Data.save_root

func _ready() -> void:
	super()
	if DirAccess.make_dir_recursive_absolute(preview_folder) != OK:
		push_error("Could not create the Gion preview folder.")
		return
	Data.save_root=preview_folder
	var args := OS.get_cmdline_user_args()
	if "--rowan" in args or "--elara" in args:
		_party_preview(int("--elara" in args))
		return
	var p := Data.new(test_all_skills)
	p.hero_name="Rowan"
	p.local_profile="Gion Preview"
	if p.load_profile(0):
		enter_world(p)
		return
	if p.error_message!="":
		Data.save_root=_regular_folder
		push_error(p.error_message)
		return
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.recruit(Data.PetStats.GION.pick_random())
	p.rest()
	enter_world(p)

# The party shortcut opens two distinct preview slots at walking distance.
# Reunite on launch even if one window previously closed in a different room.
func _party_preview(slot: int) -> void:
	var p := Data.new(test_all_skills)
	p.local_profile = "Party Preview"
	if not p.load_profile(slot):
		if p.error_message != "":
			push_error(p.error_message)
			Data.save_root = _regular_folder
			return
		p.slot = slot
		p.legacy = true
		p.quest = "complete"
		p.claimed.assign(Data.CHESTS)
		p.hero_name = "Rowan" if slot == 0 else "Elara"
		p.race = "Human" if slot == 0 else "Elf"
		p.feminine = slot == 1
		p.job = "Soldier" if slot == 0 else "Diviner"
		p.equipment = p.starter_equipment()
		p.recruit("wood_rat" if slot == 0 else "water_spider")
		p.add_stack("capsule_2",3)
		p.add_stack("capsule_3",2)
	p.area = "gion"
	p.spot = Areas.Gion.HOME + Vector2(46*slot,0)
	p.rest()
	if p.save_profile() != OK:
		push_error(p.error_message)
		Data.save_root = _regular_folder
		return
	get_window().title = "Party Preview   ·   " + p.hero_name
	enter_world(p)
	log_line("Right-click the other traveler, then click Party to follow.")

func to_entry() -> void:
	super()
	# A failed save keeps Rowan in the preview until the retry succeeds.
	if not profile: Data.save_root=_regular_folder

func _exit_tree() -> void:
	if Data.save_root==preview_folder: Data.save_root=_regular_folder
