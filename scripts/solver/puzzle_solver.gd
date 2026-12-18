extends RefCounted
## Picks the right solver for a board: fast greedy when order does not matter,
## exact search otherwise. Use this from game code and tools.

const GreedySolver = preload("res://scripts/solver/greedy_solver.gd")
const ExactSolver = preload("res://scripts/solver/exact_solver.gd")


static func solve(model: RefCounted) -> Array[Vector2i]:
	if model.is_monotone():
		return GreedySolver.solve(model)
	return ExactSolver.solve(model)


static func is_solvable(model: RefCounted) -> bool:
	if model.is_cleared():
		return true
	return not solve(model).is_empty()
