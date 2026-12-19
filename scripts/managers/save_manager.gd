extends Node
## Persistent save system (autoload "SaveManager").
##
## File format (JSON): {"version": int, "checksum": String, "payload": String}
##  - payload  = JSON text of the save data
##  - checksum = SHA-256 of the payload text (detects corruption / tampering)
##
## Safety features:
##  - Atomic write (temp file -> rename) so a crash never leaves a half-written save
##  - Automatic backup of the last valid save, used if the main save is corrupt
##  - Version migration (save_version) and additive default-merging
##
## NOTE: JSON stores numbers as floats. Always read integers with get_int().

const C = preload("res://scripts/core/constants.gd")

const SAVE_VERSION: int = 1

var save_path: String = "user://save.json"
var backup_path: String = "user://save.bak"
var temp_path: String = "user://save.tmp"

var _data: Dictionary = {}
var _is_dirty: bool = false


func _ready() -> void:
	var err: Error = load_game()
	if err == ERR_FILE_CORRUPT:
		Log.error("SaveManager", "Save corrupt and no valid backup; started with defaults")


# ---------------------------------------------------------------- public API

## Loads the save. Returns OK (loaded or recovered from backup),
## ERR_FILE_NOT_FOUND (first run, defaults used) or ERR_FILE_CORRUPT (defaults used).
func load_game() -> Error:
	var primary: Dictionary = _read_file(save_path)
	if primary["error"] == OK:
		_apply_loaded(primary["data"])
		return OK

	var backup: Dictionary = _read_file(backup_path)
	if backup["error"] == OK:
		Log.warn("SaveManager", "Main save unusable; recovered from backup")
		_apply_loaded(backup["data"])
		return OK

	_data = default_data()
	_is_dirty = false
	EventBus.save_loaded.emit()
	if primary["error"] == ERR_FILE_NOT_FOUND and backup["error"] == ERR_FILE_NOT_FOUND:
		return ERR_FILE_NOT_FOUND
	return ERR_FILE_CORRUPT


## Saves atomically. Returns OK on success.
func save_game() -> Error:
	_data["save_version"] = SAVE_VERSION
	var payload: String = JSON.stringify(_data, "", true)
	var envelope: Dictionary = {
		"version": SAVE_VERSION,
		"checksum": payload.sha256_text(),
		"payload": payload,
	}
	var text: String = JSON.stringify(envelope)

	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		var open_err: Error = FileAccess.get_open_error()
		Log.error("SaveManager", "Cannot open temp file (%s)" % error_string(open_err))
		EventBus.save_completed.emit(false)
		return open_err
	file.store_string(text)
	file.close()

	# Keep the last VALID save as backup (never overwrite a good backup with a bad file).
	if _read_file(save_path)["error"] == OK:
		DirAccess.copy_absolute(save_path, backup_path)

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	var rename_err: Error = DirAccess.rename_absolute(temp_path, save_path)
	if rename_err != OK:
		Log.error("SaveManager", "Rename failed (%s)" % error_string(rename_err))
		EventBus.save_completed.emit(false)
		return rename_err

	_is_dirty = false
	EventBus.save_completed.emit(true)
	return OK


func save_if_dirty() -> void:
	if _is_dirty:
		save_game()


func is_dirty() -> bool:
	return _is_dirty


func get_value(section: String, key: String, default_value: Variant = null) -> Variant:
	var sec: Variant = _data.get(section, null)
	if sec is Dictionary and (sec as Dictionary).has(key):
		return (sec as Dictionary)[key]
	return default_value


func get_int(section: String, key: String, default_value: int = 0) -> int:
	return int(get_value(section, key, default_value))


func get_bool(section: String, key: String, default_value: bool = false) -> bool:
	return bool(get_value(section, key, default_value))


func set_value(section: String, key: String, value: Variant) -> void:
	if not (_data.get(section, null) is Dictionary):
		_data[section] = {}
	(_data[section] as Dictionary)[key] = value
	_is_dirty = true
	if section == C.SECTION_SETTINGS:
		EventBus.settings_changed.emit(key, value)


func reset_to_defaults() -> void:
	_data = default_data()
	_is_dirty = true


## Default save structure. Add new keys here; old saves get them merged automatically.
func default_data() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		C.SECTION_PROFILE: {
			"created_at": int(Time.get_unix_time_from_system()),
			"player_name": "",
		},
		C.SECTION_PROGRESS: {
			"unlocked_level": 1,
			"unlocked_world": 1,
		},
		C.SECTION_SETTINGS: {
			"sound_enabled": true,
			"music_enabled": true,
			"haptics_enabled": true,
			"reduced_motion": false,
			"high_contrast": false,
			"colorblind_mode": false,
			"double_tap_confirm": false,
			"theme": "paper",
			"custom_background": false,
			"bg_dim": 0.25,
			"language": C.DEFAULT_LANGUAGE,
		},
		C.SECTION_STATS: {
			"total_wins": 0,
			"total_failures": 0,
			"total_moves": 0,
			"total_hints_used": 0,
			"total_playtime_seconds": 0,
		},
	}


## Upgrades old save data step by step to SAVE_VERSION.
func migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("save_version", 0))
	if version > SAVE_VERSION:
		Log.warn("SaveManager", "Save is from a newer app version (%d); keeping as-is" % version)
		return data
	while version < SAVE_VERSION:
		match version:
			0:
				data = _migrate_0_to_1(data)
		version += 1
	data["save_version"] = SAVE_VERSION
	return data


# ------------------------------------------------------------------ internals

func _migrate_0_to_1(data: Dictionary) -> Dictionary:
	# Version 0 had no schema; version 1 only adds "save_version".
	return data


func _apply_loaded(data: Dictionary) -> void:
	var migrated: Dictionary = migrate(data)
	_merge_defaults(migrated, default_data())
	_data = migrated
	_is_dirty = false
	EventBus.save_loaded.emit()


## Adds missing keys from defaults without touching existing values (additive).
func _merge_defaults(target: Dictionary, defaults: Dictionary) -> void:
	for key: Variant in defaults.keys():
		if not target.has(key):
			target[key] = defaults[key]
		elif target[key] is Dictionary and defaults[key] is Dictionary:
			_merge_defaults(target[key], defaults[key])


## Returns {"error": Error, "data": Dictionary}. Verifies the checksum.
func _read_file(path: String) -> Dictionary:
	var fail: Dictionary = {"error": ERR_FILE_CORRUPT, "data": {}}
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND, "data": {}}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error(), "data": {}}
	var text: String = file.get_as_text()
	file.close()

	var outer: JSON = JSON.new()
	if outer.parse(text) != OK or not (outer.data is Dictionary):
		return fail
	var envelope: Dictionary = outer.data
	if not (envelope.has("checksum") and envelope.has("payload")):
		return fail

	var payload: String = str(envelope["payload"])
	if payload.sha256_text() != str(envelope["checksum"]):
		return fail

	var inner: JSON = JSON.new()
	if inner.parse(payload) != OK or not (inner.data is Dictionary):
		return fail
	return {"error": OK, "data": inner.data}
