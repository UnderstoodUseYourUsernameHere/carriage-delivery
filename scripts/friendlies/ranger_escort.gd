class_name RangerEscort
extends RefCounted

const MAX_INTERVENTIONS := 3

var aboard := false
var interventions_left := 0
var rescues := 0

func recruit() -> void:
	if aboard:
		return
	
	aboard = true
	interventions_left = MAX_INTERVENTIONS

func try_intervene() -> bool:
	if not aboard or interventions_left <= 0:
		return false
	
	interventions_left -= 1
	rescues += 1
	return true
