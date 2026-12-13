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

func to_entry() -> void:
	super()
	# A failed save keeps Rowan in the preview until the retry succeeds.
	if not profile: Data.save_root=_regular_folder

func _exit_tree() -> void:
	if Data.save_root==preview_folder: Data.save_root=_regular_folder
