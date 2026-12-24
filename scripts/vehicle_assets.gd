extends Node

signal model_ready(model_id: String)
signal download_status_changed(message: String)

const CACHE_DIR := "user://vehicles"
const MODELS := {
	"executive-sedan": "https://models.vinish.dev/realistic-cars/executive-sedan.glb",
	"sport-sedan": "https://models.vinish.dev/realistic-cars/sport-sedan.glb",
	"luxury-limousine": "https://models.vinish.dev/realistic-cars/luxury-limousine.glb",
	"boxy-off-roader": "https://models.vinish.dev/realistic-cars/boxy-off-roader.glb",
	"rear-engine-sports-coupe": "https://models.vinish.dev/realistic-cars/rear-engine-sports-coupe.glb",
	"muscle-coupe": "https://models.vinish.dev/realistic-cars/muscle-coupe.glb",
	"hot-hatchback": "https://models.vinish.dev/realistic-cars/hot-hatchback.glb",
	"electric-fastback": "https://models.vinish.dev/realistic-cars/electric-fastback.glb",
	"luxury-suv": "https://models.vinish.dev/realistic-cars/luxury-suv.glb",
	"grand-tourer": "https://models.vinish.dev/realistic-cars/grand-tourer.glb",
	"mid-engine-supercar": "https://models.vinish.dev/realistic-cars/mid-engine-supercar.glb",
	"retro-city-car": "https://models.vinish.dev/realistic-cars/retro-city-car.glb",
	"low-sedan": "https://models.vinish.dev/low-poly-cars/sedan-01.glb",
	"low-hatchback": "https://models.vinish.dev/low-poly-cars/hatchback-01.glb",
	"low-suv": "https://models.vinish.dev/low-poly-cars/suv-01.glb",
	"low-taxi": "https://models.vinish.dev/low-poly-cars/taxi-01.glb",
	"low-police": "https://models.vinish.dev/low-poly-cars/police-car-01.glb",
	"low-van": "https://models.vinish.dev/low-poly-cars/delivery-van-01.glb",
	"low-sports": "https://models.vinish.dev/low-poly-cars/sports-car-01.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _queued: Dictionary = {}
var _active_id := ""

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)

func _cache_path(model_id: String) -> String:
	return CACHE_DIR + "/" + model_id + ".glb"

func request_vehicle_model(model_id: String) -> void:
	if not MODELS.has(model_id) or FileAccess.file_exists(_cache_path(model_id)) or bool(_queued.get(model_id, false)) or _active_id == model_id:
		return
	_queue.append(model_id)
	_queued[model_id] = true
	download_status_changed.emit("Preparing vehicle model: " + model_id)
	if _active_id == "":
		call_deferred("_download_next")

func _download_next() -> void:
	if _active_id != "" or _queue.is_empty():
		return
	_active_id = _queue.pop_front()
	var error := _http.request(str(MODELS[_active_id]))
	if error != OK:
		push_warning("Could not start vehicle model download: " + _active_id)
		_queued.erase(_active_id)
		_active_id = ""
		call_deferred("_download_next")

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var finished_id := _active_id
	_active_id = ""
	_queued.erase(finished_id)
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 10000:
		var file := FileAccess.open(_cache_path(finished_id), FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
			download_status_changed.emit("Vehicle model ready: " + finished_id)
			model_ready.emit(finished_id)
		else:
			push_warning("Could not cache vehicle model: " + finished_id)
	else:
		push_warning("Vehicle model download failed (%s): result=%d, HTTP=%d" % [finished_id, result, response_code])
	call_deferred("_download_next")

func has_vehicle_model(model_id: String) -> bool:
	return FileAccess.file_exists(_cache_path(model_id))

func get_vehicle_model(model_id: String) -> Node3D:
	var path := _cache_path(model_id)
	if not FileAccess.file_exists(path):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_warning("Could not import vehicle model %s (error %d)." % [model_id, error])
		return null
	return document.generate_scene(state)

func get_status() -> String:
	return "Vehicle models cached: %d" % DirAccess.get_files_at(ProjectSettings.globalize_path(CACHE_DIR)).size()
