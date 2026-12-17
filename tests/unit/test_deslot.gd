extends RefCounted

const InputFrame = preload("res://src/sim/input_frame.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")


static func run(expect: Callable) -> void:
	var car: Dictionary = _car()
	car["retention_um_s2"] = 1
	var track: Dictionary = _curve_track()
	var equality := RaceSim.new(car, track)
	equality.state.v_um_s = 2_000_000
	var result: Dictionary = equality.step(InputFrame.new(1, false))
	expect.call(result["deslots"] == 0, "Exactly 2 m/s is safe at 0.50 m radius")

	var over_limit := RaceSim.new(car, track)
	over_limit.state.v_um_s = 2_010_000
	result = over_limit.step(InputFrame.new(1, false))
	expect.call(result["deslots"] == 1, "2.01 m/s exceeds lateral grip")

	var held_after_deslot := RaceSim.new(_car(), _curve_track())
	held_after_deslot.state.v_um_s = 2_010_000
	result = held_after_deslot.step(InputFrame.new(1, true))
	expect.call(result["reposition_ticks"] == 120, "Reposition begins for exactly 120 following ticks")
	expect.call(result["rearm_required"], "A held trigger requires release and a fresh press")
	for tick in range(2, 122):
		result = held_after_deslot.step(InputFrame.new(tick, true))
	expect.call(result["reposition_ticks"] == 0, "The car remains frozen for 120 ticks")
	expect.call(result["v_um_s"] == 0, "Repositioning does not move the car")
	result = held_after_deslot.step(InputFrame.new(122, true))
	expect.call(result["v_um_s"] == 0, "Holding through recovery does not relaunch")
	result = held_after_deslot.step(InputFrame.new(123, false))
	expect.call(not result["rearm_required"], "Releasing after recovery rearms the trigger")
	result = held_after_deslot.step(InputFrame.new(124, true))
	expect.call(result["v_um_s"] > 0, "A fresh press after recovery launches")

	var lap_track: Dictionary = {
		"id": "T-lap-remainder",
		"track_rev": 1,
		"length_um": 1_000_000,
		"closed": true,
		"target_laps": 2,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 1_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
	var lap_remainder := RaceSim.new(_car(), lap_track)
	lap_remainder.state.s_um = 990_000
	lap_remainder.state.v_um_s = 3_600_000
	result = lap_remainder.step(InputFrame.new(1, false))
	expect.call(result["lap"] == 1, "Crossing the line records one completed lap")
	expect.call(result["s_um"] == 1_019_791, "Distance beyond the line carries into the next lap")
	result = lap_remainder.step(InputFrame.new(2, false))
	expect.call(result["lap"] == 1, "The carried distance does not duplicate the lap event")

	var short_curve_track: Dictionary = {
		"id": "T-short-curve",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 1_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0},
			{"start_um": 1_000_000, "length_um": 500, "radius_um": 100_000, "surface_factor": 1000, "turn": 1},
			{"start_um": 1_000_500, "length_um": 8_999_500, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
	var crossed_curve := RaceSim.new(car, short_curve_track)
	crossed_curve.state.s_um = 999_000
	crossed_curve.state.v_um_s = 2_000_000
	result = crossed_curve.step(InputFrame.new(1, true))
	expect.call(result["deslots"] == 1, "A curve shorter than one tick's travel still deslots")
	expect.call(result["s_um"] == 1_000_000, "A deslot keeps the last safe position")

	var checkpoint_track: Dictionary = {
		"id": "T-checkpoint-before-curve",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 1,
		"segments": [
			{"start_um": 0, "length_um": 500_000, "radius_um": 0, "surface_factor": 1000, "turn": 0, "checkpoint_order": 0},
			{"start_um": 500_000, "length_um": 500_000, "radius_um": 500_000, "surface_factor": 1000, "turn": 1},
			{"start_um": 1_000_000, "length_um": 9_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
	var checkpoint_then_deslot := RaceSim.new(car, checkpoint_track)
	checkpoint_then_deslot.state.s_um = 499_000
	checkpoint_then_deslot.state.v_um_s = 2_100_000
	result = checkpoint_then_deslot.step(InputFrame.new(1, false))
	expect.call(result["checkpoint_index"] == 1, "A valid checkpoint is retained before a later deslot")
	expect.call(result["checkpoint_ticks"] == [1], "The checkpoint time is recorded once")

	var final_gate_track: Dictionary = {
		"id": "T-final-gate",
		"track_rev": 1,
		"length_um": 1_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 1,
		"segments": [
			{"start_um": 0, "length_um": 1_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
	var missed_gate := RaceSim.new(car, final_gate_track)
	missed_gate.state.s_um = 990_000
	missed_gate.state.v_um_s = 120_000_000
	result = missed_gate.step(InputFrame.new(1, true))
	expect.call(not result["finished"], "Crossing the finish without the required checkpoint is invalid")
	expect.call(not result["invalid_reason"].is_empty(), "An invalid finish has an explicit reason")

	var finish_curve := RaceSim.new(car, _curve_track())
	finish_curve.state.s_um = 9_990_000
	finish_curve.state.v_um_s = 2_100_000
	result = finish_curve.step(InputFrame.new(1, false))
	expect.call(result["deslots"] == 1 and not result["finished"], "A deslot on the finish line cannot complete the run")


static func _car() -> Dictionary:
	return {
		"max_speed_um_s": 3_600_000,
		"acceleration_um_s2": 4_800_000,
		"retention_um_s2": 3_000_000,
		"grip_um_s2": 8_000_000
	}


static func _curve_track() -> Dictionary:
	return {
		"id": "T-curve",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 500_000, "surface_factor": 1000, "turn": 1}
		]
	}
