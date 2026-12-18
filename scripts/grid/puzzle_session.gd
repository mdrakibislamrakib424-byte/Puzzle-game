extends RefCounted
## One play-through of a level: lives, moves, mistakes, undo, recovery, win/lose.
## UI listens to the signals; all rules live here and in GridModel.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")

enum State { PLAYING, WON, LOST }
## NORMAL = limited lives. PRACTICE = unlimited lives, no stars/progress.
## NO_MISTAKE = a single life.
enum Mode { NORMAL, PRACTICE, NO_MISTAKE }

const MAX_RECOVERIES: int = 1

signal arrow_exited(cell: Vector2i, direction: int)
signal arrow_destroyed(cell: Vector2i)
signal arrow_blocked(cell: Vector2i, blocker: Vector2i)
signal arrow_rejected(cell: Vector2i, reason: int)
signal arrow_rotated(cell: Vector2i)
signal arrow_revealed(cell: Vector2i)
signal arrow_restored(cell: Vector2i, direction: int)
signal arrows_added(cells: Array[Vector2i])
signal board_changed
signal lives_changed(lives: int)
signal state_changed(new_state: int)

var model: GridModel = GridModel.new()
var level: LevelData
var mode: Mode = Mode.NORMAL
var lives: int = 0
var max_lives: int = 0
var moves: int = 0
var mistakes: int = 0
var recoveries_used: int = 0
var state: State = State.PLAYING

var _history: Array[Dictionary] = []


func start(level_data: LevelData, play_mode: Mode = Mode.NORMAL) -> Error:
	var err: Error = model.load_level(level_data)
	if err != OK:
		return err
	level = level_data
	mode = play_mode
	max_lives = 1 if play_mode == Mode.NO_MISTAKE else level_data.lives
	lives = max_lives
	moves = 0
	mistakes = 0
	recoveries_used = 0
	_history.clear()
	state = State.PLAYING
	return OK


func has_infinite_lives() -> bool:
	return mode == Mode.PRACTICE


## Handles a tap. Returns a GridModel.MoveResult value.
func tap(cell: Vector2i) -> int:
	if state != State.PLAYING:
		return GridModel.MoveResult.INVALID

	var before: Dictionary = model.snapshot()
	var result: int = model.tap(cell)

	if result == GridModel.MoveResult.EXITED:
		_push_history(before)
		_emit_removals()
		if not model.last_added.is_empty():
			arrows_added.emit(model.last_added.duplicate())
		board_changed.emit()
		if model.is_cleared():
			_set_state(State.WON)
	elif result == GridModel.MoveResult.ROTATED:
		_push_history(before)
		arrow_rotated.emit(cell)
		board_changed.emit()
	elif result == GridModel.MoveResult.REVEALED:
		_push_history(before)
		arrow_revealed.emit(cell)
		board_changed.emit()
	elif result == GridModel.MoveResult.BLOCKED:
		arrow_blocked.emit(cell, model.find_blocker(cell))
		_register_mistake()
	elif result == GridModel.MoveResult.WRONG_ORDER:
		arrow_rejected.emit(cell, result)
		_register_mistake()
	elif result != GridModel.MoveResult.INVALID:
		# LOCKED / FROZEN / COVERED: feedback only, no penalty.
		arrow_rejected.emit(cell, result)
	return result


func can_undo() -> bool:
	return state == State.PLAYING and not _history.is_empty()


## Reverts the last board-changing action. Lives are NOT refunded.
func undo() -> bool:
	if not can_undo():
		return false
	var entry: Dictionary = _history.pop_back()
	var ids_before: Array[int] = model.get_arrow_ids()
	model.restore_snapshot(entry["state"])
	moves = int(entry["moves"])
	for arrow: Variant in model.get_arrows():
		if not (arrow.id in ids_before):
			arrow_restored.emit(arrow.cells[0], arrow.dir)
	board_changed.emit()
	return true


func can_recover() -> bool:
	return state == State.LOST and recoveries_used < MAX_RECOVERIES


## Second chance after losing: continue with one life (once per attempt).
func recover() -> bool:
	if not can_recover():
		return false
	recoveries_used += 1
	lives = 1
	lives_changed.emit(lives)
	_set_state(State.PLAYING)
	return true


## 3 stars = no mistakes, 2 = one mistake, 1 = more. 0 unless won (never in practice).
func star_rating() -> int:
	if state != State.WON or mode == Mode.PRACTICE:
		return 0
	if mistakes == 0:
		return 3
	if mistakes == 1:
		return 2
	return 1


func _push_history(before: Dictionary) -> void:
	_history.append({"state": before, "moves": moves})
	moves += 1


func _emit_removals() -> void:
	for event: Dictionary in model.last_removed:
		var cell: Vector2i = event["cell"]
		if bool(event["destroyed"]):
			arrow_destroyed.emit(cell)
		else:
			arrow_exited.emit(cell, int(event["dir"]))


func _register_mistake() -> void:
	mistakes += 1
	if mode == Mode.PRACTICE:
		return
	lives -= 1
	lives_changed.emit(lives)
	if lives <= 0:
		_set_state(State.LOST)


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(new_state)
