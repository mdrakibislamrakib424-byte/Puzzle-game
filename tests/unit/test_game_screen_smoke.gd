extends "res://tests/test_case.gd"
## Smoke test: the game screen must build and survive a few taps without errors.

const GameScene: PackedScene = preload("res://scenes/game/game.tscn")


func test_game_screen_builds_and_accepts_taps() -> void:
	var screen: Control = GameScene.instantiate() as Control
	host.add_child(screen)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	assert_true(screen.is_inside_tree())
	assert_true(screen._home_overlay.visible, "start page shows first")
	assert_true(screen._home_grid.get_child_count() >= 80, "start page lists all levels")
	assert_eq(screen._home_mode_box.get_child_count(), 3, "three play modes on the start page")
	screen._on_home_mode_chosen(1)
	assert_eq(int(screen._mode), 1, "start page can switch the mode")
	screen._on_home_mode_chosen(0)
	screen._on_home_level_selected(3)
	assert_false(screen._home_overlay.visible, "choosing a level closes the start page")
	screen._open_home()
	screen._close_home()
	assert_false(screen._home_overlay.visible)
	screen._on_cell_tapped(Vector2i(0, 0))  # may exit or block; must never crash
	screen._on_undo_pressed()
	screen._on_restart_pressed()
	for i: int in 3:
		screen._on_mode_pressed()  # cycles Normal -> Practice -> No mistake -> Normal
	screen._open_settings()
	assert_true(screen._settings_overlay.visible, "settings open")
	screen._close_settings()
	screen._open_level_select()
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	assert_true(screen._select_overlay.visible, "level list opens")
	assert_true(screen._select_grid.get_child_count() >= 80, "all levels are listed")
	screen._on_level_selected(2)
	assert_false(screen._select_overlay.visible)
	await host.get_tree().process_frame
	screen.queue_free()
	await host.get_tree().process_frame
