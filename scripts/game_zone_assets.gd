extends Node

signal assets_updated
signal download_status_changed(message: String)

const CACHE_DIR := "user://game_zone/taxis"
const TAXI_IDS := ["yellow-city-cab", "cream-saloon-taxi", "hybrid-taxi", "black-suv-cab", "electric-taxi", "crossover-taxi"]
const TAXIS := {
	"yellow-city-cab": "https://vinish-models.pages.dev/taxis/yellow-city-cab.glb",
	"cream-saloon-taxi": "https://vinish-models.pages.dev/taxis/cream-saloon-taxi.glb",
	"hybrid-taxi": "https://vinish-models.pages.dev/taxis/hybrid-taxi.glb",
	"black-suv-cab": "https://vinish-models.pages.dev/taxis/black-suv-cab.glb",
	"electric-taxi": "https://vinish-models.pages.dev/taxis/electric-taxi.glb",
	"crossover-taxi": "https://vinish-models.pages.dev/taxis/crossover-taxi.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _active_id := ""
var _finished := false
var _downloaded := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 60.0
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
	for taxi_id in TAXI_IDS:
		if not FileAccess.file_exists(_cache_path(taxi_id)):
			_queue.append(taxi_id)
		else:
			_downloaded += 1
	_finished = _queue.is_empty()
	if _finished:
		assets_updated.emit()
	else:
		download_status_changed.emit("Preparing licensed taxi models…")
		_download_next()

func _cache_path(taxi_id: String) -> String:
	return CACHE_DIR + "/" + taxi_id + ".glb"

func _download_next() -> void:
	if _queue.is_empty():
		_finished = true
		download_status_changed.emit("Taxi models ready (%d/6)." % _downloaded)
		assets_updated.emit()
		return
	_active_id = _queue.pop_front()
	download_status_changed.emit("Downloading taxi models (%d/6)…" % _downloaded)
	var error := _http.request(str(TAXIS[_active_id]))
	if error != OK:
		push_warning("Could not start taxi model download: " + _active_id)
		call_deferred("_download_next")

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 10000:
		var file := FileAccess.open(_cache_path(_active_id), FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
			_downloaded += 1
			assets_updated.emit()
		else:
			push_warning("Could not cache taxi model: " + _active_id)
	else:
		push_warning("Taxi model download failed (%s): result=%d, HTTP=%d" % [_active_id, result, response_code])
	_download_next()

func get_taxi_model(taxi_index: int = 0) -> Node3D:
	if TAXI_IDS.is_empty():
		return null
	var taxi_id := str(TAXI_IDS[posmod(taxi_index, TAXI_IDS.size())])
	var path := _cache_path(taxi_id)
	if not FileAccess.file_exists(path):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_warning("Could not import taxi model %s (error %d)." % [taxi_id, error])
		return null
	return document.generate_scene(state)

func get_status() -> String:
	if _finished:
		return "Taxi models ready"
	return "Downloading taxi models (%d/6)" % _downloaded
