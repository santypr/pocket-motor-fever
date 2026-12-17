extends RefCounted

const GameCatalog = preload("res://src/content/catalog.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")


static func run(expect: Callable) -> void:
	var car: Dictionary = GameCatalog.cars()[0]
	var tracks: Array[Dictionary] = GameCatalog.tracks()
	for track in tracks:
		expect.call(RaceSim.validate_specs(car, track).is_empty(), "%s validates" % track["id"])
	var oval: Dictionary = tracks[0]
	var inner := TrackSpec.for_lane(oval, 0)
	var outer := TrackSpec.for_lane(oval, 1)
	expect.call(
		inner.segments[8].radius_um == 650_000 and outer.segments[8].radius_um == 750_000
			and absf(outer.length_um - inner.length_um - TAU * 100_000) < 8,
		"The two semicircles account for a full lap of lane separation"
	)
	expect.call(
		TrackSpec.point(oval.layout[11], 1.0).is_equal_approx(Vector2(2.8, 1.4)),
		"Four standard bends make a tangent 180 degree return"
	)
	var build := TrackSpec.new()
	build.closed = true
	build.pieces = PackedStringArray(["start", "straight"])
	expect.call(build.to_dictionary().has("error"), "Matching headings alone cannot close a track")
	build.closed = false
	build.pieces = PackedStringArray(["start", "start", "finish"])
	expect.call(build.to_dictionary().has("error"), "A duplicate grid is rejected")
	build.pieces = PackedStringArray(["start", "R30:wide", "finish"])
	expect.call(build.to_dictionary().has("error"), "A non-catalogue turn is rejected")
	build.pieces = PackedStringArray(["start"])
	for index in range(8):
		build.pieces.append("R45:standard")
	build.pieces.append("finish")
	expect.call(build.to_dictionary().has("error"), "A loop cannot run back through a previous joint")
	build.pieces = PackedStringArray(["start"])
	for index in range(8):
		build.pieces.append("L22:standard")
	build.pieces.append("finish")
	var mini := build.to_dictionary()
	expect.call(
		mini.layout[-1].origin.is_equal_approx(Vector2(0.35, -1.4)),
		"Eight mini bends make a left semicircle"
	)
	build.pieces = PackedStringArray(["start", "slow", "finish"])
	var slow := RaceSim.new(car, build.to_dictionary())
	slow.state.s_um = 350_000
	slow.state.v_um_s = car.max_speed_um_s
	slow.step(InputFrame.new(1, true))
	expect.call(slow.state.v_um_s == 2_340_000, "A slow straight limits full throttle")
	slow.state.s_um = 700_000
	slow.step(InputFrame.new(2, true))
	expect.call(slow.state.v_um_s > 2_340_000, "Acceleration resumes after the slow straight")
	for course in tracks:
		for lane in range(2 if course.closed else 1):
			var sim := RaceSim.new(car, TrackSpec.for_lane(course, lane))
			var driver := AIDriver.new()
			for tick in range(RaceSession.MAX_RACE_TICKS):
				sim.step(InputFrame.new(tick + 1, driver.next_input(sim)))
				if sim.state.finished:
					break
			expect.call(sim.state.finished, "%s lane %d can be completed by the AI" % [course.id, lane])
			if not course.closed:
				expect.call(sim.state.checkpoint_ticks.size() == 2, "Rally crosses both timed gates")
	var invalid_car: Dictionary = car.duplicate(true)
	invalid_car["max_speed_um_s"] = 5_000_001
	expect.call(
		not RaceSim.validate_specs(invalid_car, _open_track()).is_empty(),
		"A car above the speed limit is rejected"
	)
	invalid_car = car.duplicate(true)
	invalid_car["grip_um_s2"] = 20_000_001
	expect.call(
		not RaceSim.validate_specs(invalid_car, _open_track()).is_empty(),
		"Car grip above 20 m/s² is rejected"
	)
	invalid_car = car.duplicate(true)
	invalid_car["acceleration_um_s2"] = 0
	expect.call(
		not RaceSim.validate_specs(invalid_car, _open_track()).is_empty(),
		"Non-positive car performance is rejected"
	)

	var track: Dictionary = _open_track()
	track["id"] = ""
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "Missing track id is rejected")

	track = _open_track()
	track["segments"][0]["start_um"] = 1
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A segment discontinuity is rejected")

	track = _open_track()
	track["length_um"] += 1
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "An incorrect segment sum is rejected")

	track = _open_track()
	track["segments"][0]["surface_factor"] = 900
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "Unsupported surface factors are rejected")

	track = _open_track()
	track["segments"][0]["radius_um"] = 99_999
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A sub-minimum curve radius is rejected")

	track = _open_track()
	track["segments"][0].erase("turn")
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A missing curve direction is rejected")

	track = _open_track()
	track["segments"][0]["turn"] = 2
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "An invalid direction is rejected")

	track = _open_track()
	track["segments"][0]["radius_um"] = 500_000
	track["segments"][0]["turn"] = 0
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A straight direction disagrees with a curve radius")

	track = _open_track()
	track["closed"] = true
	track["target_laps"] = 0
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A closed track requires a positive lap target")

	track = _open_track()
	track["checkpoint_count"] = 1
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "A checkpoint count must match segment markers")

	track = _open_track()
	track["segments"] = [
		{"start_um": 0, "length_um": 5_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0, "checkpoint_order": 1},
		{"start_um": 5_000_000, "length_um": 5_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0, "checkpoint_order": 0}
	]
	track["checkpoint_count"] = 2
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "Out-of-order checkpoints are rejected")

	track = tracks[0].duplicate(true)
	track["guides"][1]["segments"][1]["start_um"] = 1
	expect.call(not RaceSim.validate_specs(car, track).is_empty(), "Invalid lane geometry is rejected")


static func _open_track() -> Dictionary:
	return {
		"id": "T01",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}
