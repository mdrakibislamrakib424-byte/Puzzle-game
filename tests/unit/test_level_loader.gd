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
	assert_true(LevelLoader.count_available() >= 200, "need 80 maze levels, 30 mechanic levels and 90 challenges")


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
		assert_true(level.width <= 15 and level.height <= 20, "level %d board is too big for thick lines" % level_id)
		if level_id <= 80:
			# Maze levels: the board is completely filled with short twisting snakes.
			# 1-4 gentle, from 5 on very hard but always solvable.
			var needed: int = 4
			if level_id >= 5:
				needed = maxi(8, int(model.arrow_count() * 0.4))
			assert_true(GreedySolver.count_layers(model) >= needed, "maze level %d is too easy" % level_id)
			assert_true(model.arrow_count() >= 8, "maze level %d needs more snakes" % level_id)
			assert_eq(model.get_occupied_cells().size(), level.width * level.height, "maze level %d must be completely filled" % level_id)


## Levels 81-200 (Mechanic Lab and Challenges): snake boards that are completely filled with new rules.
## Patrol (94) and Growing Board (95) keep free cells on purpose, so they are skipped.
func test_mechanic_lab_levels_are_full_boards() -> void:
	for level_id: int in range(81, 201):
		if level_id == 94 or level_id == 95:
			continue
		var level: LevelData = LevelLoader.load_level(level_id)
		assert_true(level != null, "level %d must load" % level_id)
		if level == null:
			continue
		var model: GridModel = GridModel.new()
		assert_eq(model.load_level(level), OK, "level %d geometry" % level_id)
		var playable: int = level.width * level.height - level.holes.size() - level.walls.size()
		assert_eq(model.get_occupied_cells().size(), playable, "lab level %d must be completely filled" % level_id)
		assert_true(model.arrow_count() >= 12, "lab level %d needs many snakes" % level_id)


func test_boards_grow_from_level_to_level() -> void:
	var previous_area: int = 0
	var first_area: int = 0
	var last_area: int = 0
	for level_id: int in range(1, 81):
		var level: LevelData = LevelLoader.load_level(level_id)
		var area: int = level.width * level.height
		assert_true(area >= previous_area, "level %d must not be smaller than level %d" % [level_id, level_id - 1])
		if level_id == 1:
			first_area = area
		last_area = area
		previous_area = area
	assert_true(last_area >= first_area * 5, "level 80 should be much bigger than level 1")
