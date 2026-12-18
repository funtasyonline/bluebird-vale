extends RefCounted
## Only the other slots of the signed-in local profile are addressable.
const Data = preload("res://scripts/profile.gd")
var sender: Data
var deliver_live: Callable

func _init(p: Data) -> void:
	sender = p

func directory() -> Array[Data]:
	var travelers: Array[Data] = []
	for slot in range(3):
		if sender.slot == slot: continue
		var other := Data.new(sender.testing_skills())
		other.local_profile = sender.local_profile
		if other.load_profile(slot): travelers.append(other)
	return travelers

func send(recipient: String,message: String,kind := "Mail") -> String:
	if recipient.strip_edges().is_empty(): return "Choose a traveler first."
	if message.strip_edges().is_empty(): return "Enter a message."
	var matches := directory().filter(func(other): return other.hero_name.nocasecmp_to(recipient.strip_edges())==0)
	if matches.is_empty(): return "No other traveler with that name on this profile."
	if matches.size()>1: return "Two travelers have that name. Delivery cancelled."
	var target: Data = matches[0]
	# A running traveler owns the latest state, including unsaved movement.
	if deliver_live.is_valid():
		var result = deliver_live.call(target.slot,message,kind)
		if result != null: return result
	if kind=="Whisper": return "%s is offline."%target.hero_name
	if not target.receive_letter(sender.hero_name,message,kind): return target.error_message
	return ""
