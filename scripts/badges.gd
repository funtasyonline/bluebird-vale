extends RefCounted
const Art = preload("res://scripts/emblems.gd")
const S = preload("res://scripts/skin.gd")
const MARKS := {
	"Commoner":"jade leaf","Soldier":"steel shield","Diviner":"sky staff","Journeyman":"earth boot",
	"Axeman":"red axe","Berserker":"orange axe flame","Bladesman":"jade blade","Blade Master":"gold blade star",
	"Swordsman":"sky sword","Swordsage":"gold sword wing","Beastmaster":"orange paw","Beastlord":"gold paw crown",
	"Martial Artist":"red fist","Kung Fu Master":"orange fist burst","Trader":"gold coin","Merchant Prince":"gold crown coin",
	"Acolyte of Light":"gold cross","Architect of Light":"gold cross wing","Acolyte of Dark":"purple bat",
	"Schemer of Darkness":"purple skull moon","Mage":"sky crystal","Archmage":"violet staff crystal",
	"Priest":"pink praying","Pontifex":"pink halo cross"
}
static var icons := {}
static func place(label: Label, p) -> void:
	update(label,p.current_class(),p.level)

static func update(label: Label, title: String, level: int) -> void:
	var key: String = "green scroll" if title.begins_with("Apprentice ") else MARKS.get(title,"jade leaf")
	var tag := label.get_node_or_null("Rank") as Label
	if not tag:
		tag=S.label(label,Rect2(label.size.x/2-12,-16,51,17),"",11,Color("fff4d3"),false,true)
		tag.name="Rank"
		tag.add_theme_constant_override("outline_size",3)
		S.tex(tag,Rect2(-21,-2,20,20),null)
	if not icons.has(key): icons[key]=Art.paint(key)
	tag.get_child(0).texture=icons[key]
	tag.text="Lv. %d"%level
