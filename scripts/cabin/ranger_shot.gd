class_name RangerShot
extends Control

const CLOAK := Color("#3f5243")
const HOOD := Color("#2f3b33")
const FACE := Color("#c9a27e")
const BOW := Color("#8a6f5e")
const STRING := Color("#d7c8a3")
const ARROW := Color("#f5edda")
const LAMP := Color("#ffd166")
const SHOT_SECONDS := 0.18
const BOW_HAND := Vector2(175.0, 430.0)

var _aboard := false
var _shot_age := INF
var _target := Vector2.ZERO

func present(journey: RoamJourney, target: Vector2) -> void:
	_aboard = journey.ranger.aboard
	_shot_age = journey.ranger.shot_age(journey.elapsed)
	_target = target
	queue_redraw()

func _draw() -> void:
	if not _aboard:
		return
	
	draw_colored_polygon(PackedVector2Array([
		Vector2(60, 540), Vector2(105, 445), Vector2(165, 445), Vector2(205, 540),
	]), CLOAK)
	draw_circle(Vector2(135, 425), 28.0, HOOD)
	draw_circle(Vector2(142, 432), 13.0, FACE)
	
	var aim := (_target - BOW_HAND).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.UP
	
	var bow_center := BOW_HAND - aim * 26.0
	var facing := aim.angle()
	draw_arc(bow_center, 44.0, facing - 1.1, facing + 1.1, 16, BOW, 4.0, true)
	draw_line(
		bow_center + Vector2.from_angle(facing - 1.1) * 44.0,
		bow_center + Vector2.from_angle(facing + 1.1) * 44.0,
		STRING, 1.5, true
	)
	
	if _shot_age >= SHOT_SECONDS:
		return
	
	var t := _shot_age / SHOT_SECONDS
	var head := BOW_HAND.lerp(_target, t)
	draw_line(head - aim * 42.0, head, ARROW, 3.0, true)
	draw_circle(head, 3.0, ARROW)
	
	if t > 0.75:
		draw_circle(_target, 18.0 * t, Color(LAMP, 0.35 * (1.0 - t) * 4.0))
