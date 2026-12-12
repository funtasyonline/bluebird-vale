extends Panel
## Only one list is mounted at once. Bind each choice to the displayed round.

signal selected(action: String, round_no: int)
signal dismissed

const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const TITLES = {
	"magic": "Magical Skills", "skills": "Class Skills", "bag": "Item",
	"pets": "Pet List", "log": "Battle log"
}
const HINTS = {
	"Diviner": "Send a bolt of fire at one enemy.",
	"Soldier": "Strike and soften the next blow.",
	"Journeyman": "Spare at least 1 HP. An assisting pet can still defeat the target."
}
const WIDTH := 250
var log_view: RichTextLabel
var choices: Array[Button] = []

func _ready() -> void:
	add_theme_stylebox_override("panel", S.frame("azure"))
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(get_parent().size.x - WIDTH - 64, 26)
	hide()

func show_list(key: String, fight: Combat, order: String, history: Array[String]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	log_view = null
	choices.clear()
	size = Vector2(WIDTH, {"magic": 147, "skills": 147, "pets": 187, "bag": 211, "log": 236}[key])
	S.titlebar(self, TITLES[key], dismissed.emit, false)
	var p := fight.profile
	match key:
		"skills", "magic":
			if (key == "magic") == (p.job == "Diviner"):
				row(fight, 32, "skill", Data.SKILL[p.job], "%d MP" % Combat.SKILL_COST, HINTS[p.job])
				hint(111, "%s    ·    %d MP available" % [p.job, p.mp], S.GOLD)
			else:
				var other := "Class Skills" if key == "magic" else "Magical Skills"
				hint(37, "No techniques learned here.", S.GOLD)
				hint(76, "Find %s in %s or press F6." % [Data.SKILL[p.job], other])
		"bag":
			row(fight, 32, "herb", "Field herb", "× %d" % p.herbs, "Restore up to 18 HP.")
			row(fight, 102, "seal", "Seal stone", "× %d" % p.stones, "Capture guaranteed at half HP.")
			hint(171, "Foe %d / %d HP    ·    Seal at ≤ %d" % [fight.enemy_hp, fight.enemy_max, fight.seal_limit()], S.GOLD)
		"pets":
			if p.pet.is_empty():
				hint(36, "No companion is following you.", S.GOLD)
				hint(80, "Call a companion from the Pet List in the field.")
			else:
				hint(29, "%s    ·    %s" % [Data.PETS[p.pet].name, order], S.GOLD)
				for i in 2:
					var option: String = ["Assist", "Guard"][i]
					var button := choice(Rect2(12 + 116 * i, 69, 110, 31), option, option, fight.round_no)
					button.disabled = order == option
				hint(105, "Assist adds a strike.\nGuard holds back and shields you.")
				hint(146, "Changing orders costs no turn.", S.GOLD)
		"log":
			log_view = RichTextLabel.new()
			log_view.scroll_following = true
			log_view.add_theme_font_size_override("normal_font_size", 12)
			log_view.add_theme_color_override("default_color", S.CREAM)
			S.place(self, log_view, Rect2(11, 32, WIDTH - 22, 192))
			log_view.text = "\n".join(history)
	show()
	for b in choices:
		if not b.disabled:
			b.grab_focus()
			break

func hint(y: int, message: String, tone: Color = S.CREAM) -> void:
	# Let wrapping determine the minimum size before measuring the text.
	var label := S.label(self, Rect2(11, y, WIDTH - 22, 34), "", 12, tone, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = message

func choice(rect: Rect2, title: String, action: String, round_no: int) -> Button:
	var button := S.button(self, rect, title, selected.emit.bind(action, round_no), true)
	button.focus_mode = Control.FOCUS_ALL
	button.accessibility_name = title
	choices.append(button)
	return button

func row(fight: Combat, y: int, action: String, title: String, cost: String, description: String) -> void:
	var reason := fight.unavailable(action)
	var button := choice(Rect2(11, y, 153, 31), title, action, fight.round_no)
	button.disabled = not reason.is_empty()
	button.tooltip_text = reason if button.disabled else description
	button.accessibility_description = "%s. %s" % [cost, button.tooltip_text]
	S.label(self, Rect2(166, y, 71, 31), cost, 14, S.GOLD, true)
	hint(y + 32, button.tooltip_text, Color("#ffb591") if button.disabled else S.CREAM)
