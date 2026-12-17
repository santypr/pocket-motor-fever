class_name ContentValidator
extends RefCounted

const UM_PER_METER: int = 1_000_000
const MAX_RADIUS_UM: int = 100 * UM_PER_METER


static func validate_car(car: Dictionary) -> String:
	return CarSpec.validate_dictionary(car)


static func validate_track(source: Dictionary) -> String:
	if source.has("error"):
		return str(source.error)
	if typeof(source.get("id")) != TYPE_STRING or str(source["id"]).is_empty():
		return "El identificador de pista está vacío"
	if typeof(source.get("track_rev")) != TYPE_INT or int(source["track_rev"]) <= 0:
		return "La revisión de pista debe ser positiva"
	if typeof(source.get("length_um")) != TYPE_INT or int(source["length_um"]) <= 0:
		return "La longitud de pista debe ser positiva"
	if typeof(source.get("closed")) != TYPE_BOOL:
		return "El estado de cierre de pista es inválido"
	if typeof(source.get("target_laps")) != TYPE_INT or int(source["target_laps"]) <= 0:
		return "El objetivo de vueltas debe ser positivo"
	if not bool(source["closed"]) and int(source["target_laps"]) != 1:
		return "Una pista abierta debe completar una pasada"
	if typeof(source.get("checkpoint_count")) != TYPE_INT or int(source["checkpoint_count"]) < 0:
		return "El número de controles no puede ser negativo"
	if typeof(source.get("segments")) != TYPE_ARRAY or source["segments"].is_empty():
		return "La pista no contiene segmentos"
	for segment in source["segments"]:
		if typeof(segment) != TYPE_DICTIONARY:
			return "Cada segmento debe ser un objeto de datos"
	var raw_guides: Variant = source.get("guides", [])
	if typeof(raw_guides) != TYPE_ARRAY:
		return "Las guías de pista deben ser una lista"
	for guide in raw_guides:
		if typeof(guide) != TYPE_DICTIONARY:
			return "Cada guía debe ser un objeto de datos"

	var geometry_error: String = _validate_geometry(
		source.length_um,
		source.segments,
		source.checkpoint_count
	)
	if not geometry_error.is_empty():
		return geometry_error
	if raw_guides.is_empty():
		return ""
	if raw_guides.size() != 2:
		return "Un circuito debe tener exactamente dos guías"

	var guide_ids: Array[String] = []
	for guide in raw_guides:
		if typeof(guide.get("id")) != TYPE_STRING or str(guide["id"]).is_empty():
			return "El identificador de guía está vacío"
		var guide_id: String = str(guide["id"])
		if guide_ids.has(guide_id):
			return "Los identificadores de guía deben ser únicos"
		guide_ids.append(guide_id)
		if typeof(guide.get("length_um")) != TYPE_INT or int(guide["length_um"]) <= 0:
			return "La longitud de guía debe ser positiva"
		if typeof(guide.get("segments")) != TYPE_ARRAY or guide["segments"].is_empty():
			return "La guía no contiene segmentos"
		for segment in guide["segments"]:
			if typeof(segment) != TYPE_DICTIONARY:
				return "Cada segmento de guía debe ser un objeto de datos"
		geometry_error = _validate_geometry(
			int(guide["length_um"]),
			guide["segments"],
			source.checkpoint_count
		)
		if not geometry_error.is_empty():
			return "%s: %s" % [guide_id, geometry_error]
	if guide_ids != ["A", "B"]:
		return "Las guías deben aparecer en orden A y B"
	if raw_guides[0]["segments"] != source.segments or raw_guides[0]["length_um"] != source.length_um:
		return "El recorrido principal debe coincidir con la guía A"
	return ""


static func _validate_geometry(
	length_um: int,
	segments: Array,
	checkpoint_count: int
) -> String:
	var expected_start: int = 0
	var next_checkpoint_order: int = 0
	for segment in segments:
		for field in ["start_um", "length_um", "radius_um", "surface_factor"]:
			if typeof(segment.get(field)) != TYPE_INT:
				return "Dato de segmento inválido: %s" % field
		var segment_length: int = int(segment["length_um"])
		var radius: int = int(segment["radius_um"])
		var surface: int = int(segment["surface_factor"])
		if not segment.has("turn") or typeof(segment["turn"]) != TYPE_INT:
			return "El sentido de curva debe estar definido"
		var turn: int = int(segment["turn"])
		if turn not in [-1, 0, 1]:
			return "El sentido de curva debe ser -1, 0 o 1"
		if segment_length <= 0 or int(segment["start_um"]) != expected_start:
			return "Los segmentos deben ser contiguos y tener longitud positiva"
		if radius < 0 or (radius > 0 and (radius < UM_PER_METER / 10 or radius > MAX_RADIUS_UM)):
			return "El radio debe ser nulo en recta o estar entre 0,10 y 100 m"
		if (radius == 0 and turn != 0) or (radius > 0 and turn == 0):
			return "El sentido de segmento no coincide con el radio"
		if segment.has("turn_steps"):
			if typeof(segment["turn_steps"]) != TYPE_INT:
				return "El sentido detallado debe ser entero"
			var turn_steps: int = int(segment["turn_steps"])
			if turn_steps != 0 and signi(turn_steps) != turn:
				return "El sentido detallado no coincide con el sentido de marcha"
		if surface not in [800, 1000]:
			return "La superficie debe ser tierra (800) o asfalto (1000)"
		if segment.has("speed_factor") and (typeof(segment.speed_factor) != TYPE_INT \
				or segment.speed_factor <= 0 or segment.speed_factor > 1000 or radius != 0):
			return "El límite de recta debe estar entre 1 y 1000"
		if segment.has("checkpoint_order"):
			if typeof(segment["checkpoint_order"]) != TYPE_INT:
				return "El orden del control debe ser entero"
			if int(segment["checkpoint_order"]) != next_checkpoint_order:
				return "Los controles deben aparecer en orden consecutivo"
			next_checkpoint_order += 1
		expected_start += segment_length
	if expected_start != length_um:
		return "La suma de segmentos no coincide con la longitud declarada"
	if next_checkpoint_order != checkpoint_count:
		return "El número de controles no coincide con sus segmentos"
	return ""
