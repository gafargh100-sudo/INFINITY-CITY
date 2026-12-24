extends Node

signal assets_updated
signal asset_ready(character_id: String)
signal download_status_changed(message: String)

const CACHE_DIR := "user://characters"
const PEOPLE := {
	"casual-man": "https://models.vinish.dev/people/casual-man.glb",
	"casual-woman": "https://models.vinish.dev/people/casual-woman.glb",
	"business-man": "https://models.vinish.dev/people/business-man.glb",
	"business-woman": "https://models.vinish.dev/people/business-woman.glb",
	"construction-worker": "https://models.vinish.dev/people/construction-worker.glb",
	"soldier": "https://models.vinish.dev/people/soldier.glb",
	"doctor": "https://models.vinish.dev/people/doctor.glb",
	"runner-woman": "https://models.vinish.dev/people/runner-woman.glb",
	"man-hoodie": "https://vinish-models.pages.dev/casual-people/man-in-hoodie.glb",
	"woman-summer-dress": "https://vinish-models.pages.dev/casual-people/woman-in-summer-dress.glb",
	"man-shorts-cap": "https://vinish-models.pages.dev/casual-people/man-in-shorts-and-cap.glb",
	"woman-denim-jacket": "https://vinish-models.pages.dev/casual-people/woman-in-denim-jacket.glb",
	"man-flannel-shirt": "https://vinish-models.pages.dev/casual-people/man-in-flannel-shirt.glb",
	"woman-oversized-sweater": "https://vinish-models.pages.dev/casual-people/woman-in-oversized-sweater.glb",
	"older-man-cardigan": "https://vinish-models.pages.dev/casual-people/older-man-in-cardigan.glb",
	"woman-puffer-jacket": "https://vinish-models.pages.dev/casual-people/woman-in-puffer-jacket.glb",
	"man-with-backpack": "https://vinish-models.pages.dev/casual-people/man-with-backpack.glb",
	"woman-dungarees": "https://vinish-models.pages.dev/casual-people/woman-in-dungarees.glb",
	"man-polo-shirt": "https://vinish-models.pages.dev/casual-people/man-in-polo-shirt.glb",
	"woman-tracksuit": "https://vinish-models.pages.dev/casual-people/woman-in-tracksuit.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _active_id := ""
var _finished := false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 45.0
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
	for character_id in PEOPLE:
		var path := _cache_path(character_id)
		if not FileAccess.file_exists(path):
			_queue.append(character_id)
	_finished = _queue.is_empty()
	if _finished:
		assets_updated.emit()
	else:
		download_status_changed.emit("Preparing character models…")
		_download_next()

func _cache_path(character_id: String) -> String:
	return CACHE_DIR + "/" + character_id + ".glb"

func _download_next() -> void:
	if _queue.is_empty():
		_finished = true
		download_status_changed.emit("Character models ready.")
		assets_updated.emit()
		return
	_active_id = _queue.pop_front()
	download_status_changed.emit("Downloading human models…")
	var error := _http.request(str(PEOPLE[_active_id]))
	if error != OK:
		push_warning("Could not start character download: " + _active_id)
		call_deferred("_download_next")

func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 10000:
		var file := FileAccess.open(_cache_path(_active_id), FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			file.close()
			asset_ready.emit(_active_id)
			assets_updated.emit()
		else:
			push_warning("Could not cache character model: " + _active_id)
	else:
		push_warning("Character download failed (%s): result=%d, HTTP=%d" % [_active_id, result, response_code])
	_download_next()

func has_character(character_id: String) -> bool:
	return FileAccess.file_exists(_cache_path(character_id))

func get_character_model(character_id: String) -> Node3D:
	var path := _cache_path(character_id)
	if not FileAccess.file_exists(path):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_warning("Could not import cached human model %s (error %d)." % [character_id, error])
		return null
	return document.generate_scene(state)

func get_status() -> String:
	if _finished:
		return "Character models ready"
	return "Downloading character models"
