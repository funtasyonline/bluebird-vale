extends Node2D
## The pole follows the wrist in the actor's orthographic view. The float
## stays planted in the water as the traveler reels in.
var actor
var water: Vector2

func _init(traveler, target: Vector2) -> void:
	actor = traveler
	water = target
	z_index = 2

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not actor.work_motion: return
	var hand: Vector3 = actor.work_motion.grip.global_position
	var grip: Vector2 = Vector2(hand.x,hand.z*sin(actor.ELEVATION)-hand.y*cos(actor.ELEVATION)) \
		* actor._height / actor.HEIGHTS[actor.model]
	var k: float = actor._height / actor.HEIGHTS[actor.model] / 30.
	var t: float = actor.work_time
	var reel: float = actor.work_motion.reel
	var bob := water + Vector2(0,sin(t*PI)*1.6+2.8*reel)
	var side := -1. if water.x < 0 else 1.
	var tip := grip + Vector2((65-13*reel)*side,-31-18*reel+4*sin(t*PI))*k
	var pole := PackedVector2Array([grip,grip.lerp(tip,.65)+Vector2.UP*(5+6*reel)*k,tip])
	draw_polyline(pole,Color("#4a2821"),4*k,true)
	draw_polyline(pole,Color("#55f5f0") if actor.work_motion.special else Color("#edb963"),2*k,true)
	draw_line(grip-(pole[1]-grip)*.24,grip+(pole[1]-grip)*.24,Color("#753e27"),5*k,true)
	draw_circle(grip+(pole[1]-grip)*.24,2.8*k,Color("#ffda7c"),true,-1,true)
	draw_circle(grip+Vector2.DOWN*3*k,4.2*k,Color("#493028"),true,-1,true)
	draw_circle(grip+Vector2.DOWN*3*k,2.6*k,Color("#ffd264"),true,-1,true)
	var line := PackedVector2Array([tip,tip.lerp(bob,.45)+Vector2(0,9-8*reel),bob])
	draw_polyline(line,Color("#25425699"),2,true)
	draw_polyline(line,Color("#fff0bb"),1,true)
	draw_set_transform(bob,0,Vector2(1,.42))
	for i in 2:
		var pulse := fmod(t*.75+i*.5,1.)
		draw_arc(Vector2.ZERO,6+19*pulse,0,TAU,30,Color(.85,1,1,1.-pulse),1.7,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_circle(bob,4,Color("#fff3c6"),true,-1,true)
	draw_circle(bob-Vector2(0,2),3.4,Color("#f74e35"),true,-1,true)
