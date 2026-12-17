class_name RaceScoring
extends RefCounted


static func compare(first: Dictionary, second: Dictionary) -> int:
	var first_finished: bool = str(first.get("status", "")) == "FIN"
	var second_finished: bool = str(second.get("status", "")) == "FIN"
	if first_finished != second_finished:
		return 1 if first_finished else -1
	if not first_finished:
		return 0
	var first_score: int = int(first.get("score_ticks", 0))
	var second_score: int = int(second.get("score_ticks", 0))
	if first_score < second_score:
		return 1
	if first_score > second_score:
		return -1
	return 0


static func points_for(result: int) -> int:
	match result:
		1:
			return 3
		0:
			return 2
		-1:
			return 1
		_:
			return 0
