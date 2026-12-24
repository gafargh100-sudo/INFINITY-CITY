extends Node

# Lightweight mobile-first audio mix: procedural loops and spatial vehicle cues.

const SAMPLE_RATE := 22050
const SFX_POOL_SIZE := 10

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var interior_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var footstep_cooldown := 0.0
var npc_footstep_cooldown := 0.0
var master_enabled := true
var interior_active := false
var _music_stream: AudioStreamWAV
var _ambience_stream: AudioStreamWAV
var _engine_stream: AudioStreamWAV
var _siren_stream: AudioStreamWAV
var _horn_stream: AudioStreamWAV
var _door_stream: AudioStreamWAV
var _footstep_streams: Array[AudioStreamWAV] = []
var _melee_swing_stream: AudioStreamWAV
var _melee_impact_stream: AudioStreamWAV
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	music_player = _make_player("CityMusic", -19.0)
	ambience_player = _make_player("CityAmbience", -12.0)
	interior_player = _make_player("InteriorRoomTone", -15.0)
	voice_player = _make_player("CharacterVoices", 0.0)
	for index in range(SFX_POOL_SIZE):
		sfx_pool.append(_make_player("SFX_%02d" % index, -5.0))
	_music_stream = _make_music()
	_ambience_stream = _make_ambience()
	_engine_stream = _make_engine_loop()
	_siren_stream = _make_siren_loop()
	_horn_stream = _make_horn()
	_door_stream = _make_door()
	_footstep_streams = [_make_footstep(0), _make_footstep(1), _make_footstep(2)]
	_melee_swing_stream = _make_melee_swing()
	_melee_impact_stream = _make_melee_impact()
	music_player.stream = _music_stream
	ambience_player.stream = _ambience_stream
	music_player.play()
	ambience_player.play()

func _make_player(player_name: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.volume_db = volume_db
	add_child(player)
	return player

func _make_music() -> AudioStreamWAV:
	var seconds := 16.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes := [110.0, 130.81, 146.83, 98.0]
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var chord := int(floor(t / 4.0)) % notes.size()
		var base: float = notes[chord]
		var pulse := 0.76 + 0.24 * sin(TAU * 0.25 * t)
		var pad := sin(TAU * base * t) * 0.13 + sin(TAU * base * 1.5 * t) * 0.045 + sin(TAU * base * 2.0 * t) * 0.025
		var high := sin(TAU * base * 3.0 * t) * 0.012
		var sample := (pad + high) * pulse
		data.encode_s16(i * 2, int(clampf(sample, -0.8, 0.8) * 32767.0))
	return _wav(data, true)

func _make_ambience() -> AudioStreamWAV:
	var seconds := 12.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var filtered_noise := 0.0
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		filtered_noise = lerpf(filtered_noise, _rng.randf_range(-1.0, 1.0), 0.012)
		var distant_traffic := sin(TAU * 48.0 * t) * 0.018 + sin(TAU * 61.0 * t) * 0.012 + sin(TAU * 73.0 * t) * 0.008
		var bird := 0.0
		for chirp_time in [1.3, 4.9, 8.2, 10.6]:
			var local_t := t - float(chirp_time)
			if local_t >= 0.0 and local_t < 0.22:
				var envelope := sin(PI * local_t / 0.22)
				bird += sin(TAU * (2100.0 + 420.0 * sin(TAU * 5.0 * local_t)) * local_t) * envelope * 0.035
		var sample := filtered_noise * 0.075 + distant_traffic + bird
		data.encode_s16(i * 2, int(clampf(sample, -0.5, 0.5) * 32767.0))
	return _wav(data, true)

func _make_engine_loop() -> AudioStreamWAV:
	var seconds := 2.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var rpm := 54.0
		var body := sin(TAU * rpm * t) * 0.19
		body += sin(TAU * rpm * 2.0 * t + 0.25) * 0.09
		body += sin(TAU * rpm * 3.0 * t + 0.5) * 0.035
		body += sin(TAU * 22.0 * t) * 0.035
		var pulse := 0.86 + 0.14 * sin(TAU * 2.0 * t)
		data.encode_s16(i * 2, int(clampf(body * pulse, -0.7, 0.7) * 32767.0))
	return _wav(data, true)

func _make_siren_loop() -> AudioStreamWAV:
	var seconds := 2.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var sweep := 0.5 + 0.5 * sin(TAU * 0.5 * t)
		var frequency := lerpf(640.0, 980.0, sweep)
		var sample := (sin(TAU * frequency * t) * 0.18 + sin(TAU * frequency * 2.0 * t) * 0.035)
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wav(data, true)

func _make_horn() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.52)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var fade := minf(1.0, t * 45.0) * minf(1.0, (0.52 - t) * 18.0)
		var sample := (sin(TAU * 392.0 * t) * 0.22 + sin(TAU * 493.88 * t) * 0.18) * fade
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wav(data, false)

func _make_door() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.42)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var envelope := exp(-7.0 * t)
		var thump := sin(TAU * 82.0 * t) * 0.42
		var latch := sin(TAU * 1250.0 * t) * exp(-34.0 * maxf(0.0, t - 0.12)) * 0.11
		data.encode_s16(i * 2, int(clampf((thump + latch) * envelope, -0.8, 0.8) * 32767.0))
	return _wav(data, false)

func _make_melee_swing() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.24)
	var data := PackedByteArray()
	data.resize(count * 2)
	var filtered_noise := 0.0
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		filtered_noise = lerpf(filtered_noise, _rng.randf_range(-1.0, 1.0), 0.22)
		var sweep := sin(TAU * lerpf(420.0, 150.0, t / 0.24) * t) * 0.08
		var envelope := sin(PI * t / 0.24)
		var sample := (filtered_noise * 0.16 + sweep) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -0.8, 0.8) * 32767.0))
	return _wav(data, false)


func _make_melee_impact() -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * 0.20)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var envelope := exp(-24.0 * t)
		var thump := sin(TAU * 78.0 * t) * 0.42
		var crack := sin(TAU * 680.0 * t) * exp(-48.0 * t) * 0.13
		var sample := (thump + crack) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -0.8, 0.8) * 32767.0))
	return _wav(data, false)


func _make_footstep(variant: int) -> AudioStreamWAV:
	var seconds := 0.12
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var filter := 0.0
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		filter = lerpf(filter, noise, 0.18 if variant == 0 else 0.08)
		var thud := sin(TAU * (72.0 + float(variant) * 18.0) * t) * (0.42 if variant == 0 else 0.3)
		var envelope := exp(-30.0 * t)
		var sample := (thud + filter * (0.18 + float(variant) * 0.04)) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	return _wav(data, false)

func _wav(data: PackedByteArray, looping: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _play_sfx(stream: AudioStream, volume_db: float = -5.0) -> void:
	if not master_enabled or sfx_pool.is_empty():
		return
	var player := sfx_pool[sfx_cursor]
	sfx_cursor = (sfx_cursor + 1) % sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.play()

func play_ui() -> void:
	_play_sfx(_make_tone(880.0, 0.075, 0.10), -10.0)

func play_interaction() -> void:
	_play_sfx(_make_tone(620.0, 0.13, 0.12), -9.0)


func play_melee_swing() -> void:
	_play_sfx(_melee_swing_stream, -3.5)


func play_melee_impact() -> void:
	_play_sfx(_melee_impact_stream, -2.0)

func play_door() -> void:
	_play_sfx(_door_stream, -4.0)

func play_horn() -> void:
	_play_sfx(_horn_stream, -1.0)

func play_footstep() -> void:
	if footstep_cooldown > 0.0:
		return
	footstep_cooldown = 0.39
	_play_sfx(_footstep_streams[_rng.randi_range(0, _footstep_streams.size() - 1)], -8.0)

func play_npc_footstep() -> void:
	if npc_footstep_cooldown > 0.0:
		return
	npc_footstep_cooldown = 0.16
	if _rng.randf() < 0.65:
		_play_sfx(_footstep_streams[_rng.randi_range(0, _footstep_streams.size() - 1)], -16.0)

func play_dialogue(npc_id: String, line_id: String = "greeting") -> void:
	# Prefer the in-repository open-source WAV dialogue over older compressed assets.
	for extension in ["wav", "ogg", "mp3"]:
		var voice_path := "res://audio/voices/%s/%s.%s" % [npc_id, line_id, extension]
		if ResourceLoader.exists(voice_path):
			var voice := load(voice_path) as AudioStream
			if voice != null:
				voice_player.stream = voice
				voice_player.play()
				return
	# Do not pretend a tone is spoken dialogue. The text response remains visible
	# until a real character voice recording is installed for this character.
	play_interaction()

func set_interior_audio(enabled: bool, kind: String = "generic") -> void:
	interior_active = enabled
	if enabled:
		ambience_player.volume_db = -24.0
		interior_player.stream = _make_interior_tone(kind)
		interior_player.volume_db = -14.0
		if master_enabled:
			interior_player.play()
	else:
		ambience_player.volume_db = -12.0
		interior_player.stop()

func _make_interior_tone(kind: String) -> AudioStreamWAV:
	var base := 54.0
	match kind:
		"hospital": base = 440.0
		"bank": base = 120.0
		"cafe": base = 72.0
		"market": base = 68.0
		"university": base = 160.0
		"prison": base = 48.0
	var count := SAMPLE_RATE * 5
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var sample := sin(TAU * base * t) * 0.012 + sin(TAU * (base * 1.5) * t) * 0.006
		data.encode_s16(i * 2, int(sample * 32767.0))
	return _wav(data, true)

func attach_vehicle_engine(vehicle: Node3D, volume_db: float = -8.0) -> AudioStreamPlayer3D:
	var existing := vehicle.get_node_or_null("VehicleEngineAudio") as AudioStreamPlayer3D
	if is_instance_valid(existing):
		return existing
	var player := AudioStreamPlayer3D.new()
	player.name = "VehicleEngineAudio"
	player.stream = _engine_stream
	player.volume_db = volume_db
	player.max_distance = 48.0
	player.unit_size = 7.0
	player.autoplay = false
	vehicle.add_child(player)
	player.play()
	return player

func update_vehicle_engine(vehicle: Node3D, speed: float, active: bool = true) -> void:
	var player := vehicle.get_node_or_null("VehicleEngineAudio") as AudioStreamPlayer3D
	if not is_instance_valid(player):
		if active:
			player = attach_vehicle_engine(vehicle)
		else:
			return
	player.stream_paused = not active or not master_enabled
	player.pitch_scale = clampf(0.82 + absf(speed) * 0.035, 0.78, 1.65)
	player.volume_db = lerpf(-17.0, -6.0, clampf(absf(speed) / 18.0, 0.0, 1.0))

func play_horn_at(vehicle: Node3D) -> void:
	if not master_enabled:
		return
	var player := vehicle.get_node_or_null("VehicleHornAudio") as AudioStreamPlayer3D
	if not is_instance_valid(player):
		player = AudioStreamPlayer3D.new()
		player.name = "VehicleHornAudio"
		player.stream = _horn_stream
		player.volume_db = -1.0
		player.max_distance = 38.0
		player.unit_size = 6.0
		vehicle.add_child(player)
	player.play()


func attach_police_siren(vehicle: Node3D) -> AudioStreamPlayer3D:
	var existing := vehicle.get_node_or_null("PoliceSirenAudio") as AudioStreamPlayer3D
	if is_instance_valid(existing):
		return existing
	var player := AudioStreamPlayer3D.new()
	player.name = "PoliceSirenAudio"
	player.stream = _siren_stream
	player.volume_db = -2.0
	player.max_distance = 65.0
	player.unit_size = 9.0
	vehicle.add_child(player)
	return player

func set_police_siren(vehicle: Node3D, enabled: bool) -> void:
	var player := attach_police_siren(vehicle)
	player.stream_paused = not enabled or not master_enabled
	if enabled and not player.playing:
		player.play()

func _make_tone(frequency: float, duration: float, amplitude: float = 0.22) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var fade := minf(1.0, float(i) / 180.0) * (1.0 - float(i) / maxf(1.0, float(count)))
		var sample := sin(TAU * frequency * t) * amplitude * fade
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	return _wav(data, false)

func _process(delta: float) -> void:
	footstep_cooldown = maxf(0.0, footstep_cooldown - delta)
	npc_footstep_cooldown = maxf(0.0, npc_footstep_cooldown - delta)

func set_audio_enabled(enabled: bool) -> void:
	master_enabled = enabled
	for player in [music_player, ambience_player, interior_player, voice_player]:
		if is_instance_valid(player):
			player.stream_paused = not enabled
	for player in sfx_pool:
		if is_instance_valid(player):
			player.stream_paused = not enabled
