extends SceneTree

const CONVERSATION_PERFORMANCE := preload("res://scripts/conversation_performance.gd")
const CHARACTER_IDS := [
	"casual-man", "casual-woman", "business-man", "business-woman",
	"construction-worker", "soldier", "doctor", "runner-woman"
]
const TAXI_IDS := [
	"yellow-city-cab", "cream-saloon-taxi", "hybrid-taxi",
	"black-suv-cab", "electric-taxi", "crossover-taxi"
]
const TAXI_PROP_IDS := ["taxi-roof-sign", "taxi-meter", "taxi-rank-sign", "taxi-call-box", "taxi-rank-shelter", "taxi-rank"]
const TRAFFIC_IDS := [
	"race-car-01", "sports-car-01", "sedan-01", "taxi-01",
	"police-car-01", "hatchback-01", "rally-car-01", "suv-01",
	"pickup-truck-01", "delivery-van-01", "box-truck-01", "city-bus-01"
]
const CITY_IDS := [
	"road-straight", "road-crossroads", "road-t-junction", "road-bend",
	"sidewalk-block", "street-light", "traffic-signal", "fire-hydrant",
	"apartment-block-01", "apartment-block-02"
]
const STREET_IDS := [
	"bus-stop", "wheelie-bin", "dumpster", "litter-bin", "parking-meter",
	"stop-sign", "yield-sign", "speed-limit-sign", "street-name-sign",
	"road-works-sign", "road-barrier", "street-bollard", "bike-rack",
	"bicycle", "kick-scooter", "vending-machine", "food-cart",
	"utility-pole", "billboard", "manhole-cover"
]

var failures: Array[String] = []
var warnings: Array[String] = []

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	for character_id in CHARACTER_IDS:
		var model := _load_glb("res://assets/characters/" + character_id + ".glb")
		if model == null:
			_fail("Could not import character " + character_id)
			continue
		var animation_player := _find_animation_player(model)
		if animation_player == null:
			_fail(character_id + " has no AnimationPlayer")
		else:
			var names := PackedStringArray()
			for animation_name in animation_player.get_animation_list():
				names.append(str(animation_name).to_lower())
			for required in ["idle", "walk", "run"]:
				var found := false
				for animation_name in names:
					if animation_name.contains(required):
						found = true
						break
				if not found:
					_fail(character_id + " is missing " + required + " animation")
		var skeleton := _find_skeleton(model)
		if skeleton == null or skeleton.get_bone_count() < 15:
			_fail(character_id + " has no valid humanoid skeleton")
		var facial_report := CONVERSATION_PERFORMANCE.get_facial_rig_report(model)
		print("FACIAL RIG ", character_id, ": ", facial_report)
		if not bool(facial_report.get("has_facial_controls", false)):
			warnings.append(character_id + " has no facial blend shapes or jaw/brow bones; dialogue will use available body/head gestures instead.")
		model.free()
	if failures.is_empty():
		print("PASS Godot import: eight character models and Idle/Walk/Run clips")
	for warning in warnings:
		push_warning(warning)

	for model_id in TAXI_IDS + TAXI_PROP_IDS + TRAFFIC_IDS:
		var model := _load_glb("res://assets/game_zone/" + model_id + ".glb")
		if model == null:
			_fail("Could not import vehicle " + model_id)
			continue
		if model_id in TAXI_IDS + TRAFFIC_IDS and _count_wheels(model) < 4:
			_fail(model_id + " has fewer than four wheel nodes")
		model.free()
	if failures.is_empty():
		print("PASS Godot import: all 18 vehicles and four-wheel rigs")

	for model_id in CITY_IDS + STREET_IDS:
		var model := _load_glb("res://assets/game_zone/" + model_id + ".glb")
		if model == null:
			_fail("Could not import environment model " + model_id)
		else:
			model.free()
	if failures.is_empty():
		print("PASS Godot import: all city kit and street prop models")

	var taxi_node := CharacterBody3D.new()
	taxi_node.set_script(load("res://scripts/taxi_service_vehicle.gd"))
	var test_route: Array[Vector3] = taxi_node.call("_build_road_route", Vector3(60.0, 0.0, -15.0), Vector3(0.0, 0.0, 0.0))
	if test_route.size() < 3 or test_route.front() != Vector3(60.0, 0.0, -15.0) or test_route.back() != Vector3.ZERO:
		_fail("Taxi route planner did not create a road-grid route to the destination")
	taxi_node.free()
	if failures.is_empty():
		print("PASS taxi route planner: Central Rank to district destination")

	for sound_id in [
		"city_traffic_loop", "engine_idle_loop", "engine_cruise_loop",
		"car_horn", "car_door_open", "car_door_close",
		"engine_start", "engine_turn_off"
	]:
		var sound_path: String = "res://assets/audio/" + str(sound_id) + ".ogg"
		if not ResourceLoader.exists(sound_path) or not (load(sound_path) is AudioStreamOggVorbis):
			_fail("Could not import OGG audio " + sound_id)
	if failures.is_empty():
		print("PASS Godot import: all city and vehicle OGG sounds")
	if failures.is_empty():
		print("ALL GODOT ASSET IMPORT TESTS PASSED")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _load_glb(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		return null
	return document.generate_scene(state)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _count_wheels(node: Node) -> int:
	var count: int = 0
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		for child in current.get_children():
			if str(child.name).to_lower().begins_with("wheel"):
				count += 1
			pending.append(child)
	return count

func _fail(message: String) -> void:
	failures.append(message)
