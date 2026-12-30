extends Control

# The first thing on screen. It shows before the city is built, so a phone that
# cannot build it still has something to say about why.

const CHOICE := "user://boot.cfg"
const WAIT := 6.0

var _status: Label
var _buttons: Array[Button] = []
var _left := WAIT
var _starting := false


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.035, 0.055, 0.09)
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var column := VBoxContainer.new()
	column.set_anchors_preset(PRESET_FULL_RECT)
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
	var lines := PackedStringArray([
		"Godot %s  •  %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name()],
		"Phone memory %d MB, free %d MB" % [int(memory.physical) / 1048576, int(memory.available) / 1048576]])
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
	_status.text += "\n\nBuilding the city..."
	# Let the message reach the screen before the long part.
	await get_tree().process_frame
	await get_tree().process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_status.text += "\nThe city could not be loaded on this version of Godot."
		return
	BootLog.mark("city scripts loaded")
	var watcher := BootWatcher.new()
	get_tree().root.add_child(watcher)
	var city := packed.instantiate()
	get_tree().root.add_child(city)
	get_tree().current_scene = city
	queue_free()
