class_name RaceSim
extends RefCounted

const TICKS_PER_SECOND: int = 120
const REPOSITION_TICKS: int = 120
const ContentValidator = preload("res://src/content/validator.gd")

var car: Dictionary
var track: Dictionary
var state: RaceState
var events: Array[Dictionary] = []


func _init(car_spec: Dictionary, track_spec: Dictionary) -> void:
	car = car_spec.duplicate(true)
	track = track_spec.duplicate(true)
	state = RaceState.new()


func step(input_frame: InputFrame) -> Dictionary:
	events.clear()
	if state.finished or not state.invalid_reason.is_empty():
		return snapshot()
	if input_frame.tick != state.tick + 1:
		state.invalid_reason = "Tick de entrada fuera de secuencia"
		return snapshot()

	state.tick += 1
	if state.reposition_ticks > 0:
		state.reposition_ticks -= 1
		state.drift_mdeg = 0
		return snapshot()

	if state.rearm_required:
		if not input_frame.pressed:
			state.rearm_required = false
		state.previous_pressed = input_frame.pressed
		state.drift_mdeg = 0
		return snapshot()

	var acceleration: int = int(car["acceleration_um_s2"])
	var retention: int = int(car["retention_um_s2"])
	var max_speed: int = int(car["max_speed_um_s"])
	var segments: Array = track["segments"]
	var total_length: int = int(track["length_um"])
	var local_um: int = state.s_um % total_length
	for segment in segments:
		if local_um < segment.start_um + segment.length_um:
			max_speed = max_speed * int(segment.get("speed_factor", 1000)) / 1000
			break
	var next_speed: int
	if input_frame.pressed:
		next_speed = mini(max_speed, int(state.v_um_s) + int(acceleration / TICKS_PER_SECOND))
	else:
		next_speed = maxi(0, int(state.v_um_s) - int(retention / TICKS_PER_SECOND))
	next_speed = mini(next_speed, max_speed)
	var distance: int = int(next_speed / TICKS_PER_SECOND)
	var current_position: int = int(state.s_um)
	var end_position: int = current_position + distance
	if not bool(track.get("closed", false)):
		end_position = mini(total_length, end_position)
	distance = end_position - current_position
	var last_segment_moved: bool = false
	var last_segment_turn: int = 0
	var last_segment_radius: int = 0
	var last_segment_surface: int = 1000
	var first_lap: int = int(current_position / total_length)
	var last_lap: int = int(end_position / total_length)
	if end_position > current_position and end_position % total_length == 0:
		last_lap -= 1

	for lap_index in range(first_lap, last_lap + 1):
		var local_position: int = current_position % total_length if lap_index == first_lap else 0
		var lap_end: int = (
			total_length
			if lap_index < last_lap or (bool(track.get("closed", false)) and end_position % total_length == 0)
			else end_position % total_length
		)
		if not bool(track.get("closed", false)):
			lap_end = mini(total_length, end_position)

		for segment_index in range(segments.size()):
			var segment: Dictionary = segments[segment_index]
			var segment_start: int = int(segment["start_um"])
			var segment_end: int = segment_start + int(segment["length_um"])
			var overlap_start: int = maxi(local_position, segment_start)
			var overlap_end: int = mini(lap_end, segment_end)
			if overlap_end <= overlap_start:
				continue
			if overlap_end > overlap_start:
				last_segment_moved = true
				last_segment_turn = int(segment.get("turn", 0))
				last_segment_radius = int(segment["radius_um"])
				last_segment_surface = int(segment["surface_factor"])
			var radius: int = int(segment["radius_um"])
			if radius > 0:
				var effective_grip: int = int(car["grip_um_s2"]) * int(segment["surface_factor"]) / 1000
				if next_speed * next_speed > radius * effective_grip:
					var safe_position: int = lap_index * total_length + segment_start
					if safe_position > current_position:
						state.s_um = safe_position
					state.v_um_s = 0
					state.drift_mdeg = 0
					state.deslots += 1
					state.reposition_ticks = REPOSITION_TICKS
					state.rearm_required = input_frame.pressed
					state.previous_pressed = input_frame.pressed
					events.append({"type": "deslot", "tick": state.tick, "s_um": state.s_um})
					return snapshot()

			if segment.has("checkpoint_order") and overlap_end == segment_end:
				var expected_index: int = state.checkpoint_index
				if int(segment["checkpoint_order"]) != expected_index:
					state.invalid_reason = "Control alcanzado fuera de orden"
					return snapshot()
				state.checkpoint_index += 1
				state.checkpoint_ticks.append(state.tick)
				events.append({"type": "checkpoint", "tick": state.tick, "index": expected_index})

		var reached_boundary: bool = (
			bool(track.get("closed", false))
			and end_position > current_position
			and lap_end == total_length
			and (lap_index < last_lap or end_position % total_length == 0)
		)
		if reached_boundary:
			if bool(track.get("closed", false)) and state.checkpoint_index == int(track.get("checkpoint_count", 0)):
				state.lap += 1
				state.checkpoint_index = 0
				state.lap_ticks.append(state.tick - state.lap_start_tick)
				state.lap_start_tick = state.tick
				events.append({"type": "lap", "tick": state.tick, "lap": state.lap})
				if state.lap >= int(track.get("target_laps", 0)):
					state.finished = true
					events.append({"type": "finish", "tick": state.tick})
			else:
				state.checkpoint_index = 0

	state.v_um_s = next_speed
	state.s_um = end_position
	if not bool(track.get("closed", false)) and end_position == total_length:
		if state.checkpoint_index == int(track.get("checkpoint_count", 0)):
			state.finished = true
			events.append({"type": "finish", "tick": state.tick})
		else:
			state.invalid_reason = "Meta alcanzada sin completar todos los controles"
	_update_drift(next_speed, last_segment_moved, last_segment_turn, last_segment_radius, last_segment_surface)
	state.previous_pressed = input_frame.pressed
	return snapshot()


func snapshot() -> Dictionary:
	return {
		"tick": state.tick,
		"s_um": state.s_um,
		"v_um_s": state.v_um_s,
		"deslots": state.deslots,
		"reposition_ticks": state.reposition_ticks,
		"rearm_required": state.rearm_required,
		"lap": state.lap,
		"lap_ticks": state.lap_ticks.duplicate(),
		"checkpoint_index": state.checkpoint_index,
		"checkpoint_ticks": state.checkpoint_ticks.duplicate(),
		"finished": state.finished,
		"invalid_reason": state.invalid_reason,
		"drift_mdeg": state.drift_mdeg,
		"events": events.duplicate(true)
	}


func _update_drift(
	speed_um_s: int,
	moved: bool,
	turn: int,
	radius_um: int,
	surface_factor: int
) -> void:
	var target: int = 0
	if moved and speed_um_s > 0 and radius_um > 0 and turn != 0:
		var effective_grip: int = int(car["grip_um_s2"]) * surface_factor / 1000
		var denominator: int = radius_um * effective_grip
		target = turn * int(24000 * speed_um_s * speed_um_s / denominator)
		target = clampi(target, -24000, 24000)

	if target == 0:
		if state.drift_mdeg > 0:
			state.drift_mdeg = maxi(0, state.drift_mdeg - 1000)
		elif state.drift_mdeg < 0:
			state.drift_mdeg = mini(0, state.drift_mdeg + 1000)
		return

	if signi(state.drift_mdeg) != signi(target):
		if state.drift_mdeg > 0:
			state.drift_mdeg = maxi(0, state.drift_mdeg - 1000)
		elif state.drift_mdeg < 0:
			state.drift_mdeg = mini(0, state.drift_mdeg + 1000)
		else:
			state.drift_mdeg = signi(target) * 1000
		return

	var next_drift: int = state.drift_mdeg + signi(target) * 1000
	if abs(next_drift) > abs(target):
		state.drift_mdeg = target
	else:
		state.drift_mdeg = next_drift


static func validate_specs(car_spec: Dictionary, track_spec: Dictionary) -> String:
	var car_error: String = ContentValidator.validate_car(car_spec)
	if not car_error.is_empty():
		return car_error
	return ContentValidator.validate_track(track_spec)
