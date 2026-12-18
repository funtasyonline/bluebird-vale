extends Node2D
## Feet anchor at the collision footprint. Luminous motes stay in front of the altar.
const ART = preload("res://assets/gion/sanctuaries.png")
const FARM = preload("res://assets/gion/landmarks.png")
const REGIONS := {
	"earth_temple":Rect2(60,0,553,562),
	"fire_temple":Rect2(687,4,573,557),
	"maze":Rect2(6,594,671,547),
	"harvest":Rect2(682,708,595,414)
}
var width: float
var height: float
var phase := 0.
var glow: Color
var heart: Vector2

func _init(key: String, at: Vector2, span: float) -> void:
	position=at
	width=span
	var rect: Rect2=REGIONS[key]
	height=width*rect.size.y/rect.size.x
	var frame:=Sprite2D.new()
	frame.texture=FARM if key=="harvest" else ART
	frame.region_enabled=true
	frame.region_rect=rect
	if key=="maze":
		# The arch projects further right than the cliff. Crop the two bands
		# separately to keep the neighboring beacon out of the rock face.
		frame.region_rect=Rect2(rect.position,Vector2(644,440))
		var stairs:=Sprite2D.new()
		stairs.texture=ART
		stairs.region_enabled=true
		stairs.region_rect=Rect2(6,1034,671,107)
		stairs.position=Vector2(13.5,273.5)
		frame.add_child(stairs)
	frame.region_filter_clip_enabled=true
	frame.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.scale=Vector2.ONE*width/rect.size.x
	frame.position.y=4.-height*.5
	if key=="maze": frame.position-=Vector2(13.5,53.5)*frame.scale
	frame.show_behind_parent=true
	add_child(frame)
	var altar:=key.ends_with("_temple")
	if altar:
		heart=Vector2(0,-height*.31)
		glow=Color("ffca48") if key=="fire_temple" else Color("baff70")
	set_process(altar)

func _process(dt: float) -> void:
	phase+=dt
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0,-7),0,Vector2(1,.19))
	for i in 8:
		draw_circle(Vector2.ZERO,width*(.37+i*.02),Color("1b17270d"))
	draw_set_transform(Vector2.ZERO)
	if heart==Vector2.ZERO: return
	for i in 8:
		var t:=fmod(phase*.38+i*.375,1.)
		var at:=heart+Vector2(48.*sin(i*2.7+phase*.72),24.-t*79.)
		var brightness:=sin(t*PI)
		draw_circle(at,4.5,Color(glow,brightness*.24))
		draw_circle(at,1.9,Color(glow.lightened(.54),brightness))
