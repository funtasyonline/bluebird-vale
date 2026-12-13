extends RefCounted
## Walkable ribbon through the orchard. The curved deck is the only crossing.
const Land = preload("res://scripts/lane/land.gd")
const STEP := .2
const REGION := Rect2i(-50,-24,84,49)
var graph := AStarGrid2D.new()
var stops := PackedVector2Array()
var walkable := PackedVector2Array()
var footprints := PackedVector2Array()

func _init() -> void:
	graph.region = REGION
	graph.cell_size = Vector2.ONE * STEP
	graph.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.update()
	for x in range(REGION.position.x,REGION.end.x):
		for y in range(REGION.position.y,REGION.end.y):
			var grid_id := Vector2i(x,y)
			var p := graph.get_point_position(grid_id)
			if valid(p):
				walkable.append(p)
				if absf(p.x-Land.BRIDGE)<2.55 and p.y>-.12:
					graph.set_point_weight_scale(grid_id,1.22)
			else: graph.set_point_solid(grid_id)

static func valid(p: Vector2) -> bool:
	if p.x< -10. or p.x>6.6 or absf(p.y)>4.81: return false
	if absf(p.x-Land.BRIDGE)<2.56: return absf(p.y+.12)<.28
	return Land.margin(p.x,p.y)<-.27 and Land.bank(p.x,p.y)>.44

static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p/STEP).round())

func nearest(p: Vector2) -> Vector2:
	var best := INF
	var result := Vector2.ZERO
	for v in walkable:
		var d := p.distance_squared_to(v)
		if d<best:
			best=d
			result=v
	return result

func click(p: Vector2, target: Vector2) -> void:
	stops = graph.get_point_path(cell(nearest(p)),cell(nearest(target)))
	if stops.size()>1: stops.remove_at(0)

func step(p: Vector2,input: Vector2,distance: float) -> Vector2:
	if not input.is_zero_approx():
		stops.clear()
		var v := input.normalized()*distance
		for q in [p+v,p+Vector2(v.x,0),p+Vector2(0,v.y)]:
			if q!=p and valid(q): return q
		return p
	while not stops.is_empty():
		var next := stops[0]
		var length := p.distance_to(next)
		if length>distance: return p.move_toward(next,distance)
		distance -= length
		p = next
		stops.remove_at(0)
	return p

# A breadcrumb trail makes the party file over the bridge in Rowan's footsteps.
func record(p: Vector2) -> void:
	if footprints.is_empty() or p.distance_to(footprints[0])>.06:
		footprints.insert(0,p)
		if footprints.size()>52: footprints.resize(52)

func follow(p: Vector2,spacing: float) -> Vector2:
	for q in footprints:
		var length := p.distance_to(q)
		if length>=spacing: return p.move_toward(q,spacing)
		spacing -= length
		p = q
	return p
