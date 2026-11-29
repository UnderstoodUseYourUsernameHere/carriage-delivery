class_name WorldLayout
extends RefCounted

const TREE_COUNT := 1900
const BORDER_TREE_COUNT := 1100
const STONE_COUNT := 340
const CLEARING_RADIUS := 180.0
const BASE_BORDER_RADIUS := 2400.0
const BORDER_BAND := 220.0

var tree_positions := PackedVector2Array()
var tree_radii := PackedFloat32Array()
var tree_dark := PackedByteArray()
var stone_positions := PackedVector2Array()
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
	
	for _index in TREE_COUNT:
		var point := Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y)
		)
		var radius := rng.randf_range(16.0, 34.0)
		var dark := rng.randf() < 0.65
		
		if _near_clearing(point, radius, clearings):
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
		
		if _near_clearing(point, radius, clearings):
			continue
		
		tree_positions.append(point)
		tree_radii.append(radius)
		tree_dark.append(1 if dark else 0)
		
	
	rng.seed = seed_value + 1
	
	for _index in STONE_COUNT:
		stone_positions.append(Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y)
		))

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
