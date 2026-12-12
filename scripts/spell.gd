extends Node2D
## Screen-space seal and fire sprites used during a ranged combat event.
var seal := false
var t := 0.0

func _process(delta: float) -> void:
	t += delta * 7
	queue_redraw()

func _draw() -> void:
	var color := Color("#7ae8ff") if seal else Color("#ff882f")
	if seal:
		draw_set_transform(Vector2.ZERO, t, Vector2.ONE)
		draw_arc(Vector2.ZERO, 12, 0, TAU, 24, color, 2, true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), Color("#e7adff"))
		draw_line(Vector2(0, -8), Vector2(-4, 0), Color.WHITE, 2)
	else:
		for i in range(5):
			var at := Vector2(-i * 4, sin(t + i) * i * 0.45)
			draw_circle(at, 8 - i, Color(color, 0.82 - i * 0.12))
		draw_circle(Vector2.ZERO, 5, Color("#ffe66a"))
		draw_circle(Vector2(1, -1), 2.5, Color.WHITE)
