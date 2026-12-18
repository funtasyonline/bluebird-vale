extends RefCounted
const DEFAULTS := {
	"Inventory":KEY_I,"Pets":KEY_P,"Map":KEY_M,"Journal":KEY_J,
	"Work skills":KEY_W,"Attributes":KEY_A,"Friends":KEY_F,"Interface":KEY_F2,
	"Slot 1":KEY_1,"Slot 2":KEY_2,"Slot 3":KEY_3,"Slot 4":KEY_4,
	"Slot 5":KEY_5,"Slot 6":KEY_6,"Slot 7":KEY_7,"Slot 8":KEY_8,
	"Attack":KEY_F5,"Techniques":KEY_F6,"Defend":KEY_F7,"Use item":KEY_F8,
	"Capture":KEY_F9,"Change pet":KEY_F10,"Run":KEY_F11,"Chat":KEY_F12
}
static var file_path := "user://vale_controls.cfg"
static var settings := ConfigFile.new()
static func load_settings() -> void:
	settings.load(file_path)
	for name in ["Music","Sound"]:
		if AudioServer.get_bus_index(name)==-1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name)
		_apply(name)

static func _apply(name: String) -> void:
	var index := AudioServer.get_bus_index(name)
	if index < 0: return
	AudioServer.set_bus_mute(index,volume(name)==0)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.001,volume(name)/100.)))

static func volume(name: String) -> float:
	return clampf(settings.get_value("audio",name,30 if name=="Music" else 85),0,100)

static func set_volume(name: String, value: float) -> void:
	settings.set_value("audio",name,value)
	_apply(name)
	settings.save(file_path)

static func binding(action: String) -> int:
	return settings.get_value("keys",action,DEFAULTS[action])

static func action_for(code: int) -> String:
	for action in DEFAULTS:
		if binding(action)==code: return action
	return ""

static func rebind(action: String, code: int) -> void:
	var old := action_for(code)
	if old!="": settings.set_value("keys",old,binding(action))
	settings.set_value("keys",action,code)
	settings.save(file_path)

static func clear_keys() -> void:
	if settings.has_section("keys"): settings.erase_section("keys")
	settings.save(file_path)
