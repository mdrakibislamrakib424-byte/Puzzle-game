extends "res://tests/test_case.gd"
## GameManager state-machine tests (uses a fresh instance, not the autoload).

const GameManagerScript: GDScript = preload("res://scripts/managers/game_manager.gd")

var _gm: Node


func before_each() -> void:
	_gm = GameManagerScript.new()
	host.add_child(_gm)


func after_each() -> void:
	_gm.free()


func test_initial_state_is_boot() -> void:
	assert_eq(_gm.state, _gm.GameState.BOOT)


func test_valid_transition_succeeds() -> void:
	assert_true(_gm.change_state(_gm.GameState.MENU))
	assert_eq(_gm.state, _gm.GameState.MENU)


func test_invalid_transition_is_blocked() -> void:
	assert_false(_gm.change_state(_gm.GameState.PLAYING), "BOOT -> PLAYING must be blocked")
	assert_eq(_gm.state, _gm.GameState.BOOT)


func test_same_state_is_noop() -> void:
	assert_false(_gm.change_state(_gm.GameState.BOOT))


func test_transition_emits_event() -> void:
	var captured: Array = []
	var callback: Callable = func(previous: int, current: int) -> void:
		captured.append([previous, current])
	EventBus.game_state_changed.connect(callback)
	_gm.change_state(_gm.GameState.MENU)
	EventBus.game_state_changed.disconnect(callback)
	assert_eq(captured.size(), 1)
	assert_eq(captured[0], [_gm.GameState.BOOT, _gm.GameState.MENU])
