extends RefCounted
## Solver for "monotone" boards (no moving arrows, no pending expansion).
##
## On such boards removing an arrow only ever frees space, so repeatedly
## tapping whatever can act (exit, rotate, reveal) clears the board if and only
## if the board is solvable. Order does not matter. Works on a clone, so the
## real model is never touched.

const GridModel = preload("res://scripts/grid/grid_model.gd")

const MAX_ATTEMPTS_PER_ARROW: int = 6


## Returns the taps (head cells) that clear the board, or an empty array if the
## board is already empty or cannot be cleared (use is_solvable to tell apart).
static func solve(model: RefCounted) -> Array[Vector2i]:
	var sim: RefCounted = model.clone()
	var order: Array[Vector2i] = []
	var progressed: bool = true
	while progressed and not sim.is_cleared():
		progressed = false
		for cell: Vector2i in sim.get_arrow_cells():
			for attempt: int in MAX_ATTEMPTS_PER_ARROW:
				var result: int = sim.tap(cell)
				if result == GridModel.MoveResult.EXITED:
					order.append(cell)
					progressed = true
					break
				if result == GridModel.MoveResult.ROTATED or result == GridModel.MoveResult.REVEALED:
					order.append(cell)
					continue
				break
	if sim.is_cleared():
		return order
	var none: Array[Vector2i] = []
	return none


static func is_solvable(model: RefCounted) -> bool:
	return model.is_cleared() or not solve(model).is_empty()


## Number of rounds when every currently free arrow is removed at once.
## Rough difficulty measure. Returns -1 if some arrows need rotate/reveal first.
static func count_layers(model: RefCounted) -> int:
	var sim: RefCounted = model.clone()
	var layers: int = 0
	while not sim.is_cleared():
		var free_cells: Array[Vector2i] = sim.get_exitable_cells()
		if free_cells.is_empty():
			return -1
		for cell: Vector2i in free_cells:
			sim.tap(cell)
		layers += 1
	return layers
