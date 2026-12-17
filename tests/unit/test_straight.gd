extends RefCounted

const InputFrame = preload("res://src/sim/input_frame.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")


static func run(expect: Callable) -> void:
	var sim = RaceSim.new(_car(), _straight_track())
	var pressed: Dictionary = sim.step(InputFrame.new(1, true))
	expect.call(pressed["v_um_s"] == 40_000, "M01 pressed speed")
	expect.call(pressed["s_um"] == 333, "M01 pressed distance")

	var released: Dictionary = sim.step(InputFrame.new(2, false))
	expect.call(released["v_um_s"] == 15_000, "M01 released speed")
	expect.call(released["s_um"] - pressed["s_um"] == 125, "M01 released distance")

	var stopped = RaceSim.new(_car(), _straight_track())
	for tick in range(1, 501):
		stopped.step(InputFrame.new(tick, false))
	expect.call(stopped.state.v_um_s == 0, "Released car remains stopped")
	expect.call(stopped.state.s_um == 0, "Released car does not move backwards")

	var out_of_order = RaceSim.new(_car(), _straight_track())
	var invalid_tick: Dictionary = out_of_order.step(InputFrame.new(2, true))
	expect.call(
		invalid_tick["invalid_reason"] == "Tick de entrada fuera de secuencia",
		"Out-of-order input is rejected with a diagnostic"
	)
	expect.call(out_of_order.state.tick == 0, "Rejected input does not advance simulation state")


static func _car() -> Dictionary:
	return {
		"max_speed_um_s": 3_600_000,
		"acceleration_um_s2": 4_800_000,
		"retention_um_s2": 3_000_000,
		"grip_um_s2": 8_000_000
	}


static func _straight_track() -> Dictionary:
	return {
		"length_um": 10_000_000,
		"closed": false,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
