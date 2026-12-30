extends Node

signal asset_ready(asset_id: String)
signal asset_failed(asset_id: String, reason: String)

const CACHE_DIR := "user://vehicle_models"
const ASSETS := {
	"city-car": "https://cdn.3dassets.dev/assets/32487/v1/model.glb",
	"saloon": "https://cdn.3dassets.dev/assets/32490/v1/model.glb",
	"suv": "https://cdn.3dassets.dev/assets/32500/v1/model.glb",
	"police": "https://cdn.3dassets.dev/assets/32523/v1/model.glb"
}

var _requests: Dictionary = {}
var _templates: Dictionary = {}
var _failed: Dictionary = {}

func _ready() -> void:
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	if directory_error != OK:
		push_error("Could not create vehicle cache directory (error %d)." % directory_error)


func request_vehicle(asset_id: String) -> void:
	if GameState.light_mode:
		return
	if not ASSETS.has(asset_id):
		asset_failed.emit(asset_id, "Unknown vehicle asset.")
		return
	if _templates.has(asset_id):
		asset_ready.emit(asset_id)
		return
	var path := _cache_path(asset_id)
	if FileAccess.file_exists(path):
		if _load_template(asset_id):
			asset_ready.emit(asset_id)
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if _requests.has(asset_id):
		return
	var request := HTTPRequest.new()
	request.timeout = 60.0
	add_child(request)
	_requests[asset_id] = request
	request.request_completed.connect(_on_request_completed.bind(asset_id))
	var error := request.request(str(ASSETS[asset_id]))
	if error != OK:
		_requests.erase(asset_id)
		request.queue_free()
		_failed[asset_id] = true
		asset_failed.emit(asset_id, "Could not start vehicle asset download (error %d)." % error)


func instantiate_vehicle(asset_id: String) -> Node3D:
	if GameState.light_mode:
		return null
	if not _templates.has(asset_id):
		if FileAccess.file_exists(_cache_path(asset_id)):
			_load_template(asset_id)
	if not _templates.has(asset_id):
		return null
	var template := _templates[asset_id] as Node3D
	return template.duplicate() as Node3D


func _cache_path(asset_id: String) -> String:
	return CACHE_DIR + "/" + asset_id + ".glb"


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, asset_id: String) -> void:
	var request := _requests.get(asset_id) as HTTPRequest
	_requests.erase(asset_id)
	if is_instance_valid(request):
		request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not _is_valid_glb_data(body):
		_failed[asset_id] = true
		asset_failed.emit(asset_id, "Vehicle model download failed (result %d, HTTP %d)." % [result, response_code])
		return
	var file := FileAccess.open(_cache_path(asset_id), FileAccess.WRITE)
	if file == null:
		_failed[asset_id] = true
		asset_failed.emit(asset_id, "Could not cache vehicle model.")
		return
	file.store_buffer(body)
	var write_error := file.get_error()
	file.close()
	if write_error != OK or not _is_valid_glb_file(_cache_path(asset_id)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_cache_path(asset_id)))
		_failed[asset_id] = true
		asset_failed.emit(asset_id, "Downloaded vehicle model could not be written as a valid GLB.")
		return
	if _load_template(asset_id):
		asset_ready.emit(asset_id)
	else:
		asset_failed.emit(asset_id, "Downloaded vehicle model could not be imported.")


func _is_valid_glb_data(data: PackedByteArray) -> bool:
	return data.size() >= 12 and data.slice(0, 4).get_string_from_ascii() == "glTF" and data.decode_u32(4) == 2 and int(data.decode_u32(8)) == data.size()

func _is_valid_glb_file(path: String) -> bool:
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ)
	if file == null or file.get_length() < 12:
		return false
	var header := file.get_buffer(12)
	var file_length := file.get_length()
	file.close()
	return header.size() == 12 and header.slice(0, 4).get_string_from_ascii() == "glTF" and header.decode_u32(4) == 2 and int(header.decode_u32(8)) == file_length


func _load_template(asset_id: String) -> bool:
	if _templates.has(asset_id):
		return true
	var path := _cache_path(asset_id)
	if not FileAccess.file_exists(path):
		return false
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
	if error != OK:
		push_warning("Vehicle GLB import failed for %s (error %d)." % [asset_id, error])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return false
	var scene := document.generate_scene(state) as Node3D
	if scene == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return false
	_apply_vehicle_material_quality(scene)
	var animation_player := find_animation_player(scene)
	if is_instance_valid(animation_player):
		for animation_name in animation_player.get_animation_list():
			var lower := str(animation_name).to_lower()
			if lower == "wheel-roll" or lower == "beacon-spin":
				var animation := animation_player.get_animation(str(animation_name))
				animation.loop_mode = Animation.LOOP_LINEAR
	_templates[asset_id] = scene
	_failed.erase(asset_id)
	return true


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := find_animation_player(child)
		if is_instance_valid(found):
			return found
	return null


static func play_clip(root: Node, clip_name: String, speed_scale: float = 1.0) -> void:
	var player := find_animation_player(root)
	if not is_instance_valid(player):
		return
	for animation_name in player.get_animation_list():
		if str(animation_name).to_lower() == clip_name.to_lower():
			player.speed_scale = speed_scale
			if player.current_animation != str(animation_name):
				player.play(str(animation_name), 0.12)
			return


static func stop_clip(root: Node, clip_name: String) -> void:
	var player := find_animation_player(root)
	if not is_instance_valid(player):
		return
	for animation_name in player.get_animation_list():
		if str(animation_name).to_lower() == clip_name.to_lower() and player.current_animation == str(animation_name):
			player.stop()
			return


static func update_wheel_motion(root: Node, speed: float, reference_speed: float = 5.5) -> void:
	var player := find_animation_player(root)
	if not is_instance_valid(player):
		return
	for animation_name in player.get_animation_list():
		if str(animation_name).to_lower() == "wheel-roll":
			if absf(speed) < 0.15:
				if player.current_animation == str(animation_name):
					player.stop()
			else:
				player.speed_scale = clampf(absf(speed) / maxf(reference_speed, 0.1), 0.1, 5.0)
				if player.current_animation != str(animation_name):
					player.play(str(animation_name), 0.08)
			return


func _apply_vehicle_material_quality(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source := mesh_instance.get_active_material(surface_index)
				if source is StandardMaterial3D:
					var material := source.duplicate() as StandardMaterial3D
					material.roughness = clampf(material.roughness, 0.24, 0.82)
					material.metallic = clampf(material.metallic, 0.0, 0.78)
					if material.metallic > 0.2:
						material.clearcoat_enabled = true
						material.clearcoat = 0.22
						material.clearcoat_roughness = 0.38
					mesh_instance.set_surface_override_material(surface_index, material)
	for child in node.get_children():
		_apply_vehicle_material_quality(child)
