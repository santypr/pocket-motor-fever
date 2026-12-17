class_name CupState
extends RefCounted

const EVENT_ORDER: Array[String] = ["P01", "P02", "P03"]

var next_index: int = 0
var points: Array[int] = [0, 0]
var wins: Array[int] = [0, 0]
var processed_events: Dictionary = {}
var closed: bool = false


func restore(data: Dictionary) -> void:
	next_index = clampi(int(data.get("next_index", 0)), 0, EVENT_ORDER.size())
	var saved_points: Array = data.get("points", [0, 0])
	var saved_wins: Array = data.get("wins", [0, 0])
	points.clear()
	wins.clear()
	for index in range(2):
		points.append(int(saved_points[index]) if saved_points.size() > index else 0)
		wins.append(int(saved_wins[index]) if saved_wins.size() > index else 0)
	processed_events = data.get("processed_events", {}).duplicate(true)
	closed = bool(data.get("closed", next_index >= EVENT_ORDER.size()))


func to_dict() -> Dictionary:
	return {
		"next_index": next_index,
		"points": points.duplicate(),
		"wins": wins.duplicate(),
		"processed_events": processed_events.duplicate(true),
		"closed": closed
	}


func record(event_instance_id: String, player_result: Dictionary, ai_result: Dictionary) -> Dictionary:
	if closed:
		return {"ok": false, "reason": "La copa está cerrada"}
	if next_index >= EVENT_ORDER.size():
		return {"ok": false, "reason": "La copa ya está completa"}
	if event_instance_id.is_empty() or processed_events.has(event_instance_id):
		return {"ok": false, "reason": "La prueba ya se procesó"}
	if str(player_result.get("status", "")) == "PENDING" or str(ai_result.get("status", "")) == "PENDING":
		return {"ok": false, "reason": "Solo se consolidan pruebas completas"}

	var outcome: int = RaceScoring.compare(player_result, ai_result)
	var player_finished: bool = str(player_result.get("status", "")) == "FIN"
	var rival_finished: bool = str(ai_result.get("status", "")) == "FIN"
	if player_finished or rival_finished:
		points[0] += RaceScoring.points_for(outcome)
		points[1] += RaceScoring.points_for(-outcome)
		if outcome > 0:
			wins[0] += 1
		elif outcome < 0:
			wins[1] += 1
	processed_events[event_instance_id] = true
	next_index += 1
	if next_index == EVENT_ORDER.size():
		closed = true
	return {"ok": true, "outcome": outcome, "next_index": next_index}


func title() -> String:
	if not closed:
		return ""
	if points[0] > points[1]:
		return "Victoria del jugador"
	if points[1] > points[0]:
		return "Victoria de la máquina"
	if wins[0] > wins[1]:
		return "Victoria del jugador por mangas"
	if wins[1] > wins[0]:
		return "Victoria de la máquina por mangas"
	return "Título compartido"
