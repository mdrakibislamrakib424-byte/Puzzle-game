extends "res://tests/test_case.gd"
## Smoke test: the game screen must build and survive a few taps without errors.

const GameScene: PackedScene = preload("res://scenes/game/game.tscn")


func test_game_screen_builds_and_accepts_taps() -> void:
	var screen: Control = GameScene.instantiate() as Control
	host.add_child(screen)
	await host.get_tree().process_frame
	await host.get_tree().process_frame
	assert_true(screen.is_inside_tree())
	screen._on_cell_tapped(Vector2i(0, 0))  # may exit or block; must never crash
	screen._on_undo_pressed()
	screen._on_restart_pressed()
	for i: int in 3:
		screen._on_mode_pressed()  # cycles Normal -> Practice -> No mistake -> Normal
	await host.get_tree().process_frame
	screen.queue_free()
	await host.get_tree().process_frame
