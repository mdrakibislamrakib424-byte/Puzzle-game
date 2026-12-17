extends Node
## Lightweight leveled logger (autoload "Log").
## Usage: Log.info("SaveManager", "Game saved")

enum Level { DEBUG, INFO, WARN, ERROR }

## Debug builds log everything; release builds log INFO and above.
var min_level: Level = Level.DEBUG if OS.is_debug_build() else Level.INFO


func debug(tag: String, message: String) -> void:
	_write(Level.DEBUG, tag, message)


func info(tag: String, message: String) -> void:
	_write(Level.INFO, tag, message)


func warn(tag: String, message: String) -> void:
	_write(Level.WARN, tag, message)


func error(tag: String, message: String) -> void:
	_write(Level.ERROR, tag, message)


func _write(level: Level, tag: String, message: String) -> void:
	if level < min_level:
		return
	var line: String = "[%s][%s] %s" % [Level.keys()[level], tag, message]
	match level:
		Level.WARN:
			push_warning(line)
		Level.ERROR:
			push_error(line)
		_:
			print(line)
