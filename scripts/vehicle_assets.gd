extends Node

signal assets_updated
signal downloads_finished
signal download_status_changed(message: String)

const CACHE_DIR := "user://vehicles"
const VEHICLES := {
	"executive_sedan": "https://models.vinish.dev/realistic-cars/executive-sedan.glb",
	"luxury_suv": "https://models.vinish.dev/realistic-cars/luxury-suv.glb",
	"boxy_off_roader": "https://models.vinish.dev/realistic-cars/boxy-off-roader.glb",
	"rear_engine_sports_coupe": "https://models.vinish.dev/realistic-cars/rear-engine-sports-coupe.glb",
	"retro_city_car": "https://models.vinish.dev/realistic-cars/retro-city-car.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _active_id := ""
var _finished := false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	_http.body_size_limit = 8 * 1024 * 1024
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
	for asset_id in VEHICLES:
		if not FileAccess.file_exists(_cache_path(asset_id)):
			_queue.append(asset_id)
	_finished = _queue.is_empty()
	if _finished:
		assets_updated.emit()
		downloads_finished.emit()
	else:
		download_status_changed.emit("Preparing high-detail vehicle models…")
		_download_next()

func _cache_path(asset_id: String) -> String:
	return CACHE_DIR + "/" + asset_id + ".glb"

func _download_next() -> void:
	if _queue.is_empty():
		_finished = true
		download_status_changed.emit("High-detail vehicle models ready.")
		assets_updated.emit()
		downloads_finished.emit()
		return
	_active_id = _queue.pop_front()
	download_status_changed.emit("Downloading realistic vehicle models…")
	var error := _http.request(str(VEHICLES[_active_id]))
	if error != OK:
		push_warning("Could not start vehicle model download: " + _active_id)
		call_deferred("_download_next")

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 100000:
		var file := FileAccess.open(_cache_path(_active_id), FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
			assets_updated.emit()
		else:
			push_warning("Could not cache vehicle model: " + _active_id)
	else:
		push_warning("Vehicle model download failed (%s): result=%d, HTTP=%d" % [_active_id, result, response_code])
	_download_next()

func has_vehicle(asset_id: String) -> bool:
	return VEHICLES.has(asset_id) and FileAccess.file_exists(_cache_path(asset_id))

func get_vehicle_model(asset_id: String) -> Node3D:
	if not has_vehicle(asset_id):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(_cache_path(asset_id)), state)
	if error != OK:
		push_warning("Could not import cached vehicle model %s (error %d)." % [asset_id, error])
		return null
	return document.generate_scene(state)

func is_ready() -> bool:
	return _finished


func get_status() -> String:
	if _finished:
		return "High-detail vehicle models ready"
	return "Downloading realistic vehicle models"


func collect_vehicle_wheels(root: Node) -> Array[Node3D]:
	var result: Array[Node3D] = []
	_collect_vehicle_wheels_recursive(root, result)
	return result


func _collect_vehicle_wheels_recursive(node: Node, result: Array[Node3D]) -> void:
	if node is Node3D and str(node.name).begins_with("Wheel_"):
		result.append(node as Node3D)
	for child in node.get_children():
		_collect_vehicle_wheels_recursive(child, result)


func apply_vehicle_paint(root: Node, tint: Color) -> void:
	if root is MeshInstance3D:
		var mesh_instance := root as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source_material := mesh_instance.get_active_material(surface_index)
				if source_material != null and source_material.resource_name.to_lower().contains("paint"):
					var paint_material := source_material.duplicate() as StandardMaterial3D
					if paint_material != null:
						paint_material.albedo_color = tint
						mesh_instance.set_surface_override_material(surface_index, paint_material)
	for child in root.get_children():
		apply_vehicle_paint(child, tint)
