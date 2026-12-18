extends AudioStreamPlayer
## The project can assign a licensed background track in the main scene.
## Leave the music channel silent when there is no configured stream.
func _ready() -> void:
	bus = "Music"
	var track := ProjectSettings.get_setting("audio/vale/background_track","") as String
	if track.begins_with("res://") and ResourceLoader.exists(track,"AudioStream"):
		stream=load(track) as AudioStream
	if stream and DisplayServer.get_name()!="headless":
		finished.connect(play)
		play()
