extends RefCounted

const InputFrame = preload("res://src/sim/input_frame.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")


static func run(expect: Callable) -> void:
	var low_right := _curve_sim(1, 1000)
	low_right.state.v_um_s = 1_000_000
	for tick in range(1, 7):
		low_right.step(InputFrame.new(tick, false))
	expect.call(low_right.state.drift_mdeg == 6000, "A right 1 m/s curve reaches 6 degrees")

	var low_left := _curve_sim(-1, 1000)
	low_left.state.v_um_s = 1_000_000
	for tick in range(1, 7):
		low_left.step(InputFrame.new(tick, false))
	expect.call(low_left.state.drift_mdeg == -6000, "A left 1 m/s curve reaches minus 6 degrees")

	var right := _curve_sim(1, 1000)
	right.state.v_um_s = 2_000_000
	for tick in range(1, 25):
		right.step(InputFrame.new(tick, false))
	expect.call(right.state.drift_mdeg == 24000, "A right 2 m/s curve reaches 24 degrees")

	var left := _curve_sim(-1, 1000)
	left.state.v_um_s = 2_000_000
	for tick in range(1, 25):
		left.step(InputFrame.new(tick, false))
	expect.call(left.state.drift_mdeg == -24000, "A left 2 m/s curve reaches minus 24 degrees")

	var reverse := _curve_sim(-1, 1000)
	reverse.state.drift_mdeg = 24000
	reverse.state.v_um_s = 2_000_000
	reverse.step(InputFrame.new(1, false))
	expect.call(reverse.state.drift_mdeg == 23000, "Changing signs first approaches zero")

	var recovery := _straight_sim()
	recovery.state.drift_mdeg = 24000
	recovery.state.v_um_s = 2_000_000
	recovery.step(InputFrame.new(1, false))
	expect.call(recovery.state.drift_mdeg == 23000, "A straight starts recovery toward zero")
	for tick in range(2, 25):
		recovery.step(InputFrame.new(tick, false))
	expect.call(recovery.state.drift_mdeg == 0, "Straight recovery reaches zero in 24 ticks")
	recovery.state.drift_mdeg = 24000
	recovery.state.v_um_s = 0
	for tick in range(25, 49):
		recovery.step(InputFrame.new(tick, false))
	expect.call(recovery.state.drift_mdeg == 0, "The drift clears in 24 ticks of rest")

	var deslot := _curve_sim(1, 1000)
	deslot.state.v_um_s = 2_010_000
	var result: Dictionary = deslot.step(InputFrame.new(1, true))
	expect.call(result["deslots"] == 1 and result["drift_mdeg"] == 0, "A deslot resets the rear drift")

	var dirt := _curve_sim(1, 800)
	dirt.state.v_um_s = 1_000_000
	for tick in range(1, 9):
		dirt.step(InputFrame.new(tick, false))
	expect.call(dirt.state.drift_mdeg == 7500, "Effective dirt grip changes the drift target")


static func _curve_sim(turn: int, surface_factor: int) -> RaceSim:
	var car: Dictionary = {
		"max_speed_um_s": 3_600_000,
		"acceleration_um_s2": 4_800_000,
		"retention_um_s2": 1,
		"grip_um_s2": 8_000_000
	}
	var track: Dictionary = {
		"id": "T-drift",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{
				"start_um": 0,
				"length_um": 10_000_000,
				"radius_um": 500_000,
				"surface_factor": surface_factor,
				"turn": turn
			}
		]
	}
	return RaceSim.new(car, track)


static func _straight_sim() -> RaceSim:
	var car: Dictionary = {
		"max_speed_um_s": 3_600_000,
		"acceleration_um_s2": 4_800_000,
		"retention_um_s2": 1,
		"grip_um_s2": 8_000_000
	}
	var track: Dictionary = {
		"id": "T-straight-drift",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
	return RaceSim.new(car, track)
