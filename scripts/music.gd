extends AudioStreamPlayer
# A four-voice plucked waltz, mixed separately from field and battle sounds.
const SCORE = [
	[50,57,66,69,74,73],[45,57,64,69,73,71],[47,54,62,66,71,69],[43,55,62,67,69,66],
	[50,57,66,69,74,78],[45,52,64,76,73,69],[43,55,62,71,69,67],[45,52,64,69,0,0],
	[47,54,62,71,73,74],[42,54,61,69,73,78],[43,55,62,79,78,74],[50,57,66,76,74,69],
	[40,52,59,67,71,74],[45,57,64,73,76,69],[50,57,66,74,0,69],[45,52,64,67,66,64]]
var voices := []
var beat := 0
var delay := 0.
var samples := {}
func _ready() -> void:
	bus="Music"
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	for i in 5:
		var v := AudioStreamPlayer.new()
		v.bus="Music"
		add_child(v)
		voices.append(v)

func _process(delta: float) -> void:
	delay-=delta
	if delay>0: return
	delay+=.355
	var note: int = SCORE[beat/6][beat%6]
	var v: AudioStreamPlayer = voices[beat%5]
	v.volume_db=-19 if beat%6 in [0,3] else -25
	beat=(beat+1)%(6*SCORE.size())
	if not note: return
	if not samples.has(note):
		var hz := 440.*pow(2.,(note-69.)/12.)
		var generator=preload("res://scripts/battle_sound.gd").new()
		samples[note]=generator.synthesize([hz,hz,1.67,0.])
		generator.free()
	v.stream=samples[note]
	v.play()
