class_name TrackSpec
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var track_rev: int = 0
@export var closed: bool = false
@export var target_laps: int = 0
@export var pieces: PackedStringArray = []

const LANE_OFFSET_UM := 50_000
const STEP_NANORADIANS := 392_699_082
const STRAIGHTS := {
	"start": 350_000, "straight": 350_000, "half": 175_000, "quarter": 87_500,
	"slow": 350_000, "control": 350_000, "finish": 350_000
}
const RADII := {"tight": 550_000, "standard": 700_000, "wide": 850_000}
const TURNS := {"R45": 2, "L45": -2, "R22": 1, "L22": -1}


static func point(piece: Dictionary, fraction: float) -> Vector2:
	var angle: float = piece.angle
	var origin: Vector2 = piece.origin
	if piece.turn == 0.0:
		return origin + Vector2.from_angle(angle) * piece.meters * fraction
	var normal := Vector2.from_angle(angle + PI / 2)
	return origin + (normal - normal.rotated(piece.turn * fraction)) * piece.signed_radius


func to_dictionary() -> Dictionary:
	if pieces.is_empty() or pieces[0] != "start" or pieces.count("start") != 1:
		return {"error": "El montaje debe comenzar con una única salida"}
	if pieces.count("finish") != int(not closed) or (not closed and pieces[-1] != "finish"):
		return {"error": "Solo una pista abierta termina con una pieza de meta"}
	var guides: Array[Dictionary] = [{"id": "A", "length_um": 0, "segments": []}]
	if closed:
		guides.append({"id": "B", "length_um": 0, "segments": []})
	var layout: Array[Dictionary] = []
	var joints := PackedVector2Array([Vector2.ZERO])
	var origin := Vector2.ZERO
	var bounds := Rect2(origin, Vector2.ZERO)
	var heading := 0
	var controls := 0
	for code in pieces:
		var length: int = STRAIGHTS.get(code, 0)
		var radius := 0
		var steps := 0
		var surface := 1000
		if length == 0:
			var fields := code.split(":")
			if fields.size() not in [2, 3] or not TURNS.has(fields[0]) or not RADII.has(fields[1]) \
					or (fields.size() == 3 and fields[2] != "dirt"):
				return {"error": "Pieza desconocida en la posición %d: %s" % [layout.size() + 1, code]}
			steps = TURNS[fields[0]]
			radius = RADII[fields[1]]
			if fields.size() == 3:
				surface = 800
		var turn := steps * PI / 8
		var piece := {
			"code": code, "origin": origin, "angle": heading * PI / 8, "turn": turn,
			"meters": length / 1e6, "signed_radius": signi(steps) * radius / 1e6,
			"surface_factor": surface
		}
		layout.append(piece)
		var divisions := maxi(1, absi(steps))
		for part in range(1, divisions + 1):
			origin = point(piece, float(part) / divisions)
			bounds = bounds.expand(origin)
			var closing := closed and layout.size() == pieces.size() and part == divisions
			if _crosses_track(joints, origin, closing):
				return {"error": "La pieza %d se cruza con el trazado" % layout.size()}
			joints.append(origin)
		heading = posmod(heading + steps, 16)
		for guide in guides:
			var offset := LANE_OFFSET_UM if guide.id == "A" else -LANE_OFFSET_UM
			var lane_radius := radius - signi(steps) * offset if closed else radius
			var lane_length := length
			if steps != 0:
				lane_length = (absi(steps) * STEP_NANORADIANS * lane_radius + 500_000_000) / 1_000_000_000
			var segment := {
				"start_um": guide.length_um, "radius_um": lane_radius, "surface_factor": surface,
				"length_um": lane_length, "turn_steps": steps,
				"turn": signi(steps)
			}
			if code == "slow":
				segment.speed_factor = 650
			if code == "control":
				segment.checkpoint_order = controls
			guide.segments.append(segment)
			guide.length_um += segment.length_um
		if code == "control":
			controls += 1
	if closed and (heading != 0 or origin.length() > 0.0001):
		return {"error": "La última pieza no encaja en posición y dirección con la salida"}
	return {
		"id": id, "name": name, "track_rev": track_rev, "closed": closed,
		"target_laps": target_laps, "checkpoint_count": controls,
		"layout": layout, "bounds": bounds, "length_um": guides[0].length_um,
		"segments": guides[0].segments, "guides": guides if closed else []
	}


static func _crosses_track(joints: PackedVector2Array, end: Vector2, closing: bool) -> bool:
	var start := joints[-1]
	for index in range(1 if closing else 0, joints.size() - 2):
		var a := joints[index]
		var b := joints[index + 1]
		if Geometry2D.segment_intersects_segment(start, end, a, b) != null:
			return true
		if end.distance_to(Geometry2D.get_closest_point_to_segment(end, a, b)) < 0.0001:
			return true
	return false


static func for_lane(track: Dictionary, lane: int) -> Dictionary:
	var result := track.duplicate()
	result.erase("guides")
	result.erase("layout")
	result.erase("bounds")
	if track.closed:
		var guide: Dictionary = track.guides[lane]
		result.segments = guide.segments
		result.length_um = guide.length_um
		result.lane_id = guide.id
	else:
		result.lane_id = "A"
	return result
