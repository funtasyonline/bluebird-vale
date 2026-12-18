extends Node2D
const Actor = preload("res://scripts/actor.gd")
var elapsed := 0.
var sling := Node2D.new()
func carry(profile) -> void:
	for side in [-1,1]:
		var nurse := Actor.new()
		nurse.persona="nurse"
		add_child(nurse)
		nurse.setup("elf" if side<0 else "human",113,0)
		nurse.position=Vector2(side*103,0)
		nurse.walk=true
		nurse.facing=2
	add_child(sling)
	var patient := Actor.new()
	sling.add_child(patient)
	patient.setup(profile.race.to_lower(),105,profile.dye,profile)
	patient.facing=0
	patient.position=Vector2(51,-54)
	patient.rotation=-PI*.49
	var linen := Node2D.new()
	sling.add_child(linen)
	linen.draw.connect(_linen.bind(linen))
	_process(0.)
	await get_tree().create_timer(2.85).timeout

func _process(delta: float) -> void:
	elapsed+=delta
	var size := get_viewport_rect().size
	position=Vector2(lerpf(-184.,size.x+184.,elapsed/2.85),size.y*.5+47)
	sling.position.y=absf(sin(elapsed*9.))*4.
	sling.rotation=sin(elapsed*9.)*.017

func _linen(canvas: Node2D) -> void:
	var rim := PackedVector2Array()
	var cloth := PackedVector2Array()
	for x in range(-99,100,3):
		var p:=Vector2(x,-55+15*(1.-pow(x/99.,2)))
		rim.append(p)
		cloth.append(p)
	for x in range(99,-100,-3):
		cloth.append(Vector2(x,-54+42*(1.-pow(x/99.,2))))
	canvas.draw_colored_polygon(cloth,Color("c0dfd7"))
	canvas.draw_polyline(rim,Color("fff6df"),6,true)
	canvas.draw_rect(Rect2(-5,-38,10,23),Color("da5065"))
	canvas.draw_rect(Rect2(-12,-32,24,10),Color("da5065"))
