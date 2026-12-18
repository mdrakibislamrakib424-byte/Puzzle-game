extends "res://tests/test_case.gd"
## LevelLoader tests + validation of every shipped level.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const GreedySolver = preload("res://scripts/solver/greedy_solver.gd")
const PuzzleSolver = preload("res://scripts/solver/puzzle_solver.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")
const LevelLoader = preload("res://scripts/grid/level_loader.gd")


func test_path_format() -> void:
	assert_eq(LevelLoader.path_for(1), "res://data/levels/world_01/level_001.json")
	assert_eq(LevelLoader.path_for(50), "res://data/levels/world_01/level_050.json")
	assert_eq(LevelLoader.path_for(51), "res://data/levels/world_02/level_051.json")


func test_parse_rejects_bad_data() -> void:
	assert_true(LevelLoader.parse_dictionary({}) == null, "empty")
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 3, "height": 3, "arrows": "x"}) == null, "arrows not array")
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 0, "height": 3, "arrows": []}) == null, "zero width")
	assert_true(LevelLoader.parse_dictionary({"id": 1, "width": 3, "height": 3, "arrows": [[1, 2]]}) == null, "bad arrow entry")


func test_parse_accepts_valid_data() -> void:
	var level: RefCounted = LevelLoader.parse_dictionary({"id": 7, "width": 3, "height": 2, "lives": 2, "arrows": [[0, 0, 2]]})
	assert_true(level != null)
	assert_eq(level.id, 7)
	assert_eq(level.lives, 2)
	assert_eq(level.arrows.size(), 1)


func test_prototype_levels_exist() -> void:
	assert_true(LevelLoader.count_available() >= 30, "need at least 30 alpha levels")


func test_every_shipped_level_is_valid_and_solvable() -> void:
	var count: int = LevelLoader.count_available()
	for level_id: int in range(1, count + 1):
		var level: LevelData = LevelLoader.load_level(level_id)
		assert_true(level != null, "level %d must load" % level_id)
		if level == null:
			continue
		assert_eq(level.id, level_id, "id matches file name (level %d)" % level_id)
		assert_true(level.arrows.size() > 0, "level %d has arrows" % level_id)
		var model: GridModel = GridModel.new()
		assert_eq(model.load_level(level), OK, "level %d geometry" % level_id)
		assert_true(PuzzleSolver.is_solvable(model), "level %d must be solvable" % level_id)
		if level_id <= 10:
			assert_true(GreedySolver.count_layers(model) >= 2, "level %d must need some thinking" % level_id)
