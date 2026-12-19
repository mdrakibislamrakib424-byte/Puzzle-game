extends "res://tests/test_case.gd"
## Sanity checks for project-level configuration.

const AUTOLOADS: Array[String] = ["EventBus", "Log", "SaveManager", "ThemeManager", "AudioManager", "GameManager"]


func test_portrait_resolution() -> void:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	assert_true(height > width, "game must be portrait")


func test_autoloads_registered() -> void:
	for autoload_name: String in AUTOLOADS:
		assert_true(ProjectSettings.has_setting("autoload/%s" % autoload_name),
			"missing autoload %s" % autoload_name)


func test_main_scene_exists() -> void:
	var path: String = str(ProjectSettings.get_setting("application/run/main_scene"))
	assert_true(ResourceLoader.exists(path), "main scene missing: %s" % path)


func test_version_is_semver() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version"))
	var regex: RegEx = RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	assert_true(regex.search(version) != null, "bad version: %s" % version)
