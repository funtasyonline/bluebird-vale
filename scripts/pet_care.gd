extends Control

signal updated(message: String, fed: bool)
signal back
signal food_chosen(key: String)

const Data = preload("res://scripts/profile.gd")
const S = preload("res://scripts/skin.gd")
const Art = preload("res://scripts/hud_art.gd")
var profile: Data
var id: String
var _foods: Array[String]
var _choice := 0
var _food: Label
var _effect: Label
var _feed_button: Button
var _nickname: LineEdit

func setup(owner_profile: Data, selected: String, food_key: String) -> void:
	profile = owner_profile
	id = selected
	var record: Dictionary = profile.pet_progress[id]
	var species: Dictionary = Data.PETS[record.species]
	_line(5,"%s   ·   %s" % [species.name,species.element],S.GOLD,165)
	S.button(self,Rect2(174,4,80,23),"Stats",back.emit,true)
	_nickname = Art.field(self,Rect2(8,32,158,26),species.name,Data.PetStats.NAME_LIMIT)
	_nickname.name = "PetNickname"
	_nickname.accessibility_name = "Companion nickname"
	_nickname.tooltip_text = "Up to %d characters. Clear to restore the species name." % Data.PetStats.NAME_LIMIT
	_nickname.text = record.nickname
	_nickname.text_submitted.connect(_rename)
	S.button(self,Rect2(174,32,80,26),"Rename",func(): _rename(_nickname.text))
	var star := S.button(self,Rect2(8,64,98,23),"★ Favorite" if record.favorite else "Favorite",_favorite,record.favorite)
	star.tooltip_text = "Toggle the gold star in your Pet List."
	_line(65,"Owner · " + record.owner,S.CREAM,141,111)
	var place: String = Data.Areas.TITLES.get(record.location,record.location)
	_line(89,"%s   ·   %s" % [record.origin,place])
	var tray := S.plate(self,Rect2(7,115,246,119),"slot")
	_foods = profile.pet_foods()
	_choice = maxi(0,_foods.find(food_key))
	for direction in [-1,1]:
		var button := S.button(tray,Rect2(6 if direction < 0 else 213,6,27,26),"‹" if direction < 0 else "›",_select.bind(direction))
		button.accessibility_name = "Previous food" if direction < 0 else "Next food"
		button.disabled = _foods.size() < 2
	_food = S.label(tray,Rect2(34,6,178,26),"",13,S.GOLD,true,true)
	_food.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_effect = S.label(tray,Rect2(4,35,238,20),"",12,S.CREAM,true)
	_feed_button = S.button(tray,Rect2(144,59,94,28),"Feed",_feed,true)
	var progress := floori(100 * record.travel / Data.PetStats.WALK_DISTANCE)
	var walk := S.label(tray,Rect2(6,59,134,28),"Long walk   %d%%" % progress,12,S.PALE,true)
	walk.mouse_filter = MOUSE_FILTER_PASS
	walk.tooltip_text = "Walk together for +1 Bond and a fresh appetite."
	S.label(tray,Rect2(3,91,240,21),"One serving per win or long walk",12,S.PALE,true)
	_select(0)

func _line(y: int, value: String, color := S.CREAM, width := 244, x := 8) -> void:
	var label := S.label(self,Rect2(x,y,width,22),value,12,color,true)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = MOUSE_FILTER_PASS
	label.tooltip_text = value

func _select(direction: int) -> void:
	_choice = posmod(_choice + direction,_foods.size())
	if direction != 0: food_chosen.emit(_foods[_choice])
	var plan := profile.feeding(id,_foods[_choice])
	_food.text = "%s  × %d" % [plan.name,plan.count]
	_food.mouse_filter = MOUSE_FILTER_PASS
	_food.tooltip_text = _food.text
	_effect.text = "Use 1   ·   +%d Bond" % plan.gain if plan.gain else plan.reason
	_feed_button.disabled = plan.gain == 0
	_feed_button.tooltip_text = _effect.text

func _feed() -> void:
	var before: int = profile.pet_progress[id].bond
	var key := _foods[_choice]
	var food: String = profile.feeding(id,key).name
	if profile.feed_pet(id,key):
		updated.emit("Used 1 %s. %s" % [food,profile.bond_message(id,before)],true)
	else:
		updated.emit(profile.error_message,false)

func _rename(text: String) -> void:
	if profile.rename_pet(id,text):
		updated.emit("Companion name saved. " + profile.pet_name(id),false)
	else:
		updated.emit(profile.error_message,false)

func _favorite() -> void:
	if profile.favorite_pet(id): updated.emit("",false)
	else: updated.emit(profile.error_message,false)
