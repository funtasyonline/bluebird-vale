extends RefCounted
const Art = preload("res://scripts/painted.gd")
const S = preload("res://scripts/skin.gd")
const MARKS := {
	"Commoner":"leaf","Soldier":"shield","Diviner":"wand","Journeyman":"boot",
	"Axeman":"axe","Berserker":"thunderaxe","Bladesman":"blade","Blade Master":"airblade",
	"Swordsman":"sword","Swordsage":"flysword","Beastmaster":"paw","Beastlord":"kingpaw",
	"Martial Artist":"fist","Kung Fu Master":"rage","Trader":"pouch","Merchant Prince":"riches",
	"Acolyte of Light":"cross","Architect of Light":"light","Acolyte of Dark":"wings",
	"Schemer of Darkness":"bateye","Mage":"wizard","Archmage":"archstaff",
	"Priest":"mitre","Pontifex":"gospel"
}
static var icons := {}
static func place(label: Label, p) -> void:
	update(label,p.current_class(),p.level)

static func update(label: Label, title: String, level: int) -> void:
	var key: String = "diploma" if title.begins_with("Apprentice ") else MARKS.get(title,"leaf")
	var tag := label.get_node_or_null("Rank") as Label
	if not tag:
		tag=S.label(label,Rect2(0,-18,51,18),"",11,Color("fff4d3"),false,true)
		tag.name="Rank"
		tag.add_theme_constant_override("outline_size",3)
		S.tex(tag,Rect2(0,-1,20,20),null)
	if not icons.has(key): icons[key]=Art.icon(key)
	tag.text="Lv. %d"%level
	var font:=tag.get_theme_font("font")
	var width:=ceilf(font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.get_theme_font_size("font_size")).x)
	var emblem: TextureRect=tag.get_child(0)
	emblem.texture=icons[key]
	tag.size.x=width
	emblem.position.x=width+3.
	tag.position.x=roundf((label.size.x-width-3.-emblem.size.x)*.5)
