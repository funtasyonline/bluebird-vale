extends RefCounted
## Skill IDs are shared by the book, combat menu and saved shortcuts.
const S = preload("res://scripts/skin.gd")
const ICONS = {
	"prayer":preload("res://assets/skills/prayer.png"),
	"fireball":preload("res://assets/skills/fireball.png"),
	"blizzard":preload("res://assets/skills/blizzard.png")
}

static func place(parent: Control, rect: Rect2, id: String) -> TextureRect:
	if not ICONS.has(id): return null
	return S.tex(parent,rect,ICONS[id])
