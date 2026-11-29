@tool
class_name CabinWindows
extends ColorRect

const GROUND := Color("#2f4a33")
const HAZE := Color("#3b5742")
const TREE_DARK := Color("#1d3322")
const TREE_LIGHT := Color("#29422e")
const STONE := Color("#a39a88")

const FOCAL := 520.0
const EYE_HEIGHT := 62.0
const NEAR_CLIP := 45.0
const VIEW_DISTANCE := 950.0
const STONE_DISTANCE := 520.0
const FADE_BAND := 220.0

const KIND_TREE := 0
const KIND_STONE := 1

@export var vanishing_point := Vector2(0.50, 0.43):
	set(value):
		vanishing_point = value
		queue_redraw()

var _journey: RoamJourney

func present(journey: RoamJourney) -> void:
	_journey = journey
	queue_redraw()

func _draw() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	
	var eye := size * vanishing_point
	draw_rect(Rect2(0.0, eye.y, size.x, size.y - eye.y), GROUND)
	draw_rect(Rect2(0.0, eye.y, size.x, 22.0), HAZE)
	
	if _journey == null or _journey.layout == null:
		return
	
	var origin: Vector2 = _journey.position
	var facing := -_journey.heading
	var bob := sin(_journey.odometer / 26.0) * 2.5
	
	var queue: Array = []
	_gather_scenery(queue, eye, origin, facing, bob)
	
	queue.sort_custom(func(a, b): return a[0] > b[0])
	
	for item in queue:
		match item[1]:
			KIND_TREE:
				_draw_tree(item[2], item[3], item[0], item[4])
			KIND_STONE:
				_draw_stone(item[2], item[3], item[0])

func _gather_scenery(
	queue: Array,
	eye: Vector2,
	origin: Vector2,
	facing: float,
	bob: float
) -> void:
	var layout := _journey.layout
	
	for index in layout.tree_positions.size():
		var rel := (layout.tree_positions[index] - origin).rotated(facing)
		if rel.x < NEAR_CLIP or rel.x > VIEW_DISTANCE:
			continue
		
		var k := FOCAL / rel.x
		var screen_x := eye.x + rel.y * k
		var half := layout.tree_radii[index] * k * 1.4
		if screen_x + half < -60.0 or screen_x - half > size.x + 60.0:
			continue
		
		queue.append([
			rel.x,
			KIND_TREE,
			Vector2(screen_x, eye.y + EYE_HEIGHT * k + bob),
			k,
			index,
		])
	
	for index in layout.stone_positions.size():
		var rel := (layout.stone_positions[index] - origin).rotated(facing)
		if rel.x < NEAR_CLIP or rel.x > STONE_DISTANCE:
			continue
		
		var k := FOCAL / rel.x
		var screen_x := eye.x + rel.y * k
		if screen_x < -40.0 or screen_x > size.x + 40.0:
			continue
		
		queue.append([
			rel.x,
			KIND_STONE,
			Vector2(screen_x, eye.y + EYE_HEIGHT * k + bob),
			k,
			index
		])

func _draw_tree(foot: Vector2, k: float, depth: float, index: int) -> void:
	var layout := _journey.layout
	var radius: float = layout.tree_radii[index]
	var height := radius * k * 4.2
	
	var tint := TREE_LIGHT.lerp(
		TREE_DARK,
		clampf(1.0 - depth / VIEW_DISTANCE, 0.0, 1.0)
	)
	tint.a = clamp((VIEW_DISTANCE - depth) / FADE_BAND, 0.0, 1.0)
	
	var lean := 1.0 if index % 2 == 0 else - 1.0
	var crown := foot - Vector2(0.0, height * 0.53)
	
	
	draw_line(foot, crown, tint, maxf(1.0, height * 0.055), true)
	draw_circle(crown, height * 0.24, tint)
	draw_circle(
		crown + Vector2(lean * height * 0.13, height * 0.05),
		height * 0.15,
		tint
	)

func _draw_stone(foot: Vector2, k: float, depth: float) -> void:
	var tint := STONE
	tint.a = clampf((STONE_DISTANCE - depth) / 160.0, 0.0, 1.0)
	draw_circle(foot, maxf(1.0, 5.0 * k), tint)
