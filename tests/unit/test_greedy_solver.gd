extends "res://tests/test_case.gd"
## Solver tests.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const GreedySolver = preload("res://scripts/solver/greedy_solver.gd")


func _model(width: int, height: int, entries: Array[Vector3i]) -> GridModel:
	var model: GridModel = GridModel.new()
	assert_eq(model.setup(width, height, entries), OK)
	return model


func test_chain_is_solvable_in_valid_order() -> void:
	# A(0,0)->E blocked by B(1,0)->E blocked by C(2,0)->N (free).
	var model: GridModel = _model(3, 1, [Vector3i(0, 0, 2), Vector3i(1, 0, 2), Vector3i(2, 0, 0)])
	assert_true(GreedySolver.is_solvable(model))
	var order: Array[Vector2i] = GreedySolver.solve(model)
	assert_eq(order.size(), 3)
	# Replaying the order on the real model must clear it without a single block.
	for cell: Vector2i in order:
		assert_eq(model.try_exit(cell), GridModel.MoveResult.EXITED)
	assert_true(model.is_cleared())


func test_facing_arrows_are_unsolvable() -> void:
	var model: GridModel = _model(2, 1, [Vector3i(0, 0, 2), Vector3i(1, 0, 6)])
	assert_false(GreedySolver.is_solvable(model))
	assert_true(GreedySolver.solve(model).is_empty())


func test_layer_count() -> void:
	var model: GridModel = _model(3, 1, [Vector3i(0, 0, 2), Vector3i(1, 0, 2), Vector3i(2, 0, 0)])
	assert_eq(GreedySolver.count_layers(model), 3)


func test_empty_board_counts_as_solved() -> void:
	assert_true(GreedySolver.is_solvable(_model(3, 3, [])))
