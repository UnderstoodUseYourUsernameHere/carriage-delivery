class_name RoamJourney
extends RefCounted

enum Stage { TO_POST, TO_CHECKPOINT, TO_CIDERY, DONE }
enum TravelState { ON_ROAD, AT_RANGER }

const WORLD_BOUNDS := Rect2(-3072.0, -3072.0, 6144.0, 6144.0)
const WAYPOINT_MAX_RADIUS := 1800.0
const BORDER_TURN_BAND := 320.0
const BORDER_TURN_RATE := 2.8
const CRUISE_SPEED := 150.0
const ROAD_SPEED_MULT := 1.25
const TURN_RATE := 1.55
const OBJECTIVE_MIN_GAP := 1150.0

const ARRIVAL_RADIUS := 80.0
const POST_FRUIT := 5
const FOG_CELL := 128.0
const REVEAL_RADIUS := 320.0
const FIRST_ATTACK_DELAY := 4.0
const HUT_DEPARTURE_DELAY := 5.0
const SANCTUARY_RADIUS := 360.0
const SANCTUARY_EXIT_GRACE := 2.0
const ATTACK_INTERVAL_MIN := 7.0
const ATTACK_INTERVAL_MAX := 11.0
const SWING_RECOVERY := 0.35

var run_seed := 0
var elapsed := 0.0
var odometer := 0.0
var position := Vector2.ZERO
var heading := -PI / 2.0
var fruit := 0
var stage : Stage = Stage.TO_POST
var travel_state: TravelState = TravelState.ON_ROAD
var ranger := RangerEscort.new()

var waypoints: Array[Vector2] = []
var layout: WorldLayout
var revealed_cells: Dictionary = {}
var active_threat: SkeletonThreat
var next_attack_at := INF
var hut_repels := 0
var swing_recovery := 0.0
var last_swing_flank := SkeletonThreat.Flank.LEFT
var last_swing_hit := false
var hits := 0
var misses := 0
var thieves_repelled := 0
var fruit_stolen := 0
var _threat_rng := RandomNumberGenerator.new()

func _init(seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	run_seed = rng.seed
	_threat_rng.seed = run_seed + 9001
	_generate_waypoints(rng)
	
	var clearings := PackedVector2Array()
	clearings.append(Vector2.ZERO)
	for waypoint in waypoints:
		clearings.append(waypoint)
	
	layout = WorldLayout.new(run_seed, WORLD_BOUNDS, clearings)
	_reveal_around_position()

func step(delta: float, steer: float) -> void:
	if has_arrived() or is_at_ranger() or delta <= 0.0:
		return
	
	elapsed += delta
	swing_recovery = move_toward(swing_recovery, 0.0, delta)
	steer = clampf(steer, -1.0, 1.0)
	heading = wrapf(heading + steer * TURN_RATE * delta, -PI, PI)
	heading = _apply_border_steering(heading, delta)
	
	var before := position
	var speed := CRUISE_SPEED * (ROAD_SPEED_MULT if is_on_road() else 1.0)
	var proposed := position + Vector2.RIGHT.rotated(heading) * CRUISE_SPEED * delta
	if layout != null:
		var max_r := layout.border_radius_at(proposed.angle() + 90.0)
		if proposed.length() > max_r:
			proposed = proposed.normalized() * max_r
	position = proposed 
	
	var distance_moved := before.distance_to(position)
	odometer += distance_moved
	
	if distance_moved > 0.0:
		_reveal_around_position()
		_check_current_objective()
	_update_threat()

func has_arrived() -> bool:
	return stage == Stage.DONE

func target_position() -> Vector2:
	if waypoints.is_empty():
		return position
	return waypoints[mini(int(stage), waypoints.size() - 1)]

func distance_to_target() -> float:
	if has_arrived():
		return 0.0
	return position.distance_to(target_position())

func bearing_to_target() -> float:
	if has_arrived():
		return 0.0
	return wrapf((target_position() - position).angle() - heading, -PI, PI)

func stage_text() -> String:
	if is_at_ranger():
		return "Stopped at the rangers' hut!"
	
	match stage:
		Stage.TO_POST: return "Find the post!"
		Stage.TO_CHECKPOINT: return "Reach the rangers' hut!"
		Stage.TO_CIDERY: return "Deliver your fruits to Ratticus' Cidery!"
	return "Delivered"

func _generate_waypoints(rng: RandomNumberGenerator) -> void:
	waypoints.clear()
	var reserved: Array[Vector2] = [Vector2.ZERO]
	
	for _index in range(3):
		var found := false
		for _attempt in range(512):
			var angle := rng.randf() * TAU
			var dist := sqrt(rng.randf() * WAYPOINT_MAX_RADIUS)
			var candidate := Vector2.from_angle(angle) * dist
			var far_enough := true
			for existing in reserved:
				if candidate.distance_to(existing) < OBJECTIVE_MIN_GAP:
					far_enough = false
					break
			if far_enough:
				waypoints.append(candidate)
				reserved.append(candidate)
				found = true
				break
		if not found:
			waypoints = [Vector2(1400.0, 0.0), Vector2(-700.0, 1212.0), Vector2(-700.0, -1212.0)]
			return

func _check_current_objective() -> void:
	if has_arrived():
		return
	if position.distance_to(target_position()) > ARRIVAL_RADIUS:
		return
	
	match stage:
		Stage.TO_POST:
			fruit = POST_FRUIT
			stage = Stage.TO_CHECKPOINT
			next_attack_at = elapsed + FIRST_ATTACK_DELAY
		Stage.TO_CHECKPOINT:
			travel_state = TravelState.AT_RANGER
			active_threat = null
			next_attack_at = INF
		Stage.TO_CIDERY:
			stage = Stage.DONE
			active_threat = null
			next_attack_at = INF

func _reveal_around_position() -> void:
	var center := Vector2i(floori(position.x / FOG_CELL), floori(position.y / FOG_CELL))
	var radius_cells := ceili(REVEAL_RADIUS / FOG_CELL) + 1
	
	for y in range(center.y - radius_cells, center.y + radius_cells + 1):
		for x in range(center.x - radius_cells, center.x + radius_cells + 1):
			var cell := Vector2i(x, y)
			var cell_center := (Vector2(cell) + Vector2(0.5, 0.5)) * FOG_CELL
			if cell_center.distance_to(position) <= REVEAL_RADIUS + FOG_CELL * 0.7:
				revealed_cells[cell] = true

func _update_threat() -> void:
	if has_arrived() or is_at_ranger():
		active_threat = null
		return
	
	if active_threat != null:
		if in_sanctuary() and active_threat.is_active():
			active_threat.drive_off(elapsed, SkeletonThreat.Cause.SANCTUARY)
			hut_repels += 1
		if (
			ranger.can_shoot(elapsed)
			and active_threat.is_active()
			and active_threat.phase != SkeletonThreat.Phase.APPROACH
		):
			ranger.shoot(elapsed)
			active_threat.take_hit(elapsed, SkeletonThreat.Cause.RANGER)
			
			if active_threat.phase == SkeletonThreat.Phase.REPELLED:
				ranger.kills += 1
		if active_threat.update(elapsed):
			fruit = maxi(fruit - 1, 0)
			fruit_stolen += 1
		
		if not active_threat.is_visible_at(elapsed):
			active_threat = null
			_schedule_next_attack()
		
		return
	
	if fruit <= 0:
		return
	
	if stage not in [Stage.TO_CHECKPOINT, Stage.TO_CIDERY]:
		return
	
	if in_sanctuary():
		next_attack_at = maxf(next_attack_at, elapsed + SANCTUARY_EXIT_GRACE)
		return
	
	if elapsed < next_attack_at:
		return
	
	var flank := SkeletonThreat.Flank.LEFT
	if _threat_rng.randi_range(0, 1) == 1:
		flank = SkeletonThreat.Flank.RIGHT
	
	active_threat = SkeletonThreat.new(flank, elapsed)
	next_attack_at = INF

func _schedule_next_attack() -> void:
	if fruit <= 0 or has_arrived():
		next_attack_at = INF
		return
	
	next_attack_at = elapsed + _threat_rng.randf_range(
		ATTACK_INTERVAL_MIN,
		ATTACK_INTERVAL_MAX
	)

func swing_age() -> float:
	return SWING_RECOVERY - swing_recovery

func try_swing(flank: int) -> bool:
	if has_arrived() or swing_recovery > 0.0:
		return false
	
	last_swing_flank = flank
	last_swing_hit = false
	swing_recovery = SWING_RECOVERY
	
	if active_threat == null:
		return true
	
	if active_threat.flank != flank:
		return true
	
	last_swing_hit = active_threat.take_hit(elapsed)
	return true

func try_attack(on_enemy: bool) -> bool:
	if has_arrived() or is_at_ranger() or swing_recovery > 0.0:
		return false
	
	if active_threat == null or not active_threat.is_active():
		return false
	
	swing_recovery = SWING_RECOVERY
	last_swing_hit = on_enemy and active_threat.take_hit(elapsed)
	
	if last_swing_hit:
		hits += 1
		if active_threat.phase == SkeletonThreat.Phase.REPELLED:
			thieves_repelled += 1
	else:
		misses += 1
	
	return true

func is_at_ranger() -> bool:
	return travel_state == TravelState.AT_RANGER

func leave_ranger(take_escort: bool = false) -> bool:
	if not is_at_ranger() or has_arrived():
		return false
	if take_escort:
		ranger.recruit()
	stage = Stage.TO_CIDERY
	travel_state = TravelState.ON_ROAD
	next_attack_at = elapsed + HUT_DEPARTURE_DELAY if fruit > 0 else INF
	return true 

func in_sanctuary() -> bool:
	if waypoints.size() < 2 or has_arrived():
		return false
	
	return position.distance_to(waypoints[1]) <= SANCTUARY_RADIUS

func is_revealed(point: Vector2) -> bool:
	return revealed_cells.has(Vector2i(
		floori(point.x / FOG_CELL),
		floori(point.y / FOG_CELL)
	))

func _apply_border_steering(current_heading: float, delta: float) -> float:
	if layout == null:
		return current_heading
	
	var dist := layout.signed_border_distance(position)
	if dist <= -BORDER_TURN_BAND:
		return current_heading
	
	var t := clampf((dist + BORDER_TURN_BAND) / BORDER_TURN_BAND, 0.0, 1.5)                            
	var inward := (-position).angle()
	var turn := wrapf(inward - current_heading, -PI, PI)
	var max_step := BORDER_TURN_RATE * t * t * delta
	return wrapf(current_heading + clampf(turn, -max_step, max_step), -PI, PI)

func is_on_road() -> bool:
	return layout != null and layout.is_near_road(position, WorldLayout.ROAD_HALF_WIDTH)
