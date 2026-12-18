extends "res://tests/test_case.gd"
## Practice / no-mistake modes, recovery and snapshot undo.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")


## A(0,0)->E is blocked by B(1,0)->N. B exits freely, then A.
func _session(mode: PuzzleSession.Mode, lives: int = 3) -> PuzzleSession:
	var level: LevelData = LevelData.new()
	level.width = 3
	level.height = 1
	level.lives = lives
	level.specs = [{"x": 0, "y": 0, "dir": 2}, {"x": 1, "y": 0, "dir": 0}]
	var session: PuzzleSession = PuzzleSession.new()
	assert_eq(session.start(level, mode), OK)
	return session


func test_practice_mode_never_loses_and_gives_no_stars() -> void:
	var session: PuzzleSession = _session(PuzzleSession.Mode.PRACTICE, 1)
	for i: int in 5:
		session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.PLAYING)
	assert_eq(session.mistakes, 5)
	session.tap(Vector2i(1, 0))
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.WON)
	assert_eq(session.star_rating(), 0)


func test_no_mistake_mode_has_one_life() -> void:
	var session: PuzzleSession = _session(PuzzleSession.Mode.NO_MISTAKE)
	assert_eq(session.lives, 1)
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.LOST)


func test_recover_gives_one_more_life_once() -> void:
	var session: PuzzleSession = _session(PuzzleSession.Mode.NORMAL, 1)
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.LOST)
	assert_true(session.can_recover())
	assert_true(session.recover())
	assert_eq(session.state, PuzzleSession.State.PLAYING)
	assert_eq(session.lives, 1)
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.LOST)
	assert_false(session.can_recover(), "only one recovery per attempt")


func test_undo_reverts_rotation_and_reveal() -> void:
	var level: LevelData = LevelData.new()
	level.width = 3
	level.height = 3
	level.lives = 3
	level.specs = [{"x": 0, "y": 0, "dir": 2, "type": "rotating"}, {"x": 1, "y": 0, "dir": 0}]
	var session: PuzzleSession = PuzzleSession.new()
	session.start(level)
	assert_eq(session.tap(Vector2i(0, 0)), GridModel.MoveResult.ROTATED)
	assert_eq(session.model.get_direction(Vector2i(0, 0)), 4)
	assert_true(session.undo())
	assert_eq(session.model.get_direction(Vector2i(0, 0)), 2, "rotation undone")


func test_locked_tap_costs_nothing() -> void:
	var level: LevelData = LevelData.new()
	level.width = 3
	level.height = 1
	level.lives = 3
	level.specs = [{"x": 0, "y": 0, "dir": 0, "lock": 1}, {"x": 2, "y": 0, "dir": 0}]
	var session: PuzzleSession = PuzzleSession.new()
	session.start(level)
	assert_eq(session.tap(Vector2i(0, 0)), GridModel.MoveResult.LOCKED)
	assert_eq(session.lives, 3)
	assert_eq(session.mistakes, 0)
