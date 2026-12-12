extends Control
var world

func _draw() -> void:
	if not is_instance_valid(world):
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131320"))
	var bounds := Rect2(Vector2(0, 0), Vector2(1536, 1024))
	var zoom := minf((size.x - 9) / bounds.size.x, (size.y - 8) / bounds.size.y)
	var offset := (size - bounds.size * zoom) * 0.5
	var outline := PackedVector2Array()
	for point in world.poly:
		outline.append(point * zoom + offset)
	var uv := PackedVector2Array()
	for point in world.poly:
		uv.append(point / bounds.size)
	var ground := preload("res://assets/basement.webp") if world.profile.area == "basement" else preload("res://assets/village.webp")
	draw_colored_polygon(outline, Color("#bac0c8"), uv, ground)
	draw_polyline(outline + PackedVector2Array([outline[0]]), Color("#eacba4"), 1)
	var store: Vector2 = world.STORES * zoom + offset
	draw_rect(Rect2(store - Vector2(4, 2), Vector2(8, 4)), Color("#63473b"))
	for point in world.WILD.values():
		draw_circle(point * zoom + offset, 2, Color("#e36667"))
	draw_circle(world.door_landing * zoom + offset, 2.5, Color("#80b6ed"))
	draw_circle(world.keeper_at * zoom + offset, 2.5, Color("#8aefa0"))
	var hero: Vector2 = world.hero.position * zoom + offset
	draw_circle(hero, 3.5, Color("#6b341e"))
	var forward := Vector2.DOWN.rotated(-world.hero.facing * PI / 4)
	var side := forward.orthogonal()
	draw_colored_polygon(PackedVector2Array([hero + forward * 5, hero - forward * 2 + side * 2.6, hero - forward * 2 - side * 2.6]), Color("#fff260"))
