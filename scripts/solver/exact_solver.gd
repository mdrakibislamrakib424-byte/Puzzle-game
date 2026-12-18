extends RefCounted
## Exact depth-first solver with memoisation. Needed for boards where order
## matters (moving arrows, expanding boards). Keep such levels small.

const GridModel = preload("res://scripts/grid/grid_model.gd")

const DEFAULT_NODE_LIMIT: int = 200000


## Returns a tap sequence that clears the board, or an empty array if none was found.
static func solve(model: RefCounted, node_limit: int = DEFAULT_NODE_LIMIT) -> Array[Vector2i]:
	var visited: Dictionary = {}
	var budget: Array[int] = [node_limit]
	var path: Array[Vector2i] = []
	if model.is_cleared():
		return path
	if _search(model.clone(), visited, budget, path):
		return path
	var none: Array[Vector2i] = []
	return none


static func is_solvable(model: RefCounted, node_limit: int = DEFAULT_NODE_LIMIT) -> bool:
	return model.is_cleared() or not solve(model, node_limit).is_empty()


static func _search(state: RefCounted, visited: Dictionary, budget: Array[int], path: Array[Vector2i]) -> bool:
	if state.is_cleared():
		return true
	var key: String = state.state_key()
	if visited.has(key) or budget[0] <= 0:
		return false
	visited[key] = true
	budget[0] -= 1

	for cell: Vector2i in state.get_arrow_cells():
		var next_state: RefCounted = state.clone()
		var result: int = next_state.tap(cell)
		if result == GridModel.MoveResult.EXITED or result == GridModel.MoveResult.ROTATED \
				or result == GridModel.MoveResult.REVEALED:
			path.append(cell)
			if _search(next_state, visited, budget, path):
				return true
			path.pop_back()
	return false
