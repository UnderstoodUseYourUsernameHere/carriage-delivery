class_name ForestBlockout
extends Node2D

const DEEP_FOREST := Color("#1b2d20")
const TRANSITION := Color("#253d29")
const GROUND := Color("#2f4a33")
const TREE_DARK := Color("#1d3322")
const TREE_LIGHT := Color("#29422e")
const STONE := Color("#a39a88")


var _layout: WorldLayout

func begin_run(layout: WorldLayout) -> void:
	_layout = layout
	queue_redraw()

func _draw() -> void:
	var world := RoamJourney.WORLD_BOUNDS
	draw_rect(world, GROUND)
	
	if _layout != null:
		draw_colored_polygon(_layout.border_polygon(96, -120.0), TRANSITION)
		draw_colored_polygon(_layout.border_polygon(96, 80.0), GROUND)
		for index in _layout.tree_positions.size():
			var point := _layout.tree_positions[index]
			var radius := _layout.tree_radii[index]
			var tint := TREE_DARK if _layout.tree_dark[index] == 1 else TREE_LIGHT
			
			draw_circle(point, radius, tint)
			draw_circle(
				point + Vector2(-radius * 0.3, radius * 0.2),
				radius * 0.6,
				tint
			)
		for point in _layout.stone_positions:
			draw_circle(point, 3.5, STONE)
