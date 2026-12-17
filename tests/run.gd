extends SceneTree

const RaceSim = preload("res://src/sim/race_sim.gd")
const GameCatalog = preload("res://src/content/catalog.gd")
const RaceSession = preload("res://src/sim/race_session.gd")
const AIDriver = preload("res://src/sim/ai_driver.gd")
const CupState = preload("res://src/sim/cup_state.gd")
const RaceScoring = preload("res://src/sim/scoring.gd")
const ProfileStore = preload("res://src/platform/profile_store.gd")
const StraightTests = preload("res://tests/unit/test_straight.gd")
const TrackTests = preload("res://tests/unit/test_track.gd")
const DeslotTests = preload("res://tests/unit/test_deslot.gd")
const ReplayTests = preload("res://tests/unit/test_replay.gd")
const TriggerTests = preload("res://tests/unit/test_trigger.gd")
const DriftTests = preload("res://tests/unit/test_drift.gd")
const InputFrame = preload("res://src/sim/input_frame.gd")

var failures: int = 0
var assertions: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if OS.get_cmdline_user_args().has("--self-test-failure"):
		_expect(false, "Controlled runner failure")
		quit(1)
		return

	StraightTests.run(Callable(self, "_expect"))
	TrackTests.run(Callable(self, "_expect"))
	DeslotTests.run(Callable(self, "_expect"))
	DriftTests.run(Callable(self, "_expect"))
	ReplayTests.run(Callable(self, "_expect"))
	_test_invalid_content_is_rejected()
	_test_curve_threshold_is_strict()
	_test_deslot_reposition_and_rearm()
	_test_catalog_and_deterministic_replay()
	_test_session_countdown_and_pause()
	_test_ai_and_cup_scoring()
	_test_profile_atomic_generations_and_records()
	_test_future_profile_is_preserved()
	await TriggerTests.run(Callable(self, "_expect"), root)
	await _test_playable_scene_input_flow()

	if failures == 0:
		print("PASS: %d assertions" % assertions)
		quit(0)
	else:
		push_error("FAIL: %d of %d assertions failed" % [failures, assertions])
		quit(1)


func _test_invalid_content_is_rejected() -> void:
	var track: Dictionary = _straight_track()
	track["length_um"] = 10
	var reason: String = RaceSim.validate_specs(_car(), track)
	_expect(not reason.is_empty(), "Segment sum mismatch is rejected")

	track = _straight_track()
	track["segments"][0]["radius_um"] = 99_999
	reason = RaceSim.validate_specs(_car(), track)
	_expect(not reason.is_empty(), "Invalid curve radius is rejected")


func _test_curve_threshold_is_strict() -> void:
	var track: Dictionary = _curve_track()
	var safe_car: Dictionary = _car()
	safe_car["retention_um_s2"] = 0
	var safe = RaceSim.new(safe_car, track)
	safe.state.v_um_s = 2_000_000
	var safe_result: Dictionary = _step(safe, false)
	_expect(safe_result["deslots"] == 0, "Curve equality is safe")

	var fast = RaceSim.new(safe_car, track)
	fast.state.v_um_s = 2_010_000
	var fast_result: Dictionary = _step(fast, false)
	_expect(fast_result["deslots"] == 1, "Exceeding lateral grip deslots")
	_expect(fast_result["s_um"] == 0, "Deslot stops at the last safe point")


func _test_deslot_reposition_and_rearm() -> void:
	var sim = RaceSim.new(_car(), _curve_track())
	sim.state.v_um_s = 2_010_000
	var result: Dictionary = _step(sim, true)
	_expect(result["reposition_ticks"] == 120, "Deslot starts 120 reposition ticks")
	_expect(result["rearm_required"], "Held trigger requires a fresh press")
	for tick in range(120):
		result = _step(sim, true)
	_expect(result["reposition_ticks"] == 0, "Reposition consumes 120 following ticks")
	_expect(result["v_um_s"] == 0, "Reposition does not move the car")
	result = _step(sim, false)
	_expect(not result["rearm_required"], "Releasing the trigger rearms it")


func _test_catalog_and_deterministic_replay() -> void:
	var cars: Array[Dictionary] = GameCatalog.cars()
	var tracks: Array[Dictionary] = GameCatalog.tracks()
	_expect(cars.size() == 3, "The initial garage has three cars")
	_expect(tracks.size() == 3, "All three tracks are available")
	for car in cars:
		for track in tracks:
			_expect(RaceSim.validate_specs(car, track).is_empty(), "%s validates on %s" % [car["id"], track["id"]])

	var first = RaceSim.new(cars[0], tracks[0])
	var second = RaceSim.new(cars[0], tracks[0])
	for tick in range(10_000):
		var throttle: bool = (tick % 480) < 280
		_step(first, throttle)
		_step(second, throttle)
	_expect(first.snapshot() == second.snapshot(), "A quantized input trace replays identically")


func _test_session_countdown_and_pause() -> void:
	var session = RaceSession.new(GameCatalog.cars()[0], GameCatalog.tracks()[0])
	session.start()
	for tick in range(RaceSession.COUNTDOWN_TICKS):
		session.tick(true)
	_expect(session.phase == RaceSession.Phase.RUNNING, "The session begins after three seconds")
	_expect(session.sim.state.v_um_s == 0, "Countdown input is ignored")
	session.pause("focus_lost")
	_expect(not session.competitive, "Pausing invalidates the competitive record")
	var paused_ticks: int = session.elapsed_ticks
	session.tick(true)
	_expect(session.elapsed_ticks == paused_ticks, "Paused time does not advance")
	session.resume()
	_expect(session.phase == RaceSession.Phase.COUNTDOWN, "Resume begins a fresh countdown")
	var held = RaceSession.new(GameCatalog.cars()[0], GameCatalog.tracks()[0])
	held.start()
	for tick in range(RaceSession.COUNTDOWN_TICKS):
		held.tick(true)
	var held_result: Dictionary = held.tick(true)
	_expect(not held_result["accepted_pressed"], "A held trigger does not launch on green")
	_expect(held.sim.state.v_um_s == 0, "Green requires a fresh press")
	held.tick(false)
	held_result = held.tick(true)
	_expect(held_result["accepted_pressed"], "A fresh press launches after green")


func _test_ai_and_cup_scoring() -> void:
	var ai := AIDriver.new()
	var sim = RaceSim.new(GameCatalog.cars()[0], GameCatalog.tracks()[0])
	for tick in range(12):
		ai.next_input(sim)
	_expect(ai.decision_counter == 0, "AI updates on six-tick intervals")

	var cup := CupState.new()
	var outcomes: Array[Array] = [
		[{"status": "FIN", "score_ticks": 100}, {"status": "FIN", "score_ticks": 200}],
		[{"status": "FIN", "score_ticks": 150}, {"status": "FIN", "score_ticks": 150}],
		[{"status": "FIN", "score_ticks": 200}, {"status": "FIN", "score_ticks": 100}]
	]
	for index in range(outcomes.size()):
		var recorded: Dictionary = cup.record(
			"cup-1-%d" % index,
			outcomes[index][0],
			outcomes[index][1]
		)
		_expect(recorded["ok"], "Cup event is committed")
	_expect(cup.points == [6, 6], "Cup points aggregate to a shared 6-6")
	_expect(cup.title() == "Título compartido", "Cup title is shared after the win tie-break")
	var duplicate: Dictionary = cup.record("cup-1-2", outcomes[2][0], outcomes[2][1])
	_expect(not duplicate["ok"], "A cup event cannot be counted twice")
	_expect(RaceScoring.compare({"status": "FIN", "score_ticks": 20}, {"status": "DNF"}) == 1, "A classified player beats a DNF")
	var double_dnf := CupState.new()
	double_dnf.record("both-dnf", {"status": "DNF"}, {"status": "DNF"})
	_expect(double_dnf.points == [0, 0], "A double DNF awards no cup points")
	var restored := CupState.new()
	restored.restore(cup.to_dict())
	_expect(restored.points == [6, 6] and restored.closed, "Cup state restores from saved local data")


func _test_profile_atomic_generations_and_records() -> void:
	var root: String = "user://slot_tests"
	_remove_test_profile_files(root)
	var store := ProfileStore.new(root)
	var loaded: Dictionary = store.load_profile()
	_expect(loaded["status"] == "new", "A first launch creates a local default profile")
	var run: Dictionary = {
		"status": "FIN",
		"competitive": true,
		"score_ticks": 100,
		"config": {"track_id": "P01"}
	}
	var first_trace: Array[Dictionary] = [{"tick": 1, "pressed": true}]
	var saved: Dictionary = store.record_crono("crono-P01-M01", run, first_trace)
	_expect(saved["ok"] and saved["improved"], "A completed competitive crono is saved")
	var first_generation: int = int(saved["generation"])

	run["score_ticks"] = 100
	var equal: Dictionary = store.record_crono("crono-P01-M01", run, [])
	_expect(equal["equal"], "An equal crono does not replace the previous trace")
	_expect(store.generation == first_generation, "An equal crono does not write another generation")
	var practice: Dictionary = store.record_crono(
		"crono-P01-M01",
		{"status": "FIN", "competitive": false, "score_ticks": 1},
		[]
	)
	_expect(not practice["ok"], "A practice run cannot update a record")

	run["score_ticks"] = 90
	var improved: Dictionary = store.record_crono("crono-P01-M01", run, [{"tick": 2, "pressed": false}])
	_expect(improved["improved"], "A better crono replaces the record")
	var cup_save: Dictionary = store.commit_cup_event("cup-test-event", {"points": [3, 0]})
	_expect(cup_save["ok"], "Cup points and processed event are saved together")
	var duplicate: Dictionary = store.commit_cup_event("cup-test-event", {"points": [6, 0]})
	_expect(duplicate["duplicate"], "Retrying a committed event is idempotent")

	var active_path: String = ProjectSettings.globalize_path(root.path_join("profile_a.json"))
	var corrupt_file := FileAccess.open(active_path, FileAccess.WRITE)
	corrupt_file.store_string("damaged")
	corrupt_file.close()
	var recovered := ProfileStore.new(root)
	var recovered_result: Dictionary = recovered.load_profile()
	_expect(recovered_result["status"] == "recovered", "The previous valid generation is recovered after corruption")
	_expect(recovered.profile["records"]["crono-P01-M01"]["score_ticks"] == 90, "The best record survives relaunch")
	_expect(recovered.profile["records"]["crono-P01-M01"]["trace"].size() == 1, "The winning trace is stored with its record")
	_remove_test_profile_files(root)


func _test_future_profile_is_preserved() -> void:
	var root_path: String = "user://slot_future_version_test"
	_remove_test_profile_files(root_path)
	var absolute_root: String = ProjectSettings.globalize_path(root_path)
	DirAccess.make_dir_recursive_absolute(absolute_root)
	var future_profile: String = JSON.stringify({"schema_version": ProfileStore.SCHEMA_VERSION + 1})
	var profile_path: String = root_path.path_join("profile_a.json")
	var future_file: FileAccess = FileAccess.open(profile_path, FileAccess.WRITE)
	future_file.store_string(future_profile)
	future_file.close()

	var store := ProfileStore.new(root_path)
	var loaded: Dictionary = store.load_profile()
	_expect(loaded["status"] == "future_version", "A profile from a newer schema is detected")
	_expect(not store.writable, "A future profile cannot be overwritten")
	_expect(not store.save({}).get("ok", false), "Saving is refused for a future profile")
	_expect(not store.restart_with_recovery().get("ok", false), "Reset is refused for a future profile")
	var preserved_file: FileAccess = FileAccess.open(profile_path, FileAccess.READ)
	var preserved_content: String = preserved_file.get_as_text()
	preserved_file.close()
	_expect(preserved_content == future_profile, "Future profile contents remain unchanged")
	_remove_test_profile_files(root_path)


func _test_playable_scene_input_flow() -> void:
	var scene_root: Control = load("res://scenes/race/prototype.tscn").instantiate()
	var test_root: String = "user://slot_ui_smoke_test"
	_remove_test_profile_files(test_root)
	scene_root.set("profile_store", ProfileStore.new(test_root))
	root.add_child(scene_root)
	await process_frame
	var status_label: Label = scene_root.get("status_label")
	_expect(
		status_label.text.contains("levanta el gatillo"),
		"The first-screen advice explains trigger timing"
	)
	var original_size: Vector2 = scene_root.size
	for viewport_size: Vector2 in [Vector2(2400, 1080), Vector2(960, 720)]:
		scene_root.size = viewport_size
		scene_root.call("_layout_controls")
		var controls_bottom: float = 0.0
		for control: Control in [
			scene_root.get("start_button"),
			scene_root.get("accessibility_toggle"),
			scene_root.get("handedness_picker"),
			scene_root.get("text_scale_slider")
		]:
			controls_bottom = maxf(controls_bottom, control.position.y + control.size.y)
		var oval_bounds: Rect2 = scene_root.call("_track_preview_bounds")
		_expect(
			oval_bounds.position.y >= controls_bottom,
			"P01 menu preview stays below controls at %s" % viewport_size
		)
		for track in GameCatalog.tracks():
			scene_root.call("_select_track", track.id)
			var view: Transform2D = scene_root.call("_track_transform")
			var preview: Rect2 = view * track.bounds
			_expect(preview.grow(24).position.y >= controls_bottom, "%s preview clears controls" % track.id)
			await process_frame
		scene_root.call("_select_track", "P01")
	scene_root.size = original_size
	scene_root.call("_layout_controls")
	scene_root.call("_start_event")
	_expect(scene_root.get("phase") == "racing", "The playable scene starts a race")
	for control: Control in [
		scene_root.get("accessibility_toggle"),
		scene_root.get("handedness_picker"),
		scene_root.get("text_scale_label"),
		scene_root.get("text_scale_slider")
	]:
		_expect(not control.visible, "Menu accessibility controls stay hidden during a race")
	var trigger: RaceTrigger = scene_root.get("trigger")
	var trigger_caption: Label = trigger.get_node("Caption")
	_expect(
		trigger_caption.text.contains("ACELERAR"),
		"The visible throttle control explains how to accelerate"
	)
	_expect(
		trigger_caption.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"The throttle caption does not intercept touch input"
	)
	trigger.set_text_scale_percent(150)
	_expect(
		trigger_caption.get_theme_font_size("font_size") == 36,
		"The throttle caption follows the 150 percent text setting"
	)
	trigger.set_text_scale_percent(100)
	trigger.capture_touch(3)
	_expect(
		trigger_caption.text.contains("POTENCIA"),
		"The throttle prompt reflects the pressed state"
	)
	for tick in range(RaceSession.COUNTDOWN_TICKS):
		scene_root.call("_physics_process", 1.0 / 120.0)
	scene_root.call("_physics_process", 1.0 / 120.0)
	var session: RaceSession = scene_root.get("player_session")
	_expect(session.sim.state.v_um_s == 0, "A thumb held through green does not launch")
	session.sim.state.s_um = 1_600_000
	_expect(
		str(scene_root.call("_status_text")).contains("CURVA PRÓXIMA"),
		"The race warns before entering a curve"
	)
	session.sim.state.rearm_required = true
	_expect(
		str(scene_root.call("_status_text")).contains("vuelve a pulsar"),
		"The deslot recovery message explains how to rearm"
	)
	session.sim.state.rearm_required = false
	session.sim.state.s_um = 0
	scene_root.set("player_render_from_um", 0.0)
	scene_root.set("player_render_to_um", 1_000_000.0)
	var state_before_render: Dictionary = session.sim.snapshot()
	scene_root.call("_process", 1.0 / 60.0)
	_expect(
		session.sim.snapshot() == state_before_render
			and float(scene_root.get("player_render_distance_um")) >= 0.0
			and float(scene_root.get("player_render_distance_um")) <= 1_000_000.0,
		"Visual interpolation does not mutate simulation state"
	)
	trigger.release_touch(3)
	_expect(
		trigger_caption.text.contains("ACELERAR"),
		"The throttle prompt explains release after touch-up"
	)
	scene_root.call("_physics_process", 1.0 / 120.0)
	trigger.capture_touch(3)
	scene_root.call("_physics_process", 1.0 / 120.0)
	_expect(session.sim.state.v_um_s == 40_000, "A fresh touch press accelerates the car")
	scene_root.call("_pause_or_resume")
	_expect(scene_root.get("phase") == "paused", "The pause control pauses the race")
	_expect(not session.competitive, "A paused run cannot earn a record")
	scene_root.call("_reset_to_menu")
	scene_root.set("mode", "Contra máquina")
	scene_root.call("_start_event")
	var player_session: RaceSession = scene_root.get("player_session")
	var rival_session: RaceSession = scene_root.get("rival_session")
	rival_session.phase = RaceSession.Phase.FINISHED
	rival_session.result_status = "FIN"
	rival_session.score_ticks = 1
	scene_root.call("_physics_process", 1.0 / 120.0)
	_expect(scene_root.get("phase") == "racing", "The player can finish after the rival")
	player_session.phase = RaceSession.Phase.FINISHED
	player_session.result_status = "FIN"
	player_session.score_ticks = 2
	scene_root.call("_complete_heat")
	var repeat_button: Button = scene_root.get("repeat_button")
	_expect(repeat_button.visible and repeat_button.text == "SEGUNDA MANGA", "A duel exposes the required second heat")
	for control: Control in [
		scene_root.get("accessibility_toggle"),
		scene_root.get("handedness_picker"),
		scene_root.get("text_scale_label"),
		scene_root.get("text_scale_slider")
	]:
		_expect(not control.visible, "Menu accessibility controls stay hidden on results")
	scene_root.call("_result_action")
	_expect(scene_root.get("phase") == "racing", "The second heat starts from its result action")
	scene_root.call("_pause_for_focus_loss")
	player_session = scene_root.get("player_session")
	_expect(scene_root.get("phase") == "paused", "Focus loss pauses during the countdown")
	_expect(player_session.phase == RaceSession.Phase.PAUSED, "Countdown focus loss invalidates the run")
	scene_root.queue_free()
	await process_frame
	_remove_test_profile_files(test_root)


func _remove_test_profile_files(root: String) -> void:
	var absolute_root: String = ProjectSettings.globalize_path(root)
	for file_name in ["profile_a.json", "profile_b.json", "profile_a.json.tmp", "profile_b.json.tmp"]:
		var path: String = absolute_root.path_join(file_name)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if DirAccess.dir_exists_absolute(absolute_root):
		DirAccess.remove_absolute(absolute_root)


func _step(sim: RaceSim, pressed: bool) -> Dictionary:
	return sim.step(InputFrame.new(sim.state.tick + 1, pressed))


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		push_error(message)


func _car() -> Dictionary:
	return {
		"id": "M01",
		"max_speed_um_s": 3_600_000,
		"acceleration_um_s2": 4_800_000,
		"retention_um_s2": 3_000_000,
		"grip_um_s2": 8_000_000
	}


func _straight_track() -> Dictionary:
	return {
		"id": "T-test",
		"track_rev": 1,
		"length_um": 10_000_000,
		"closed": false,
		"target_laps": 1,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 0, "surface_factor": 1000, "turn": 0}
		]
	}


func _curve_track() -> Dictionary:
	return {
		"length_um": 10_000_000,
		"closed": false,
		"checkpoint_count": 0,
		"segments": [
			{"start_um": 0, "length_um": 10_000_000, "radius_um": 500_000, "surface_factor": 1000, "turn": 1}
		]
	}
