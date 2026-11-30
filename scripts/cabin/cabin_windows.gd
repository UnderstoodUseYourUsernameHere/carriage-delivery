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
const KIND_LANDMARK := 2
const LANDMARK_DISTANCE := 3400.0
const ROAD_VIEW_DISTANCE := 1500.0
const ROAD_EDGE := Color("#5a4634")
const ROAD := Color("#7a6248")
const WOOD_DARK := Color("#49372f")
const WOOD := Color("#8a6f5e")
const WOOD_LIGHT := Color("#ae9279")
const LAMP := Color("#ffd166")
const FLAG := Color("#8c3a52")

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
	var bob := 0.0
	
	_draw_roads(eye, origin, facing, bob)
	
	var queue: Array = []
	_gather_scenery(queue, eye, origin, facing, bob)
	
	queue.sort_custom(func(a, b): return a[0] > b[0])
	
	for item in queue:
		match item[1]:
			KIND_TREE:
				_draw_tree(item[2], item[3], item[0], item[4])
			KIND_STONE:
				_draw_stone(item[2], item[3], item[0])
			KIND_LANDMARK:
				_draw_landmark(item[2], item[3], item[4])

func _gather_scenery(
	queue: Array,
	eye: Vector2,
	origin: Vector2,
	facing: float,
	bob: float
) -> void:
	var layout := _journey.layout
	var cos_f := cos(facing)
	var sin_f := sin(facing)
	
	for index in layout.tree_positions.size():
		var p := layout.tree_positions[index]
		var dx := p.x - origin.x
		if absf(dx) > VIEW_DISTANCE:
			continue
		var dy := p.y - origin.y
		if absf(dy) > VIEW_DISTANCE:
			continue
		
		var rel_x :=  dx * cos_f - dy * sin_f
		if rel_x < NEAR_CLIP or rel_x > VIEW_DISTANCE:
			continue
		var rel_y := dx * sin_f + dy * cos_f
		
		var k := FOCAL / rel_x
		var screen_x := eye.x + rel_y * k
		var half := layout.tree_radii[index] * k * 1.4
		if screen_x + half < -60.0 or screen_x - half > size.x + 60.0:
			continue
		queue.append([
			rel_x,
			KIND_TREE,
			Vector2(screen_x, eye.y + EYE_HEIGHT * k + bob),
			k, 
			index
		])
	
	for index in layout.stone_positions.size():
		var p := layout.stone_positions[index]
		var dx := p.x - origin.x
		if absf(dx) > STONE_DISTANCE:
			continue
		var dy := p.y - origin.y
		if absf(dy) > STONE_DISTANCE:
			continue
		var rel_x := dx * cos_f - dy * sin_f
		if rel_x < NEAR_CLIP or rel_x > STONE_DISTANCE:
			continue
		var rel_y := dx * sin_f + dy * cos_f
		
		var k := FOCAL / rel_x
		var screen_x := eye.x + rel_y * k
		if screen_x < -40.0 or screen_x > size.x + 40.0:
			continue
		
		queue.append([
			rel_x,
			KIND_STONE,
			Vector2(screen_x, eye.y + EYE_HEIGHT * k + bob),
			k,
			index
		])
	for index in _journey.waypoints.size():
		var point: Vector2 = _journey.waypoints[index]
		if not _journey.is_revealed(point):
			continue
		
		var rel := (point - origin).rotated(facing)
		if rel.x < NEAR_CLIP or rel.x > LANDMARK_DISTANCE:
			continue
		
		var k := FOCAL / rel.x
		var screen_x := eye.x + rel.y * k
		if screen_x < -260.0 or screen_x > size.x + 260.0:
			continue
		
		queue.append([
			rel.x,
			KIND_LANDMARK,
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

func _draw_landmark(foot: Vector2, k: float, index: int) -> void:
	var w := 150.0 * k
	var h := 120.0 * k
	var active := index == int(_journey.stage)
	
	if active:
		draw_circle(
			foot - Vector2(0.0, h * 0.55),
			maxf(h * 1.1, 14.0),
			Color(1.0, 0.72, 0.28, 0.10)
		)
	
	match index:
		0:
			draw_rect(Rect2(foot.x - w * 0.34, foot.y - h * 0.42, w * 0.6, h * 0.42), WOOD_DARK)
			draw_line(
				foot + Vector2(w * 0.4, 0.0),
				foot + Vector2(w * 0.4, -h * 0.95),
				WOOD, maxf(1.0, 7.0 * k), true
			)
			draw_rect(Rect2(foot.x + w * 0.16, foot.y - h * 1.1, w * 0.46, h * 0.22), WOOD_LIGHT)
		1:
			draw_rect(Rect2(foot.x - w * 0.42, foot.y - h * 0.72, w * 0.84, h * 0.72), WOOD_DARK)
			draw_colored_polygon(PackedVector2Array([
				foot + Vector2(-w * 0.52, -h * 0.70),
				foot + Vector2(0.0, -h * 1.12),
				foot + Vector2(w * 0.52, -h * 0.70),
			]), WOOD)
			var lamp := foot + Vector2(w * 0.40, -h * 0.80)
			draw_circle(lamp, maxf(h * 0.22, 4.0), Color(1.0, 0.72, 0.28, 0.22))
			draw_circle(lamp, maxf(h * 0.07, 1.5), LAMP)
		2:
			draw_rect(Rect2(foot.x - w * 0.55, foot.y - h * 0.95, w * 1.1, h * 0.95), WOOD_DARK)
			draw_rect(Rect2(foot.x - w * 0.46, foot.y - h * 0.86, w * 0.92, h * 0.78), WOOD)
			draw_rect(Rect2(foot.x - w * 0.62, foot.y - h * 1.08, w * 1.24, h * 0.16), WOOD_LIGHT)
			draw_colored_polygon(PackedVector2Array([
				foot + Vector2(-w * 0.1, -h * 1.1),
				foot + Vector2(w * 0.34, -h * 1.22),
				foot + Vector2(-w * 0.1, -h * 1.34),
			]), FLAG)
	if active:
		_draw_landmark_tag(foot, h, index)

func _draw_landmark_tag(foot: Vector2, h: float, index: int) -> void:
	var names := ["The post", "Rangers' hut", "Ratticus' cidery"]
	var label: String = names[index]
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var at := foot - Vector2(width * 0.5, h * 1.25 + 14.0)
	
	draw_rect(Rect2(at - Vector2(6.0, 13.0), Vector2(width + 12.0, 19.0)), Color(0.07, 0.1, 0.09, 0.6))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, LAMP)

func _draw_roads(eye: Vector2, origin: Vector2, facing: float, bob: float) -> void:
	var cos_f := cos(facing)
	var sin_f := sin(facing)
	_draw_road_layer(WorldLayout.ROAD_HALF_WIDTH + 9.0, ROAD_EDGE, eye, origin, cos_f, sin_f, bob)
	_draw_road_layer(WorldLayout.ROAD_HALF_WIDTH, ROAD, eye, origin, cos_f, sin_f, bob)

func _draw_road_layer(
	half_width: float,
	base_color: Color,
	eye: Vector2,
	origin: Vector2,
	cos_f: float,
	sin_f: float,
	bob: float,
) -> void:
	for road in _journey.layout.roads:
		var count := road.size()
		if count < 2:
			continue
		
		var prev_left := Vector2.ZERO
		var prev_right := Vector2.ZERO
		var has_prev := false
		
		for i in count:
			var a_idx := maxi(i - 1, 0)
			var b_idx := mini(i + 1, count - 1)
			var tangent := (road[b_idx] - road[a_idx]).normalized()
			var offset := tangent.orthogonal() * half_width
			
			var curr_left := _to_view(road[i] - offset, origin, cos_f, sin_f)
			var curr_right := _to_view(road[i] + offset, origin, cos_f, sin_f)
			
			if has_prev:
				var max_x := maxf(maxf(prev_left.x, prev_right.x), maxf(curr_left.x, curr_right.x))
				var min_x := minf(minf(prev_left.x, prev_right.x), minf(curr_left.x, curr_right.x))
				if max_x >= NEAR_CLIP and min_x <= ROAD_VIEW_DISTANCE:
					var clipped := _clip_near_plane([prev_left, prev_right, curr_right, curr_left])
					if clipped.size() >= 3:
						_draw_road_quad(clipped, base_color, eye, bob)
			
			prev_left = curr_left
			prev_right = curr_right
			has_prev = true	

func _to_view(world_point: Vector2, origin: Vector2, cos_f: float, sin_f: float) -> Vector2:
	var dx := world_point.x - origin.x
	var dy := world_point.y - origin.y
	return Vector2(dx * cos_f - dy * sin_f, dx * sin_f + dy * cos_f)

func _clip_near_plane(poly: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var count := poly.size()
	for i in count:
		var a := poly[i]
		var b := poly[(i + 1) % count]
		var a_in := a.x >= NEAR_CLIP
		var b_in := b.x >= NEAR_CLIP
		if a_in:
			out.append(a)
		if a_in != b_in:
			var t := (NEAR_CLIP - a.x) / (b.x - a.x)
			out.append(a.lerp(b, t))
	return out

func _draw_road_quad(
	clipped: Array[Vector2],
	base_color: Color,
	eye: Vector2,
	bob: float 
) -> void:
	var screen := PackedVector2Array()
	screen.resize(clipped.size())
	var min_sx := INF
	var max_sx := -INF
	var depth_sum := 0.0
	
	for i in clipped.size():
		var p := clipped[i]
		var k := FOCAL / p.x
		var sx := eye.x + p.y * k
		var sy := eye.y + EYE_HEIGHT * k + bob
		screen[i] = Vector2(sx, sy)
		min_sx = minf(min_sx, sx)
		max_sx = maxf(max_sx, sx)
		depth_sum += p.x
	
	if max_sx < -40.0 or min_sx > size.x + 40.0:
		return
	
	var avg_depth := depth_sum / float(clipped.size())
	var tint := base_color
	tint.a = clampf((ROAD_VIEW_DISTANCE - avg_depth) / FADE_BAND, 0.0, 1.0)
	if tint.a <= 0.01:
		return
	
	draw_colored_polygon(screen, tint)
