class_name BootWatcher
extends Node

# Once the city has run for a while, the start counts as a success.

var _frames := 0
var _seconds := 0.0


func _init() -> void:
	# The opening screens pause the game; the start has still succeeded.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_frames += 1
	_seconds += delta
	if _frames == 1:
		BootLog.mark("first frame drawn")
	if _frames < 30 or _seconds < 8.0:
		return
	BootLog.mark("running")
	var config := ConfigFile.new()
	config.load("user://boot.cfg")
	config.set_value("boot", "unfinished", false)
	config.save("user://boot.cfg")
	queue_free()
