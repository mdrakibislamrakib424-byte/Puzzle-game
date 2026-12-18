extends "res://tests/test_case.gd"
## Rules of every special arrow type, holes, walls, layers, expansion and snapshots.

const GridModel = preload("res://scripts/grid/grid_model.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")

var _m: GridModel


func before_each() -> void:
	_m = GridModel.new()


## Builds a board from specs (dictionaries with x, y, dir, type, ...).
func _board(width: int, height: int, specs: Array[Dictionary], extra: Dictionary = {}) -> void:
	var level: LevelData = LevelData.new()
	level.width = width
	level.height = height
	level.specs = specs
	level.ordered_colors = bool(extra.get("ordered", false))
	if extra.has("holes"):
		level.holes.assign(extra["holes"])
	if extra.has("walls"):
		level.walls.assign(extra["walls"])
	if extra.has("expansions"):
		level.expansions.assign(extra["expansions"])
	assert_eq(_m.load_level(level), OK, "board must load")


func test_long_arrow_blocks_with_its_body_and_exits_whole() -> void:
	# Long arrow head (2,0) facing E, body (1,0). Arrow at (0,0)->E is blocked by the body.
	_board(4, 1, [{"x": 2, "y": 0, "dir": 2, "length": 2}, {"x": 0, "y": 0, "dir": 2}])
	assert_eq(_m.find_blocker(Vector2i(0, 0)), Vector2i(1, 0))
	assert_eq(_m.tap(Vector2i(1, 0)), GridModel.MoveResult.EXITED, "tapping the body also works")
	assert_eq(_m.arrow_count(), 1)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_curved_path_turns() -> void:
	# From (0,2) go N for 1 cell to (0,1), then turn clockwise (E): (1,1),(2,1).
	_board(3, 3, [{"x": 0, "y": 2, "dir": 0, "type": "curved", "bend": 1, "turn": 1}])
	var path: Array[Vector2i] = _m.get_path_cells(Vector2i(0, 2))
	assert_eq(path, [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)])


func test_curved_arrow_blocked_on_its_turn() -> void:
	_board(3, 3, [{"x": 0, "y": 2, "dir": 0, "type": "curved", "bend": 1, "turn": 1}, {"x": 2, "y": 1, "dir": 0}])
	assert_eq(_m.tap(Vector2i(0, 2)), GridModel.MoveResult.BLOCKED)


func test_double_arrow_exits_either_way() -> void:
	# Double arrow at (1,0): E side blocked by (2,0), W side free.
	_board(3, 1, [{"x": 1, "y": 0, "dir": 2, "type": "double"}, {"x": 2, "y": 0, "dir": 0}])
	assert_eq(_m.tap(Vector2i(1, 0)), GridModel.MoveResult.EXITED)
	assert_eq(_m.last_removed[0]["dir"], 6, "left (west) exit chosen")


func test_rotating_arrow_rotates_instead_of_blocking() -> void:
	# Facing E but blocked by a wall-like arrow; after one rotation (S) it is free.
	_board(3, 3, [{"x": 0, "y": 0, "dir": 2, "type": "rotating"}, {"x": 1, "y": 0, "dir": 0}])
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.ROTATED)
	assert_eq(_m.get_direction(Vector2i(0, 0)), 4)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_locked_arrow_needs_removals() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 0, "lock": 1}, {"x": 2, "y": 0, "dir": 0}])
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.LOCKED)
	assert_eq(_m.tap(Vector2i(2, 0)), GridModel.MoveResult.EXITED)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_hidden_arrow_reveals_on_first_tap() -> void:
	_board(2, 1, [{"x": 0, "y": 0, "dir": 0, "hidden": true}])
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.REVEALED)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_ordered_colors() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 0, "color": 1}, {"x": 2, "y": 0, "dir": 0, "color": 0}], {"ordered": true})
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.WRONG_ORDER)
	assert_eq(_m.tap(Vector2i(2, 0)), GridModel.MoveResult.EXITED)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_special_arrows_are_counted_and_immune_to_explosions() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 0, "type": "special"}, {"x": 1, "y": 0, "dir": 0, "type": "explosive"}])
	assert_eq(_m.special_total, 1)
	_m.tap(Vector2i(1, 0))
	assert_eq(_m.arrow_count(), 1, "special survives the blast")
	_m.tap(Vector2i(0, 0))
	assert_eq(_m.specials_removed, 1)


func test_frozen_arrow_thaws_when_neighbour_leaves() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 0, "frozen": true}, {"x": 1, "y": 0, "dir": 0}])
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.FROZEN)
	_m.tap(Vector2i(1, 0))
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_explosive_chain_reaction() -> void:
	# Bomb A explodes neighbour bomb B, whose blast takes C two cells away from A.
	_board(5, 1, [{"x": 0, "y": 0, "dir": 0, "type": "explosive"}, {"x": 1, "y": 0, "dir": 0, "type": "explosive"},
			{"x": 2, "y": 0, "dir": 0}, {"x": 4, "y": 0, "dir": 0}])
	_m.tap(Vector2i(0, 0))
	assert_eq(_m.arrow_count(), 1, "only the far arrow is left")
	assert_true(_m.has_arrow(Vector2i(4, 0)))


func test_moving_arrow_patrols_and_bounces() -> void:
	_board(3, 3, [{"x": 0, "y": 1, "dir": 4, "type": "moving", "patrol": 2}, {"x": 2, "y": 0, "dir": 0}])
	_m.tap(Vector2i(2, 0))
	assert_true(_m.has_arrow(Vector2i(1, 1)), "moved one cell east")
	assert_false(_m.is_monotone())


func test_holes_are_empty_and_walls_block() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 2}], {"holes": [Vector2i(1, 0)]})
	assert_true(_m.can_exit(Vector2i(0, 0)), "holes do not block")
	var wall_model: GridModel = GridModel.new()
	var level: LevelData = LevelData.new()
	level.width = 3
	level.height = 1
	level.specs = [{"x": 0, "y": 0, "dir": 2}]
	level.walls.assign([Vector2i(1, 0)])
	assert_eq(wall_model.load_level(level), OK)
	assert_eq(wall_model.tap(Vector2i(0, 0)), GridModel.MoveResult.BLOCKED, "walls block")


func test_cannot_place_arrow_on_hole_or_wall() -> void:
	var level: LevelData = LevelData.new()
	level.width = 2
	level.height = 1
	level.specs = [{"x": 0, "y": 0, "dir": 2}]
	level.holes.assign([Vector2i(0, 0)])
	assert_eq(_m.load_level(level), ERR_INVALID_DATA)


func test_layers_cover_and_reveal() -> void:
	_board(2, 1, [{"x": 0, "y": 0, "dir": 0, "layer": 0}, {"x": 0, "y": 0, "dir": 2, "layer": 1}])
	assert_eq(_m.get_arrow_at(Vector2i(0, 0)).layer, 1, "top layer is tapped first")
	var lower: Variant = _m.get_arrows()[0]
	assert_true(_m.is_covered(lower))
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)
	assert_eq(_m.arrow_count(), 1)
	assert_eq(_m.tap(Vector2i(0, 0)), GridModel.MoveResult.EXITED)


func test_expansion_adds_arrows_and_grows_board() -> void:
	var info: Dictionary = {"after": 1, "width": 3, "height": 1, "arrows": [{"x": 2, "y": 0, "dir": 0}]}
	_board(2, 1, [{"x": 0, "y": 0, "dir": 0}], {"expansions": [info]})
	assert_false(_m.is_cleared())
	_m.tap(Vector2i(0, 0))
	assert_eq(_m.width, 3)
	assert_eq(_m.arrow_count(), 1)
	assert_false(_m.is_cleared(), "new arrow still on the board")
	_m.tap(Vector2i(2, 0))
	assert_true(_m.is_cleared())


func test_snapshot_restores_everything() -> void:
	_board(3, 1, [{"x": 0, "y": 0, "dir": 0}, {"x": 2, "y": 0, "dir": 0, "type": "special"}])
	var saved: Dictionary = _m.snapshot()
	_m.tap(Vector2i(0, 0))
	_m.tap(Vector2i(2, 0))
	assert_true(_m.is_cleared())
	_m.restore_snapshot(saved)
	assert_eq(_m.arrow_count(), 2)
	assert_eq(_m.removed_count, 0)
	assert_eq(_m.specials_removed, 0)


func test_clone_is_independent() -> void:
	_board(2, 1, [{"x": 0, "y": 0, "dir": 0}])
	var copy: RefCounted = _m.clone()
	copy.tap(Vector2i(0, 0))
	assert_eq(_m.arrow_count(), 1, "original untouched")
	assert_eq(copy.arrow_count(), 0)
