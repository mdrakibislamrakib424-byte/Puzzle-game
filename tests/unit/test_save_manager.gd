extends "res://tests/test_case.gd"
## SaveManager tests. Uses isolated test files, never the real save.

const SaveManagerScript: GDScript = preload("res://scripts/managers/save_manager.gd")

const TEST_SAVE: String = "user://_test_save.json"
const TEST_BACKUP: String = "user://_test_save.bak"
const TEST_TEMP: String = "user://_test_save.tmp"

var _created: Array[Node] = []


func before_each() -> void:
	_remove_test_files()


func after_each() -> void:
	for node: Node in _created:
		node.free()
	_created.clear()
	_remove_test_files()


func test_first_run_uses_defaults() -> void:
	var sm: Node = _make_manager()
	assert_eq(sm.get_int("progress", "unlocked_level"), 1)
	assert_true(sm.get_bool("settings", "sound_enabled"))
	assert_eq(sm.load_game(), ERR_FILE_NOT_FOUND)


func test_save_and_reload_roundtrip() -> void:
	var sm: Node = _make_manager()
	sm.set_value("progress", "unlocked_level", 7)
	assert_eq(sm.save_game(), OK)
	assert_false(sm.is_dirty())

	var sm2: Node = _make_manager()
	assert_eq(sm2.get_int("progress", "unlocked_level"), 7, "int must survive JSON roundtrip")


func test_corrupt_main_recovers_from_backup() -> void:
	var sm: Node = _make_manager()
	sm.set_value("progress", "unlocked_level", 3)
	sm.save_game()
	sm.set_value("progress", "unlocked_level", 4)
	sm.save_game()  # backup now holds level 3

	_write_text(TEST_SAVE, "garbage {{{")
	var sm2: Node = _make_manager()
	assert_eq(sm2.get_int("progress", "unlocked_level"), 3, "should recover from backup")


func test_corrupt_without_backup_returns_defaults() -> void:
	var sm: Node = _make_manager()
	sm.set_value("progress", "unlocked_level", 5)
	sm.save_game()  # first save: no backup exists

	_write_text(TEST_SAVE, "garbage")
	assert_eq(sm.load_game(), ERR_FILE_CORRUPT)
	assert_eq(sm.get_int("progress", "unlocked_level"), 1)


func test_tampered_checksum_is_rejected() -> void:
	var sm: Node = _make_manager()
	sm.set_value("progress", "unlocked_level", 9)
	sm.save_game()

	var envelope: Dictionary = JSON.parse_string(_read_text(TEST_SAVE))
	envelope["checksum"] = "tampered"
	_write_text(TEST_SAVE, JSON.stringify(envelope))
	assert_eq(sm.load_game(), ERR_FILE_CORRUPT)
	assert_eq(sm.get_int("progress", "unlocked_level"), 1)


func test_missing_keys_are_merged_from_defaults() -> void:
	var payload: String = JSON.stringify({"save_version": 1, "progress": {}}, "", true)
	var envelope: Dictionary = {"version": 1, "checksum": payload.sha256_text(), "payload": payload}
	_write_text(TEST_SAVE, JSON.stringify(envelope))

	var sm: Node = _make_manager()
	assert_eq(sm.get_int("progress", "unlocked_level"), 1, "default merged into old save")
	assert_true(sm.get_bool("settings", "music_enabled"), "missing section merged")


func test_migrate_old_save_gets_current_version() -> void:
	var sm: Node = _make_manager()
	var migrated: Dictionary = sm.migrate({"progress": {"unlocked_level": 2}})
	assert_eq(migrated["save_version"], sm.SAVE_VERSION)
	assert_eq(migrated["progress"]["unlocked_level"], 2, "existing data preserved")


# ------------------------------------------------------------------- helpers

func _make_manager() -> Node:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = TEST_SAVE
	sm.backup_path = TEST_BACKUP
	sm.temp_path = TEST_TEMP
	host.add_child(sm)  # _ready() loads from the test paths
	_created.append(sm)
	return sm


func _remove_test_files() -> void:
	for path: String in [TEST_SAVE, TEST_BACKUP, TEST_TEMP]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _write_text(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read_text(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var text: String = file.get_as_text()
	file.close()
	return text
