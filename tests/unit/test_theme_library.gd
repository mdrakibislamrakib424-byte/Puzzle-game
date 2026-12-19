extends "res://tests/test_case.gd"
## Every theme must define all colours the UI needs.

const ThemeLibrary = preload("res://scripts/ui/theme_library.gd")

const REQUIRED_KEYS: Array[String] = [
	"name", "flat", "mono", "line_width", "board_fill", "board_border", "dot", "shadow",
	"bg_top", "bg_bottom", "glow_a", "glow_b", "text", "muted", "accent", "lines",
]


func test_all_themes_are_complete() -> void:
	assert_true(ThemeLibrary.ORDER.size() >= 6, "at least six themes")
	for id: String in ThemeLibrary.ORDER:
		var data: Dictionary = ThemeLibrary.get_theme(id)
		for key: String in REQUIRED_KEYS:
			assert_true(data.has(key), "theme %s misses %s" % [id, key])
		var lines: Array = data["lines"]
		assert_false(lines.is_empty(), "theme %s needs line colours" % id)
		assert_true(lines.size() >= 8, "theme %s needs 8 different line colours" % id)
		var width: float = data["line_width"]
		assert_true(width > 0.05 and width < 0.4, "theme %s line width" % id)


func test_unknown_theme_falls_back_to_default() -> void:
	assert_eq(ThemeLibrary.get_theme("does-not-exist")["name"], ThemeLibrary.get_theme(ThemeLibrary.DEFAULT_ID)["name"])


func test_themes_look_different() -> void:
	var fills: Dictionary = {}
	for id: String in ThemeLibrary.ORDER:
		fills[str(ThemeLibrary.get_theme(id)["board_fill"])] = true
	assert_true(fills.size() >= 4, "board colours must differ between themes")
