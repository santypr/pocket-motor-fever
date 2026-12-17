class_name GameCatalog
extends RefCounted

const CAR_M01: CarSpec = preload("res://data/cars/M01.tres")
const TRACK_P01: TrackSpec = preload("res://data/tracks/P01.tres")
const TRACK_P02: TrackSpec = preload("res://data/tracks/P02.tres")
const TRACK_P03: TrackSpec = preload("res://data/tracks/P03.tres")


static func cars() -> Array[Dictionary]:
	return [
		CAR_M01.to_dictionary(),
		{
			"id": "R01",
			"name": "Canto",
			"family": "Rally",
			"max_speed_um_s": 2_900_000,
			"acceleration_um_s2": 5_000_000,
			"retention_um_s2": 4_200_000,
			"grip_um_s2": 9_000_000
		},
		{
			"id": "G01",
			"name": "Duna",
			"family": "GT",
			"max_speed_um_s": 3_200_000,
			"acceleration_um_s2": 4_400_000,
			"retention_um_s2": 3_600_000,
			"grip_um_s2": 8_500_000
		}
	]


static func tracks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spec: TrackSpec in [TRACK_P01, TRACK_P02, TRACK_P03]:
		var track := spec.to_dictionary()
		if track.has("error"):
			push_error("%s: %s" % [spec.id, track.error])
			continue
		result.append(track)
	return result


static func car_by_id(car_id: String) -> Dictionary:
	for car in cars():
		if car["id"] == car_id:
			return car
	return {}


static func track_by_id(track_id: String) -> Dictionary:
	for track in tracks():
		if track["id"] == track_id:
			return track
	return {}


