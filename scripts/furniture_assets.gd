extends Node

signal assets_updated
signal download_status_changed(message: String)

const CACHE_DIR := "user://furniture"
const FURNITURE := {
	"sofa": "https://models.vinish.dev/furniture/sofa.glb",
	"armchair": "https://models.vinish.dev/furniture/armchair.glb",
	"dining_table": "https://models.vinish.dev/furniture/dining-table.glb",
	"dining_chair": "https://models.vinish.dev/furniture/dining-chair.glb",
	"double_bed": "https://models.vinish.dev/furniture/double-bed.glb",
	"bookshelf": "https://models.vinish.dev/furniture/bookshelf.glb",
	"office_desk": "https://models.vinish.dev/furniture/office-desk.glb",
	"office_chair": "https://models.vinish.dev/furniture/office-chair.glb",
	"wardrobe": "https://models.vinish.dev/furniture/wardrobe.glb",
	"floor_lamp": "https://models.vinish.dev/furniture/floor-lamp.glb",
	"coffee_table": "https://models.vinish.dev/furniture/coffee-table.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _active_id := ""
var _finished := false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 45.0
	_http.body_size_limit = 2 * 1024 * 1024
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
	for asset_id in FURNITURE:
		if not FileAccess.file_exists(_cache_path(asset_id)):
			_queue.append(asset_id)
	_finished = _queue.is_empty()
	if _finished:
		assets_updated.emit()
	else:
		download_status_changed.emit("Waiting for vehicle models before furniture downloads…")
		if VehicleAssets.is_ready():
			_begin_downloads()
		else:
			VehicleAssets.downloads_finished.connect(_begin_downloads, CONNECT_ONE_SHOT)


func _begin_downloads() -> void:
	if _finished:
		assets_updated.emit()
		return
	download_status_changed.emit("Preparing detailed interior furniture…")
	_download_next()

func _cache_path(asset_id: String) -> String:
	return CACHE_DIR + "/" + asset_id + ".glb"

func _download_next() -> void:
	if _queue.is_empty():
		_finished = true
		download_status_changed.emit("Detailed interior furniture ready.")
		assets_updated.emit()
		return
	_active_id = _queue.pop_front()
	download_status_changed.emit("Downloading detailed interior furniture…")
	var error := _http.request(str(FURNITURE[_active_id]))
	if error != OK:
		push_warning("Could not start furniture model download: " + _active_id)
		call_deferred("_download_next")

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 20000:
		var file := FileAccess.open(_cache_path(_active_id), FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
			assets_updated.emit()
		else:
			push_warning("Could not cache furniture model: " + _active_id)
	else:
		push_warning("Furniture model download failed (%s): result=%d, HTTP=%d" % [_active_id, result, response_code])
	_download_next()

func has_furniture(asset_id: String) -> bool:
	return FURNITURE.has(asset_id) and FileAccess.file_exists(_cache_path(asset_id))

var _templates: Dictionary = {}


func get_furniture_model(asset_id: String) -> Node3D:
	if not _templates.has(asset_id):
		var template := _parse_furniture(asset_id)
		if template == null:
			return null
		_templates[asset_id] = template
	return (_templates[asset_id] as Node3D).duplicate() as Node3D


func _exit_tree() -> void:
	for template in _templates.values():
		(template as Node).free()
	_templates.clear()


func _parse_furniture(asset_id: String) -> Node3D:
	if not has_furniture(asset_id):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(_cache_path(asset_id)), state)
	if error != OK:
		push_warning("Could not import cached furniture model %s (error %d)." % [asset_id, error])
		return null
	return document.generate_scene(state)

func get_status() -> String:
	return "Detailed interior furniture ready" if _finished else "Downloading detailed interior furniture"
