class_name ProfileStore
extends RefCounted

const SCHEMA_VERSION: int = 1
const SLOT_NAMES: Array[String] = ["profile_a.json", "profile_b.json"]
const MAX_SLOT_BYTES: int = 16 * 1024 * 1024

var root_path: String
var active_slot: int = -1
var generation: int = 0
var writable: bool = true
var future_version_present: bool = false
var profile: Dictionary = {}


func _init(storage_path: String = "user://slot") -> void:
	root_path = storage_path.trim_suffix("/")
	profile = _empty_profile()


func load_profile() -> Dictionary:
	var valid_slots: Array[Dictionary] = []
	var saw_future_version: bool = false
	var existing_slots: int = 0
	for slot_index in range(SLOT_NAMES.size()):
		var path: String = _slot_path(slot_index)
		if not FileAccess.file_exists(path):
			continue
		existing_slots += 1
		var slot: Dictionary = _read_slot(path)
		if bool(slot.get("future_version", false)):
			saw_future_version = true
		if bool(slot.get("valid", false)):
			slot["slot_index"] = slot_index
			valid_slots.append(slot)

	if valid_slots.is_empty():
		future_version_present = saw_future_version
		writable = not saw_future_version and existing_slots == 0
		profile = _empty_profile()
		return {
			"status": "future_version" if saw_future_version else ("corrupt" if existing_slots > 0 else "new"),
			"profile": profile.duplicate(true),
			"writable": writable
		}

	valid_slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["generation"]) > int(b["generation"])
	)
	var newest: Dictionary = valid_slots[0]
	active_slot = int(newest["slot_index"])
	generation = int(newest["generation"])
	profile = newest["profile"]
	future_version_present = saw_future_version
	writable = not saw_future_version
	return {
		"status": "future_version" if saw_future_version else ("recovered" if valid_slots.size() < SLOT_NAMES.size() else "ok"),
		"profile": profile.duplicate(true),
		"generation": generation,
		"writable": writable
	}


func save(next_profile: Dictionary) -> Dictionary:
	if not writable:
		return {"ok": false, "error": "La versión del perfil es posterior; no se sobrescribió"}
	var target_slot: int = 0 if active_slot != 0 else 1
	var next_generation: int = generation + 1
	var next_data: Dictionary = next_profile.duplicate(true)
	next_data["schema_version"] = SCHEMA_VERSION
	next_data["generation"] = next_generation
	var payload: String = JSON.stringify(next_data, "", false, true)
	var payload_bytes: PackedByteArray = payload.to_utf8_buffer()
	var hash: String = _sha256(payload_bytes)
	var envelope: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"generation": next_generation,
		"payload": payload,
		"sha256": hash
	}

	var absolute_root: String = ProjectSettings.globalize_path(root_path)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(absolute_root)
	if dir_error != OK:
		return {"ok": false, "error": "No se pudo preparar el directorio del perfil: %s" % error_string(dir_error)}

	var target: String = _slot_path(target_slot)
	var temporary: String = target + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "No se pudo abrir la preparación del perfil: %s" % error_string(FileAccess.get_open_error())}
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return {"ok": false, "error": "No se pudo escribir el perfil: %s" % error_string(write_error)}

	var verification: Dictionary = _read_slot(temporary)
	if not bool(verification.get("valid", false)) or int(verification.get("generation", -1)) != next_generation:
		return {"ok": false, "error": "La generación preparada no superó la verificación"}

	var absolute_target: String = ProjectSettings.globalize_path(target)
	var absolute_temporary: String = ProjectSettings.globalize_path(temporary)
	if FileAccess.file_exists(target):
		var remove_error: Error = DirAccess.remove_absolute(absolute_target)
		if remove_error != OK:
			return {"ok": false, "error": "No se pudo reemplazar la ranura inactiva: %s" % error_string(remove_error)}
	var rename_error: Error = DirAccess.rename_absolute(absolute_temporary, absolute_target)
	if rename_error != OK:
		return {"ok": false, "error": "No se pudo confirmar la ranura nueva: %s" % error_string(rename_error)}

	active_slot = target_slot
	generation = next_generation
	profile = next_data
	return {"ok": true, "generation": generation}


func commit_cup_event(event_instance_id: String, cup_state: Dictionary) -> Dictionary:
	if event_instance_id.is_empty():
		return {"ok": false, "error": "El identificador de prueba está vacío"}
	var next_profile: Dictionary = profile.duplicate(true)
	var processed: Dictionary = next_profile.get("processed_events", {})
	if processed.has(event_instance_id):
		return {"ok": true, "duplicate": true, "generation": generation}
	processed[event_instance_id] = true
	next_profile["processed_events"] = processed
	next_profile["cup"] = cup_state.duplicate(true)
	return save(next_profile)


func record_crono(
	record_key: String,
	result: Dictionary,
	trace: Array[Dictionary]
) -> Dictionary:
	if record_key.is_empty() or str(result.get("status", "")) != "FIN" or not bool(result.get("competitive", false)):
		return {"ok": false, "error": "Solo se guardan cronos competitivos completos"}
	var records: Dictionary = profile.get("records", {})
	var previous: Dictionary = records.get(record_key, {})
	var new_score: int = int(result.get("score_ticks", 0))
	if new_score < 0:
		return {"ok": false, "error": "La puntuación no puede ser negativa"}
	if not previous.is_empty():
		var old_score: int = int(previous.get("score_ticks", 0))
		if new_score == old_score:
			return {"ok": true, "equal": true, "generation": generation}
		if new_score > old_score:
			return {"ok": true, "improved": false, "generation": generation}
	records[record_key] = {
		"score_ticks": new_score,
		"trace": trace.duplicate(true),
		"config": result.get("config", {}).duplicate(true)
	}
	var next_profile: Dictionary = profile.duplicate(true)
	next_profile["records"] = records
	var saved: Dictionary = save(next_profile)
	saved["improved"] = bool(saved.get("ok", false))
	return saved


func restart_with_recovery() -> Dictionary:
	if future_version_present:
		return {"ok": false, "error": "No se puede reiniciar mientras haya datos de una versión posterior"}
	var absolute_root: String = ProjectSettings.globalize_path(root_path)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(absolute_root)
	if dir_error != OK:
		return {"ok": false, "error": "No se pudo preparar el respaldo: %s" % error_string(dir_error)}
	for slot_name in SLOT_NAMES:
		var source: String = _slot_path(SLOT_NAMES.find(slot_name))
		if not FileAccess.file_exists(source):
			continue
		var file: FileAccess = FileAccess.open(source, FileAccess.READ)
		if file == null:
			return {"ok": false, "error": "No se pudo leer la copia de recuperación"}
		if file.get_length() > MAX_SLOT_BYTES:
			file.close()
			return {"ok": false, "error": "La copia supera el límite de recuperación de 16 MiB"}
		var bytes: PackedByteArray = file.get_buffer(file.get_length())
		file.close()
		var backup_path: String = source + ".recovery"
		var backup: FileAccess = FileAccess.open(backup_path, FileAccess.WRITE)
		if backup == null:
			return {"ok": false, "error": "No se pudo crear la copia de recuperación"}
		backup.store_buffer(bytes)
		backup.flush()
		var backup_error: Error = backup.get_error()
		backup.close()
		if backup_error != OK:
			return {"ok": false, "error": "No se pudo escribir la copia de recuperación"}
	var previous_writable: bool = writable
	writable = true
	active_slot = -1
	generation = 0
	var result: Dictionary = save(_empty_profile())
	if not result.get("ok", false):
		writable = previous_writable
	return result


func _read_slot(path: String) -> Dictionary:
	var source: FileAccess = FileAccess.open(path, FileAccess.READ)
	if source == null:
		return {"valid": false, "error": "unreadable"}
	if source.get_length() > MAX_SLOT_BYTES:
		source.close()
		return {"valid": false, "error": "oversized"}
	var raw: String = source.get_as_text()
	source.close()
	if raw.is_empty():
		return {"valid": false, "error": "empty"}
	var parser := JSON.new()
	if parser.parse(raw) != OK or not parser.data is Dictionary:
		return {"valid": false, "error": "invalid_json"}
	var envelope: Dictionary = parser.data
	var envelope_version: int = int(envelope.get("schema_version", -1))
	if envelope_version > SCHEMA_VERSION:
		return {"valid": false, "future_version": true}
	if envelope_version != SCHEMA_VERSION:
		return {"valid": false, "error": "unsupported_schema"}
	var payload: Variant = envelope.get("payload")
	if not payload is String:
		return {"valid": false, "error": "invalid_payload"}
	var payload_bytes: PackedByteArray = str(payload).to_utf8_buffer()
	if _sha256(payload_bytes) != str(envelope.get("sha256", "")):
		return {"valid": false, "error": "checksum"}
	var payload_parser := JSON.new()
	if payload_parser.parse(str(payload)) != OK or not payload_parser.data is Dictionary:
		return {"valid": false, "error": "invalid_profile"}
	var decoded: Dictionary = payload_parser.data
	if int(decoded.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"valid": false, "error": "invalid_profile_schema"}
	if int(decoded.get("generation", -1)) <= 0 or int(decoded.get("generation", -1)) != int(envelope.get("generation", -2)):
		return {"valid": false, "error": "generation_mismatch"}
	var preferences: Variant = decoded.get("preferences", {})
	var records: Variant = decoded.get("records", {})
	var cup: Variant = decoded.get("cup", {})
	var processed_events: Variant = decoded.get("processed_events", {})
	if not preferences is Dictionary:
		return {"valid": false, "error": "invalid_preferences"}
	if not records is Dictionary or not cup is Dictionary or not processed_events is Dictionary:
		return {"valid": false, "error": "invalid_records"}
	if not ["right", "left"].has(str(preferences.get("handedness", ""))):
		return {"valid": false, "error": "invalid_handedness"}
	var text_scale: int = int(preferences.get("text_scale_percent", -1))
	if text_scale < 100 or text_scale > 150 or text_scale % 10 != 0:
		return {"valid": false, "error": "invalid_text_scale"}
	for record_key in records:
		var record: Variant = records[record_key]
		if not record is Dictionary or int(record.get("score_ticks", -1)) < 0:
			return {"valid": false, "error": "invalid_record"}
		if not record.get("trace", []) is Array or not record.get("config", {}) is Dictionary:
			return {"valid": false, "error": "invalid_record_payload"}
	return {
		"valid": true,
		"generation": int(envelope["generation"]),
		"profile": decoded
	}


func _sha256(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		return ""
	if context.update(bytes) != OK:
		return ""
	return context.finish().hex_encode()


func _slot_path(slot_index: int) -> String:
	return "%s/%s" % [root_path, SLOT_NAMES[slot_index]]


func _empty_profile() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"generation": 0,
		"preferences": {
			"handedness": "right",
			"text_scale_percent": 100,
			"reduced_motion": false,
			"sound": true,
			"vibration": true
		},
		"records": {},
		"cup": {},
		"processed_events": {}
	}
