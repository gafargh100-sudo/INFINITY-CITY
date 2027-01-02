extends Node3D
class_name PrisonComplex

# The correctional facility, on its own ground beyond the city limits: a two-tier
# cell block, dining hall, showers, workshop, yard and watchtowers. The old city
# plot is the gatehouse, where visitors call and released prisoners come out.
#
# People inside walk along fixed, clear routes. Every route starts at HUB, so
# going anywhere is: walk back to where the two routes part, then walk out.

const MATERIALS = preload("res://scripts/material_library.gd")
const DATA = preload("res://scripts/prison_data.gd")

const ORIGIN := Vector3(0.0, 0.0, 270.0)
const HUB := ORIGIN + Vector3(0.0, 0.0, 3.0)
const TIER_HEIGHT := 3.2
const CELL_COUNT := 25
const RELEASE_POINT := Vector3(-80.0, 0.2, 102.6)
const OFFICER_POSITION := Vector3(-76.0, 0.2, 104.0)
const GATEHOUSE_RECT := Rect2(-95.4, 104.6, 30.8, 30.8)
const FULL_RECT := Rect2(-46.0, 229.0, 92.0, 88.0)

const ACTIVITIES := [
	{"id": "bunk", "prompt": "REST ON BUNK", "position": ORIGIN + Vector3(-14.6, 3.2, 30.0), "radius": 1.9},
	{"id": "canteen", "prompt": "COLLECT MEAL", "position": ORIGIN + Vector3(-38.0, 0.0, 18.0), "radius": 3.0},
	{"id": "shower", "prompt": "TAKE A SHOWER", "position": ORIGIN + Vector3(31.0, 0.0, 12.0), "radius": 7.0},
	{"id": "workshop", "prompt": "WORK A SHIFT", "position": ORIGIN + Vector3(27.0, 0.0, 30.0), "radius": 3.0},
	{"id": "payphone", "prompt": "CALL HOME", "position": ORIGIN + Vector3(-17.7, 0.0, 34.0), "radius": 2.0},
	{"id": "weights", "prompt": "LIFT WEIGHTS", "position": ORIGIN + Vector3(-31.0, 0.0, -18.0), "radius": 4.0},
	{"id": "hoops", "prompt": "SHOOT HOOPS", "position": ORIGIN + Vector3(28.0, 0.0, -18.0), "radius": 5.0},
]

const POSTS := {
	"gate": [Vector3(4.0, 0.0, -36.0)],
	"block_door": [Vector3(3.2, 0.0, 4.2)],
	"hall": [Vector3(0.0, 0.0, 20.0), Vector3(0.0, 0.0, 38.0)],
	"upper_west": [Vector3(-10.4, 3.2, 16.0), Vector3(-10.4, 3.2, 41.0)],
	"upper_east": [Vector3(10.4, 3.2, 41.0), Vector3(10.4, 3.2, 16.0)],
	"dining": [Vector3(-22.0, 0.0, 15.0)],
	"dining_back": [Vector3(-39.0, 0.0, 27.0)],
	"showers": [Vector3(21.5, 0.0, 15.5)],
	"workshop": [Vector3(21.5, 0.0, 27.0)],
	"yard_west": [Vector3(-36.0, 0.0, -8.0), Vector3(-12.0, 0.0, -30.0)],
	"yard_east": [Vector3(14.0, 0.0, -30.0), Vector3(36.0, 0.0, -6.0)],
	"tower_sw": [Vector3(-44.0, 7.2, -38.0)],
	"tower_se": [Vector3(44.0, 7.2, -38.0)],
	"tower_nw": [Vector3(-44.0, 7.2, 46.0)],
	"tower_ne": [Vector3(44.0, 7.2, 46.0)],
}

## Cell doors stay open this long after lock-up so everyone can walk in.
const LOCKUP_GRACE := 45.0

var _gates: Array[Dictionary] = []
var _sign: Label3D
var _phase_serial := 0
var _batches: Dictionary = {}
var _solids: StaticBody3D
var _cell_labels: Array[Label3D] = []
var _phase_open := false
## Cells held open while a released man is processed out.
var _transfers: Dictionary = {}


# 07 breakfast, 08 showers, 09-11 work, 12 lunch, 13-17 free time, 18 dinner,
# then locked in from 19:00 until breakfast.
static func phase_for_hour(hour: int) -> Dictionary:
	var id := "lockup"
	var title := "CELL LOCK-UP"
	if hour == 7:
		id = "breakfast"; title = "BREAKFAST"
	elif hour == 8:
		id = "showers"; title = "SHOWERS"
	elif hour >= 9 and hour < 12:
		id = "work"; title = "WORK AND YARD"
	elif hour == 12:
		id = "lunch"; title = "LUNCH"
	elif hour >= 13 and hour < 18:
		id = "recreation"; title = "FREE TIME"
	elif hour == 18:
		id = "dinner"; title = "EVENING MEAL"
	return {"id": id, "name": title, "cells_open": id != "lockup", "yard_open": id != "lockup"}


static func cell_side(cell: int) -> float:
	# Ground tier: 0-6 west, 7-13 east. Upper tier: 14-20 west, 21-24 east.
	return -1.0 if (cell < 7 or (cell >= 14 and cell < 21)) else 1.0

static func cell_height(cell: int) -> float:
	return TIER_HEIGHT if cell >= 14 else 0.0

static func cell_z(cell: int) -> float:
	return 16.1 + 4.2 * float(cell % 7)

static func cell_centre(cell: int) -> Vector3:
	return ORIGIN + Vector3(cell_side(cell) * 14.15, cell_height(cell), cell_z(cell))

static func in_cell(at: Vector3, cell: int) -> bool:
	if cell < 0:
		return false
	var local := at - ORIGIN
	var x := local.x * cell_side(cell)
	return x > 11.9 and x < 16.7 and absf(local.z - cell_z(cell)) < 2.2 and absf(local.y - cell_height(cell)) < 1.6

static func inside_compound(at: Vector3) -> bool:
	return FULL_RECT.has_point(Vector2(at.x, at.z)) and at.y > -1.0 and at.y < 12.0


static func _path(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = [HUB]
	for point in points:
		result.append(ORIGIN + point)
	return result

## Where you stand when you are put in a cell.
static func cell_spawn(cell: int) -> Vector3:
	var at := cell if cell >= 0 else PrisonManager.HOLDING
	return ORIGIN + Vector3(cell_side(at) * 13.4, cell_height(at) + 0.05, cell_z(at) - 0.8)

## The fixed activities, with the bunk in whichever cell is yours.
static func activities() -> Array:
	var list: Array = ACTIVITIES.duplicate(true)
	var cell := PrisonManager.player_cell if PrisonManager.player_cell >= 0 else PrisonManager.HOLDING
	list[0].position = cell_centre(cell) + Vector3(cell_side(cell) * 0.7, 0.0, 1.3)
	return list

## Route from the hub to a bed in a cell; "bed" is 0 to 3.
static func path_to_cell(cell: int, bed: int) -> Array[Vector3]:
	var side := cell_side(cell)
	var y := cell_height(cell)
	var z := cell_z(cell)
	var spot: Vector2 = [Vector2(14.3, 1.35), Vector2(14.3, -1.35), Vector2(13.3, 1.35), Vector2(13.3, -1.35)][bed]
	var rest := Vector3(side * spot.x, y, z + spot.y)
	if y < 1.0:
		return _path([Vector3(0, 0, 4.5), Vector3(0, 0, 8.5), Vector3(side * 7.0, 0, 12.0), Vector3(side * 7.0, 0, z), Vector3(side * 11.3, 0, z), rest])
	return _path([Vector3(0, 0, 4.5), Vector3(0, 0, 8.5), Vector3(side * 10.9, 0, 6.8), Vector3(side * 10.9, 3.2, 13.6), Vector3(side * 10.9, 3.2, z), Vector3(side * 12.4, 3.2, z), rest])

static func path_to_seat(index: int) -> Array[Vector3]:
	var table := index / 8
	var seat := index % 8
	var x := (-36.0 if table % 2 == 0 else -27.0) - 2.1 + 1.4 * float(seat % 4)
	var z: float = [10.0, 14.5, 21.5, 26.0][table / 2] + (-1.0 if seat < 4 else 1.0)
	return _path([Vector3(-18, 0, 3), Vector3(-18, 0, 18), Vector3(-21, 0, 18), Vector3(-31.5, 0, 18), Vector3(-31.5, 0, z), Vector3(x, 0, z)])

# The bench place beside a dining table that is nearest to this spot, as
# [seat position, direction to face], or [] when no table is within reach.
static func table_seat(point: Vector3) -> Array:
	var local := point - ORIGIN
	if absf(local.y) > 1.5:
		return []
	var best: Array = []
	var nearest := 2.4
	for table in 8:
		var x := -36.0 if table % 2 == 0 else -27.0
		var z: float = [10.0, 14.5, 21.5, 26.0][table / 2]
		for side in [-1.0, 1.0]:
			var seat := Vector3(clampf(local.x, x - 2.5, x + 2.5), local.y, z + side * 0.95)
			var away := Vector2(seat.x - local.x, seat.z - local.z).length()
			if away < nearest:
				nearest = away
				best = [ORIGIN + seat, Vector3(0, 0, -side)]
	return best


static func path_to_shower(index: int) -> Array[Vector3]:
	var spot := Vector3(24.0 + 1.7 * float(index % 10), 0, 8.0 + 2.0 * float(index / 10))
	return _path([Vector3(18, 0, 3), Vector3(18, 0, 12), Vector3(21.5, 0, 12), Vector3(22.5, 0, spot.z), spot])

static func path_to_workshop(index: int) -> Array[Vector3]:
	var spot := Vector3(25.0 + 3.2 * float(index % 5), 0, 26.0 + 3.6 * float(index / 5))
	return _path([Vector3(18, 0, 3), Vector3(18, 0, 30), Vector3(21.5, 0, 30), Vector3(23.0, 0, spot.z), spot])

static func path_to_yard(index: int) -> Array[Vector3]:
	# Small groups spread around the weights, court, benches and open ground.
	var groups := [Vector3(-31, 0, -18), Vector3(28, 0, -18), Vector3(-14, 0, -12), Vector3(12, 0, -24), Vector3(-18, 0, -30), Vector3(2, 0, -14), Vector3(33, 0, -31), Vector3(-34, 0, -31)]
	var angle := float(index) * 2.4
	var spot: Vector3 = groups[index % groups.size()] + Vector3(cos(angle), 0, sin(angle)) * (1.3 + float((index / groups.size()) % 3) * 0.8)
	return _path([spot])


static func allowed(at: Vector3, phase: Dictionary) -> bool:
	if not bool(phase.get("cells_open", false)):
		return in_cell(at, PrisonManager.player_cell)
	return inside_compound(at)


static func nearest_activity(at: Vector3) -> Dictionary:
	for activity in activities():
		var spot: Vector3 = activity.position
		if absf(at.y - spot.y) < 1.6 and Vector2(at.x - spot.x, at.z - spot.z).length() <= float(activity.radius):
			return activity
	return {}


func _ready() -> void:
	name = "PrisonComplex"
	_solids = StaticBody3D.new()
	_solids.add_to_group("prison_solids")
	add_child(_solids)
	_build_ground_and_walls()
	_build_cell_block()
	_build_dining()
	_build_showers_and_workshop()
	_build_yard()
	_flush_batches()


func _build_ground_and_walls() -> void:
	var concrete := MATERIALS.concrete(Color(0.52, 0.55, 0.56))
	var paving := MATERIALS.concrete(Color(0.40, 0.42, 0.43))
	var steel := MATERIALS.metal(Color(0.16, 0.19, 0.22))
	_box(Vector3(92, 0.2, 88), Vector3(0, -0.1, 3), paving, true)
	for x in [-45.6, 45.6]:
		_box(Vector3(0.8, 6.0, 88), Vector3(x, 3.0, 3), concrete, true)
	for z in [-40.6, 46.6]:
		_box(Vector3(92, 6.0, 0.8), Vector3(0, 3.0, z), concrete, true)
	_box(Vector3(8.0, 4.6, 0.2), Vector3(0, 2.3, -40.1), steel, false)
	for x in [-44.0, 44.0]:
		for z in [-38.0, 46.0]:
			_box(Vector3(0.5, 7.0, 0.5), Vector3(x - 1.4 * signf(x), 3.5, z), steel, true)
			_box(Vector3(3.4, 0.25, 3.4), Vector3(x, 7.0, z), steel, true)
			_box(Vector3(3.8, 0.2, 3.8), Vector3(x, 10.0, z), steel, false)
			for corner in [Vector2(-1.6, -1.6), Vector2(1.6, -1.6), Vector2(-1.6, 1.6), Vector2(1.6, 1.6)]:
				_box(Vector3(0.14, 3.0, 0.14), Vector3(x + corner.x, 8.5, z + corner.y), steel, false)
	for x in [-30.0, 30.0]:
		for z in [-22.0, 24.0]:
			var lamp := OmniLight3D.new()
			lamp.position = ORIGIN + Vector3(x, 8.0, z)
			lamp.light_color = Color(0.9, 0.95, 1.0)
			lamp.omni_range = 26.0
			lamp.light_energy = 0.45
			add_child(lamp)
	_label("CITY CORRECTIONAL FACILITY", Vector3(0, 7.0, -39.8), 140, Color(0.86, 0.9, 0.94))
	_sign = _label("", Vector3(0, 5.6, 5.4), 60, Color(1.0, 0.82, 0.35))


func _build_cell_block() -> void:
	var wall := MATERIALS.brick(Color(0.66, 0.66, 0.62))
	var floor_material := MATERIALS.concrete(Color(0.46, 0.47, 0.47))
	var steel := MATERIALS.metal(Color(0.24, 0.27, 0.30))
	var yellow := MATERIALS.flat(Color(0.95, 0.74, 0.10), 0.5)
	var frame := MATERIALS.metal(Color(0.10, 0.12, 0.14))
	var mattress := MATERIALS.fabric(Color(0.28, 0.34, 0.46))
	var porcelain := MATERIALS.flat(Color(0.88, 0.90, 0.90), 0.2)
	# Shell, open to the sky like a skylit hall.
	for x in [-16.8, 16.8]:
		_box(Vector3(0.6, 7.2, 38.0), Vector3(x, 3.6, 25.0), wall, true)
	_box(Vector3(34.2, 7.2, 0.6), Vector3(0, 3.6, 44.3), wall, true)
	for x in [-9.6, 9.6]:
		_box(Vector3(14.4, 7.2, 0.6), Vector3(x, 3.6, 6.0), wall, true)
	_box(Vector3(4.8, 4.0, 0.6), Vector3(0, 5.2, 6.0), wall, true)
	for z in range(12, 44, 8):
		_box(Vector3(33.0, 0.18, 0.25), Vector3(0, 7.1, float(z)), steel, false)
	for side in [-1.0, 1.0]:
		# Upper floor: ceiling of the ground cells and the walkway.
		_box(Vector3(6.7, 0.2, 30.4), Vector3(side * 13.15, 3.1, 28.8), floor_material, true)
		# Yellow walkway rail.
		for rail_y in [3.75, 4.3]:
			_box(Vector3(0.1, 0.1, 30.4), Vector3(side * 9.85, rail_y, 28.8), yellow, false)
		var post := 13.6
		while post <= 44.0:
			_box(Vector3(0.12, 1.1, 0.12), Vector3(side * 9.85, 3.75, post), yellow, false)
			post += 1.4
		_collider(Vector3(0.14, 1.2, 30.4), Vector3(side * 9.85, 3.8, 28.8))
		# Open steel stair: visible treads over an invisible ramp.
		for step in range(16):
			_box(Vector3(2.0, 0.08, 0.38), Vector3(side * 10.9, 0.2 * float(step + 1) - 0.04, 7.2 + 0.4 * float(step) + 0.19), steel, false)
		_ramp(Vector3(side * 10.9, 0.0, 7.2), Vector3(side * 10.9, 3.2, 13.6), 2.0)
		for edge in [-1.02, 1.02]:
			_collider(Vector3(0.08, 1.2, 3.4), Vector3(side * 10.9 + edge, 3.3, 11.9))
		for i in range(8):
			_box(Vector3(4.7, 6.4, 0.2), Vector3(side * 14.35, 3.2, 14.0 + 4.2 * float(i)), wall, true)
	for cell in range(28):
		var side := -1.0 if (cell < 7 or (cell >= 14 and cell < 21)) else 1.0
		var y := cell_height(cell)
		var z := cell_z(cell)
		var front := side * 12.0
		# Barred front with a 1.5 m doorway. The three spare slots are barred stores.
		var bar := -1.95
		while bar <= 1.96:
			if absf(bar) > 0.75 or cell > CELL_COUNT:
				_box(Vector3(0.07, 3.0, 0.07), Vector3(front, y + 1.5, z + bar), steel, false)
			bar += 0.3
		_box(Vector3(0.14, 0.14, 4.0), Vector3(front, y + 2.95, z), steel, false)
		if cell > CELL_COUNT:
			_collider(Vector3(0.18, 3.0, 4.0), Vector3(front, y + 1.5, z))
			continue
		for part in [-1.38, 1.38]:
			_collider(Vector3(0.18, 3.0, 1.25), Vector3(front, y + 1.5, z + part))
		# Bunks against the back wall, toilet and basin.
		var lower := Seating.add(self, ORIGIN + Vector3(side * 15.9, y + 0.66, z + 0.7), Vector3(0, 0, 1), 1.0, 2.3, true, Vector3(-side, 0, 0))
		lower.set_meta("sleep", true)
		if cell < DATA.CROWDED_CELLS:
			Seating.add(self, ORIGIN + Vector3(side * 15.9, y + 0.66, z - 1.2), Vector3(-side, 0, 0), 1.4, 1.0)
		var upper := Seating.add(self, ORIGIN + Vector3(side * 15.9, y + 1.81, z + 0.7), Vector3(0, 0, 1), 1.0, 2.3, true, Vector3(-side, 0, 0))
		upper.remove_from_group(Seating.GROUP) # Only a cellmate climbs up there.
		for bunk in [[upper, true], [lower, false]]:
			bunk[0].add_to_group("cell_bunks")
			bunk[0].set_meta("cell", cell)
			bunk[0].set_meta("upper", bunk[1])
		# A bench on each side wall, to sit facing each other or side by side.
		for wall_side in [-1.0, 1.0]:
			var bench := Vector3(side * 14.15, y + 0.46, z + wall_side * 1.8)
			_box(Vector3(2.0, 0.08, 0.38), bench, frame, false)
			for leg in [-0.8, 0.8]:
				_box(Vector3(0.06, 0.05, 0.36), bench + Vector3(leg, -0.16, wall_side * 0.01), steel, false)
				_box(Vector3(0.06, 0.22, 0.05), bench + Vector3(leg, -0.14, wall_side * 0.16), steel, false)
			Seating.add(self, ORIGIN + bench + Vector3(0, 0.04, 0), Vector3(0, 0, -wall_side), 2.0, 0.38)
		for level in [0.45, 1.6]:
			_box(Vector3(1.1, 0.1, 2.4), Vector3(side * 15.9, y + level, z + 0.7), frame, false)
			_box(Vector3(1.0, 0.16, 2.3), Vector3(side * 15.9, y + level + 0.13, z + 0.7), mattress, false)
		if cell < DATA.CROWDED_CELLS:
			for level in [0.45, 1.6]:
				_box(Vector3(1.1, 0.1, 1.5), Vector3(side * 15.9, y + level, z - 1.2), frame, false)
				_box(Vector3(1.0, 0.16, 1.4), Vector3(side * 15.9, y + level + 0.13, z - 1.2), mattress, false)
		_box(Vector3(0.55, 0.45, 0.6), Vector3(side * 12.6, y + 0.22, z - 1.6), porcelain, false)
		_box(Vector3(0.3, 0.16, 0.5), Vector3(side * 12.3, y + 0.95, z - 1.6), porcelain, false)
		_cell_labels.append(_label(_cell_title(cell), Vector3(side * 11.85, y + 3.35 if y < 1.0 else y + 2.6, z), 34, Color(0.95, 0.95, 0.9)))
	_build_cell_roof(wall)
	# Day tables in the middle of the hall, and the pay phone outside the block.
	for z in [24.0, 32.0]:
		for x in [-3.6, 3.6]:
			_box(Vector3(2.2, 0.1, 1.1), Vector3(x, 0.85, z), steel, true)
			_box(Vector3(0.25, 0.8, 0.25), Vector3(x, 0.4, z), frame, false)
			for bench in [-0.95, 0.95]:
				_box(Vector3(2.2, 0.1, 0.35), Vector3(x, 0.5, z + bench), steel, false)
				Seating.add(self, ORIGIN + Vector3(x, 0.55, z + bench), Vector3(0, 0, -signf(bench)), 2.2, 0.35)
	_box(Vector3(0.3, 1.0, 0.6), Vector3(-17.25, 1.4, 34.0), MATERIALS.flat(Color(0.08, 0.2, 0.45), 0.4), false)
	for z in [18.0, 32.0]:
		var lamp := OmniLight3D.new()
		lamp.position = ORIGIN + Vector3(0, 6.6, z)
		lamp.light_color = Color(1.0, 0.95, 0.85)
		lamp.omni_range = 18.0
		lamp.light_energy = 0.6
		add_child(lamp)


# A cast concrete ceiling over the upper cells and walkway, roofed with
# stone-coated metro tiles. The hall between stays open to the sky.
func _build_cell_roof(wall: Material) -> void:
	var slab := MATERIALS.concrete(Color(0.6, 0.6, 0.58))
	var tile := MATERIALS.metal(Color(0.45, 0.13, 0.09))
	var lip := MATERIALS.metal(Color(0.3, 0.08, 0.06))
	var light := MATERIALS.glow(Color(1.0, 0.93, 0.75), 1.2)
	for side in [-1.0, 1.0]:
		# Solid, so the camera stays under it with you.
		_box(Vector3(7.5, 0.22, 38.6), Vector3(side * 13.35, 6.55, 25.15), slab, true)
		_box(Vector3(0.3, 0.45, 38.6), Vector3(side * 9.75, 6.45, 25.15), slab, false)
		# Tiles step down from the outer wall towards the hall.
		for course in 8:
			var x: float = side * (16.9 - 0.98 * float(course))
			var y := 7.72 - 0.12 * float(course)
			_box(Vector3(1.04, 0.07, 38.8), Vector3(x, y, 25.15), tile, false)
			_box(Vector3(0.1, 0.07, 38.8), Vector3(x - side * 0.49, y + 0.03, 25.15), lip, false)
			for ridge in 32:
				_box(Vector3(1.04, 0.05, 0.22), Vector3(x, y + 0.05, 6.5 + 1.2 * float(ridge)), tile, false)
		# Gable ends close the space under the tiles.
		for z in [6.0, 44.3]:
			_box(Vector3(7.4, 0.8, 0.3), Vector3(side * 13.35, 7.0, z), wall, false)
		for i in 7:
			_box(Vector3(0.9, 0.05, 0.3), Vector3(side * 11.0, 6.42, cell_z(i)), light, false)


func _cell_title(cell: int) -> String:
	var title := "HOLDING" if cell == CELL_COUNT else "CELL %d" % (cell + 1)
	return title + ("  •  YOURS" if cell == PrisonManager.player_cell else "")


func mark_player_cell() -> void:
	for cell in _cell_labels.size():
		_cell_labels[cell].text = _cell_title(cell)


func _build_dining() -> void:
	var wall := MATERIALS.brick(Color(0.60, 0.50, 0.42))
	var steel := MATERIALS.metal(Color(0.34, 0.37, 0.40))
	var table := MATERIALS.wood(Color(0.50, 0.38, 0.26))
	_box(Vector3(0.6, 4.0, 24.0), Vector3(-43.0, 2.0, 18.0), wall, true)
	for z in [6.0, 30.0]:
		_box(Vector3(23.0, 4.0, 0.6), Vector3(-31.5, 2.0, z), wall, true)
	for z in [10.75, 25.25]:
		_box(Vector3(0.6, 4.0, 9.5), Vector3(-20.0, 2.0, z), wall, true)
	for index in range(8):
		var x := -36.0 if index % 2 == 0 else -27.0
		var z: float = [10.0, 14.5, 21.5, 26.0][index / 2]
		_box(Vector3(5.6, 0.1, 1.0), Vector3(x, 0.85, z), table, true)
		for bench in [-0.95, 0.95]:
			_box(Vector3(5.6, 0.1, 0.35), Vector3(x, 0.5, z + bench), steel, false)
			Seating.add(self, ORIGIN + Vector3(x, 0.55, z + bench), Vector3(0, 0, -signf(bench)), 5.6, 0.35)
		for seat in range(4):
			_box(Vector3(0.45, 0.05, 0.3), Vector3(x - 2.1 + 1.4 * float(seat), 0.93, z), MATERIALS.flat(Color(0.8, 0.5, 0.2), 0.6), false)
	_box(Vector3(1.0, 1.1, 8.0), Vector3(-39.8, 0.55, 18.0), steel, true)
	for tray in range(6):
		_box(Vector3(0.7, 0.14, 0.9), Vector3(-39.8, 1.18, 15.0 + 1.2 * float(tray)), MATERIALS.flat(Color.from_hsv(0.05 + float(tray) * 0.05, 0.65, 0.75), 0.6), false)
	_label("DINING HALL", Vector3(-19.6, 4.6, 18.0), 80, Color(1.0, 0.9, 0.7))


func _build_showers_and_workshop() -> void:
	var tile := MATERIALS.tile(Color(0.78, 0.86, 0.88))
	var wall := MATERIALS.brick(Color(0.45, 0.52, 0.60))
	var steel := MATERIALS.metal(Color(0.30, 0.34, 0.38))
	var timber := MATERIALS.wood(Color(0.45, 0.32, 0.21))
	for room in [[6.0, 18.0, 12.0, tile, "SHOWERS"], [22.0, 38.0, 30.0, wall, "WORKSHOP"]]:
		var from: float = room[0]
		var to: float = room[1]
		var door: float = room[2]
		_box(Vector3(0.6, 3.6, to - from), Vector3(43.0, 1.8, (from + to) * 0.5), room[3], true)
		for z in [from, to]:
			_box(Vector3(23.0, 3.6, 0.5), Vector3(31.5, 1.8, z), room[3], true)
		for part in [[from, door - 2.0], [door + 2.0, to]]:
			_box(Vector3(0.6, 3.6, part[1] - part[0]), Vector3(20.0, 1.8, (part[0] + part[1]) * 0.5), room[3], true)
		_label(room[4], Vector3(19.6, 4.2, door), 80, Color(0.85, 0.95, 1.0))
	_box(Vector3(20.0, 0.04, 10.8), Vector3(32.0, 0.03, 12.0), tile, false)
	for index in range(10):
		var x := 24.0 + 1.7 * float(index)
		_box(Vector3(0.12, 2.3, 0.12), Vector3(x, 1.15, 6.5), steel, false)
		_box(Vector3(0.3, 0.12, 0.45), Vector3(x, 2.3, 6.75), steel, false)
	for row in range(4):
		for bench in range(3):
			var at := Vector3(26.4 + 4.8 * float(bench), 0.0, 27.6 + 3.2 * float(row))
			_box(Vector3(2.2, 0.12, 0.9), at + Vector3(0, 0.9, 0), timber, true)
			_box(Vector3(2.0, 0.85, 0.12), at + Vector3(0, 0.45, 0.3), steel, false)
			_box(Vector3(0.5, 0.25, 0.3), at + Vector3(-0.4, 1.1, 0), steel, false)


func _build_yard() -> void:
	var court := MATERIALS.flat(Color(0.55, 0.26, 0.16), 0.9)
	var grass := MATERIALS.flat(Color(0.22, 0.34, 0.16), 0.95)
	var line := MATERIALS.flat(Color(0.92, 0.92, 0.88), 0.8)
	var steel := MATERIALS.metal(Color(0.22, 0.25, 0.28))
	var black := MATERIALS.flat(Color(0.04, 0.04, 0.05), 0.5)
	var timber := MATERIALS.wood(Color(0.46, 0.33, 0.22))
	_box(Vector3(34.0, 0.02, 20.0), Vector3(0, 0.02, -20.0), grass, false)
	_box(Vector3(16.0, 0.03, 14.0), Vector3(28.0, 0.025, -18.0), court, false)
	for offset in [-8.0, 0.0, 8.0]:
		_box(Vector3(0.12, 0.02, 14.0), Vector3(28.0 + offset, 0.05, -18.0), line, false)
	for offset in [-7.0, 7.0]:
		_box(Vector3(16.0, 0.02, 0.12), Vector3(28.0, 0.05, -18.0 + offset), line, false)
	_box(Vector3(0.2, 3.2, 0.2), Vector3(36.6, 1.6, -18.0), steel, true)
	_box(Vector3(0.1, 1.1, 1.8), Vector3(36.4, 3.4, -18.0), line, false)
	_box(Vector3(0.7, 0.06, 0.7), Vector3(35.9, 3.0, -18.0), MATERIALS.flat(Color(0.95, 0.4, 0.08), 0.4), false)
	for index in range(4):
		var z := -23.0 + 3.0 * float(index)
		_box(Vector3(1.8, 0.18, 0.5), Vector3(-33.0, 0.5, z), black, true)
		_box(Vector3(0.08, 0.08, 2.2), Vector3(-33.8, 1.15, z), steel, false)
		for side in [-1.0, 1.0]:
			_box(Vector3(0.14, 0.6, 0.14), Vector3(-33.8, 0.6, z + side * 0.6), steel, false)
			_box(Vector3(0.14, 0.55, 0.55), Vector3(-33.8, 1.15, z + side), black, false)
	for x in [-20.0, -8.0, 8.0, 20.0]:
		_box(Vector3(3.0, 0.14, 0.6), Vector3(x, 0.55, -38.0), timber, true)
		_box(Vector3(3.0, 0.6, 0.12), Vector3(x, 1.0, -38.4), timber, false)
		Seating.add(self, ORIGIN + Vector3(x, 0.62, -38.0), Vector3(0, 0, 1), 3.0, 0.6)


## The city-side gatehouse on the old prison plot.
static func build_gatehouse() -> Node3D:
	var house := Node3D.new()
	house.name = "PrisonGatehouse"
	var body := StaticBody3D.new()
	house.add_child(body)
	var pieces := [
		[Vector3(30.0, 6.0, 20.0), Vector3(-80.0, 3.0, 120.0), MATERIALS.concrete(Color(0.52, 0.55, 0.56)), true],
		[Vector3(6.0, 4.2, 0.2), Vector3(-80.0, 2.1, 109.95), MATERIALS.metal(Color(0.16, 0.19, 0.22)), false],
		[Vector3(31.0, 0.6, 21.0), Vector3(-80.0, 6.3, 120.0), MATERIALS.metal(Color(0.20, 0.23, 0.26)), false],
	]
	for piece in pieces:
		var mesh := MeshInstance3D.new()
		var box := Shapes.box(piece[0])
		mesh.mesh = box
		mesh.material_override = piece[2]
		mesh.position = piece[1]
		house.add_child(mesh)
		if piece[3]:
			var shape := CollisionShape3D.new()
			var solid := BoxShape3D.new()
			solid.size = piece[0]
			shape.shape = solid
			shape.position = piece[1]
			body.add_child(shape)
	var sign := Label3D.new()
	sign.text = "CORRECTIONAL FACILITY\nVISITORS AND BAIL"
	sign.position = Vector3(-80.0, 5.2, 109.8)
	sign.rotation.y = PI
	sign.font_size = 90
	house.add_child(sign)
	return house


# Builds the sliding cell doors.
func build_gates(parent: Node3D) -> void:
	var steel := MATERIALS.metal(Color(0.34, 0.38, 0.42))
	for cell in range(CELL_COUNT + 1): # The last is the holding cell.
		var gate := StaticBody3D.new()
		gate.name = "CellDoor_%d" % (cell + 1)
		gate.position = ORIGIN + Vector3(cell_side(cell) * 12.05, cell_height(cell), cell_z(cell))
		parent.add_child(gate)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.14, 3.0, 1.5)
		shape.shape = box
		shape.position.y = 1.5
		gate.add_child(shape)
		var panel := MultiMeshInstance3D.new()
		var pieces: Array[Transform3D] = []
		for i in range(6):
			pieces.append(Transform3D(Basis.from_scale(Vector3(0.07, 2.9, 0.07)), Vector3(0, 1.45, -0.7 + 0.28 * float(i))))
		for rail in [0.12, 1.45, 2.85]:
			pieces.append(Transform3D(Basis.from_scale(Vector3(0.09, 0.09, 1.5)), Vector3(0, rail, 0)))
		panel.multimesh = _multimesh(pieces, steel)
		panel.visibility_range_end = 110.0
		gate.add_child(panel)
		_gates.append({"node": gate, "shape": shape, "closed": gate.position, "open": false})


func apply_phase(phase: Dictionary, immediately := false) -> void:
	_phase_serial += 1
	if is_instance_valid(_sign):
		_sign.text = str(phase.get("name", ""))
	var open := bool(phase.get("cells_open", false))
	if not open and not immediately:
		var serial := _phase_serial
		await get_tree().create_timer(LOCKUP_GRACE, false, true).timeout
		if serial != _phase_serial:
			return
	_phase_open = open
	for cell in _gates.size():
		_set_gate(cell, open or _transfers.has(cell))


func set_transfer(cell: int, open: bool) -> void:
	if open:
		_transfers[cell] = true
	else:
		_transfers.erase(cell)
	if cell < _gates.size():
		_set_gate(cell, open or _phase_open)


func _set_gate(cell: int, open: bool) -> void:
	var gate: Dictionary = _gates[cell]
	gate.open = open
	var node: Node3D = gate.node
	node.position = gate.closed + (Vector3(0.14, 0.0, 1.45) if open else Vector3.ZERO)
	(gate.shape as CollisionShape3D).set_deferred("disabled", open)


func doors_open() -> bool:
	return _phase_open


func door_open(cell: int) -> bool:
	return cell >= 0 and cell < _gates.size() and bool(_gates[cell].open)


# All fixed boxes are drawn in one batch per material, which keeps phones fast.
func _box(size: Vector3, at: Vector3, material: Material, solid: bool) -> void:
	if not _batches.has(material):
		var list: Array[Transform3D] = []
		_batches[material] = list
	_batches[material].append(Transform3D(Basis.from_scale(size), ORIGIN + at))
	if solid:
		_collider(size, at)

func _collider(size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	shape_node.position = ORIGIN + at
	_solids.add_child(shape_node)
	return shape_node

func _ramp(from: Vector3, to: Vector3, width: float) -> void:
	var run := to - from
	var angle := atan2(run.y, run.z)
	var normal := Vector3(0.0, cos(angle), -sin(angle))
	var shape := _collider(Vector3(width, 0.2, run.length()), (from + to) * 0.5 - normal * 0.1)
	shape.rotation.x = -angle

static func _multimesh(pieces: Array[Transform3D], material: Material) -> MultiMesh:
	var mesh := BoxMesh.new()
	mesh.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = pieces.size()
	for i in pieces.size():
		multi.set_instance_transform(i, pieces[i])
	return multi

func _flush_batches() -> void:
	for material in _batches:
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = _multimesh(_batches[material], material)
		add_child(instance)
	_batches.clear()

func _label(text: String, at: Vector3, font_size: int, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = ORIGIN + at
	label.font_size = font_size
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.visibility_range_end = 70.0
	add_child(label)
	return label
