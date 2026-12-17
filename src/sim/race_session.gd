class_name RaceSession
extends RefCounted

enum Phase { PREPARED, COUNTDOWN, RUNNING, PAUSED, FINISHED, ABANDONED }

const COUNTDOWN_TICKS: int = 360
const MAX_RACE_TICKS: int = 21_600

var sim: RaceSim
var phase: Phase = Phase.PREPARED
var countdown_ticks: int = 0
var elapsed_ticks: int = 0
var competitive: bool = true
var result_status: String = ""
var score_ticks: int = 0
var pause_reason: String = ""
var must_release_throttle: bool = false
var accepted_pressed: bool = false


func _init(car_spec: Dictionary, track_spec: Dictionary) -> void:
	sim = RaceSim.new(car_spec, track_spec)
	var invalid_reason: String = RaceSim.validate_specs(car_spec, track_spec)
	if not invalid_reason.is_empty():
		phase = Phase.ABANDONED
		result_status = invalid_reason


func start() -> void:
	if phase != Phase.PREPARED:
		return
	phase = Phase.COUNTDOWN
	countdown_ticks = COUNTDOWN_TICKS


func tick(pressed: bool) -> Dictionary:
	if phase == Phase.COUNTDOWN:
		must_release_throttle = pressed
		accepted_pressed = false
		countdown_ticks -= 1
		if countdown_ticks <= 0:
			phase = Phase.RUNNING
		return snapshot()
	if phase != Phase.RUNNING:
		accepted_pressed = false
		return snapshot()

	elapsed_ticks += 1
	if must_release_throttle:
		if not pressed:
			must_release_throttle = false
		accepted_pressed = false
	else:
		accepted_pressed = pressed
	var frame: Dictionary = sim.step(InputFrame.new(sim.state.tick + 1, accepted_pressed))
	if bool(frame["finished"]):
		phase = Phase.FINISHED
		result_status = "FIN"
		score_ticks = _score_from_state()
	elif elapsed_ticks >= MAX_RACE_TICKS:
		phase = Phase.FINISHED
		result_status = "DNF"
		competitive = false
	return snapshot()


func pause(reason: String) -> void:
	if phase not in [Phase.RUNNING, Phase.COUNTDOWN]:
		return
	phase = Phase.PAUSED
	competitive = false
	accepted_pressed = false
	pause_reason = reason


func resume() -> void:
	if phase != Phase.PAUSED:
		return
	phase = Phase.COUNTDOWN
	countdown_ticks = COUNTDOWN_TICKS
	must_release_throttle = false


func abandon() -> void:
	if phase == Phase.FINISHED or phase == Phase.ABANDONED:
		return
	phase = Phase.ABANDONED
	result_status = "DNF"
	competitive = false


func snapshot() -> Dictionary:
	return {
		"phase": phase,
		"countdown_ticks": countdown_ticks,
		"elapsed_ticks": elapsed_ticks,
		"competitive": competitive,
		"status": result_status,
		"score_ticks": score_ticks,
		"accepted_pressed": accepted_pressed,
		"race": sim.snapshot()
	}


func _score_from_state() -> int:
	if str(sim.track["id"]) == "P03":
		var reference_ticks: int = int(sim.track.get("reference_ticks", 1200))
		var total_deviation: int = 0
		for lap_ticks in sim.state.lap_ticks:
			total_deviation += absi(int(lap_ticks) - reference_ticks)
		return total_deviation
	return elapsed_ticks
