extends "res://tests/test_case.gd"
## GridModel rule tests.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const Direction = preload("res://scripts/grid/direction.gd")

var _model: GridModel


func before_each() -> void:
	_model = GridModel.new()


func _setup(width: int, height: int, entries: Array[Vector3i]) -> Error:
	return _model.setup(width, height, entries)


func test_setup_valid() -> void:
	assert_eq(_setup(3, 3, [Vector3i(0, 0, Direction.Dir.E)]), OK)
	assert_eq(_model.arrow_count(), 1)
	assert_true(_model.has_arrow(Vector2i(0, 0)))


func test_setup_rejects_bad_size() -> void:
	assert_eq(_setup(0, 3, []), ERR_INVALID_PARAMETER)


func test_setup_rejects_out_of_bounds_duplicate_and_bad_direction() -> void:
	assert_eq(_setup(3, 3, [Vector3i(5, 0, 0)]), ERR_INVALID_DATA, "out of bounds")
	assert_eq(_setup(3, 3, [Vector3i(0, 0, 0), Vector3i(0, 0, 2)]), ERR_INVALID_DATA, "duplicate cell")
	assert_eq(_setup(3, 3, [Vector3i(0, 0, 9)]), ERR_INVALID_DATA, "bad direction")


func test_free_arrow_exits() -> void:
	_setup(3, 3, [Vector3i(1, 1, Direction.Dir.E)])
	assert_true(_model.can_exit(Vector2i(1, 1)))
	assert_eq(_model.try_exit(Vector2i(1, 1)), GridModel.MoveResult.EXITED)
	assert_true(_model.is_cleared())


func test_blocked_arrow_stays() -> void:
	_setup(3, 1, [Vector3i(0, 0, Direction.Dir.E), Vector3i(2, 0, Direction.Dir.N)])
	assert_eq(_model.find_blocker(Vector2i(0, 0)), Vector2i(2, 0))
	assert_eq(_model.try_exit(Vector2i(0, 0)), GridModel.MoveResult.BLOCKED)
	assert_eq(_model.arrow_count(), 2, "blocked arrow must not be removed")


func test_empty_cell_is_invalid() -> void:
	_setup(3, 3, [])
	assert_eq(_model.try_exit(Vector2i(1, 1)), GridModel.MoveResult.INVALID)


func test_path_cells_to_edge() -> void:
	_setup(4, 1, [Vector3i(0, 0, Direction.Dir.E)])
	assert_eq(_model.get_path_cells(Vector2i(0, 0)).size(), 3)


func test_diagonal_path_and_block() -> void:
	_setup(3, 3, [Vector3i(0, 2, Direction.Dir.NE), Vector3i(2, 0, Direction.Dir.N)])
	assert_eq(_model.find_blocker(Vector2i(0, 2)), Vector2i(2, 0), "diagonal reaches (1,1) then (2,0)")


func test_removing_blocker_frees_path() -> void:
	_setup(3, 1, [Vector3i(0, 0, Direction.Dir.E), Vector3i(1, 0, Direction.Dir.N)])
	assert_false(_model.can_exit(Vector2i(0, 0)))
	_model.try_exit(Vector2i(1, 0))
	assert_true(_model.can_exit(Vector2i(0, 0)))


func test_restore_arrow() -> void:
	_setup(3, 3, [Vector3i(1, 1, Direction.Dir.N)])
	_model.try_exit(Vector2i(1, 1))
	assert_true(_model.restore_arrow(Vector2i(1, 1), Direction.Dir.N))
	assert_false(_model.restore_arrow(Vector2i(1, 1), Direction.Dir.N), "cell already occupied")
	assert_false(_model.restore_arrow(Vector2i(9, 9), Direction.Dir.N), "outside board")
