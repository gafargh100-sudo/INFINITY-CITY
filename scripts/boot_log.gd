class_name BootLog
extends RefCounted

# A record of how far a start got, kept on the phone. If the game closes while
# loading, the next start can say where.

const PATH := "user://boot_steps.txt"

static var _file: FileAccess
static var _began := 0
## The latest step, for the start screen to show.
static var last := ""


static func start(header: String) -> void:
	_began = Time.get_ticks_msec()
	_file = FileAccess.open(PATH, FileAccess.WRITE)
	mark(header)


static func mark(step: String) -> void:
	last = step
	if _file == null:
		return
	_file.store_line("%5.1fs  %4d MB  %s" % [(Time.get_ticks_msec() - _began) / 1000.0, OS.get_static_memory_usage() / 1048576, step])
	_file.flush()


static func previous() -> PackedStringArray:
	if not FileAccess.file_exists(PATH):
		return PackedStringArray()
	return FileAccess.get_file_as_string(PATH).strip_edges().split("\n")
