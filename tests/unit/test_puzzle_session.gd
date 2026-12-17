extends "res://tests/test_case.gd"
## PuzzleSession tests: lives, win/lose, undo, stars.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")

## Row of 3: A(0,0)->E is blocked by B(1,0)->N, B exits freely, then A exits.
func _make_session(lives: int = 3) -> PuzzleSession:
	var level: LevelData = LevelData.new()
	level.id = 1
	level.width = 3
	level.height = 1
	level.lives = lives
	level.arrows = [Vector3i(0, 0, 2), Vector3i(1, 0, 0)]
	var session: PuzzleSession = PuzzleSession.new()
	assert_eq(session.start(level), OK)
	return session


func test_start_sets_lives_and_state() -> void:
	var session: PuzzleSession = _make_session()
	assert_eq(session.lives, 3)
	assert_eq(session.state, PuzzleSession.State.PLAYING)


func test_blocked_tap_costs_a_life() -> void:
	var session: PuzzleSession = _make_session()
	assert_eq(session.tap(Vector2i(0, 0)), GridModel.MoveResult.BLOCKED)
	assert_eq(session.lives, 2)
	assert_eq(session.mistakes, 1)
	assert_eq(session.moves, 0)


func test_win_when_all_cleared() -> void:
	var session: PuzzleSession = _make_session()
	session.tap(Vector2i(1, 0))
	assert_eq(session.state, PuzzleSession.State.PLAYING)
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.WON)
	assert_eq(session.star_rating(), 3, "no mistakes = 3 stars")


func test_stars_drop_with_mistakes() -> void:
	var session: PuzzleSession = _make_session()
	session.tap(Vector2i(0, 0))
	session.tap(Vector2i(1, 0))
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.WON)
	assert_eq(session.star_rating(), 2)


func test_lose_at_zero_lives_and_input_locked() -> void:
	var session: PuzzleSession = _make_session(1)
	session.tap(Vector2i(0, 0))
	assert_eq(session.state, PuzzleSession.State.LOST)
	assert_eq(session.star_rating(), 0)
	assert_eq(session.tap(Vector2i(1, 0)), GridModel.MoveResult.INVALID, "no input after game over")


func test_undo_restores_arrow_without_refunding_life() -> void:
	var session: PuzzleSession = _make_session()
	session.tap(Vector2i(0, 0))  # mistake: 2 lives left
	session.tap(Vector2i(1, 0))  # exits
	assert_true(session.can_undo())
	assert_true(session.undo())
	assert_true(session.model.has_arrow(Vector2i(1, 0)))
	assert_eq(session.moves, 0)
	assert_eq(session.lives, 2)
	assert_false(session.can_undo())


func test_signals_are_emitted() -> void:
	var session: PuzzleSession = _make_session()
	var events: Array[String] = []
	session.arrow_blocked.connect(func(_cell: Vector2i, _blocker: Vector2i) -> void: events.append("blocked"))
	session.arrow_exited.connect(func(_cell: Vector2i, _dir: int) -> void: events.append("exited"))
	session.state_changed.connect(func(_state: int) -> void: events.append("state"))
	session.tap(Vector2i(0, 0))
	session.tap(Vector2i(1, 0))
	session.tap(Vector2i(0, 0))
	assert_eq(events, ["blocked", "exited", "exited", "state"])
