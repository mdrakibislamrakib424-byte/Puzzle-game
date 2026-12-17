extends "res://tests/test_case.gd"
## Direction helper tests.

const Direction = preload("res://scripts/grid/direction.gd")


func test_cardinal_vectors() -> void:
	assert_eq(Direction.to_vector(Direction.Dir.N), Vector2i(0, -1))
	assert_eq(Direction.to_vector(Direction.Dir.E), Vector2i(1, 0))
	assert_eq(Direction.to_vector(Direction.Dir.S), Vector2i(0, 1))
	assert_eq(Direction.to_vector(Direction.Dir.W), Vector2i(-1, 0))


func test_diagonal_vectors() -> void:
	assert_eq(Direction.to_vector(Direction.Dir.NE), Vector2i(1, -1))
	assert_eq(Direction.to_vector(Direction.Dir.SW), Vector2i(-1, 1))


func test_validity() -> void:
	assert_true(Direction.is_valid(0))
	assert_true(Direction.is_valid(7))
	assert_false(Direction.is_valid(-1))
	assert_false(Direction.is_valid(8))


func test_vector_wraps_around() -> void:
	assert_eq(Direction.to_vector(8), Direction.to_vector(0))
	assert_eq(Direction.to_vector(-1), Direction.to_vector(7))


func test_angle_quarter_turn() -> void:
	assert_true(is_equal_approx(Direction.to_angle(Direction.Dir.E), PI / 2.0))
