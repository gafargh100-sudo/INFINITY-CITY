extends RefCounted
class_name DailyRoutine

# Where each resident ought to be at a given hour, and how to walk there
# along the pavements. Pure functions, so they can be tested without a city.

const MAP_SCRIPT = preload("res://scripts/map_view.gd")
const PERSONALITY = preload("res://scripts/personality.gd")

const HOMES := ["home_west_market", "home_financial_quarter", "home_riverside", "home_old_town", "home_central", "home_university"]
# job: [workplace, works indoors]
const WORK := {
	"Trader": ["riverside_market", false], "Teacher": ["city_library", true], "Mechanic": ["car_dealership", false],
	"Tailor": ["infinity_mall", true], "Engineer": ["metro_office", true], "Chef": ["harbor_grill", true],
	"Student": ["university", true], "Driver": ["taxi_rank_west", false], "Barber": ["infinity_mall", true],
	"Photographer": ["student_square", false], "Pharmacist": ["old_town_hospital", true], "Designer": ["metro_office", true],
}
const LUNCH := ["old_town_cafe", "harbor_grill", "riverside_market", "student_square"]
const ERRANDS := ["riverside_market", "infinity_mall", "city_bank", "riverside_park"]
const LEISURE := {
	"friendly": ["student_square", "old_town_cafe"], "reserved": ["city_library", "riverside_park"],
	"confident": ["iron_gym", "neon_club"], "cautious": ["city_library", "riverside_park"],
	"aggressive": ["iron_gym", "neon_club"], "helpful": ["riverside_park", "old_town_cafe"],
	"business": ["bayview_hotel", "harbor_grill"], "hardworking": ["riverside_market", "riverside_park"],
	"carefree": ["neon_club", "pixel_arcade", "star_cinema"], "troublemaker": ["student_square", "pixel_arcade"],
}
const OPEN_AIR := ["plaza", "park", "taxi", "atm"]


static func location(id: String) -> Dictionary:
	for entry in MAP_SCRIPT.LOCATIONS:
		if entry.id == id:
			return entry
	return {}


static func _number(npc_id: String, salt: String) -> int:
	return absi((npc_id + ":" + salt).hash())


static func home_of(npc_id: String) -> String:
	return HOMES[_number(npc_id, "home") % HOMES.size()]


static func is_night_owl(npc_id: String) -> bool:
	return PERSONALITY.type_of(npc_id) in ["carefree", "troublemaker"]


## Returns {activity, place, indoors}. "indoors" means they go through the door.
static func plan(npc_id: String, job: String, hour: int, day: int) -> Dictionary:
	# Everyone keeps slightly different hours, so the city never moves as one.
	var h := posmod(hour - (_number(npc_id, "clock") % 3 - 1), 24)
	var home := home_of(npc_id)
	var work: Array = WORK.get(job, ["central_plaza", false])
	var haunts: Array = LEISURE[PERSONALITY.type_of(npc_id)]
	var evening: String = haunts[_number(npc_id, "evening%d" % day) % haunts.size()]
	if is_night_owl(npc_id) and (h >= 22 or h < 2):
		return _entry("out late", evening, false)
	if h >= 22 or h < 6:
		return _entry("asleep at home", home, true)
	if h == 6:
		return _entry("getting ready at home", home, true)
	var errand: String = ERRANDS[_number(npc_id, "errand%d" % day) % ERRANDS.size()]
	if h >= 21:
		return _entry("heading home", home, true)
	if _number(npc_id, "rest%d" % day) % 6 == 0:
		# A day off: out and about.
		return _entry("enjoying a day off", errand if h < 14 else evening, false)
	if h == 7:
		return _entry("on the way to work", work[0], false)
	if h == 12:
		return _entry("out for lunch", LUNCH[_number(npc_id, "lunch%d" % day) % LUNCH.size()], false)
	if h < 17:
		var on_break := (_number(npc_id, "break") + h) % 3 == 0
		if bool(work[1]) and on_break:
			return _entry("taking a break from work", work[0], false)
		return _entry("working", work[0], bool(work[1]))
	if h < 19:
		return _entry("running errands", errand, false)
	return _entry("relaxing for the evening", evening, not str(location(evening).get("building_type", "")) in OPEN_AIR)


static func _entry(activity: String, place: String, indoors: bool) -> Dictionary:
	return {"activity": activity, "place": place, "indoors": indoors}


static func door(place: String) -> Vector3:
	var at: Vector2 = location(place).get("position", Vector2.ZERO)
	return Vector3(at.x, 0.2, at.y)


static func on_road(point: Vector3) -> bool:
	for road in MAP_SCRIPT.ROAD_GRID:
		var half := 6.0 if is_zero_approx(road) else 3.5
		if absf(point.x - road) < half + 0.4 or absf(point.z - road) < half + 0.4:
			return true
	return false


## A person's own patch of pavement outside a place.
static func spot(npc_id: String, place: String) -> Vector3:
	var centre := door(place)
	var rng := RandomNumberGenerator.new()
	rng.seed = _number(npc_id, place)
	for attempt in 24:
		var angle := rng.randf_range(0.0, TAU)
		# Far enough out to leave the doorway free.
		var radius := rng.randf_range(2.6, 7.0 + attempt * 0.2)
		var point := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
		if not on_road(point):
			return point
	return centre


static func _pavement_line(value: float) -> float:
	var best := 0.0
	var best_distance := INF
	for road in MAP_SCRIPT.ROAD_GRID:
		var offset := 7.8 if is_zero_approx(road) else 4.6
		for line in [road - offset, road + offset]:
			if absf(value - line) < best_distance:
				best_distance = absf(value - line)
				best = line
	return best


## Waypoints that follow the pavements and cross roads at right angles.
static func route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if from.distance_to(to) <= 18.0:
		points.append(to)
		return points
	var along_x := _pavement_line(from.x)
	var along_z := _pavement_line(to.z)
	var previous := from
	for corner in [Vector3(along_x, 0.2, from.z), Vector3(along_x, 0.2, along_z), Vector3(to.x, 0.2, along_z), to]:
		var steps := maxi(1, ceili(previous.distance_to(corner) / 16.0))
		for step in range(1, steps + 1):
			var point := previous.lerp(corner, float(step) / steps)
			if points.is_empty() or points.back().distance_to(point) > 0.8:
				points.append(point)
		previous = corner
	return points
