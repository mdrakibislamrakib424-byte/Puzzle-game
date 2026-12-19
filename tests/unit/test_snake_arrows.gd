extends "res://tests/test_case.gd"
## Bent "snake" arrows: a body made of several cells with turns.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const PuzzleSolver = preload("res://scripts/solver/puzzle_solver.gd")

var _m: GridModel


func before_each() -> void:
	_m = GridModel.new()


func _load(width: int, height: int, specs: Array[Dictionary]) -> Error:
	var level: LevelData = LevelData.new()
	level.width = width
	level.height = height
	level.specs = specs
	return _m.load_level(level)


func test_bent_snake_occupies_all_its_cells() -> void:
	# Head (2,0) facing E, body goes (1,0) then (1,1): an L shape.
	assert_eq(_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[1, 0], [1, 1]]}]), OK)
	assert_true(_m.has_arrow(Vector2i(2, 0)))
	assert_true(_m.has_arrow(Vector2i(1, 0)))
	assert_true(_m.has_arrow(Vector2i(1, 1)))
	assert_eq(_m.arrow_count(), 1)


func test_tapping_any_body_cell_exits_the_whole_snake() -> void:
	_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[1, 0], [1, 1]]}])
	assert_eq(_m.tap(Vector2i(1, 1)), GridModel.MoveResult.EXITED)
	assert_true(_m.is_cleared())
	assert_eq(_m.last_removed[0]["arrow"].cells.size(), 3)


func test_only_the_head_path_matters() -> void:
	# The snake's body is next to another arrow but the head looks the other way.
	_load(4, 3, [{"x": 3, "y": 0, "dir": 2, "body": [[2, 0], [2, 1]]}, {"x": 0, "y": 1, "dir": 2}])
	assert_eq(_m.tap(Vector2i(3, 0)), GridModel.MoveResult.EXITED)
	assert_eq(_m.tap(Vector2i(0, 1)), GridModel.MoveResult.EXITED, "free after the snake left")


func test_head_ray_is_blocked_by_another_snake_body() -> void:
	_load(4, 3, [{"x": 0, "y": 1, "dir": 2}, {"x": 3, "y": 0, "dir": 0, "body": [[3, 1]]}])
	assert_eq(_m.find_blocker(Vector2i(0, 1)), Vector2i(3, 1))
	assert_eq(_m.tap(Vector2i(0, 1)), GridModel.MoveResult.BLOCKED)


func test_invalid_bodies_are_rejected() -> void:
	assert_eq(_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[0, 0]]}]), ERR_INVALID_DATA, "not adjacent")
	assert_eq(_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[1, 0], [2, 0]]}]), ERR_INVALID_DATA, "overlaps itself")
	assert_eq(_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[9, 9]]}]), ERR_INVALID_DATA, "outside")


func test_two_snakes_cannot_overlap() -> void:
	assert_eq(_load(4, 3, [{"x": 2, "y": 0, "dir": 2, "body": [[1, 0]]}, {"x": 1, "y": 0, "dir": 0}]),
		ERR_INVALID_DATA)


func test_snake_puzzle_is_solved_by_the_solver() -> void:
	# A needs B gone first (B sits on A's path), B is free.
	_load(5, 3, [{"x": 1, "y": 0, "dir": 2, "body": [[0, 0]]}, {"x": 3, "y": 0, "dir": 0, "body": [[3, 1]]}])
	assert_true(PuzzleSolver.is_solvable(_m))
	var order: Array[Vector2i] = PuzzleSolver.solve(_m)
	assert_eq(order.size(), 2)
	for cell: Vector2i in order:
		assert_eq(_m.tap(cell), GridModel.MoveResult.EXITED)
	assert_true(_m.is_cleared())
