extends RefCounted

const InputFrame = preload("res://src/sim/input_frame.gd")
const RaceSim = preload("res://src/sim/race_sim.gd")

const TICKS_PER_SECOND: int = 120


static func run(
	car: Dictionary,
	track: Dictionary,
	inputs: Array[bool],
	render_fps: int
) -> Dictionary:
	if render_fps not in [30, 60, 120]:
		return {"ok": false, "error": "La tasa debe ser 30, 60 o 120 FPS"}
	var validation_error: String = RaceSim.validate_specs(car, track)
	if not validation_error.is_empty():
		return {"ok": false, "error": validation_error}

	var simulation := RaceSim.new(car, track)
	var hashes: Array[String] = []
	var ticks_per_frame: int = TICKS_PER_SECOND / render_fps
	for frame_start in range(0, inputs.size(), ticks_per_frame):
		for offset in range(ticks_per_frame):
			var tick_index: int = frame_start + offset
			if tick_index >= inputs.size() or simulation.state.finished:
				break
			var frame := InputFrame.new(tick_index + 1, inputs[tick_index])
			hashes.append(hash_snapshot(simulation.step(frame)))
		if simulation.state.finished:
			break
	return {
		"ok": true,
		"render_fps": render_fps,
		"tick_hashes": hashes,
		"final_state": simulation.snapshot()
	}


static func first_divergence(left: Array, right: Array) -> int:
	var shared_length: int = mini(left.size(), right.size())
	for index in range(shared_length):
		if left[index] != right[index]:
			return index + 1
	if left.size() != right.size():
		return shared_length + 1
	return -1


static func hash_snapshot(snapshot: Dictionary) -> String:
	var canonical_json: String = JSON.stringify(_canonical_value(snapshot), "", false, true)
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		push_error("No se pudo iniciar SHA-256 para la traza")
		return ""
	if context.update(canonical_json.to_utf8_buffer()) != OK:
		push_error("No se pudo añadir el estado al hash de la traza")
		return ""
	return context.finish().hex_encode()


static func _canonical_value(value: Variant) -> Variant:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		var canonical_dictionary: Dictionary = {}
		for key in keys:
			canonical_dictionary[key] = _canonical_value(value[key])
		return canonical_dictionary
	if value is Array:
		var canonical_array: Array = []
		for item in value:
			canonical_array.append(_canonical_value(item))
		return canonical_array
	return value
