extends RefCounted
## The original Human 1 (Tobi) is built into Rowan. Preserve the saved
## race/sex/look order while sharing his animated body and equipment sockets.
## Each row stores the display name, natural hair, portrait scene and linen.
const LOOKS = {
	"human": [
		["Tobi", "74381f", null, "ead8b1"],
		["Kale", "242233", preload("res://assets/cast/travelers/kale.glb"), "c8af89"],
		["Rose", "201d2b", preload("res://assets/cast/travelers/rose.glb"), "f6ddc0"],
		["Faith", "744335", preload("res://assets/cast/travelers/faith.glb"), "f8e7c7"],
	],
	"elf": [
		["Tarano", "c4aa66", preload("res://assets/cast/travelers/tarano.glb"), "eddfb9"],
		["Elias", "e6e1cf", preload("res://assets/cast/travelers/elias.glb"), "78645d"],
		["Lucee", "f3d493", preload("res://assets/cast/travelers/lucee.glb"), "f8ebcf"],
		["Hazel", "e9b861", preload("res://assets/cast/travelers/hazel.glb"), "e7d9b5"],
	],
	"dwarf": [
		["Kilroy", "231f28", preload("res://assets/cast/travelers/kilroy.glb"), "d2a671"],
		["Teddy", "513427", preload("res://assets/cast/travelers/teddy.glb"), "be8b5a"],
		["Faye", "efc356", preload("res://assets/cast/travelers/faye.glb"), "b17955"],
		["Ariel", "ae693e", preload("res://assets/cast/travelers/ariel.glb"), "f5e2bb"],
	]
}
const ROWAN := ["Rowan", "823c20", preload("res://assets/cast/travelers/rowan_wayfarer.glb"), "f5dfc4"]

static func variant(kind: String, female: bool, look: int) -> Array:
	if kind == "human" and not female and look == 2:
		return ROWAN
	return LOOKS[kind][int(female)*2 + clampi(look,0,1)]

static func default_hair(kind: String, female: bool, look: int) -> Color:
	return Color(variant(kind,female,look)[1])

static func fit(body: Node3D, head: Node3D, kind: String, feminine: bool) -> void:
	# Scale the complete rig so the wrists, sandals and equipped gear follow
	# the same proportions. Compensate at the neck for a consistent face.
	var width := 1.12 if kind == "dwarf" else .94 if kind == "elf" else 1.
	var depth := 1.06 if kind == "dwarf" else 1.
	if feminine:
		width *= .89
		depth *= .95
	body.scale = Vector3(width, .88 if kind == "dwarf" else 1., depth)
	var breadth := 1.09 if kind == "dwarf" else .98 if kind == "elf" else 1.
	head.scale = Vector3(breadth/width, 1.12 if kind == "dwarf" else 1., 1./depth)
