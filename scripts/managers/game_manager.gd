extends Node
## Global game state machine (autoload "GameManager").
## Only allowed transitions succeed; every change is broadcast on EventBus.

enum GameState { BOOT, MENU, PLAYING, PAUSED }

const ALLOWED_TRANSITIONS: Dictionary = {
	GameState.BOOT: [GameState.MENU],
	GameState.MENU: [GameState.PLAYING],
	GameState.PLAYING: [GameState.PAUSED, GameState.MENU],
	GameState.PAUSED: [GameState.PLAYING, GameState.MENU],
}

var state: GameState = GameState.BOOT


## Returns true if the transition happened.
func change_state(new_state: GameState) -> bool:
	if new_state == state:
		return false
	if not can_transition(state, new_state):
		Log.warn("GameManager", "Blocked transition %s -> %s" % [
			GameState.keys()[state], GameState.keys()[new_state]])
		return false
	var previous: GameState = state
	state = new_state
	EventBus.game_state_changed.emit(previous, new_state)
	return true


func can_transition(from_state: GameState, to_state: GameState) -> bool:
	var allowed: Array = ALLOWED_TRANSITIONS.get(from_state, [])
	return to_state in allowed


func get_app_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Auto-save when the app is backgrounded or closed (Android safety).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.save_if_dirty()
