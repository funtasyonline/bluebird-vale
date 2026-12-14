extends AStarGrid2D
## Field movement and the map editor check the same grid, including the
## player's final step from a grid center to the exact click or portal.
const CELL = 12
var area: RefCounted

func cell(point: Vector2) -> Vector2i:
	return Vector2i((point/CELL).round())

func setup(field: RefCounted) -> void:
	area = field
	region = Rect2i(Vector2i.ZERO,Vector2i(area.bounds/CELL))
	cell_size = Vector2.ONE*CELL
	diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	update()
	# Rasterize each footprint once. Avoid testing every house and tree
	# at each of the 284,089 grid points in Gion.
	for y in region.size.y:
		for x in region.size.x:
			if not Geometry2D.is_point_in_polygon(Vector2(x,y)*CELL,area.floor_outline):
				set_point_solid(Vector2i(x,y),true)
	for rect in area.blocks:
		var start := Vector2i((rect.position/CELL).ceil())
		var end := Vector2i((rect.end/CELL).ceil())
		# A thin, unsnapped barrier may sit entirely between grid lines.
		# Route around the nearest cell, then test the real edge below.
		for axis in 2:
			if start[axis]==end[axis]:
				start[axis] = roundi(rect.get_center()[axis]/CELL)
				end[axis] = start[axis]+1
		var cells := Rect2i(start,end-start).intersection(region)
		if cells.has_area(): fill_solid_region(cells,true)

func clear_segment(a: Vector2, b: Vector2) -> bool:
	# A sampled line can miss a corner entirely. Clip the segment against
	# each footprint's x/y intervals, respecting Rect2's open far edges.
	var bounds := Rect2(a, b - a).abs()
	for block in area.blocks:
		if bounds.intersects(block, true) and _crosses_block(a, b, block):
			return false
	var outline: PackedVector2Array = area.floor_outline
	if not Geometry2D.is_point_in_polygon(a, outline) or not Geometry2D.is_point_in_polygon(b, outline):
		return false
	if a == b:
		return true
	# A bend in the hall or the river bank can separate two valid floor
	# points. Test the intervening spans, including travel along a wall.
	var crossings := PackedFloat32Array([0.0, 1.0])
	var direction := b - a
	for i in outline.size():
		var cut = Geometry2D.segment_intersects_segment(a, b, outline[i-1], outline[i])
		if cut != null:
			crossings.append(direction.dot(cut - a) / direction.length_squared())
	if crossings.size() > 2:
		crossings.sort()
		for i in range(1, crossings.size()):
			var mid := (crossings[i-1] + crossings[i]) * 0.5
			if not Geometry2D.is_point_in_polygon(a.lerp(b, mid), outline):
				return false
	return true

func _crosses_block(a: Vector2, b: Vector2, block: Rect2) -> bool:
	var first := 0.0
	var last := 1.0
	for axis in 2:
		var delta := b[axis] - a[axis]
		var low := block.position[axis]
		var high := block.end[axis]
		if delta == 0:
			if a[axis] < low or a[axis] >= high:
				return false
			continue
		var near := (low - a[axis]) / delta
		var far := (high - a[axis]) / delta
		first = maxf(first, minf(near, far))
		last = minf(last, maxf(near, far))
		if first > last:
			return false
	return first < last or block.has_point(a.lerp(b, first))

func near_cell(p: Vector2) -> Vector2i:
	# A valid point on a smoothed route can round into a solid cell.
	var origin := cell(p)
	var best := Vector2i(-1,-1)
	var distance := INF
	for y in range(-2,3):
		for x in range(-2,3):
			var candidate := origin+Vector2i(x,y)
			if not region.has_point(candidate) or is_point_solid(candidate): continue
			var dest := Vector2(candidate)*CELL
			var d := p.distance_squared_to(dest)
			if d < distance and clear_segment(p,dest):
				best = candidate
				distance = d
	return best

func route(origin: Vector2, point: Vector2) -> PackedVector2Array:
	if not area.walkable(point): return []
	# A direct click must still leave the player at a restorable point from
	# which the grid can plan the next route around a building.
	var dest := near_cell(point)
	if dest.x < 0: return []
	if clear_segment(origin, point): return [point]
	var start := near_cell(origin)
	if start.x<0: return []
	var raw := get_point_path(start,dest)
	if raw.is_empty(): return []
	var path := PackedVector2Array()
	var anchor := origin
	var i := 0
	while i < raw.size():
		var next := i
		while next+1 < raw.size() and clear_segment(anchor,raw[next+1]): next+=1
		if not clear_segment(anchor,raw[next]): return []
		anchor = raw[next]
		path.append(anchor)
		i = next+1
	# The clicked point and the last grid center are both valid. Finish on
	# the actual click even when it was a fraction of a cell from a wall.
	if path[-1] != point:
		if not clear_segment(path[-1],point): return []
		path.append(point)
	return path
