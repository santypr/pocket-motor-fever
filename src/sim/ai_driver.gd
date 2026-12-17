class_name AIDriver
extends RefCounted

const METER: int = 1_000_000
const TARGET_PERCENT: int = 900
const HYSTERESIS_PERCENT: int = 970

var pressed: bool = false
var decision_counter: int = 0


func next_input(sim: RaceSim) -> bool:
	decision_counter += 1
	if decision_counter < 6:
		return pressed
	decision_counter = 0
	if sim.state.rearm_required or sim.state.reposition_ticks > 0:
		pressed = false
		return pressed

	var next_curve: Dictionary = _next_curve(sim)
	if next_curve.is_empty():
		pressed = true
		return pressed

	var target_squared: int = (
		int(next_curve["radius_um"])
		* int(sim.car["grip_um_s2"])
		* int(next_curve["surface_factor"])
		/ 1000
	)
	var safe_speed: int = _integer_sqrt(target_squared) * TARGET_PERCENT / 1000
	var speed: int = sim.state.v_um_s
	var retention: int = int(sim.car["retention_um_s2"])
	var braking_distance: int = 0
	if retention > 0 and speed > safe_speed:
		braking_distance = int((speed * speed - safe_speed * safe_speed) / (2 * retention))
	var distance_to_curve: int = int(next_curve["distance_um"])
	if distance_to_curve == 0:
		pressed = speed < safe_speed * HYSTERESIS_PERCENT / 1000
		return pressed
	if pressed:
		if braking_distance >= distance_to_curve:
			pressed = false
	elif braking_distance * 1000 < distance_to_curve * HYSTERESIS_PERCENT:
		pressed = true
	return pressed


func _next_curve(sim: RaceSim) -> Dictionary:
	var total_length: int = int(sim.track["length_um"])
	var position: int = sim.state.s_um % total_length
	var best_distance: int = total_length + 1
	var best_curve: Dictionary = {}
	for segment in sim.track["segments"]:
		var radius: int = int(segment["radius_um"])
		if radius <= 0:
			continue
		var distance: int = int(segment["start_um"]) - position
		var segment_end: int = int(segment["start_um"]) + int(segment["length_um"])
		if position >= int(segment["start_um"]) and position < segment_end:
			return {
				"radius_um": radius,
				"surface_factor": int(segment["surface_factor"]),
				"distance_um": 0
			}
		if distance < 0:
			if not sim.track.closed:
				continue
			distance += total_length
		if distance < best_distance:
			best_distance = distance
			best_curve = {
				"radius_um": radius,
				"surface_factor": int(segment["surface_factor"]),
				"distance_um": distance
			}
	return best_curve


func _integer_sqrt(value: int) -> int:
	if value <= 0:
		return 0
	var low: int = 1
	var high: int = mini(value, 5 * METER) + 1
	while low + 1 < high:
		var middle: int = int((low + high) / 2)
		if middle <= int(value / middle):
			low = middle
		else:
			high = middle
	return low
