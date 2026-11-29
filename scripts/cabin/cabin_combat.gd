class_name CabinCombat
extends Control

const SWORD_CURSOR: Texture2D = preload("res://assets/art/sword_cursor.svg")

const APPROACH_DISTANCE := 230.0
const ARM_DISTANCE := 120.0
const KNOCKBACK_DISTANCE := 300.0
const STOLEN_DROP := 120.0

@onready var _body: PlaceholderRect = $OutsideSlot/SkeletonBody
@onready var _arm: PlaceholderRect = $InsideSlot/SkeletonArm
@onready var _sword: Control = $Sword
@onready var _ranger_shot: RangerShot = $RangerShot

var sword_drawn := false

func present(journey: RoamJourney) -> void:
	var threat := journey.active_threat
	
	_body.visible = threat != null
	_arm.visible = (
		threat != null
		and threat.phase == SkeletonThreat.Phase.REACH
	)
	
	if threat == null:
		return
	
	var side := float(threat.flank)
	
	_body.scale = Vector2(-side, 1.0)
	_arm.scale = Vector2(-side, 1.0)
	
	var body_offset := Vector2.ZERO
	var alpha := 1.0
	
	if threat.is_resolved():
		var exit_t := threat.exit_progress(journey.elapsed)
		if threat.phase == SkeletonThreat.Phase.REPELLED:
			body_offset = Vector2(
				side * KNOCKBACK_DISTANCE * exit_t,
				-45.0 * exit_t
			)
		else:
			body_offset = Vector2(
				side * STOLEN_DROP * exit_t,
				110.0 * exit_t
			)
		alpha = 1.0 - exit_t
	elif threat.phase == SkeletonThreat.Phase.APPROACH:
		var progress := threat.phase_progress(journey.elapsed)
		var eased := 1.0 - pow(1.0 - progress, 2.0)
		
		body_offset = Vector2(
			side * APPROACH_DISTANCE * (1.0 - eased),
			sin(journey.elapsed * 17.0) * 6.0
		)
		alpha = eased 
	
	_body.position = body_offset
	
	var tint := Color("#ffd166") if journey.elapsed - threat.last_hit_at < 0.14 else Color.WHITE ## Might change this color, idk. Come back to this
	tint.a = alpha
	
	_body.modulate = tint
	_arm.modulate = tint
	
	if _arm.visible:
		var reach_t := clampf(
			threat.phase_progress(journey.elapsed) / 0.35,
			0.0,
			1.0
		)
		_arm.position = Vector2(
			side * ARM_DISTANCE * (1.0 - reach_t),
			0.0
		)

func present_ranger(journey: RoamJourney) -> void:
	_ranger_shot.present(journey, enemy_center())

func enemy_center() -> Vector2:
	var world_point := _body.get_global_transform() * _body.placeholder_rect.get_center()
	return get_global_transform().affine_inverse() * world_point

func pick_up_sword_at(viewport_point: Vector2) -> bool:
	if sword_drawn or not _sword.is_visible_in_tree():
		return false
	
	var local_point := _sword.make_canvas_position_local(viewport_point)
	if not Rect2(Vector2.ZERO, _sword.size).has_point(local_point):
		return false
	
	sword_drawn = true
	_sword.hide()
	Input.set_custom_mouse_cursor(SWORD_CURSOR, Input.CURSOR_ARROW, Vector2(2, 2))
	return true

func stow_sword() -> void:
	if not sword_drawn:
		return
	
	sword_drawn = false
	
	if is_instance_valid(_sword):
		_sword.show()
	
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)

func enemy_at(viewport_point: Vector2) -> bool:
	return _part_contains(_arm, viewport_point) or _part_contains(_body, viewport_point)

func _part_contains(part: PlaceholderRect, viewport_point: Vector2) -> bool:
	if not part.is_visible_in_tree() or part.modulate.a <= 0.0:
		return false
	
	var local_point := part.make_canvas_position_local(viewport_point)
	return part.placeholder_rect.has_point(local_point)

func _exit_tree() -> void:
	stow_sword()
