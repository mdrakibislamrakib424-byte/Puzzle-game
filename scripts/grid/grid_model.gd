extends RefCounted
## Pure puzzle-board logic. No Nodes, no UI: fully unit-testable.
##
## Rule: tapping an arrow slides it in its direction. If every cell on its path
## up to the board edge is empty it EXITS (is removed). If another arrow is in
## the way it is BLOCKED (nothing moves).

const Direction = preload("res://scripts/grid/direction.gd")

enum MoveResult { INVALID, EXITED, BLOCKED }

const NO_CELL: Vector2i = Vector2i(-1, -1)

var width: int = 0
var height: int = 0

## Vector2i (cell) -> int (direction)
var _arrows: Dictionary = {}


## Builds the board. entries are Vector3i(x, y, direction).
## Returns ERR_INVALID_PARAMETER for a bad size, ERR_INVALID_DATA for a bad arrow.
func setup(grid_width: int, grid_height: int, entries: Array[Vector3i]) -> Error:
	_arrows.clear()
	if grid_width <= 0 or grid_height <= 0:
		return ERR_INVALID_PARAMETER
	width = grid_width
	height = grid_height
	for entry: Vector3i in entries:
		var cell: Vector2i = Vector2i(entry.x, entry.y)
		if not is_inside(cell) or not Direction.is_valid(entry.z) or _arrows.has(cell):
			_arrows.clear()
			return ERR_INVALID_DATA
		_arrows[cell] = entry.z
	return OK


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func has_arrow(cell: Vector2i) -> bool:
	return _arrows.has(cell)


## Direction index of the arrow at cell, or -1 if empty.
func get_direction(cell: Vector2i) -> int:
	return int(_arrows.get(cell, -1))


func get_arrow_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for key: Variant in _arrows.keys():
		cells.append(key)
	return cells


func arrow_count() -> int:
	return _arrows.size()


func is_cleared() -> bool:
	return _arrows.is_empty()


## Cells from the one after the arrow up to the board edge (empty if no arrow).
func get_path_cells(cell: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not has_arrow(cell):
		return path
	var step: Vector2i = Direction.to_vector(get_direction(cell))
	var current: Vector2i = cell + step
	while is_inside(current):
		path.append(current)
		current += step
	return path


## First arrow cell standing in the way, or NO_CELL if the path is free.
func find_blocker(cell: Vector2i) -> Vector2i:
	for path_cell: Vector2i in get_path_cells(cell):
		if _arrows.has(path_cell):
			return path_cell
	return NO_CELL


func can_exit(cell: Vector2i) -> bool:
	return has_arrow(cell) and find_blocker(cell) == NO_CELL


## Cells whose arrows could exit right now.
func get_exitable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in get_arrow_cells():
		if can_exit(cell):
			cells.append(cell)
	return cells


func try_exit(cell: Vector2i) -> MoveResult:
	if not has_arrow(cell):
		return MoveResult.INVALID
	if find_blocker(cell) != NO_CELL:
		return MoveResult.BLOCKED
	_arrows.erase(cell)
	return MoveResult.EXITED


## Puts an arrow back (used by undo). Returns false if the cell is invalid or occupied.
func restore_arrow(cell: Vector2i, direction: int) -> bool:
	if not is_inside(cell) or not Direction.is_valid(direction) or _arrows.has(cell):
		return false
	_arrows[cell] = direction
	return true
