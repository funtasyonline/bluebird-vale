extends Panel
## One menu at a time. Choice callbacks also identify the actor so a late
## release from a previous menu cannot choose the pet's action.
signal selected(action: String, round_no: int, companion: bool)
signal dismissed
const S = preload("res://scripts/skin.gd")
const Data = preload("res://scripts/profile.gd")
const Combat = preload("res://scripts/combat.gd")
const TITLES = {"magic":"Spell","skills":"Skill","bag":"Battle inventory","pets":"Change pet"}
const HINTS = {
	"Diviner":"Send a bolt of fire at one enemy.",
	"Soldier":"Strike and soften incoming hits this round.",
	"Journeyman":"Leave at least 1 HP. Defend with your pet to spare the target."
}
const WIDTH := 250
var choices: Array[Button] = []
var round_no := 0
var companion := false

func _ready() -> void:
	add_theme_stylebox_override("panel",S.frame("azure"))
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(get_parent().size.x-WIDTH-62,64)
	hide()

func show_list(key: String, fight: Combat, pet: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	choices.clear()
	round_no = fight.round_no
	companion = pet!=""
	size = Vector2(WIDTH,{"magic":150,"skills":150,"pets":208,"bag":206}[key])
	S.titlebar(self,TITLES[key],dismissed.emit,false)
	var p := fight.profile
	match key:
		"skills","magic":
			if companion:
				var spell := key=="magic"
				var id := "magic" if spell else "skill"
				var move: String = Combat.PET_MOVES[pet][int(spell)]
				row(32,id,move,"3 MP","Cast a ranged elemental attack." if spell else "Strike harder and reduce damage.",fight.pet_error(pet,id))
				hint(110,"%s   ·   %d MP left" % [Data.PETS[pet].name,fight.pet_mana[pet]],S.GOLD)
			elif (key=="magic")==(p.job=="Diviner"):
				row(32,"skill",Data.SKILL[p.job],"3 MP",HINTS[p.job],fight.unavailable("skill"))
				hint(110,"%s    ·    %d MP available"%[p.job,p.mp],S.GOLD)
			else:
				hint(37,"No techniques learned here.",S.GOLD)
				hint(76,"Find %s under %s or press F6."%[Data.SKILL[p.job],"Skill" if key=="magic" else "Spell"])
		"bag":
			row(32,"herb","Field herb","× %d"%p.herbs,"Restore up to 18 HP.",fight.unavailable("herb"))
			row(99,"seal","Seal stone","× %d"%p.stones,"Select a target at half HP or less.",fight.unavailable("seal"))
			hint(164,"Usable items from your inventory",S.GOLD)
		"pets":
			if p.roster.is_empty():
				hint(63,"You have no companions yet.",S.GOLD)
			else:
				for i in p.roster.size():
					var id: String = p.roster[i]
					var b := choice(Rect2(12,33+41*i,226,35),Data.PETS[id].name+("   ·   Active" if id==p.pet else "   ·   Call"),"call:"+id)
					b.disabled=id==p.pet
				hint(159,"Switching uses your action. Choose the new pet’s move next.",S.GOLD)
	show()
	for b in choices:
		if not b.disabled:
			b.grab_focus()
			break

func hint(y: int,message: String,tone: Color=S.CREAM) -> void:
	var label := S.label(self,Rect2(11,y,WIDTH-22,35),"",12,tone,true)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=message

func choice(rect: Rect2,title: String,action: String) -> Button:
	var button := S.button(self,rect,title,selected.emit.bind(action,round_no,companion),true)
	button.focus_mode=Control.FOCUS_ALL
	button.accessibility_name=title
	choices.append(button)
	return button

func row(y: int,action: String,title: String,cost: String,description: String,reason: String) -> void:
	var button := choice(Rect2(11,y,153,31),title,action)
	button.disabled=reason!=""
	button.tooltip_text=reason if button.disabled else description
	button.accessibility_description="%s. %s"%[cost,button.tooltip_text]
	S.label(self,Rect2(166,y,71,31),cost,14,S.GOLD,true)
	hint(y+32,button.tooltip_text,Color("#ffb591") if button.disabled else S.CREAM)
