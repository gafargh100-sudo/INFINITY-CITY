extends Node
signal assets_updated
signal asset_ready(character_id: String)
signal download_status_changed(message: String)
const CACHE_DIR := "user://characters"
const CONVERSATION_PERFORMANCE = preload("res://scripts/conversation_performance.gd")
const PEOPLE := {
	"brad": "https://cdn.3dassets.dev/assets/32901/v1/model.glb",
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
var _queued: Dictionary = {}
var _active_id := ""
# One parsed copy of each model. Everyone wearing it shares its meshes and
# textures; reading the file once per person ran phones out of memory.
var _templates: Dictionary = {}
func _ready() -> void:
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	if directory_error != OK:
		push_error("Could not create character cache directory (error %d)." % directory_error)
	_http = HTTPRequest.new()
	_http.timeout = 45.0
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
func request_character_model(character_id: String) -> void:
	if GameState.light_mode:
		return
	if not PEOPLE.has(character_id) or has_character(character_id) or bool(_queued.get(character_id, false)) or _active_id == character_id:
		return
	_queue.append(character_id)
	_queued[character_id] = true
	download_status_changed.emit("Preparing character model: " + character_id)
	if _active_id == "":
		call_deferred("_download_next")
func _cache_path(character_id: String) -> String:
	return CACHE_DIR + "/" + character_id + ".glb"
func _download_next() -> void:
	if _active_id != "" or _queue.is_empty():
		return
	_active_id = _queue.pop_front()
	var error := _http.request(str(PEOPLE[_active_id]))
	if error != OK:
		var failed_id := _active_id
		_active_id = ""
		_queued.erase(failed_id)
		push_warning("Could not start character model download: " + failed_id)
		download_status_changed.emit("Character model unavailable: " + failed_id)
		call_deferred("_download_next")
func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var finished_id := _active_id
	_active_id = ""
	_queued.erase(finished_id)
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and _is_valid_glb_data(body):
		var cache_path := ProjectSettings.globalize_path(_cache_path(finished_id))
		var file := FileAccess.open(cache_path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(body)
			var write_error := file.get_error()
			file.close()
			if write_error == OK and _is_valid_glb_file(_cache_path(finished_id)):
				asset_ready.emit(finished_id)
				assets_updated.emit()
				download_status_changed.emit("Character model ready: " + finished_id)
			else:
				DirAccess.remove_absolute(cache_path)
				push_warning("Character model cache write was incomplete: " + finished_id)
				download_status_changed.emit("Character model cache failed: " + finished_id)
		else:
			push_warning("Could not cache character model: " + finished_id)
			download_status_changed.emit("Character model cache failed: " + finished_id)
	else:
		push_warning("Character download failed (%s): result=%d, HTTP=%d" % [finished_id, result, response_code])
		download_status_changed.emit("Character model download failed: " + finished_id)
	call_deferred("_download_next")
func has_character(character_id: String) -> bool:
	var path := _cache_path(character_id)
	if not FileAccess.file_exists(path):
		return false
	if _is_valid_glb_file(path):
		return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return false

func _is_valid_glb_data(data: PackedByteArray) -> bool:
	return data.size() >= 12 and data.slice(0, 4).get_string_from_ascii() == "glTF" and data.decode_u32(4) == 2 and int(data.decode_u32(8)) == data.size()

func _is_valid_glb_file(path: String) -> bool:
	var absolute_path := ProjectSettings.globalize_path(path)
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null or file.get_length() < 12:
		return false
	var header := file.get_buffer(12)
	var file_length := file.get_length()
	file.close()
	return header.size() == 12 and header.slice(0, 4).get_string_from_ascii() == "glTF" and header.decode_u32(4) == 2 and int(header.decode_u32(8)) == file_length
func get_character_model(character_id: String) -> Node3D:
	if GameState.light_mode:
		return LightFigure.make(character_id)
	if not _templates.has(character_id):
		var template := _parse_character(character_id)
		if template == null:
			return null
		_templates[character_id] = template
	return (_templates[character_id] as Node3D).duplicate() as Node3D

func _exit_tree() -> void:
	for template in _templates.values():
		(template as Node).free()
	_templates.clear()

func _parse_character(character_id: String) -> Node3D:
	var path := _cache_path(character_id)
	if not has_character(character_id):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_warning("Could not import cached human model %s (error %d)." % [character_id, error])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return null
	var scene := document.generate_scene(state) as Node3D
	if scene == null:
		return null
	_configure_character_animation_loops(scene)
	var facial_report := CONVERSATION_PERFORMANCE.get_facial_rig_report(scene)
	if not bool(facial_report.get("has_facial_controls", false)):
		push_warning("Character %s has no facial blend shapes or jaw/brow/eye bones; dialogue expressions will be limited." % character_id)
	return scene
func _configure_character_animation_loops(root: Node) -> void:
	if root is AnimationPlayer:
		var player := root as AnimationPlayer
		for animation_name in player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if lower.contains("idle") or lower.contains("stand") or lower.contains("walk") or lower.contains("run") or lower.contains("jog") or lower.contains("sprint"):
				var animation := player.get_animation(str(animation_name))
				animation.loop_mode = Animation.LOOP_LINEAR
	for child in root.get_children():
		_configure_character_animation_loops(child)
func get_status() -> String:
	var cached_count := 0
	for character_id in PEOPLE:
		if has_character(str(character_id)):
			cached_count += 1
	return "Character models cached: %d/%d" % [cached_count, PEOPLE.size()]
