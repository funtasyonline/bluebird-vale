extends Node2D
## Scenery regions with origins at floor level.
const RECT = {
	"council":["atlas",1,0,412,416],"leaf":["atlas",434,24,392,382],
	"deli":["atlas",831,29,423,379],"smith":["smith",0,0,1280,1247],
	"fish":["atlas",427,424,393,394],"healer":["atlas",832,415,418,406],
	"apple":["atlas",0,826,416,427],"cow":["atlas",426,848,402,374],
	"sheep":["atlas",845,856,407,354],"farm":["b",21,0,365,402],
	"tailor":["b",425,23,374,373],"butcher":["b",833,0,421,397],
	"tavern":["b",4,410,403,385],"carpenter":["b",414,405,400,394],
	"armorer":["b",866,400,366,397],"crown":["b",20,803,378,450],
	"spring":["b",444,801,371,430],"portal":["b",843,803,402,433],
	"cedar_lantern":["cedar_lantern",0,0,240,480],
	"hall":["roofs",3,4,665,604],"inn":["roofs",668,29,586,579],
	"forge":["roofs",0,619,675,600],"cottage":["roofs",682,680,572,540],
	"oak":["grove",0,0,425,434],"cherry":["grove",426,0,466,434],"pine":["grove",893,0,361,438],
	"bush":["grove",0,457,414,320],"stones":["grove",420,459,420,302],"flowers":["grove",850,459,404,303],
	"fence":["grove",0,905,432,265],"sign":["grove",480,811,290,379],"fountain":["grove",828,790,426,417],
	"table":["civic",53,0,330,387],"chair":["civic",511,0,247,390],"plant":["civic",939,0,209,390],
	"desk":["registry",0,0,768,327],"books":["civic",487,395,321,424],"lamp":["civic",950,394,182,426],
	"closed":["civic",60,930,304,267],"open":["civic",471,880,300,320],"stairs":["civic",860,820,375,430],
	"fruit":["trade",0,69,605,566],"wares":["trade",609,70,645,565],
	"bridge":["trade",5,728,686,440],"stores":["trade",694,700,541,481]
}
static var sheets := {"smith":preload("res://assets/gion/smith.png")}
var sprite := Sprite2D.new()
var width: float
var height: float
var kind: String
var shade: float

func _init(key: String, at: Vector2, w: float, flipped := false) -> void:
	position = at
	width = w
	add_child(sprite)
	sprite.flip_h = flipped
	set_kind(key)
	if kind in ["cow","sheep"]:
		var resting := sprite.scale.y
		var idle := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		var half_cycle := 1.1+.25*sin(position.x)
		idle.tween_property(sprite,"scale:y",resting*.974,half_cycle)
		idle.tween_property(sprite,"scale:y",resting,half_cycle)

func set_kind(key: String) -> void:
	kind = key
	var r: Array = RECT[key]
	if r[0] in ["atlas","b"] and not sheets.has(r[0]):
		sheets[r[0]] = preload("res://assets/gion/atlas.webp") if r[0]=="atlas" else preload("res://assets/gion/b.webp")
	if not sheets.has(r[0]):
		sheets[r[0]] = preload("res://assets/vale/registry.webp") if key == "desk" else load("res://assets/vale/%s.png" % r[0])
	sprite.texture = sheets[r[0]]
	sprite.region_enabled = true
	sprite.region_rect = Rect2(r[1],r[2],r[3],r[4])
	sprite.region_filter_clip_enabled = true
	sprite.offset = Vector2(0,-r[4]*0.5)
	sprite.scale = Vector2.ONE * (width / r[3])
	if key == "smith":
		# Ground the masonry at the pin, letting the baked shadow spill past it.
		sprite.offset.y += 50.0
		var hearth := ShaderMaterial.new()
		hearth.shader = preload("res://assets/gion/smith.gdshader")
		sprite.material = hearth
	else:
		sprite.material = null
	if key == "table": sprite.scale.y *= 0.65
	if key in ["inn","forge"]: sprite.scale.y *= 1.09
	if key == "stairs": sprite.scale.y *= 1.22
	height = -sprite.get_rect().position.y * sprite.scale.y
	shade = width*0.12
	if key=="cedar_lantern": shade *= .58
	queue_redraw()

func _draw() -> void:
	if kind in ["flowers","bridge","smith"]: return
	for i in 5:
		var a := 0.50-i*0.026
		draw_set_transform(Vector2(width*0.045,-shade*0.6),0,Vector2(1,0.27))
		draw_circle(Vector2.ZERO,width*a*(.58 if kind=="cedar_lantern" else 1.),Color(0.08,0.048,0.10,0.095))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if kind == "lamp":
		for i in 10:
			draw_circle(Vector2(0,-width*1.73),width*(0.6+i*0.12), Color(1,0.69,0.22,0.017))
