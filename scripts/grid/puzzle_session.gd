extends RefCounted
## One play-through of a level: lives, moves, mistakes, undo, win/lose state.
## UI listens to the signals; all rules live here and in GridModel.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")

enum State { PLAYING, WON, LOST }

signal arrow_exited(cell: Vector2i, direction: int)
signal arrow_blocked(cell: Vector2i, blocker: Vector2i)
signal arrow_restored(cell: Vector2i, direction: int)
signal lives_changed(lives: int)
signal state_changed(new_state: int)

var model: GridModel = GridModel.new()
var level: LevelData
var lives: int = 0
var max_lives: int = 0
var moves: int = 0
var mistakes: int = 0
var state: State = State.PLAYING

var _history: Array[Vector3i] = []


func start(level_data: LevelData) -> Error:
	var err: Error = model.setup(level_data.width, level_data.height, level_data.arrows)
	if err != OK:
		return err
	level = level_data
	max_lives = level_data.lives
	lives = level_data.lives
	moves = 0
	mistakes = 0
	_history.clear()
	state = State.PLAYING
	return OK


## Handles a tap. Returns a GridModel.MoveResult value.
func tap(cell: Vector2i) -> int:
	if state != State.PLAYING or not model.has_arrow(cell):
		return GridModel.MoveResult.INVALID

	var direction: int = model.get_direction(cell)
	var blocker: Vector2i = model.find_blocker(cell)
	var result: int = model.try_exit(cell)

	if result == GridModel.MoveResult.EXITED:
		moves += 1
		_history.append(Vector3i(cell.x, cell.y, direction))
		arrow_exited.emit(cell, direction)
		if model.is_cleared():
			_set_state(State.WON)
	elif result == GridModel.MoveResult.BLOCKED:
		mistakes += 1
		lives -= 1
		arrow_blocked.emit(cell, blocker)
		lives_changed.emit(lives)
		if lives <= 0:
			_set_state(State.LOST)
	return result


func can_undo() -> bool:
	return state == State.PLAYING and not _history.is_empty()


## Brings back the last exited arrow. Lives are NOT refunded.
func undo() -> bool:
	if not can_undo():
		return false
	var last: Vector3i = _history.pop_back()
	if not model.restore_arrow(Vector2i(last.x, last.y), last.z):
		return false
	moves = maxi(moves - 1, 0)
	arrow_restored.emit(Vector2i(last.x, last.y), last.z)
	return true


## 3 stars = no mistakes, 2 = one mistake, 1 = more. 0 unless the level is won.
func star_rating() -> int:
	if state != State.WON:
		return 0
	if mistakes == 0:
		return 3
	if mistakes == 1:
		return 2
	return 1


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit(new_state)
