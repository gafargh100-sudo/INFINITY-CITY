extends Node

signal assets_updated
signal download_status_changed(message: String)

const CACHE_DIR := "user://game_zone"
const TAXI_IDS := ["yellow-city-cab", "cream-saloon-taxi", "hybrid-taxi", "black-suv-cab", "electric-taxi", "crossover-taxi"]
const TAXI_PROP_IDS := ["taxi-roof-sign", "taxi-meter", "taxi-rank-sign", "taxi-call-box", "taxi-rank-shelter", "taxi-rank"]
const ENVIRONMENT_IDS := ["road-straight", "road-crossroads", "road-t-junction", "road-bend", "sidewalk-block", "street-light", "traffic-signal", "fire-hydrant", "apartment-block-01", "apartment-block-02", "bus-stop", "wheelie-bin", "dumpster", "litter-bin", "parking-meter", "stop-sign", "yield-sign", "speed-limit-sign", "street-name-sign", "road-works-sign", "road-barrier", "street-bollard", "bike-rack", "bicycle", "kick-scooter", "vending-machine", "food-cart", "utility-pole", "billboard", "manhole-cover"]
const TRAFFIC_IDS := ["race-car-01", "sports-car-01", "sedan-01", "taxi-01", "police-car-01", "hatchback-01", "rally-car-01", "suv-01", "pickup-truck-01", "delivery-van-01", "box-truck-01", "city-bus-01"]
const MODEL_URLS := {
	"yellow-city-cab": "https://vinish-models.pages.dev/taxis/yellow-city-cab.glb",
	"cream-saloon-taxi": "https://vinish-models.pages.dev/taxis/cream-saloon-taxi.glb",
	"hybrid-taxi": "https://vinish-models.pages.dev/taxis/hybrid-taxi.glb",
	"black-suv-cab": "https://vinish-models.pages.dev/taxis/black-suv-cab.glb",
	"electric-taxi": "https://vinish-models.pages.dev/taxis/electric-taxi.glb",
	"crossover-taxi": "https://vinish-models.pages.dev/taxis/crossover-taxi.glb",
	"taxi-roof-sign": "https://vinish-models.pages.dev/taxis/taxi-roof-sign.glb",
	"taxi-meter": "https://vinish-models.pages.dev/taxis/taxi-meter.glb",
	"taxi-rank-sign": "https://vinish-models.pages.dev/taxis/taxi-rank-sign.glb",
	"taxi-call-box": "https://vinish-models.pages.dev/taxis/taxi-call-box.glb",
	"taxi-rank-shelter": "https://vinish-models.pages.dev/taxis/taxi-rank-shelter.glb",
	"taxi-rank": "https://vinish-models.pages.dev/taxis/taxi-rank.glb",
	"road-straight": "https://models.vinish.dev/city-kit/road-straight.glb",
	"road-crossroads": "https://models.vinish.dev/city-kit/road-crossroads.glb",
	"road-t-junction": "https://models.vinish.dev/city-kit/road-t-junction.glb",
	"road-bend": "https://models.vinish.dev/city-kit/road-bend.glb",
	"sidewalk-block": "https://models.vinish.dev/city-kit/sidewalk-block.glb",
	"street-light": "https://models.vinish.dev/city-kit/street-light.glb",
	"traffic-signal": "https://models.vinish.dev/city-kit/traffic-signal.glb",
	"fire-hydrant": "https://models.vinish.dev/city-kit/fire-hydrant.glb",
	"apartment-block-01": "https://models.vinish.dev/city-kit/apartment-block-01.glb",
	"apartment-block-02": "https://models.vinish.dev/city-kit/apartment-block-02.glb",
	"bus-stop": "https://models.vinish.dev/street/bus-stop.glb",
	"wheelie-bin": "https://models.vinish.dev/street/wheelie-bin.glb",
	"dumpster": "https://models.vinish.dev/street/dumpster.glb",
	"litter-bin": "https://models.vinish.dev/street/litter-bin.glb",
	"parking-meter": "https://models.vinish.dev/street/parking-meter.glb",
	"stop-sign": "https://models.vinish.dev/street/stop-sign.glb",
	"yield-sign": "https://models.vinish.dev/street/yield-sign.glb",
	"speed-limit-sign": "https://models.vinish.dev/street/speed-limit-sign.glb",
	"street-name-sign": "https://models.vinish.dev/street/street-name-sign.glb",
	"road-works-sign": "https://models.vinish.dev/street/road-works-sign.glb",
	"road-barrier": "https://models.vinish.dev/street/road-barrier.glb",
	"street-bollard": "https://models.vinish.dev/street/street-bollard.glb",
	"bike-rack": "https://models.vinish.dev/street/bike-rack.glb",
	"bicycle": "https://models.vinish.dev/street/bicycle.glb",
	"kick-scooter": "https://models.vinish.dev/street/kick-scooter.glb",
	"vending-machine": "https://models.vinish.dev/street/vending-machine.glb",
	"food-cart": "https://models.vinish.dev/street/food-cart.glb",
	"utility-pole": "https://models.vinish.dev/street/utility-pole.glb",
	"billboard": "https://models.vinish.dev/street/billboard.glb",
	"manhole-cover": "https://models.vinish.dev/street/manhole-cover.glb",
	"race-car-01": "https://models.vinish.dev/low-poly-cars/race-car-01.glb",
	"sports-car-01": "https://models.vinish.dev/low-poly-cars/sports-car-01.glb",
	"sedan-01": "https://models.vinish.dev/low-poly-cars/sedan-01.glb",
	"taxi-01": "https://models.vinish.dev/low-poly-cars/taxi-01.glb",
	"police-car-01": "https://models.vinish.dev/low-poly-cars/police-car-01.glb",
	"hatchback-01": "https://models.vinish.dev/low-poly-cars/hatchback-01.glb",
	"rally-car-01": "https://models.vinish.dev/low-poly-cars/rally-car-01.glb",
	"suv-01": "https://models.vinish.dev/low-poly-cars/suv-01.glb",
	"pickup-truck-01": "https://models.vinish.dev/low-poly-cars/pickup-truck-01.glb",
	"delivery-van-01": "https://models.vinish.dev/low-poly-cars/delivery-van-01.glb",
	"box-truck-01": "https://models.vinish.dev/low-poly-cars/box-truck-01.glb",
	"city-bus-01": "https://models.vinish.dev/low-poly-cars/city-bus-01.glb"
}

var _http: HTTPRequest
var _queue: Array[String] = []
var _active_id := ""
var _finished := false
var _started := false
var _downloaded := 0
var _total := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	_http.download_file = ""
	add_child(_http)
	_http.request_completed.connect(_on_download_completed)
	_total = MODEL_URLS.size()
	if CharacterAssets.get_status() != "Character models ready":
		download_status_changed.emit("Waiting for character models before city asset downloads…")
		CharacterAssets.assets_updated.connect(_on_character_assets_updated)
	else:
		_start_download_queue()

func _on_character_assets_updated() -> void:
	if CharacterAssets.get_status() == "Character models ready":
		if CharacterAssets.assets_updated.is_connected(_on_character_assets_updated):
			CharacterAssets.assets_updated.disconnect(_on_character_assets_updated)
		_start_download_queue()

func _start_download_queue() -> void:
	if _started:
		return
	_started = true
	for model_id in MODEL_URLS:
		if not FileAccess.file_exists(_cache_path(model_id)) and not ResourceLoader.exists(_bundled_path(model_id)):
			_queue.append(model_id)
		else:
			_downloaded += 1
	_finished = _queue.is_empty()
	if _finished:
		assets_updated.emit()
	else:
		download_status_changed.emit("Preparing city assets (%d/%d cached)…" % [_downloaded, _total])
		_download_next()

func _cache_path(model_id: String) -> String:
	return CACHE_DIR + "/" + model_id + ".glb"

func _bundled_path(model_id: String) -> String:
	return "res://assets/game_zone/" + model_id + ".glb"

func _download_next() -> void:
	if _queue.is_empty():
		_finished = true
		download_status_changed.emit("City assets ready (%d/%d)." % [_downloaded, _total])
		assets_updated.emit()
		return
	_active_id = _queue.pop_front()
	download_status_changed.emit("Downloading city assets (%d/%d)…" % [_downloaded, _total])
	var error := _http.request(str(MODEL_URLS[_active_id]))
	if error != OK:
		push_warning("Could not start model download: " + _active_id)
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
			push_warning("Could not cache model: " + _active_id)
	else:
		push_warning("Model download failed (%s): result=%d, HTTP=%d" % [_active_id, result, response_code])
	_download_next()

func _load_model(model_id: String) -> Node3D:
	var path := _cache_path(model_id)
	if FileAccess.file_exists(path):
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var error := document.append_from_file(ProjectSettings.globalize_path(path), state)
		if error != OK:
			push_warning("Could not import cached model %s (error %d)." % [model_id, error])
			return null
		return document.generate_scene(state)
	var bundled := _bundled_path(model_id)
	if ResourceLoader.exists(bundled):
		var packed := load(bundled) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	return null

func get_taxi_model(taxi_index: int = 0) -> Node3D:
	if TAXI_IDS.is_empty():
		return null
	return _load_model(TAXI_IDS[posmod(taxi_index, TAXI_IDS.size())])

func get_taxi_prop_model(prop_id: String) -> Node3D:
	if prop_id not in TAXI_PROP_IDS:
		return null
	return _load_model(prop_id)

func get_environment_model(model_id: String) -> Node3D:
	if model_id not in ENVIRONMENT_IDS:
		return null
	return _load_model(model_id)

func get_traffic_model(model_index: int = 0) -> Node3D:
	if TRAFFIC_IDS.is_empty():
		return null
	return _load_model(TRAFFIC_IDS[posmod(model_index, TRAFFIC_IDS.size())])

func get_status() -> String:
	if not _started:
		return "Waiting for character models"
	if _finished:
		return "City assets ready (%d/%d)" % [_downloaded, _total]
	return "Downloading city assets (%d/%d)" % [_downloaded, _total]
