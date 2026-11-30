class_name WorldLayout
extends RefCounted

const TREE_COUNT := 1900
const BORDER_TREE_COUNT := 1100
const STONE_COUNT := 340
const CLEARING_RADIUS := 180.0
const BASE_BORDER_RADIUS := 2400.0
const BORDER_BAND := 220.0
const ROAD_HALF_WIDTH := 68.0
const ROAD_STEP := 95.0
const ROAD_WANDER := 240.0

var tree_positions := PackedVector2Array()
var tree_radii := PackedFloat32Array()
var tree_dark := PackedByteArray()
var stone_positions := PackedVector2Array()
var roads: Array[PackedVector2Array] = []
var _road_bounds: Array[Rect2] = []
var _border_phases := PackedFloat32Array()

func _init(seed_value: int, bounds: Rect2, clearings: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	
	var border_rng := RandomNumberGenerator.new()
	border_rng.seed = seed_value + 101
	_border_phases = PackedFloat32Array([
		border_rng.randf() * TAU,
		border_rng.randf() * TAU,
		border_rng.randf() * TAU
	])
	
	var road_rng := RandomNumberGenerator.new()
	road_rng.seed = seed_value + 202 
	_build_roads(road_rng, clearings)
	
	for _index in TREE_COUNT:
		var point := Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y)
		)
		var radius := rng.randf_range(16.0, 34.0)
		var dark := rng.randf() < 0.65
		
		if _near_clearing(point, radius, clearings) or is_near_road(point, ROAD_HALF_WIDTH + radius * 0.85):
			continue
		
		tree_positions.append(point)
		tree_radii.append(radius)
		tree_dark.append(1 if dark else 0)
	
	rng.seed = seed_value + 3
	
	for _index in BORDER_TREE_COUNT:
		var angle := rng.randf() * TAU
		var edge := border_radius_at(angle)
		var r := edge + rng.randf_range(-BORDER_BAND, 440.0)
		var point := Vector2.from_angle(angle) * r
		if not bounds.has_point(point):
			continue
		
		var radius := rng.randf_range(22.0, 42.0)
		var dark := rng.randf() < 0.85
		
		if _near_clearing(point, radius, clearings) or is_near_road(point, ROAD_HALF_WIDTH + radius * 0.85):
			continue
		
		tree_positions.append(point)
		tree_radii.append(radius)
		tree_dark.append(1 if dark else 0)
		
	
	rng.seed = seed_value + 1
	
	for _index in STONE_COUNT:
		var stone := Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y)
		)
		if is_near_road(stone, ROAD_HALF_WIDTH * 0.85):
			continue
		stone_positions.append(stone)

func _near_clearing(point: Vector2, radius: float, clearings: PackedVector2Array) -> bool:
	for clearing in clearings:
		if point.distance_to(clearing) < CLEARING_RADIUS + radius:
			return true
		
	return false

func border_radius_at(angle: float) -> float:
	if _border_phases.size() < 3:
		return BASE_BORDER_RADIUS
	return (
		BASE_BORDER_RADIUS
		+ sin(angle * 2.0 + _border_phases[0]) * 140.0
		+ sin(angle * 3.0 + _border_phases[1] * 80.0)
		+ sin(angle * 5.0 + _border_phases[2] * 40.0)
	)

func signed_border_distance(point: Vector2) -> float:
	return point.length() - border_radius_at(point.angle())

func border_polygon(steps: int = 96, inset: float = 0.0) -> PackedVector2Array:
	var poly := PackedVector2Array()
	poly.resize(steps)
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		var r := maxf(100.0, border_radius_at(angle) - inset)
		poly[i] = Vector2.from_angle(angle) * r
	return poly

func _build_roads(rng: RandomNumberGenerator, clearings: PackedVector2Array) -> void:
	roads.clear()
	_road_bounds.clear()
	
	for i in range(clearings.size() - 1):
		_add_road(_winding_road(rng, clearings[i], clearings[i + 1]))
	
	if clearings.size() >= 3:
		_add_road(_winding_road(rng, clearings[0], clearings[2]))

func _add_road(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	roads.append(points)
	var rect := Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	_road_bounds.append(rect)

func _winding_road(rng: RandomNumberGenerator, a: Vector2, b: Vector2) -> PackedVector2Array:
	var dist := a.distance_to(b)
	var pts := PackedVector2Array()
	if dist < 1.0:
		pts.append(a)
		pts.append(b)
		return pts
	
	var segments := maxi(8, roundi(dist / ROAD_STEP))
	var normal := ((b - a) / dist).orthogonal()
	var amp := minf(ROAD_WANDER, dist * 0.16)
	var phase := rng.randf() * TAU
	var freq := rng.randf_range(1.5, 2.5) 
	
	for s in range(segments + 1):
		var t := float(s) / float(segments)
		var envelope := sin(t * PI)
		var offset := sin(t * PI)
		var p := a.lerp(b, t) + normal * offset
		var max_r := border_radius_at(p.angle()) - 220.0
		if p.length() > max_r:
			p = p.normalized() * max_r
		pts.append(p)
	return pts

func is_near_road(point: Vector2, max_distance: float) -> bool:
	var max_sq := max_distance * max_distance
	for r in roads.size():
		if not _road_bounds[r].grow(max_distance).has_point(point):
			continue
		var road := roads[r]
		for i in range(road.size() - 1):
			if _segment_distance_squared(point, road[i], road[i + 1]) <= max_sq:
				return true
	return false

func _segment_distance_squared(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom < 0.001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_squared_to(a + ab * t)
