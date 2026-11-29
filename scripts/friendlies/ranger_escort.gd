class_name RangerEscort
extends RefCounted

const QUIVER := 6
const SHOT_INTERVAL := 2.0

var aboard := false
var arrows := 0
var shots := 0
var kills := 0
var last_shot_at := -INF

func recruit() -> void:
	if aboard:
		return
	
	aboard = true
	arrows = QUIVER

func can_shoot(now: float) -> bool:
	return aboard and arrows > 0 and now - last_shot_at >= SHOT_INTERVAL

func shoot(now: float) -> void:
	arrows -= 1
	shots += 1
	last_shot_at = now

func shot_age(now: float) -> float:
	return now - last_shot_at
