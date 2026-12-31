extends CanvasLayer

# The first thing on screen. It shows before the city is built, so a phone that
# cannot build it still has something to say about why.

const CHOICE := "user://boot.cfg"
const WAIT := 6.0

var _status: Label
var _buttons: Array[Button] = []
var _left := WAIT
var _starting := false
var _began := 0
## Set when the city is being rebuilt for a new or loaded game: no questions.
var restart := false


func _ready() -> void:
	# Over everything the city draws while it is being built.
	layer = 120
	process_mode = PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color(0.035, 0.055, 0.09)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 48
	column.offset_top = 32
	column.offset_right = -48
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var title := Label.new()
	title.text = "INFINITY CITY"
	title.add_theme_font_size_override("font_size", 40)
	column.add_child(title)

	var config := ConfigFile.new()
	config.load(CHOICE)
	var failed := bool(config.get_value("boot", "unfinished", false))
	var was_light := bool(config.get_value("boot", "light", true))
	var mobile := OS.has_feature("mobile")
	# Phones start light until full quality is asked for and has worked.
	var light := mobile and (failed or not bool(config.get_value("boot", "want_full", false)))

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 20)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var memory := OS.get_memory_info()
	var lines := PackedStringArray(["Godot %s  •  %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name()]])
	# Some phones will not say.
	if int(memory.physical) > 0:
		lines.append("Phone memory %d MB" % [int(memory.physical) / 1048576])
	if failed:
		lines.append("")
		lines.append("The last start (%s) did not finish. Please screenshot this screen." % ("light" if was_light else "full quality"))
		var steps := BootLog.previous()
		for step in steps.slice(maxi(0, steps.size() - 6)):
			lines.append("   " + step)
	_status.text = "\n".join(lines)
	column.add_child(_status)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	_button(row, "START LIGHT", true)
	_button(row, "START FULL QUALITY", false)
	set_meta("light", light)
	if not mobile:
		_left = 0.0
	if restart:
		set_meta("light", GameState.light_mode)
		_left = 0.0
		_status.text = "Getting the city ready..."


func _button(row: Control, caption: String, light: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(300, 84)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(func(): _start(light, not light))
	row.add_child(button)
	_buttons.append(button)


func _process(delta: float) -> void:
	if _starting:
		if _began > 0:
			_status.text = "Building the city... %d seconds\n%s\n\nThe first start can take a few minutes on a phone. Leave it open." % [(Time.get_ticks_msec() - _began) / 1000, BootLog.last]
		return
	var light := bool(get_meta("light"))
	_left -= delta
	_buttons[0 if light else 1].text = "%s (%d)" % ["START LIGHT" if light else "START FULL QUALITY", ceili(maxf(_left, 0.0))]
	# A screen reporting a failed start stays until it is answered.
	if _left <= 0.0 and not _status.text.contains("did not finish"):
		_start(light, false)


func _start(light: bool, asked_for_full: bool) -> void:
	if _starting:
		return
	_starting = true
	for button in _buttons:
		button.disabled = true
	var config := ConfigFile.new()
	config.load(CHOICE)
	config.set_value("boot", "unfinished", true)
	config.set_value("boot", "light", light)
	if asked_for_full:
		config.set_value("boot", "want_full", true)
	elif light:
		config.set_value("boot", "want_full", false)
	config.save(CHOICE)
	BootLog.start("start: %s, %s" % ["light" if light else "full quality", RenderingServer.get_video_adapter_name()])
	GameState.set_light_mode(light)
	_began = Time.get_ticks_msec()
	for button in _buttons:
		button.visible = false
	# Let the message reach the screen before the long part.
	await get_tree().process_frame
	await get_tree().process_frame
	# Loaded in one go: loading these scripts in the background fails on a freshly
	# imported project.
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_began = 0
		_status.text = "The city could not be loaded on this version of Godot."
		return
	BootLog.mark("city scripts loaded")
	Breather.staged = true
	# Nothing in 3D is worth drawing until it is all there.
	get_viewport().disable_3d = true
	var city := packed.instantiate()
	city.ready_to_play.connect(_on_city_ready.bind(city), CONNECT_ONE_SHOT)
	get_tree().root.add_child(city)


func _on_city_ready(city: Node) -> void:
	Breather.staged = false
	get_viewport().disable_3d = false
	get_tree().root.add_child(BootWatcher.new())
	get_tree().current_scene = city
	queue_free()
