extends Control

enum Seat { CABIN, DRIVER }
var _seat: Seat = Seat.CABIN
var _journey: RoamJourney

@onready var _cabin_view: CabinCombat = $Overlay/CabinView
@onready var _driver_view: Control = $Overlay/DriverView
@onready var _status: Label = $Overlay/Status

@onready var _ranger_stop: ColorRect = $Overlay/RangerStop
@onready var _ranger_leave: Button = $Overlay/RangerStop/Center/Rows/Leave
@onready var _ranger_recruit: Button = $Overlay/RangerStop/Center/Rows/Recruit

@onready var _results: ColorRect = $Overlay/Results
@onready var _result_stats: Label = $Overlay/Results/Center/Rows/Stats
@onready var _retry: Button = $Overlay/Results/Center/Rows/Retry

@onready var _windows: CabinWindows = $Overlay/CabinView/WindowBackdrop
@onready var _wagon_skin: LanternWagon = $Overlay/CabinView/CabinArt
@onready var _fruit_pips: FruitPips = $Overlay/CabinView/FruitPips
@onready var _compass: CabinCompass = $Overlay/CabinView/Compass
@onready var _map: RoamMap = $Exterior
@onready var _threat_warning: ThreatWarning = $Overlay/DriverView/ThreatWarning

func _ready() -> void:
	var take_reins: Button = $Overlay/CabinView/TakeReins
	var return_to_cabin: Button = $Overlay/DriverView/ReturnToCabin
	
	take_reins.pressed.connect(_set_seat.bind(Seat.DRIVER))
	return_to_cabin.pressed.connect(_set_seat.bind(Seat.CABIN))
	_ranger_leave.pressed.connect(_depart_ranger.bind(false))
	_ranger_recruit.pressed.connect(_depart_ranger.bind(true))
	_retry.pressed.connect(_restart	)
	
	_restart()

func _process(delta: float) -> void:
	var steering := 0.0
	
	if _seat == Seat.DRIVER:
		steering = Input.get_axis(&"steer_left", &"steer_right")
	_journey.step(delta, steering)
	_present()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart_delivery"):
		_restart()
		get_viewport().set_input_as_handled()
		return
	
	if _seat != Seat.CABIN or _journey.has_arrived() or _journey.is_at_ranger():
		return
	
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.canceled:
		return
	
	if click.button_index == MOUSE_BUTTON_RIGHT:
		if not _cabin_view.sword_drawn:
			return
		
		_cabin_view.stow_sword()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		if not _cabin_view.sword_drawn:
			if not _cabin_view.pick_up_sword_at(click.position):
				return
		else:
			_journey.try_attack(_cabin_view.enemy_at(click.position))
	else:
		return
	
	_present()
	get_viewport().set_input_as_handled()

func _restart() -> void:
	_results.hide()
	_journey = RoamJourney.new()
	_map.begin_run(_journey)
	_set_seat(Seat.CABIN)

func _set_seat(next_seat: Seat) -> void:
	if _journey.is_at_ranger() or _journey.has_arrived():
		return
	_cabin_view.stow_sword()
	_seat = next_seat
	
	_cabin_view.visible = _seat == Seat.CABIN
	_driver_view.visible = _seat == Seat.DRIVER
	_map.visible = _seat == Seat.DRIVER
	
	_present()

func _present() -> void:
	_map.present(_journey)
	_windows.present(_journey)
	_wagon_skin.set_road_distance(_journey.odometer)
	_fruit_pips.count = _journey.fruit
	_compass.set_bearing(_journey.bearing_to_target())
	_cabin_view.present(_journey)
	_cabin_view.present_ranger(_journey)
	_threat_warning.present(_journey.active_threat)
	_ranger_stop.visible = _journey.is_at_ranger()
	
	if _journey.is_at_ranger():
		_cabin_view.stow_sword()
	if _journey.has_arrived():
		_cabin_view.stow_sword()
		if not _results.visible:
			_show_results()
	_refresh_hud()

func _refresh_hud() -> void:
	var seat_text := "MAP - A/D to steer" if _seat == Seat.DRIVER else "CABIN"
	var stage_text := _journey.stage_text()
	var fleeing: SkeletonThreat = _journey.active_threat
	
	_status.text = seat_text \
	+ "  |  " + stage_text \
	+ "  |  Fruit " + str(_journey.fruit) + "/5" \
	+ "  |  Target " + str(int(_journey.distance_to_target())) + " away" \
	+ "  |  R: restart!"
	
	if _journey.is_on_road():
		_status.text += "  |  On road (+25% movement speed)"
	
	if _seat == Seat.CABIN and not _journey.has_arrived():
		if _cabin_view.sword_drawn:
			_status.text += "\nClick skeleton to attack!  |  Right click to stow your sword."
			if _journey.swing_recovery > 0.0:
				_status.text += " recovering"
			if _journey.swing_age() < 0.25:
				_status.text += " |  HIT" if _journey.last_swing_hit else " |  MISS"
		else:
			_status.text += "\nClick the sword on the right to pick it up!"
		var enemy := _journey.active_threat
		if enemy != null and enemy.is_active():
			_status.text += " |  Skeleton HP: %d/%d" % [enemy.hp, SkeletonThreat.MAX_HP]
	
	if _journey.ranger.aboard:
		_status.text += "\n Ranger aboard! - Arrows: %d/%d" % [
			_journey.ranger.arrows,
			RangerEscort.QUIVER
		]
		if _journey.ranger.shot_age(_journey.elapsed) < 0.35:
			_status.text += "  |  Thwip! The clackering bastard has been hit!"
		elif _journey.ranger.arrows == 0:
			_status.text += "  |  Woops, the old mans out of arrows!"
	
	if fleeing != null and fleeing.repelled_by == SkeletonThreat.Cause.RANGER:
		_status.text += "\nThe old man shot a clackering idiot down!"
	
	if _journey.in_sanctuary():
		_status.text += "\nThe rangers lantern keeps thieves at bay, youre safe for now."
		if fleeing != null and fleeing.repelled_by == SkeletonThreat.Cause.SANCTUARY:
			_status.text += "\nThe rangers lantern has driven the clackerin' thieves back!"
	
	if _journey.active_threat != null:
		_status.text += (
			"\nSkeleton "
			+ _journey.active_threat.flank_text()
			+ ": "
			+ _journey.active_threat.phase_text()
		)
	
	if _journey.has_arrived():
		_status.text += (
			"\nDelivered "
			+ str(_journey.fruit)
			+ " dragon fruit to Ratticus!"
		)

func _show_results() -> void:
	var lines := PackedStringArray([
		"Dragon fruit delivered: %d/%d" % [_journey.fruit, RoamJourney.POST_FRUIT],
		"Time on the road: %.1f s" % _journey.elapsed,
		"Thieves driven off: " + str(_journey.thieves_repelled),
		"Sword hits: " + str(_journey.hits),
		"Misses: " + str(_journey.misses),
		"Fruit stolen: " + str(_journey.fruit_stolen)
	])
	
	lines.append("Skeletons driven off by the hut: " + str(_journey.hut_repels))
	_result_stats.text = "\n".join(lines)
	_results.show()

func _depart_ranger(take_escort: bool) -> void:
	if _journey.leave_ranger(take_escort):
		_present()
