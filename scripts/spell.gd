extends Node2D
## Projectile and impact art in formation space. The arena owns its lifetime.

var effect := "fire"
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()

func _draw() -> void:
	match effect:
		"fire":
			# Hot core, two flickering tongues, then sparks cooling in flight.
			for side in [-1, 1]:
				var tip := Vector2(-40 + 9 * sin(progress * 24 + side), side * 8)
				draw_colored_polygon(PackedVector2Array([Vector2(2, 9 * side), tip, Vector2(-12, 0), Vector2(2, -4 * side)]), Color("#fa4d0ed1"))
			for i in range(18, 0, -1):
				var k := i / 18.0
				var p := Vector2(-i * 3, sin(progress * 22.0 - i * 0.74) * 6.0 * k)
				draw_circle(p, 7 - 6 * k, Color(1, 0.82 - 0.54 * k, 0.07, 1 - k))
				var spark := Vector2(-i * 4.5, cos(i * 3.6 + progress * 14.0) * k * 23)
				draw_circle(spark, 1.6, Color(1.0, 0.85, 0.38, 1.0 - k))
			draw_circle(Vector2.ZERO, 17, Color(1, 0.31, 0.06, 0.21))
			draw_circle(Vector2.ZERO, 10, Color("#ff8d28"))
			draw_circle(Vector2.RIGHT * 2, 7, Color("#ffdf50"))
			draw_circle(Vector2.RIGHT * 3, 5, Color("#fffaab"))
		"magic":
			for i in 20:
				var t := i/20.0
				var at := Vector2(-48*t,sin(11*t-15*progress)*10*t)
				draw_circle(at,7-5*t,Color(.23,.91,1.,.85*(1.-t)))
			draw_circle(Vector2.ZERO,14,Color("#89dfff58"))
			draw_circle(Vector2.ZERO,7,Color("#b5fcff"))
			draw_line(Vector2(-10,0),Vector2(10,0),Color.WHITE,2)
			draw_line(Vector2(0,-11),Vector2(0,11),Color.WHITE,2)
		"stone":
			draw_set_transform(Vector2.ZERO, progress * TAU, Vector2.ONE)
			draw_circle(Vector2.ZERO, 14, Color(0.58, 0.82, 1, 0.34))
			draw_arc(Vector2.ZERO, 11, 0, TAU, 24, Color("#bdf5ff"), 1.6, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), Color("#efbaff"))
			draw_line(Vector2(0, -8), Vector2(-4, 0), Color.WHITE, 2)
		"swirl":
			for j in 2:
				for i in 48:
					var k := i / 48.0
					var u := progress - k * 0.42
					if u < 0:
						break
					var angle := (u * 1.75 + j * 0.5) * TAU
					var p := Vector2(cos(angle) * (36 - 16 * u), sin(angle) * 8 - u * 84)
					var color := Color("#79eeff") if j == 0 else Color("#e4adff")
					color.a = (1.0 - k) * minf(1, (1 - progress) * 5)
					draw_circle(p, 4.7 - k * 2.5, Color(color, color.a * 0.33))
					draw_circle(p, 1.9 - k, color)
					if i % 16 == 0:
						var glint := Color(1, 1, 1, color.a)
						draw_line(p - Vector2(0, 7), p + Vector2(0, 7), glint, 2, true)
						draw_line(p - Vector2(5, 0), p + Vector2(5, 0), glint, 2, true)
		"hit":
			for i in 9:
				var ray := Vector2.from_angle(i * TAU / 9)
				var near := 7.0 + progress * 22
				var far := near + (1 - progress) * (12 + i % 3 * 6)
				draw_line(ray * near, ray * far, Color(1, 0.9, 0.57, 1 - progress), 3.5, true)
