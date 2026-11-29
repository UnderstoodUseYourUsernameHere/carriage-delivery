class_name WorldLayout
extends RefCounted

const TREE_COUNT := 850
const STONE_COUNT := 260
const CLEARING_RADIUS := 180.0

var tree_positions := PackedVector2Array()
var tree_radii := PackedFloat32Array()
var tree_dark := PackedByteArray()
var stone_positions := PackedVector2Array()

func _init(seed_value: int, bounds: Rect2, clearings: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	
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
