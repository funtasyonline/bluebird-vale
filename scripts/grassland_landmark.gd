extends Node2D
## Feet anchor at the collision footprint. Luminous motes stay in front of the altar.
const ART = preload("res://assets/gion/sanctuaries.png")
const FARM = preload("res://assets/gion/landmarks.png")
const REGIONS := {
	"light_temple":Rect2(24,0,580,624),
	"guard_house":Rect2(637,14,617,604),
	"rat_cavern":Rect2(0,628,627,613),
	"camp":Rect2(628,626,626,628),
	"shepherd_dog":Rect2(48,10,519,585),
	"vulture_king":Rect2(720,0,420,609),
	"skeleton":Rect2(78,643,470,591),
	"ore_cart":Rect2(641,690,605,523),
	"earth_temple":Rect2(60,0,553,562),
	"fire_temple":Rect2(687,4,573,557),
	"maze":Rect2(10,38,900,797),
	"harvest":Rect2(682,708,595,414)
}
var width: float
var height: float
var phase := 0.
var glow: Color
var heart: Vector2

static func sheet(key: String) -> Texture2D:
	match key:
		"light_temple","guard_house","rat_cavern","camp":
			return preload("res://assets/gion/trail_landmarks.png")
		"shepherd_dog","vulture_king","skeleton","ore_cart":
			return preload("res://assets/gion/trail_encounters.png")
		"maze": return preload("res://assets/gion/spring_maze.png")
		"harvest": return FARM
	return ART

func _init(key: String, at: Vector2, span: float) -> void:
	position=at
	width=span
	var rect: Rect2=REGIONS[key]
	height=width*rect.size.y/rect.size.x
	var frame:=Sprite2D.new()
	frame.texture=sheet(key)
	frame.region_enabled=true
	frame.region_rect=rect
	frame.region_filter_clip_enabled=true
	frame.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.scale=Vector2.ONE*width/rect.size.x
	frame.position.y=4.-height*.5
	frame.show_behind_parent=true
	add_child(frame)
	var altar:=key.ends_with("_temple")
	if altar:
		heart=Vector2(0,-height*.31)
		glow=Color("ffca48") if key=="fire_temple" else Color("baff70")
		if key=="light_temple": glow=Color("fff59a")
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
