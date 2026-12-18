extends "res://tests/test_case.gd"
## Solver behaviour on special mechanics.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const ExactSolver = preload("res://scripts/solver/exact_solver.gd")
const PuzzleSolver = preload("res://scripts/solver/puzzle_solver.gd")


func _model(width: int, height: int, specs: Array[Dictionary]) -> GridModel:
	var level: LevelData = LevelData.new()
	level.width = width
	level.height = height
	level.specs = specs
	var model: GridModel = GridModel.new()
	assert_eq(model.load_level(level), OK)
	return model


func test_rotating_and_hidden_are_solvable_by_greedy() -> void:
	var model: GridModel = _model(3, 3, [{"x": 0, "y": 0, "dir": 2, "type": "rotating"},
			{"x": 1, "y": 0, "dir": 0}, {"x": 2, "y": 2, "dir": 0, "hidden": true}])
	assert_true(model.is_monotone())
	assert_true(PuzzleSolver.is_solvable(model))


func test_locked_arrow_with_impossible_lock_is_unsolvable() -> void:
	var model: GridModel = _model(2, 1, [{"x": 0, "y": 0, "dir": 0, "lock": 5}])
	assert_false(PuzzleSolver.is_solvable(model))


func test_exact_solver_handles_moving_arrows() -> void:
	var model: GridModel = _model(3, 3, [{"x": 0, "y": 1, "dir": 4, "type": "moving", "patrol": 2},
			{"x": 2, "y": 0, "dir": 0}])
	assert_false(model.is_monotone())
	assert_true(PuzzleSolver.is_solvable(model))


func test_solution_replays_on_the_real_board() -> void:
	var model: GridModel = _model(3, 3, [{"x": 0, "y": 1, "dir": 4, "type": "moving", "patrol": 2},
			{"x": 2, "y": 0, "dir": 0}])
	var taps: Array[Vector2i] = ExactSolver.solve(model)
	assert_false(taps.is_empty())
	for cell: Vector2i in taps:
		model.tap(cell)
	assert_true(model.is_cleared())
