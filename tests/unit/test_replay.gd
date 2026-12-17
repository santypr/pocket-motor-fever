extends RefCounted

const GameCatalog = preload("res://src/content/catalog.gd")
const InputFrame = preload("res://src/sim/input_frame.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")
const TraceRunner = preload("res://tests/fixtures/trace_runner.gd")


static func run(expect: Callable) -> void:
	var fixture: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://tests/fixtures/p01_inputs.json")
	)
	var car: Dictionary = GameCatalog.car_by_id(str(fixture["car_id"]))
	var track: Dictionary = GameCatalog.track_by_id(str(fixture["track_id"]))
	var traces: Array = fixture["traces"]
	var touch_inputs: Array[bool] = _expand_runs(traces[0]["runs"])
	var keyboard_inputs: Array[bool] = _expand_runs(traces[1]["runs"])
	var approach_tick: int = int(fixture["approach_tick"])
	var touch_run: Dictionary = TraceRunner.run(car, track, touch_inputs, 120)
	var keyboard_run: Dictionary = TraceRunner.run(car, track, keyboard_inputs, 120)

	expect.call(touch_run["ok"] and keyboard_run["ok"], "Equivalent input traces execute")
	expect.call(
		TraceRunner.first_divergence(
			touch_run["tick_hashes"].slice(0, approach_tick),
			keyboard_run["tick_hashes"].slice(0, approach_tick)
		) == -1,
		"Touch and keyboard traces match through the curve approach"
	)
	var first_divergent_tick: int = TraceRunner.first_divergence(
		touch_run["tick_hashes"],
		keyboard_run["tick_hashes"]
	)
	expect.call(
		first_divergent_tick > approach_tick
			and first_divergent_tick <= touch_run["tick_hashes"].size(),
		"The replay identifies the first divergent state after the approach"
	)

	var baseline: Array = touch_run["tick_hashes"]
	for fps in [30, 60, 120]:
		var replay: Dictionary = TraceRunner.run(car, track, touch_inputs, fps)
		expect.call(replay["ok"], "Replay accepts %d FPS" % fps)
		expect.call(replay["tick_hashes"] == baseline, "Every tick hash matches at %d FPS" % fps)

	var direct_sim := RaceSim.new(car, track)
	var direct_hashes: Array[String] = []
	for tick in range(touch_inputs.size()):
		var frame := InputFrame.new(tick + 1, touch_inputs[tick])
		direct_hashes.append(TraceRunner.hash_snapshot(direct_sim.step(frame)))
	expect.call(direct_hashes == baseline, "Replay output matches a direct per-tick simulation")

	var drift_seen: bool = false
	direct_sim = RaceSim.new(car, track)
	for tick in range(touch_inputs.size()):
		var state: Dictionary = direct_sim.step(InputFrame.new(tick + 1, touch_inputs[tick]))
		if abs(int(state["drift_mdeg"])) > 0:
			drift_seen = true
		if direct_sim.state.finished:
			break
	expect.call(drift_seen, "The replay trace exercises non-zero drift")


static func _expand_runs(runs: Array) -> Array[bool]:
	var inputs: Array[bool] = []
	for run in runs:
		for tick in range(int(run["ticks"])):
			inputs.append(bool(run["pressed"]))
	return inputs
