extends Node

const SAMPLE_RATE := 22050
var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var footstep_cooldown := 0.0
var master_enabled := true

func _ready() -> void:
	music_player = _make_player("CityMusic", -17.0)
	ambience_player = _make_player("CityAmbience", -13.0)
	sfx_player = _make_player("SoundEffects", -7.0)
	voice_player = _make_player("CharacterVoices", 0.0)
	music_player.stream = _make_music()
	ambience_player.stream = _make_ambience()
	music_player.play()
	ambience_player.play()

func _make_player(player_name: String, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.volume_db = volume_db
	add_child(player)
	return player

func _make_music() -> AudioStreamWAV:
	var seconds := 12.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes := [110.0, 130.81, 146.83, 98.0]
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var chord := int(floor(t / 3.0)) % notes.size()
		var base: float = notes[chord]
		var pulse := 0.72 + 0.28 * sin(TAU * 0.5 * t)
		var sample := (sin(TAU * base * t) * 0.20 + sin(TAU * base * 1.5 * t) * 0.07 + sin(TAU * base * 2.0 * t) * 0.035) * pulse
		sample += sin(TAU * (base * 2.0) * t) * 0.045 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		data.encode_s16(i * 2, int(clampf(sample, -0.8, 0.8) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.data = data
	return stream

func _make_ambience() -> AudioStreamWAV:
	var seconds := 8.0
	var count := int(SAMPLE_RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82417
	var filtered_noise := 0.0
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		filtered_noise = lerpf(filtered_noise, rng.randf_range(-1.0, 1.0), 0.018)
		var distant_traffic := sin(TAU * 54.0 * t) * 0.035 + sin(TAU * 71.0 * t) * 0.018
		var breeze := filtered_noise * 0.11
		var sample := breeze + distant_traffic
		data.encode_s16(i * 2, int(clampf(sample, -0.5, 0.5) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.data = data
	return stream

func _make_tone(frequency: float, duration: float, amplitude: float = 0.22) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var fade := minf(1.0, float(i) / 180.0) * (1.0 - float(i) / maxf(1.0, float(count)))
		var sample := sin(TAU * frequency * t) * amplitude * fade
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

func play_ui() -> void:
	_play_sfx(_make_tone(880.0, 0.075, 0.12))

func play_interaction() -> void:
	_play_sfx(_make_tone(620.0, 0.13, 0.16))

func play_footstep() -> void:
	if footstep_cooldown > 0.0:
		return
	footstep_cooldown = 0.42
	_play_sfx(_make_tone(95.0, 0.09, 0.22))

func _process(delta: float) -> void:
	footstep_cooldown = maxf(0.0, footstep_cooldown - delta)

func play_dialogue(npc_id: String, line_id: String = "greeting") -> void:
	var voice_path := "res://audio/voices/%s/%s.ogg" % [npc_id, line_id]
	if ResourceLoader.exists(voice_path):
		var voice := load(voice_path) as AudioStream
		if voice != null:
			voice_player.stream = voice
			voice_player.play()
			return
	# A clear interaction cue is used until a recorded voice line is supplied.
	play_interaction()

func _play_sfx(stream: AudioStream) -> void:
	if not master_enabled:
		return
	sfx_player.stream = stream
	sfx_player.play()

func set_audio_enabled(enabled: bool) -> void:
	master_enabled = enabled
	for player in [music_player, ambience_player, sfx_player, voice_player]:
		if is_instance_valid(player):
			player.stream_paused = not enabled
