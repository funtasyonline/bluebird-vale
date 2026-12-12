extends "res://scripts/main.gd"
## F6 on Gion.tscn. Isolate this traveler from the normal save slots.
func _ready() -> void:
	super()
	var folder := OS.get_user_data_dir().path_join("gion_preview")
	DirAccess.make_dir_recursive_absolute(folder)
	Data.save_root=folder
	var p := Data.new()
	p.hero_name="Rowan"
	p.local_profile="Gion Preview"
	if p.load_profile(0):
		enter_world(p)
		return
	if p.error_message!="":
		push_error(p.error_message)
		return
	p.legacy=true
	p.quest="complete"
	p.claimed.assign(Data.CHESTS)
	p.area="gion"
	p.spot=Areas.Gion.HOME
	p.recruit("slime")
	p.rest()
	enter_world(p)
