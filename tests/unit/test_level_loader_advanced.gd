extends "res://tests/test_case.gd"
## Parsing of advanced level data.

const LevelLoader = preload("res://scripts/grid/level_loader.gd")


func test_object_arrows_are_parsed() -> void:
	var level: RefCounted = LevelLoader.parse_dictionary({
		"id": 1, "width": 4, "height": 4,
		"arrows": [[0, 0, 2], {"x": 1, "y": 1, "dir": 0, "type": "curved", "bend": 2, "turn": -1}],
	})
	assert_true(level != null)
	assert_eq(level.specs.size(), 2)
	assert_eq(level.specs[1]["type"], "curved")
	assert_eq(level.arrows.size(), 2)


func test_unknown_type_is_rejected() -> void:
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 2, "height": 2,
			"arrows": [{"x": 0, "y": 0, "dir": 0, "type": "banana"}]}) == null)


func test_holes_walls_and_expansions() -> void:
	var level: RefCounted = LevelLoader.parse_dictionary({
		"id": 1, "width": 3, "height": 3, "ordered_colors": true,
		"holes": [[0, 0]], "walls": [[2, 2]],
		"expansions": [{"after": 1, "width": 4, "height": 4, "arrows": [[3, 3, 0]]}],
		"arrows": [[1, 1, 0]],
	})
	assert_true(level != null)
	assert_true(level.ordered_colors)
	assert_eq(level.holes.size(), 1)
	assert_eq(level.walls.size(), 1)
	assert_eq(level.expansions.size(), 1)


func test_bad_cells_are_rejected() -> void:
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 2, "height": 2, "arrows": [], "holes": [[1]]}) == null)


func test_body_cells_are_parsed_and_validated() -> void:
	var level: RefCounted = LevelLoader.parse_dictionary({
		"id": 1, "width": 4, "height": 4,
		"arrows": [{"x": 2, "y": 0, "dir": 2, "body": [[1, 0], [1, 1]]}],
	})
	assert_true(level != null)
	assert_eq(level.specs[0]["body"], [[1, 0], [1, 1]])
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 4, "height": 4,
			"arrows": [{"x": 2, "y": 0, "dir": 2, "body": [[1]]}]}) == null)
