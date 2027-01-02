extends Node3D

# The outer ring of the city: four new districts, named streets and venues.

const MATERIALS = preload("res://scripts/material_library.gd")
const DECOR = preload("res://scripts/interior_decor.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")

const STREET_NAMES_X := {-140: "Sunset Boulevard", -100: "Ringway West", -60: "Cedar Street", -30: "Palm Street", 0: "Unity Avenue", 30: "Market Road", 60: "Banker's Row", 100: "Ringway East", 140: "Dockside Road"}
const STREET_NAMES_Z := {-140: "Silicon Way", -100: "Ringway North", -60: "Heritage Street", -30: "Library Lane", 0: "Freedom Way", 30: "Riverside Drive", 60: "Campus Road", 100: "Ringway South", 140: "Garden Crescent"}
const VENUE_WIDTH := 16.0
const VENUE_DEPTH := 13.0

signal built

var is_built := false
var window_glass: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


static func venue_locations() -> Array:
	var result: Array = []
	for location in MAP_SCRIPT.LOCATIONS:
		if bool(location.get("venue", false)):
			result.append(location)
	return result


func _ready() -> void:
	name = "DistrictExpansion"
	_rng.seed = 20261226
	if window_glass == null:
		window_glass = StandardMaterial3D.new()
		window_glass.albedo_color = Color(0.10, 0.22, 0.30)
		window_glass.metallic = 0.6
		window_glass.roughness = 0.12
		window_glass.emission_enabled = true
		window_glass.emission = Color(1.0, 0.78, 0.45)
		window_glass.emission_energy_multiplier = 0.0
	_build_street_signs()
	await Breather.rest(self)
	_build_sidewalks()
	var taken: Array[Vector2] = []
	for location in venue_locations():
		await Breather.rest(self)
		_build_venue(location)
		taken.append(location.building_position)
	await _fill_blocks(taken)
	DECOR.cull_small_props(self)
	is_built = true
	built.emit()


func _build_sidewalks() -> void:
	var paving := preload("res://scripts/visual_style.gd").paving(Color(0.56, 0.54, 0.51))
	for road in MAP_SCRIPT.ROAD_GRID:
		if is_zero_approx(road):
			continue
		for side in [-4.5, 4.5]:
			for piece in RoadRouter.between_crossings(-178.0, 178.0):
				_box(Vector3(piece[1] - piece[0], 0.04, 1.8), Vector3((piece[0] + piece[1]) * 0.5, 0.02, road + side), paving, false)
				_box(Vector3(1.8, 0.04, piece[1] - piece[0]), Vector3(road + side, 0.02, (piece[0] + piece[1]) * 0.5), paving, false)


func _build_street_signs() -> void:
	var pole := MATERIALS.metal(Color(0.3, 0.33, 0.36))
	var plate := MATERIALS.flat(Color(0.05, 0.28, 0.18), 0.5)
	for x in STREET_NAMES_X:
		for z in [-140, -100, 100, 140]:
			var at := Vector3(float(x) + RoadRouter.city_half_width(x) + 1.1, 0.0, float(z) + RoadRouter.city_half_width(z) + 1.1)
			_box(Vector3(0.12, 3.2, 0.12), at + Vector3(0, 1.6, 0), pole, false)
			_box(Vector3(2.8, 0.75, 0.08), at + Vector3(0, 3.4, 0), plate, false)
			var label := Label3D.new()
			label.text = "%s\n%s" % [STREET_NAMES_X[x], STREET_NAMES_Z[z]]
			label.font_size = 40
			label.pixel_size = 0.006
			label.position = at + Vector3(0, 3.4, 0.06)
			label.visibility_range_end = 45.0
			add_child(label)


func _build_venue(location: Dictionary) -> void:
	var centre: Vector2 = location.building_position
	var accent: Color = location.get("color", Color(0.4, 0.3, 0.6))
	var room := Node3D.new()
	room.name = "Venue_" + str(location.id)
	room.position = Vector3(centre.x, 0.0, centre.y)
	add_child(room)
	BuildingBlocks.add(self, centre, Vector2(VENUE_WIDTH + 0.4, VENUE_DEPTH + 0.4))
	var half_w := VENUE_WIDTH * 0.5
	var half_d := VENUE_DEPTH * 0.5
	var wall := MATERIALS.brick(accent.lightened(0.2))
	var trim := MATERIALS.concrete(Color(0.86, 0.85, 0.82))
	DECOR.box(room, Vector3(VENUE_WIDTH, 0.06, VENUE_DEPTH), Vector3(0, 0.03, 0), MATERIALS.concrete(Color(0.5, 0.5, 0.5)))
	DECOR.box(room, Vector3(VENUE_WIDTH, 5.4, 0.4), Vector3(0, 2.7, -half_d), wall, true)
	for side in [-1.0, 1.0]:
		DECOR.box(room, Vector3(0.4, 5.4, VENUE_DEPTH), Vector3(side * half_w, 2.7, 0), wall, true)
		DECOR.box(room, Vector3(5.6, 1.0, 0.4), Vector3(side * 5.2, 0.5, half_d), wall, true)
		DECOR.box(room, Vector3(5.4, 3.2, 0.08), Vector3(side * 5.2, 2.6, half_d), MATERIALS.flat(Color(0.55, 0.8, 0.9, 0.24), 0.08, 0.3), true)
		DECOR.box(room, Vector3(0.45, 5.4, 0.55), Vector3(side * 2.3, 2.7, half_d), trim, true)
	DECOR.box(room, Vector3(VENUE_WIDTH + 0.8, 1.2, 0.6), Vector3(0, 4.8, half_d), trim)
	DECOR.box(room, Vector3(VENUE_WIDTH + 0.4, 0.2, 1.9), Vector3(0, 4.1, half_d + 0.8), MATERIALS.fabric(accent))
	# Roof has no collision so the chase camera can look down into the room.
	DECOR.box(room, Vector3(VENUE_WIDTH + 0.6, 0.3, VENUE_DEPTH + 0.6), Vector3(0, 5.55, 0), MATERIALS.concrete(Color(0.24, 0.26, 0.29)))
	var sign := Label3D.new()
	sign.text = str(location.name).to_upper()
	sign.font_size = 96
	sign.pixel_size = 0.008
	sign.position = Vector3(0, 4.8, half_d + 0.34)
	sign.modulate = accent.darkened(0.45)
	room.add_child(sign)
	DECOR.dress_room(room, VENUE_WIDTH, VENUE_DEPTH, 0.0, accent, location.building_type in ["restaurant", "hotel", "library", "club"])
	var light := OmniLight3D.new()
	light.position = Vector3(0, 4.0, 0)
	light.light_color = Color(1.0, 0.9, 0.76)
	light.light_energy = 0.9
	light.omni_range = 11.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 40.0
	light.distance_fade_length = 10.0
	room.add_child(light)
	_furnish(room, str(location.building_type), accent)


func _furnish(room: Node3D, kind: String, accent: Color) -> void:
	var timber := MATERIALS.wood(Color(0.42, 0.28, 0.17))
	var metal := MATERIALS.metal(Color(0.35, 0.38, 0.42))
	var cloth := MATERIALS.fabric(accent)
	var white := MATERIALS.flat(Color(0.92, 0.92, 0.9), 0.4)
	var black := MATERIALS.flat(Color(0.05, 0.05, 0.06), 0.35)
	# Service counter with register, common to every venue.
	DECOR.box(room, Vector3(5.0, 1.05, 0.9), Vector3(0, 0.75, -4.3), timber, true)
	DECOR.box(room, Vector3(5.2, 0.1, 1.05), Vector3(0, 1.32, -4.3), white)
	DECOR.box(room, Vector3(0.5, 0.35, 0.4), Vector3(1.6, 1.55, -4.3), black)
	match kind:
		"gym":
			for x in [-6.0, -3.4, 3.4, 6.0]:
				DECOR.box(room, Vector3(0.9, 0.25, 2.2), Vector3(x, 0.35, -0.8), black, true)
				DECOR.box(room, Vector3(0.9, 1.1, 0.15), Vector3(x, 1.0, -1.85), metal)
			for x in [-6.0, 6.0]:
				DECOR.box(room, Vector3(0.6, 0.2, 1.8), Vector3(x, 0.75, 2.4), cloth, true)
				DECOR.box(room, Vector3(2.0, 0.08, 0.08), Vector3(x, 1.5, 1.7), metal)
				for side in [-1.0, 1.0]:
					DECOR.box(room, Vector3(0.14, 0.6, 0.6), Vector3(x + side * 0.9, 1.5, 1.7), black)
		"restaurant":
			for x in [-5.2, 5.2]:
				for z in [-1.8, 2.0]:
					DECOR.cylinder(room, 0.85, 0.08, Vector3(x, 1.0, z), white)
					DECOR.box(room, Vector3(0.18, 0.8, 0.18), Vector3(x, 0.6, z), metal, true)
					DECOR.cylinder(room, 0.08, 0.3, Vector3(x, 1.18, z), MATERIALS.glow(Color(1.0, 0.7, 0.3), 1.2))
					for side in [-1.0, 1.0]:
						DECOR.box(room, Vector3(0.65, 0.12, 0.65), Vector3(x + side * 1.25, 0.65, z), cloth, true)
						DECOR.box(room, Vector3(0.12, 0.8, 0.65), Vector3(x + side * 1.56, 1.05, z), timber)
		"cinema":
			DECOR.box(room, Vector3(10.0, 3.2, 0.1), Vector3(0, 2.9, -6.2), MATERIALS.glow(Color(0.55, 0.72, 0.95), 0.9))
			for row in range(4):
				for x in [-6.0, -4.6, -3.2, 3.2, 4.6, 6.0]:
					var z := -2.4 + float(row) * 1.6
					DECOR.box(room, Vector3(1.1, 0.5, 0.8), Vector3(x, 0.5, z), cloth, true)
					DECOR.box(room, Vector3(1.1, 0.9, 0.18), Vector3(x, 1.1, z + 0.45), cloth)
		"hotel":
			for x in [-5.4, 5.4]:
				DECOR.box(room, Vector3(3.6, 0.55, 1.3), Vector3(x, 0.5, 0.4), cloth, true)
				DECOR.box(room, Vector3(3.6, 1.0, 0.3), Vector3(x, 1.0, -0.3), cloth)
				DECOR.box(room, Vector3(1.6, 0.4, 0.9), Vector3(x, 0.45, 2.3), timber, true)
			for key in range(18):
				DECOR.box(room, Vector3(0.2, 0.3, 0.06), Vector3(-1.9 + float(key % 9) * 0.48, 2.4 + float(key / 9) * 0.5, -6.26), MATERIALS.metal(Color(0.8, 0.65, 0.3)))
		"library", "mall":
			for x in [-6.2, -3.8, 3.8, 6.2]:
				DECOR.box(room, Vector3(0.5, 2.6, 5.0), Vector3(x, 1.5, -1.0), timber, true)
				for level in range(4):
					for item in range(9):
						var tint := Color.from_hsv(fmod(float(item * 7 + level * 3) * 0.071, 1.0), 0.6, 0.72)
						DECOR.box(room, Vector3(0.66, 0.38, 0.34), Vector3(x, 0.55 + float(level) * 0.62, -3.1 + float(item) * 0.52), MATERIALS.flat(tint, 0.7))
		"club":
			for x in range(-3, 4):
				for z in range(-1, 3):
					DECOR.box(room, Vector3(1.0, 0.06, 1.0), Vector3(float(x) * 1.1, 0.27, float(z) * 1.1), MATERIALS.glow(Color.from_hsv(fmod(float(x * 3 + z * 5) * 0.11 + 1.0, 1.0), 0.8, 0.75), 0.9))
			for x in [-6.3, 6.3]:
				DECOR.box(room, Vector3(1.2, 2.2, 1.0), Vector3(x, 1.3, -4.8), black, true)
				DECOR.cylinder(room, 0.35, 0.2, Vector3(x, 1.6, -4.2), metal)
				DECOR.box(room, Vector3(1.2, 0.6, 4.0), Vector3(x, 0.55, 1.0), cloth, true)
		"fire", "police", "arcade":
			for x in [-5.6, -3.6, 3.6, 5.6]:
				if kind == "arcade":
					DECOR.box(room, Vector3(1.1, 2.0, 0.9), Vector3(x, 1.2, -2.0), cloth, true)
					DECOR.box(room, Vector3(0.85, 0.65, 0.06), Vector3(x, 1.65, -1.52), MATERIALS.glow(Color(0.2, 0.9, 0.8), 1.2))
				else:
					DECOR.box(room, Vector3(1.6, 0.1, 0.9), Vector3(x, 1.0, -1.0), timber, true)
					DECOR.box(room, Vector3(0.7, 0.45, 0.06), Vector3(x, 1.32, -1.25), MATERIALS.glow(Color(0.2, 0.55, 0.8), 0.8))
					DECOR.box(room, Vector3(0.7, 0.12, 0.7), Vector3(x, 0.6, 0.0), black, true)
			for locker in range(8):
				DECOR.box(room, Vector3(0.7, 2.0, 0.5), Vector3(-7.4, 1.2, -4.6 + float(locker) * 0.75), MATERIALS.metal(accent), true)


func _fill_blocks(taken: Array[Vector2]) -> void:
	var centres_outer := [-160.0, -120.0, -80.0, -45.0, -16.0, 16.0, 45.0, 80.0, 120.0, 160.0]
	for x in centres_outer:
		for z in centres_outer:
			await Breather.rest(self)
			if maxf(absf(x), absf(z)) < 100.0:
				continue
			var spot := Vector2(x, z)
			var blocked := PrisonComplex.GATEHOUSE_RECT.grow(8.0).has_point(spot)
			for venue in taken:
				if absf(venue.x - x) < 14.0 and absf(venue.y - z) < 14.0:
					blocked = true
			if blocked:
				continue
			if x > 100.0:
				_harbor_block(Vector3(x, 0, z))
			elif x < -100.0:
				_suburb_block(Vector3(x, 0, z))
			elif z < -100.0:
				_tower(Vector3(x, 0, z))
			elif _rng.randf() < 0.4:
				_park_block(Vector3(x, 0, z))
			else:
				_suburb_block(Vector3(x, 0, z))


func _tower(at: Vector3) -> void:
	var height := _rng.randf_range(12.0, 30.0)
	var tint := Color.from_hsv(_rng.randf_range(0.5, 0.65), _rng.randf_range(0.08, 0.25), _rng.randf_range(0.6, 0.85))
	var size := Vector3(11.0, height, 11.0)
	_box(size, at + Vector3(0, height * 0.5, 0), MATERIALS.concrete(tint), true)
	_box(Vector3(11.6, 0.6, 11.6), at + Vector3(0, height + 0.3, 0), MATERIALS.concrete(Color(0.2, 0.22, 0.25)), false)
	_box(Vector3(3.0, 1.4, 3.0), at + Vector3(2.0, height + 1.3, -2.0), MATERIALS.metal(Color(0.4, 0.43, 0.47)), false)
	_box(Vector3(3.4, 2.8, 0.15), at + Vector3(0, 1.4, 5.55), MATERIALS.flat(Color(0.05, 0.1, 0.14), 0.15, 0.5), false)
	_windows(at, size)


func _windows(at: Vector3, size: Vector3) -> void:
	var transforms: Array[Transform3D] = []
	var floor_y := 3.8
	while floor_y < size.y - 1.0:
		var offset := -3.9
		while offset <= 3.95:
			for side in [-1.0, 1.0]:
				transforms.append(Transform3D(Basis(), at + Vector3(offset, floor_y, side * (size.z * 0.5 + 0.03))))
				transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(side * (size.x * 0.5 + 0.03), floor_y, offset)))
			offset += 1.95
		floor_y += 2.6
	var quad := Shapes.box(Vector3(1.25, 1.55, 0.05))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = quad
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = window_glass
	instance.visibility_range_end = 150.0
	add_child(instance)


func _harbor_block(at: Vector3) -> void:
	if _rng.randf() < 0.5:
		var tint := Color.from_hsv(_rng.randf(), 0.25, 0.62)
		_box(Vector3(14.0, 6.0, 12.0), at + Vector3(0, 3.0, 0), MATERIALS.brick(tint), true)
		_box(Vector3(14.6, 0.5, 12.6), at + Vector3(0, 6.25, 0), MATERIALS.metal(Color(0.32, 0.35, 0.38)), false)
		_box(Vector3(4.0, 4.0, 0.2), at + Vector3(0, 2.0, 6.05), MATERIALS.metal(Color(0.22, 0.24, 0.27)), false)
		_windows(at, Vector3(14.0, 6.0, 12.0))
		return
	for index in range(7):
		var tint := Color.from_hsv(_rng.randf(), 0.65, 0.6)
		var spot := Vector3(-4.5 + float(index % 3) * 4.5, 1.3 + float(index / 6) * 2.6, -3.0 + float((index % 6) / 3) * 6.0)
		_box(Vector3(3.8, 2.5, 5.4), at + spot, MATERIALS.metal(tint), true)
		for rib in range(6):
			_box(Vector3(3.9, 2.4, 0.12), at + spot + Vector3(0, 0, -2.2 + float(rib) * 0.88), MATERIALS.metal(tint.darkened(0.25)), false)


func _suburb_block(at: Vector3) -> void:
	_box(Vector3(20.0, 0.05, 20.0), at + Vector3(0, 0.025, 0), MATERIALS.concrete(Color(0.34, 0.52, 0.27)), false)
	for side in [-1.0, 1.0]:
		var house := at + Vector3(side * 5.2, 0, _rng.randf_range(-3.0, 3.0))
		var tint := Color.from_hsv(_rng.randf(), 0.28, 0.85)
		_box(Vector3(7.0, 3.6, 7.0), house + Vector3(0, 1.8, 0), MATERIALS.brick(tint), true)
		var roof := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(7.8, 2.4, 7.8)
		roof.mesh = prism
		roof.material_override = MATERIALS.brick(Color(0.55, 0.22, 0.16))
		roof.position = house + Vector3(0, 4.8, 0)
		add_child(roof)
		_box(Vector3(1.2, 2.2, 0.12), house + Vector3(0, 1.1, 3.55), MATERIALS.wood(Color(0.36, 0.22, 0.12)), false)
		for window_x in [-2.2, 2.2]:
			_box(Vector3(1.5, 1.2, 0.1), house + Vector3(window_x, 2.0, 3.55), window_glass, false)
	_tree(at + Vector3(0, 0, 7.5))
	_tree(at + Vector3(0, 0, -7.5))


func _park_block(at: Vector3) -> void:
	_box(Vector3(20.0, 0.05, 24.0), at + Vector3(0, 0.025, 0), MATERIALS.concrete(Color(0.30, 0.50, 0.24)), false)
	_box(Vector3(3.0, 0.03, 24.0), at + Vector3(0, 0.07, 0), MATERIALS.tile(Color(0.72, 0.66, 0.54)), false)
	DECOR.cylinder(self, 3.0, 0.6, at + Vector3(5.5, 0.3, 0), MATERIALS.concrete(Color(0.75, 0.76, 0.74)))
	DECOR.cylinder(self, 2.6, 0.1, at + Vector3(5.5, 0.62, 0), MATERIALS.flat(Color(0.25, 0.6, 0.75), 0.05, 0.4))
	DECOR.cylinder(self, 0.25, 2.0, at + Vector3(5.5, 1.3, 0), MATERIALS.concrete(Color(0.8, 0.8, 0.78)))
	for z in [-7.0, 0.0, 7.0]:
		_tree(at + Vector3(-6.0, 0, z))
		_box(Vector3(0.6, 0.12, 2.2), at + Vector3(-2.2, 0.55, z), MATERIALS.wood(Color(0.5, 0.33, 0.18)), true)


func _tree(at: Vector3) -> void:
	DECOR.cylinder(self, 0.25, 2.6, at + Vector3(0, 1.3, 0), MATERIALS.wood(Color(0.33, 0.22, 0.14)))
	for index in range(3):
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.5 - 0.3 * index
		sphere.height = sphere.radius * 1.7
		sphere.radial_segments = 12
		sphere.rings = 6
		crown.mesh = sphere
		crown.material_override = MATERIALS.flat(Color(0.11 + 0.03 * index, 0.33 + 0.05 * index, 0.15), 0.95)
		crown.position = at + Vector3(0, 3.0 + 0.9 * index, 0)
		crown.visibility_range_end = 120.0
		add_child(crown)


func _box(size: Vector3, at: Vector3, material: Material, solid: bool) -> void:
	DECOR.box(self, size, at, material, solid)
