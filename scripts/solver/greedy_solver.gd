extends RefCounted
## Solver for tap-to-exit boards.
##
## Removing an arrow only ever frees space, so an exitable arrow stays exitable
## until it is removed. Therefore a board is solvable if and only if repeatedly
## removing any exitable arrow clears the whole board (order does not matter).

const Direction = preload("res://scripts/grid/direction.gd")


## Returns a valid tap order that clears the board, or an empty array if the
## board is already empty or unsolvable (use is_solvable to tell them apart).
static func solve(model: RefCounted) -> Array[Vector2i]:
	var order: Array[Vector2i] = []
	var occupied: Dictionary = {}
	for cell: Vector2i in model.get_arrow_cells():
		occupied[cell] = model.get_direction(cell)

	var progressed: bool = true
	while not occupied.is_empty() and progressed:
		progressed = false
		for cell: Vector2i in occupied.keys():
			if _is_free(model.width, model.height, occupied, cell):
				occupied.erase(cell)
				order.append(cell)
				progressed = true

	if not occupied.is_empty():
		var none: Array[Vector2i] = []
		return none
	return order


static func is_solvable(model: RefCounted) -> bool:
	return model.is_cleared() or not solve(model).is_empty()


## Number of "rounds" needed when every currently free arrow is removed at once.
## A rough difficulty measure: more rounds = longer dependency chains.
static func count_layers(model: RefCounted) -> int:
	var occupied: Dictionary = {}
	for cell: Vector2i in model.get_arrow_cells():
		occupied[cell] = model.get_direction(cell)
	var layers: int = 0
	while not occupied.is_empty():
		var free_cells: Array[Vector2i] = []
		for cell: Vector2i in occupied.keys():
			if _is_free(model.width, model.height, occupied, cell):
				free_cells.append(cell)
		if free_cells.is_empty():
			return -1
		for cell: Vector2i in free_cells:
			occupied.erase(cell)
		layers += 1
	return layers


static func _is_free(width: int, height: int, occupied: Dictionary, cell: Vector2i) -> bool:
	var step: Vector2i = Direction.to_vector(int(occupied[cell]))
	var current: Vector2i = cell + step
	while current.x >= 0 and current.y >= 0 and current.x < width and current.y < height:
		if occupied.has(current):
			return false
		current += step
	return true
