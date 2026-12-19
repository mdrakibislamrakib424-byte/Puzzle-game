extends "res://tests/test_case.gd"
## Background picture handling (uses the real autoload, restores state afterwards).

const TEST_IMAGE: String = "user://_test_background.png"


func after_each() -> void:
	if FileAccess.file_exists(TEST_IMAGE):
		DirAccess.remove_absolute(TEST_IMAGE)
	ThemeManager.clear_background()


func test_background_can_be_set_and_removed() -> void:
	var image: Image = Image.create(64, 48, false, Image.FORMAT_RGB8)
	image.fill(Color(0.2, 0.4, 0.8))
	assert_eq(image.save_png(TEST_IMAGE), OK)
	assert_eq(ThemeManager.set_background_from_path(TEST_IMAGE), OK)
	assert_true(ThemeManager.has_background())
	ThemeManager.clear_background()
	assert_false(ThemeManager.has_background())


func test_unreadable_picture_is_rejected() -> void:
	assert_true(ThemeManager.set_background_from_path("user://missing-picture.png") != OK)
	assert_false(ThemeManager.has_background())


func test_dim_cycles_through_steps() -> void:
	var first: float = ThemeManager.cycle_dim()
	var second: float = ThemeManager.cycle_dim()
	assert_true(first != second)
	assert_true(second >= 0.0 and second <= 0.6)
