extends RefCounted
## Pure puzzle-board logic. No Nodes, no UI: fully unit-testable.
##
## Tapping an arrow slides it along its path. If the path is clear it EXITS,
## otherwise it is BLOCKED. Special arrows add rules (rotating, locked, hidden,
## frozen, explosive, moving, curved, double, long, layered, ordered colours...).
## See docs/LEVEL_FORMAT.md.

const Arrow = preload("res://scripts/arrows/arrow.gd")
const Direction = preload("res://scripts/grid/direction.gd")
const LevelData = preload("res://scripts/grid/level_data.gd")

enum MoveResult {
	INVALID, EXITED, BLOCKED,
	ROTATED, REVEALED, LOCKED, FROZEN, COVERED, WRONG_ORDER,
}

const NO_CELL: Vector2i = Vector2i(-1, -1)
const KIND_NAMES: Dictionary = {
	"normal": Arrow.Kind.NORMAL,
	"curved": Arrow.Kind.CURVED,
	"double": Arrow.Kind.DOUBLE,
	"rotating": Arrow.Kind.ROTATING,
	"moving": Arrow.Kind.MOVING,
	"explosive": Arrow.Kind.EXPLOSIVE,
	"special": Arrow.Kind.SPECIAL,
}

var width: int = 0
var height: int = 0
var ordered_colors: bool = false
var removed_count: int = 0
var specials_removed: int = 0
var special_total: int = 0

## Details of the last tap (read by the session/UI right after tap()).
var last_removed: Array[Dictionary] = []
var last_added: Array[Vector2i] = []

var _arrows: Dictionary = {}  # int id -> Arrow
var _cell_map: Dictionary = {}  # Vector2i -> Array of arrow ids
var _holes: Dictionary = {}
var _walls: Dictionary = {}
var _expansions: Array[Dictionary] = []
var _expansion_applied: Array[bool] = []
var _next_id: int = 0


# ------------------------------------------------------------------- setup

## Simple setup (normal arrows only): entries are Vector3i(x, y, direction).
func setup(grid_width: int, grid_height: int, entries: Array[Vector3i]) -> Error:
	_reset_config()
	if grid_width <= 0 or grid_height <= 0:
		return ERR_INVALID_PARAMETER
	width = grid_width
	height = grid_height
	for entry: Vector3i in entries:
		var spec: Dictionary = {"x": entry.x, "y": entry.y, "dir": entry.z}
		if add_arrow(spec) != OK:
			_reset_config()
			return ERR_INVALID_DATA
	return OK


## Full setup from a parsed level (all arrow types, holes, walls, expansions).
func load_level(level: LevelData) -> Error:
	_reset_config()
	if level.width <= 0 or level.height <= 0:
		return ERR_INVALID_PARAMETER
	width = level.width
	height = level.height
	ordered_colors = level.ordered_colors
	for cell: Vector2i in level.holes:
		_holes[cell] = true
	for cell: Vector2i in level.walls:
		_walls[cell] = true
	for info: Dictionary in level.expansions:
		_expansions.append(info.duplicate(true))
		_expansion_applied.append(false)
	var specs: Array[Dictionary] = level.specs
	if specs.is_empty():
		# Levels built in code with only simple arrows (Vector3i list).
		for entry: Vector3i in level.arrows:
			specs.append({"x": entry.x, "y": entry.y, "dir": entry.z})
	for spec: Dictionary in specs:
		if add_arrow(spec) != OK:
			_reset_config()
			return ERR_INVALID_DATA
	return OK


## Adds one arrow from a spec dictionary (x, y, dir, type, length, layer, ...).
func add_arrow(spec: Dictionary) -> Error:
	var kind_name: String = str(spec.get("type", "normal"))
	if not KIND_NAMES.has(kind_name):
		return ERR_INVALID_DATA
	var arrow: Arrow = Arrow.new()
	arrow.kind = KIND_NAMES[kind_name]
	arrow.dir = int(spec.get("dir", 0))
	if not Direction.is_valid(arrow.dir):
		return ERR_INVALID_DATA
	var head: Vector2i = Vector2i(int(spec.get("x", -1)), int(spec.get("y", -1)))
	var body: Variant = spec.get("body", [])
	if body is Array and not (body as Array).is_empty():
		# Bent "snake" arrow: head first, then body cells (each next to the previous).
		if arrow.kind != Arrow.Kind.NORMAL:
			return ERR_INVALID_DATA
		arrow.cells.append(head)
		for item: Variant in body:
			if not (item is Array) or (item as Array).size() != 2:
				return ERR_INVALID_DATA
			var segment: Array = item
			var cell: Vector2i = Vector2i(int(segment[0]), int(segment[1]))
			var previous: Vector2i = arrow.cells[arrow.cells.size() - 1]
			if absi(cell.x - previous.x) + absi(cell.y - previous.y) != 1 or arrow.cells.has(cell):
				return ERR_INVALID_DATA
			arrow.cells.append(cell)
	else:
		var length: int = maxi(int(spec.get("length", 1)), 1)
		if length > 1 and arrow.kind != Arrow.Kind.NORMAL:
			return ERR_INVALID_DATA
		var step: Vector2i = Direction.to_vector(arrow.dir)
		for i: int in length:
			arrow.cells.append(head - step * i)

	arrow.layer = int(spec.get("layer", 0))
	arrow.color = int(spec.get("color", -1))
	arrow.lock = maxi(int(spec.get("lock", 0)), 0)
	arrow.hidden = bool(spec.get("hidden", false))
	arrow.revealed = not arrow.hidden
	arrow.frozen = bool(spec.get("frozen", false))
	arrow.bend = maxi(int(spec.get("bend", 1)), 1)
	arrow.turn = 1 if int(spec.get("turn", 1)) >= 0 else -1
	arrow.patrol = int(spec.get("patrol", 2))
	if not Direction.is_valid(arrow.patrol):
		return ERR_INVALID_DATA

	for cell: Vector2i in arrow.cells:
		if not is_playable(cell):
			return ERR_INVALID_DATA
		for existing_id: int in _arrows.keys():
			var other: Arrow = _arrows[existing_id]
			if other.layer == arrow.layer and other.cells.has(cell):
				return ERR_INVALID_DATA

	arrow.id = _next_id
	_next_id += 1
	_arrows[arrow.id] = arrow
	if arrow.kind == Arrow.Kind.SPECIAL:
		special_total += 1
	_reindex()
	return OK


# ---------------------------------------------------------------- queries

func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_hole(cell: Vector2i) -> bool:
	return _holes.has(cell)


func is_wall(cell: Vector2i) -> bool:
	return _walls.has(cell)


## Inside the board and neither a hole nor a wall.
func is_playable(cell: Vector2i) -> bool:
	return is_inside(cell) and not _holes.has(cell) and not _walls.has(cell)


func has_arrow(cell: Vector2i) -> bool:
	return _cell_map.has(cell)


## The arrow drawn on top at this cell (highest layer), or null.
func get_arrow_at(cell: Vector2i) -> Arrow:
	var best: Arrow = null
	for arrow_id: int in _cell_map.get(cell, []):
		var arrow: Arrow = _arrows[arrow_id]
		if best == null or arrow.layer > best.layer or (arrow.layer == best.layer and arrow.id > best.id):
			best = arrow
	return best


## Direction index of the top arrow at cell, or -1 if empty.
func get_direction(cell: Vector2i) -> int:
	var arrow: Arrow = get_arrow_at(cell)
	return -1 if arrow == null else arrow.dir


func get_arrows() -> Array[Arrow]:
	var list: Array[Arrow] = []
	for arrow_id: int in _arrows.keys():
		list.append(_arrows[arrow_id])
	return list


func get_arrow_ids() -> Array[int]:
	var ids: Array[int] = []
	for arrow_id: int in _arrows.keys():
		ids.append(arrow_id)
	return ids


## Head cell of every arrow (the natural tap targets).
func get_arrow_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		cells.append(arrow.cells[0])
	return cells


## Every occupied cell (including long-arrow bodies).
func get_occupied_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for key: Variant in _cell_map.keys():
		cells.append(key)
	return cells


func arrow_count() -> int:
	return _arrows.size()


func is_cleared() -> bool:
	if not _arrows.is_empty():
		return false
	for applied: bool in _expansion_applied:
		if not applied:
			return false
	return true


## True when removing arrows can only ever help (no moving arrows, no pending expansion).
func is_monotone() -> bool:
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		if arrow.kind == Arrow.Kind.MOVING:
			return false
	for applied: bool in _expansion_applied:
		if not applied:
			return false
	return true


func is_covered(arrow: Arrow) -> bool:
	for cell: Vector2i in arrow.cells:
		for other_id: int in _cell_map.get(cell, []):
			var other: Arrow = _arrows[other_id]
			if other != arrow and other.layer > arrow.layer:
				return true
	return false


## Cells the arrow travels over when it exits (first path for double arrows).
func get_path_cells(cell: Vector2i) -> Array[Vector2i]:
	var arrow: Arrow = get_arrow_at(cell)
	if arrow == null:
		var none: Array[Vector2i] = []
		return none
	return get_paths(arrow)[0]


## First cell standing in the way of the (first) path, or NO_CELL.
func find_blocker(cell: Vector2i) -> Vector2i:
	var arrow: Arrow = get_arrow_at(cell)
	if arrow == null:
		return NO_CELL
	return _path_blocker(arrow, get_paths(arrow)[0])


## All paths an arrow could leave by (two for double arrows).
func get_paths(arrow: Arrow) -> Array:
	var paths: Array = []
	if arrow.kind == Arrow.Kind.CURVED:
		paths.append(_curved_path(arrow))
	elif arrow.kind == Arrow.Kind.DOUBLE:
		paths.append(_straight_path(arrow.cells[0], arrow.dir))
		paths.append(_straight_path(arrow.cells[0], (arrow.dir + 4) % 8))
	else:
		paths.append(_straight_path(arrow.cells[0], arrow.dir))
	return paths


## Would a tap on this arrow make it exit right now (no side effects)?
func can_exit_arrow(arrow: Arrow) -> bool:
	if is_covered(arrow) or arrow.frozen or arrow.lock > removed_count:
		return false
	if _violates_color_order(arrow) or not arrow.revealed:
		return false
	return _find_free_path(arrow)["found"]


func can_exit(cell: Vector2i) -> bool:
	var arrow: Arrow = get_arrow_at(cell)
	return arrow != null and can_exit_arrow(arrow)


func get_exitable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		if can_exit_arrow(arrow):
			cells.append(arrow.cells[0])
	return cells


# ------------------------------------------------------------------ actions

## Applies a tap. Returns a MoveResult value. Details of removals are left in last_removed.
func tap(cell: Vector2i) -> int:
	last_removed.clear()
	last_added.clear()
	var arrow: Arrow = get_arrow_at(cell)
	if arrow == null:
		return MoveResult.INVALID
	if is_covered(arrow):
		return MoveResult.COVERED
	if arrow.frozen:
		return MoveResult.FROZEN
	if arrow.lock > removed_count:
		return MoveResult.LOCKED
	if _violates_color_order(arrow):
		return MoveResult.WRONG_ORDER
	if not arrow.revealed:
		arrow.revealed = true
		return MoveResult.REVEALED

	var found: Dictionary = _find_free_path(arrow)
	if found["found"]:
		_exit_arrow(arrow, found["path"], int(found["index"]))
		return MoveResult.EXITED
	if arrow.kind == Arrow.Kind.ROTATING:
		arrow.dir = (arrow.dir + 2) % 8
		return MoveResult.ROTATED
	return MoveResult.BLOCKED


## Compatibility wrapper: EXITED / BLOCKED / INVALID only.
func try_exit(cell: Vector2i) -> MoveResult:
	var result: int = tap(cell)
	if result == MoveResult.EXITED:
		return MoveResult.EXITED
	if result == MoveResult.INVALID:
		return MoveResult.INVALID
	return MoveResult.BLOCKED


## Puts a normal arrow back. Returns false if the cell is invalid or occupied.
func restore_arrow(cell: Vector2i, direction: int) -> bool:
	if not is_playable(cell) or has_arrow(cell):
		return false
	return add_arrow({"x": cell.x, "y": cell.y, "dir": direction}) == OK


# ---------------------------------------------------------------- snapshots

func snapshot() -> Dictionary:
	var copies: Array = []
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		copies.append(arrow.duplicate_arrow())
	return {
		"arrows": copies,
		"width": width,
		"height": height,
		"removed": removed_count,
		"specials": specials_removed,
		"special_total": special_total,
		"next_id": _next_id,
		"applied": _expansion_applied.duplicate(),
	}


func restore_snapshot(state: Dictionary) -> void:
	_arrows.clear()
	for entry: Variant in state["arrows"]:
		var arrow: Arrow = entry.duplicate_arrow()
		_arrows[arrow.id] = arrow
	width = int(state["width"])
	height = int(state["height"])
	removed_count = int(state["removed"])
	specials_removed = int(state["specials"])
	special_total = int(state["special_total"])
	_next_id = int(state["next_id"])
	_expansion_applied.assign(state["applied"])
	_reindex()


func clone() -> RefCounted:
	var other: RefCounted = (get_script() as GDScript).new()
	other.ordered_colors = ordered_colors
	other._holes = _holes.duplicate()
	other._walls = _walls.duplicate()
	other._expansions.assign(_expansions)
	other.restore_snapshot(snapshot())
	return other


## Compact string identifying the current state (used by the exact solver).
func state_key() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var flags: String = ""
	for applied: bool in _expansion_applied:
		flags += "1" if applied else "0"
	parts.append("%d,%d,%d,%s" % [width, height, removed_count, flags])
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		parts.append("%d:%d:%d,%d:%d%d:%d" % [arrow.id, arrow.dir, arrow.cells[0].x, arrow.cells[0].y,
			int(arrow.frozen), int(arrow.revealed), arrow.patrol])
	return "|".join(parts)


# ---------------------------------------------------------------- internals

func _reset_config() -> void:
	_arrows.clear()
	_cell_map.clear()
	_holes.clear()
	_walls.clear()
	_expansions.clear()
	_expansion_applied.clear()
	_next_id = 0
	width = 0
	height = 0
	ordered_colors = false
	removed_count = 0
	specials_removed = 0
	special_total = 0
	last_removed.clear()
	last_added.clear()


func _reindex() -> void:
	_cell_map.clear()
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		for cell: Vector2i in arrow.cells:
			if not _cell_map.has(cell):
				_cell_map[cell] = []
			(_cell_map[cell] as Array).append(arrow.id)


func _straight_path(from_cell: Vector2i, direction: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var step: Vector2i = Direction.to_vector(direction)
	var current: Vector2i = from_cell + step
	while is_inside(current):
		path.append(current)
		current += step
	return path


func _curved_path(arrow: Arrow) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var step: Vector2i = Direction.to_vector(arrow.dir)
	var current: Vector2i = arrow.cells[0]
	for i: int in arrow.bend:
		current += step
		if not is_inside(current):
			return path
		path.append(current)
	var turn_step: Vector2i = Direction.to_vector(posmod(arrow.dir + 2 * arrow.turn, 8))
	current = path[path.size() - 1]
	while true:
		current += turn_step
		if not is_inside(current):
			break
		path.append(current)
	return path


func _path_blocker(arrow: Arrow, path: Array) -> Vector2i:
	for cell: Vector2i in path:
		if _walls.has(cell):
			return cell
		for other_id: int in _cell_map.get(cell, []):
			if other_id != arrow.id:
				return cell
	return NO_CELL


## {"found": bool, "path": Array, "index": int} for the first free path.
func _find_free_path(arrow: Arrow) -> Dictionary:
	var paths: Array = get_paths(arrow)
	for index: int in paths.size():
		if _path_blocker(arrow, paths[index]) == NO_CELL:
			return {"found": true, "path": paths[index], "index": index}
	return {"found": false, "path": [], "index": -1}


func _violates_color_order(arrow: Arrow) -> bool:
	if not ordered_colors or arrow.color < 0:
		return false
	for other_id: int in _arrows.keys():
		var other: Arrow = _arrows[other_id]
		if other.color >= 0 and other.color < arrow.color:
			return true
	return false


func _exit_arrow(arrow: Arrow, path: Array, path_index: int) -> void:
	var exit_dir: int = arrow.dir if path_index == 0 else (arrow.dir + 4) % 8
	var removed: Array[Arrow] = []
	_erase(arrow, false, path, exit_dir)
	removed.append(arrow)
	_reindex()

	# Explosions (with chain reaction). Special arrows are immune.
	var queue: Array[Arrow] = []
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		queue.append(arrow)
	while not queue.is_empty():
		var bomb: Arrow = queue.pop_front()
		var centre: Vector2i = bomb.cells[0]
		for victim_id: int in _arrows.keys():
			var victim: Arrow = _arrows[victim_id]
			if victim.kind == Arrow.Kind.SPECIAL or not _is_near(victim, centre):
				continue
			_erase(victim, true, [], victim.dir)
			removed.append(victim)
			if victim.kind == Arrow.Kind.EXPLOSIVE:
				queue.append(victim)
	_reindex()

	_thaw_neighbours(removed)
	_apply_expansions()
	_tick_moving()
	_reindex()


func _erase(arrow: Arrow, destroyed: bool, path: Array, exit_dir: int) -> void:
	_arrows.erase(arrow.id)
	removed_count += 1
	if arrow.kind == Arrow.Kind.SPECIAL and not destroyed:
		specials_removed += 1
	last_removed.append({
		"arrow": arrow,
		"cell": arrow.cells[0],
		"dir": exit_dir,
		"destroyed": destroyed,
		"path": path,
	})


func _is_near(arrow: Arrow, centre: Vector2i) -> bool:
	for cell: Vector2i in arrow.cells:
		if maxi(absi(cell.x - centre.x), absi(cell.y - centre.y)) <= 1:
			return true
	return false


func _thaw_neighbours(removed: Array[Arrow]) -> void:
	for arrow_id: int in _arrows.keys():
		var frozen: Arrow = _arrows[arrow_id]
		if not frozen.frozen:
			continue
		for gone: Arrow in removed:
			if _touches(gone, frozen):
				frozen.frozen = false
				break


func _touches(first: Arrow, second: Arrow) -> bool:
	for a: Vector2i in first.cells:
		for b: Vector2i in second.cells:
			if absi(a.x - b.x) + absi(a.y - b.y) == 1:
				return true
	return false


func _apply_expansions() -> void:
	for index: int in _expansions.size():
		if _expansion_applied[index]:
			continue
		var info: Dictionary = _expansions[index]
		if removed_count < int(info["after"]):
			continue
		_expansion_applied[index] = true
		width = maxi(width, int(info["width"]))
		height = maxi(height, int(info["height"]))
		for spec: Dictionary in info["arrows"]:
			if add_arrow(spec) == OK:
				last_added.append(Vector2i(int(spec["x"]), int(spec["y"])))


## Moving arrows step once after every successful exit, bouncing off obstacles.
func _tick_moving() -> void:
	for arrow_id: int in _arrows.keys():
		var arrow: Arrow = _arrows[arrow_id]
		if arrow.kind != Arrow.Kind.MOVING:
			continue
		if not _try_shift(arrow, arrow.patrol):
			arrow.patrol = (arrow.patrol + 4) % 8
			_try_shift(arrow, arrow.patrol)


func _try_shift(arrow: Arrow, direction: int) -> bool:
	var step: Vector2i = Direction.to_vector(direction)
	var shifted: Array[Vector2i] = []
	for cell: Vector2i in arrow.cells:
		var target: Vector2i = cell + step
		if not is_playable(target):
			return false
		for other_id: int in _cell_map.get(target, []):
			if other_id != arrow.id:
				return false
		shifted.append(target)
	arrow.cells = shifted
	_reindex()
	return true
