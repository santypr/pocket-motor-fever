class_name CarSpec
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var family: String = ""
@export var max_speed_um_s: int = 0
@export var acceleration_um_s2: int = 0
@export var retention_um_s2: int = 0
@export var grip_um_s2: int = 0


static func validate_dictionary(car: Dictionary) -> String:
	var car_id: Variant = car.get("id", "")
	if typeof(car_id) != TYPE_STRING or str(car_id).is_empty():
		return "El identificador del coche está vacío"
	var required_fields: Array[String] = [
		"max_speed_um_s", "acceleration_um_s2", "retention_um_s2", "grip_um_s2"
	]
	for field in required_fields:
		if typeof(car.get(field)) != TYPE_INT or int(car[field]) <= 0:
			return "Prestación de coche inválida: %s" % field
	if int(car["max_speed_um_s"]) > 5_000_000:
		return "La velocidad máxima supera 5 m/s"
	if int(car["grip_um_s2"]) > 20_000_000:
		return "El agarre supera 20 m/s²"
	return ""


func to_dictionary() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"family": family,
		"max_speed_um_s": max_speed_um_s,
		"acceleration_um_s2": acceleration_um_s2,
		"retention_um_s2": retention_um_s2,
		"grip_um_s2": grip_um_s2
	}
