extends Control
## Draws the maze board with pure vector graphics: every arrow is a rounded
## "snake" line with an arrow head. Plays the animations (the snake slides out
## along its own body) and converts taps into cell events.

const Arrow = preload("res://scripts/arrows/arrow.gd")
const Direction = preload("res://scripts/grid/direction.gd")
const GridModel = preload("res://scripts/grid/grid_model.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")
const Palette = preload("res://scripts/ui/palette.gd")

signal cell_tapped(cell: Vector2i)

const MAX_CELL_SIZE: float = 150.0
const BOARD_MARGIN: float = 24.0
const FLY_ACCEL: float = 9000.0
const FLY_LIFETIME: float = 0.60
const FADE_TIME: float = 0.40
const BLAST_TIME: float = 0.45
const SHAKE_TIME: float = 0.35
const FLASH_TIME: float = 0.75
const POP_TIME: float = 0.24
const SPIN_TIME: float = 0.22
const TAP_DEBOUNCE_MS: int = 90
const PICK_RADIUS: float = 0.70
const STYLE_CACHE_LIMIT: int = 400

var _session: PuzzleSession
const TINT_COUNT: int = 8

var _tints: Dictionary = {}  # arrow id -> colour index; touching arrows get different colours
var _cell_size: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _style_cache: Dictionary = {}
var _time: float = 0.0

# Animation state (keyed by arrow id unless noted)
var _flying: Array[Dictionary] = []
var _fading: Array[Dictionary] = []
var _blasts: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _shake: Dictionary = {}
var _pops: Dictionary = {}
var _spins: Dictionary = {}
var _slide: Dictionary = {}
var _last_head: Dictionary = {}
var _flash_time: float = 0.0
var _flash_path: Array[Vector2i] = []
var _flash_blocker: Vector2i = GridModel.NO_CELL
var _was_active: bool = false

# Input state
var _selected_id: int = -1
var _pressed_id: int = -1
var _press_cell: Vector2i = GridModel.NO_CELL
var _last_tap_ms: int = 0


func _ready() -> void:
	ThemeManager.theme_changed.connect(_on_theme_changed)


func _on_theme_changed() -> void:
	_style_cache.clear()
	queue_redraw()


func _line_width() -> float:
	return _cell_size * float(ThemeManager.current["line_width"])


func _ink(alpha: float) -> Color:
	# Symbols on snakes: white on glossy themes, theme text colour on flat ones.
	if bool(ThemeManager.current["flat"]):
		var ink: Color = ThemeManager.current["text"]
		return Color(ink.r, ink.g, ink.b, alpha)
	return Color(1.0, 1.0, 1.0, alpha)


func bind_session(session: PuzzleSession) -> void:
	if _session != null:
		_session.arrow_exited.disconnect(_on_arrow_exited)
		_session.arrow_destroyed.disconnect(_on_arrow_destroyed)
		_session.arrow_blocked.disconnect(_on_arrow_blocked)
		_session.arrow_rejected.disconnect(_on_arrow_rejected)
		_session.arrow_rotated.disconnect(_on_arrow_rotated)
		_session.arrow_revealed.disconnect(_on_arrow_revealed)
		_session.arrow_restored.disconnect(_on_arrow_restored)
		_session.arrows_added.disconnect(_on_arrows_added)
		_session.board_changed.disconnect(_on_board_changed)
	_session = session
	_session.arrow_exited.connect(_on_arrow_exited)
	_session.arrow_destroyed.connect(_on_arrow_destroyed)
	_session.arrow_blocked.connect(_on_arrow_blocked)
	_session.arrow_rejected.connect(_on_arrow_rejected)
	_session.arrow_rotated.connect(_on_arrow_rotated)
	_session.arrow_revealed.connect(_on_arrow_revealed)
	_session.arrow_restored.connect(_on_arrow_restored)
	_session.arrows_added.connect(_on_arrows_added)
	_session.board_changed.connect(_on_board_changed)

	_flying.clear()
	_fading.clear()
	_blasts.clear()
	_particles.clear()
	_shake.clear()
	_pops.clear()
	_spins.clear()
	_slide.clear()
	_last_head.clear()
	_flash_time = 0.0
	_flash_path.clear()
	_selected_id = -1
	_pressed_id = -1
	for arrow: Arrow in _session.model.get_arrows():
		_last_head[arrow.id] = arrow.cells[0]
	_tints.clear()
	_assign_tints()
	queue_redraw()


## Gives every arrow a colour that differs from the arrows touching it.
func _assign_tints() -> void:
	var cell_owner: Dictionary = {}
	var arrows: Array[Arrow] = _session.model.get_arrows()
	for arrow: Arrow in arrows:
		for cell: Vector2i in arrow.cells:
			cell_owner[cell] = arrow.id
	for arrow: Arrow in arrows:
		if _tints.has(arrow.id):
			continue
		var used: Dictionary = {}
		for cell: Vector2i in arrow.cells:
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var other: int = int(cell_owner.get(cell + step, -1))
				if other != arrow.id and _tints.has(other):
					used[int(_tints[other])] = true
		var pick: int = posmod(arrow.id * 3, TINT_COUNT)
		for offset: int in TINT_COUNT:
			var candidate: int = posmod(pick + offset, TINT_COUNT)
			if not used.has(candidate):
				pick = candidate
				break
		_tints[arrow.id] = pick


## Highlights the arrow at cell (used by the "confirm tap" setting).
func set_selected(cell: Vector2i) -> void:
	var arrow: Arrow = _session.model.get_arrow_at(cell) if _session != null else null
	_selected_id = -1 if arrow == null else arrow.id
	queue_redraw()


func clear_selection() -> void:
	_selected_id = -1
	queue_redraw()


# ------------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or _session == null:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	var cell: Vector2i = _pick(click.position)
	if click.pressed:
		_press_cell = cell
		var arrow: Arrow = _session.model.get_arrow_at(cell) if cell != GridModel.NO_CELL else null
		_pressed_id = -1 if arrow == null else arrow.id
		queue_redraw()
		return
	# Release: only counts if it ends on the same arrow it started on.
	var started: Vector2i = _press_cell
	_press_cell = GridModel.NO_CELL
	_pressed_id = -1
	queue_redraw()
	if cell == GridModel.NO_CELL or cell != started:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_tap_ms < TAP_DEBOUNCE_MS:
		return
	_last_tap_ms = now
	cell_tapped.emit(cell)


## Exact cell if it holds an arrow, otherwise the nearest arrow cell within reach
## (forgives slightly off-centre taps). NO_CELL if nothing is close.
func _pick(point: Vector2) -> Vector2i:
	if _cell_size <= 0.0:
		return GridModel.NO_CELL
	var relative: Vector2 = point - _origin
	if relative.x >= 0.0 and relative.y >= 0.0:
		var exact: Vector2i = Vector2i(int(relative.x / _cell_size), int(relative.y / _cell_size))
		if _session.model.has_arrow(exact):
			return exact
	var best: Vector2i = GridModel.NO_CELL
	var best_distance: float = _cell_size * PICK_RADIUS
	for occupied: Vector2i in _session.model.get_occupied_cells():
		var distance: float = _cell_center(occupied).distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = occupied
	return best


# --------------------------------------------------------------- animation

func _process(delta: float) -> void:
	_time += delta
	_advance_list(_flying, delta, FLY_LIFETIME)
	_advance_list(_fading, delta, FADE_TIME)
	_advance_list(_blasts, delta, BLAST_TIME)

	var i: int = _particles.size() - 1
	while i >= 0:
		var particle: Dictionary = _particles[i]
		var life: float = float(particle["life"]) + delta
		particle["life"] = life
		particle["pos"] = Vector2(particle["pos"]) + Vector2(particle["vel"]) * delta
		particle["vel"] = Vector2(particle["vel"]) * pow(0.02, delta)
		if life >= float(particle["max"]):
			_particles.remove_at(i)
		i -= 1

	_advance_timers(_shake, delta, SHAKE_TIME, true)
	_advance_timers(_pops, delta, POP_TIME, false)
	_advance_timers(_spins, delta, SPIN_TIME, false)
	for arrow_id: int in _slide.keys():
		var offset: Vector2 = Vector2(_slide[arrow_id]) * pow(0.0004, delta)
		if offset.length() < 0.5:
			_slide.erase(arrow_id)
		else:
			_slide[arrow_id] = offset
	_flash_time = maxf(_flash_time - delta, 0.0)

	var active: bool = not (_flying.is_empty() and _fading.is_empty() and _blasts.is_empty()
			and _particles.is_empty() and _shake.is_empty() and _pops.is_empty()
			and _spins.is_empty() and _slide.is_empty() and _flash_time <= 0.0)
	if active or _was_active or _selected_id != -1:
		queue_redraw()
	_was_active = active


func _advance_list(list: Array[Dictionary], delta: float, lifetime: float) -> void:
	var i: int = list.size() - 1
	while i >= 0:
		var elapsed: float = float(list[i]["t"]) + delta
		list[i]["t"] = elapsed
		if elapsed >= lifetime:
			list.remove_at(i)
		i -= 1


## countdown = true: value falls from `duration` to 0 (shake). Otherwise it rises (pop/spin).
func _advance_timers(timers: Dictionary, delta: float, duration: float, countdown: bool) -> void:
	for key: int in timers.keys():
		var value: float = float(timers[key])
		value = value - delta if countdown else value + delta
		var finished: bool = value <= 0.0 if countdown else value >= duration
		if finished:
			timers.erase(key)
		else:
			timers[key] = value


func _event_for(cell: Vector2i, destroyed: bool) -> Dictionary:
	for event: Dictionary in _session.model.last_removed:
		if event["cell"] == cell and bool(event["destroyed"]) == destroyed:
			return event
	return {}


func _on_arrow_exited(cell: Vector2i, _direction: int) -> void:
	var event: Dictionary = _event_for(cell, false)
	if event.is_empty():
		return
	var arrow: Arrow = event["arrow"].duplicate_arrow()
	var reversed: bool = int(event["dir"]) != arrow.dir
	var shape: PackedVector2Array = _shape_points(arrow)
	if reversed:
		shape.reverse()
	var route: PackedVector2Array = _route_points(shape, arrow, event["path"], reversed)
	_flying.append({
		"arrow": arrow, "points": route, "length": _polyline_length(shape),
		"t": 0.0,
	})
	var color: Color = _arrow_color(arrow)
	_spawn_particles(_cell_center(cell), color)
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		_blasts.append({"pos": _cell_center(cell), "t": 0.0})
	queue_redraw()


func _on_arrow_destroyed(cell: Vector2i) -> void:
	var event: Dictionary = _event_for(cell, true)
	if event.is_empty():
		return
	var arrow: Arrow = event["arrow"].duplicate_arrow()
	_fading.append({"arrow": arrow, "t": 0.0})
	_blasts.append({"pos": _cell_center(cell), "t": 0.0})
	_spawn_particles(_cell_center(cell), Palette.EXPLOSIVE)
	queue_redraw()


func _on_arrow_blocked(cell: Vector2i, blocker: Vector2i) -> void:
	_shake_arrow_at(cell)
	_flash_time = FLASH_TIME
	_flash_blocker = blocker
	_flash_path.clear()
	for path_cell: Vector2i in _session.model.get_path_cells(cell):
		_flash_path.append(path_cell)
		if path_cell == blocker:
			break
	queue_redraw()


func _on_arrow_rejected(cell: Vector2i, reason: int) -> void:
	_shake_arrow_at(cell)
	if reason == GridModel.MoveResult.WRONG_ORDER:
		_flash_time = FLASH_TIME
		_flash_path.clear()
		_flash_blocker = cell
	queue_redraw()


func _on_arrow_rotated(cell: Vector2i) -> void:
	var arrow: Arrow = _session.model.get_arrow_at(cell)
	if arrow != null:
		_spins[arrow.id] = 0.0
	queue_redraw()


func _on_arrow_revealed(cell: Vector2i) -> void:
	var arrow: Arrow = _session.model.get_arrow_at(cell)
	if arrow != null:
		_pops[arrow.id] = 0.0
	queue_redraw()


func _on_arrow_restored(cell: Vector2i, _direction: int) -> void:
	var arrow: Arrow = _session.model.get_arrow_at(cell)
	if arrow != null:
		_pops[arrow.id] = 0.0
	queue_redraw()


func _on_arrows_added(cells: Array[Vector2i]) -> void:
	_assign_tints()
	for cell: Vector2i in cells:
		var arrow: Arrow = _session.model.get_arrow_at(cell)
		if arrow != null:
			_pops[arrow.id] = 0.0
	queue_redraw()


## Detects arrows that jumped (moving arrows) and slides them into place.
func _on_board_changed() -> void:
	var alive: Dictionary = {}
	for arrow: Arrow in _session.model.get_arrows():
		alive[arrow.id] = true
		var head: Vector2i = arrow.cells[0]
		if _last_head.has(arrow.id) and _last_head[arrow.id] != head:
			_slide[arrow.id] = Vector2(_last_head[arrow.id] - head) * _cell_size
		_last_head[arrow.id] = head
	for arrow_id: int in _last_head.keys():
		if not alive.has(arrow_id):
			_last_head.erase(arrow_id)
	queue_redraw()


func _shake_arrow_at(cell: Vector2i) -> void:
	var arrow: Arrow = _session.model.get_arrow_at(cell)
	if arrow != null:
		_shake[arrow.id] = SHAKE_TIME


func _spawn_particles(origin: Vector2, color: Color) -> void:
	for i: int in 10:
		var angle: float = randf() * TAU
		_particles.append({
			"pos": origin,
			"vel": Vector2.from_angle(angle) * randf_range(180.0, 480.0),
			"life": 0.0,
			"max": randf_range(0.3, 0.55),
			"size": randf_range(4.0, 9.0),
			"color": color.lightened(0.25),
		})


# --------------------------------------------------------------- geometry

## Centre line of an arrow, tail first, ending at the head. Single cells get a short
## stub; curved arrows also show the first part of their bent route.
func _shape_points(arrow: Arrow) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(arrow.cells.size() - 1, -1, -1):
		points.append(_cell_center(arrow.cells[i]))
	var forward: Vector2 = Vector2(Direction.to_vector(arrow.dir)).normalized()
	if arrow.cells.size() == 1:
		var middle: Vector2 = points[0]
		if arrow.kind == Arrow.Kind.DOUBLE:
			points = PackedVector2Array([middle - forward * _cell_size * 0.26, middle + forward * _cell_size * 0.26])
		else:
			points = PackedVector2Array([middle - forward * _cell_size * 0.42, middle + forward * _cell_size * 0.04])
	# Tails reach a little past the cell centre so neighbouring snakes leave no empty-looking gaps.
	if points.size() >= 2:
		var tail_dir: Vector2 = (points[0] - points[1]).normalized()
		points.insert(0, points[0] + tail_dir * _cell_size * 0.3)
	if arrow.kind == Arrow.Kind.CURVED:
		var route: Array = _session.model.get_paths(arrow)[0]
		var shown: int = mini(arrow.bend + 1, route.size())
		for i: int in shown:
			points.append(_cell_center(route[i]))
	return points


## Full flight line: the shape, the rest of the exit route, then well beyond the board.
func _route_points(shape: PackedVector2Array, arrow: Arrow, path: Array, reversed: bool) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array(shape)
	var skip: int = 0
	if arrow.kind == Arrow.Kind.CURVED and not reversed:
		skip = mini(arrow.bend + 1, path.size())
	for i: int in range(skip, path.size()):
		points.append(_cell_center(path[i]))
	var heading: Vector2 = Vector2.UP
	if points.size() >= 2:
		heading = (points[points.size() - 1] - points[points.size() - 2]).normalized()
	points.append(points[points.size() - 1] + heading * _cell_size * 12.0)
	return points


func _polyline_length(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total


## The part of a polyline between two distances measured from its start.
func _window(points: PackedVector2Array, from_len: float, to_len: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var travelled: float = 0.0
	for i: int in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var segment: float = a.distance_to(b)
		if segment <= 0.0:
			continue
		var start_len: float = travelled
		var end_len: float = travelled + segment
		if end_len >= from_len and start_len <= to_len:
			var ta: float = maxf(from_len - start_len, 0.0) / segment
			var tb: float = minf(to_len - start_len, segment) / segment
			var pa: Vector2 = a.lerp(b, ta)
			if result.is_empty() or result[result.size() - 1].distance_to(pa) > 0.01:
				result.append(pa)
			result.append(a.lerp(b, tb))
		travelled = end_len
	return result


# ----------------------------------------------------------------- drawing

func _draw() -> void:
	if _session == null:
		return
	_update_layout()
	var model: GridModel = _session.model
	var radius: float = _cell_size * 0.3
	var pad: float = _cell_size * 0.18

	# Board panel: shadow, border, fill.
	var board_rect: Rect2 = Rect2(_origin, Vector2(model.width, model.height) * _cell_size).grow(pad)
	draw_style_box(_style(ThemeManager.current["shadow"], radius), Rect2(board_rect.position + Vector2(0.0, 12.0), board_rect.size))
	draw_style_box(_style(ThemeManager.current["board_border"], radius), board_rect.grow(4.0))
	draw_style_box(_style(ThemeManager.current["board_fill"], radius), board_rect)

	# Dot grid, walls (holes stay empty).
	for y: int in model.height:
		for x: int in model.width:
			var cell: Vector2i = Vector2i(x, y)
			if model.is_hole(cell):
				continue
			if model.is_wall(cell):
				_draw_wall(_cell_rect(cell).grow(-_cell_size * 0.08))
			else:
				draw_circle(_cell_center(cell), _cell_size * 0.06, ThemeManager.current["dot"])

	# Blocked-path warning.
	if _flash_time > 0.0:
		var strength: float = clampf(_flash_time / FLASH_TIME, 0.0, 1.0)
		for path_cell: Vector2i in _flash_path:
			draw_style_box(_style(_with_alpha(Palette.DANGER, 0.32 * strength), _cell_size * 0.25),
				_cell_rect(path_cell).grow(-_cell_size * 0.12))
		if _flash_blocker != GridModel.NO_CELL:
			draw_style_box(_style(_with_alpha(Palette.DANGER, strength), _cell_size * 0.3, maxi(int(_cell_size * 0.06), 2)),
				_cell_rect(_flash_blocker).grow(-_cell_size * 0.05))

	# Arrows on the board, lowest layer first.
	var arrows: Array[Arrow] = model.get_arrows()
	arrows.sort_custom(func(a: Arrow, b: Arrow) -> bool: return a.layer < b.layer)
	for arrow: Arrow in arrows:
		_draw_board_arrow(arrow, model)

	# Snakes sliding off the board (with a short ghost trail).
	for fly: Dictionary in _flying:
		var t: float = fly["t"]
		var route: PackedVector2Array = fly["points"]
		var snake_length: float = fly["length"]
		var fade: float = clampf(1.0 - t / FLY_LIFETIME, 0.0, 1.0)
		var fly_arrow: Arrow = fly["arrow"]
		for ghost: int in range(3, -1, -1):
			var gt: float = maxf(t - 0.03 * float(ghost), 0.0)
			var travelled: float = 0.5 * FLY_ACCEL * gt * gt
			var part: PackedVector2Array = _window(route, travelled, travelled + snake_length)
			if part.size() < 2:
				continue
			var ghost_alpha: float = fade if ghost == 0 else fade * 0.14
			var head_dir: Vector2 = (part[part.size() - 1] - part[part.size() - 2]).normalized()
			_draw_snake(part, head_dir, _arrow_color(fly_arrow), _line_width(), ghost_alpha, false, false)
			if ghost == 0:
				_draw_head_decor(fly_arrow, part[part.size() - 1], head_dir, ghost_alpha)

	# Destroyed arrows fade out.
	for item: Dictionary in _fading:
		var progress: float = clampf(float(item["t"]) / FADE_TIME, 0.0, 1.0)
		var fading_arrow: Arrow = item["arrow"]
		var pts: PackedVector2Array = _shape_points(fading_arrow)
		var dir_vec: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		_draw_snake(pts, dir_vec, _arrow_color(fading_arrow), _line_width() * (1.0 + 0.4 * progress),
			1.0 - progress, fading_arrow.kind == Arrow.Kind.DOUBLE, false)

	# Explosion rings.
	for blast: Dictionary in _blasts:
		var phase: float = clampf(float(blast["t"]) / BLAST_TIME, 0.0, 1.0)
		var ring: Color = _with_alpha(Palette.EXPLOSIVE, 1.0 - phase)
		draw_arc(blast["pos"], _cell_size * (0.35 + 2.0 * phase), 0.0, TAU, 48, ring, _cell_size * 0.08, true)

	# Particles.
	for particle: Dictionary in _particles:
		var ratio: float = 1.0 - float(particle["life"]) / float(particle["max"])
		var tint: Color = particle["color"]
		draw_circle(particle["pos"], float(particle["size"]) * ratio, Color(tint.r, tint.g, tint.b, ratio))


func _draw_board_arrow(arrow: Arrow, model: GridModel) -> void:
	var width: float = _line_width()
	var alpha: float = 1.0
	var offset: Vector2 = Vector2.ZERO
	if _shake.has(arrow.id):
		var remaining: float = float(_shake[arrow.id])
		offset.x = sin(remaining * 70.0) * _cell_size * 0.09 * (remaining / SHAKE_TIME)
	if _slide.has(arrow.id):
		offset += Vector2(_slide[arrow.id])
	if _pops.has(arrow.id):
		var progress: float = clampf(float(_pops[arrow.id]) / POP_TIME, 0.0, 1.0)
		width *= lerpf(0.4, 1.0, _ease_out_back(progress))
	if arrow.id == _pressed_id:
		width *= 1.18
	if model.is_covered(arrow):
		width *= 0.82
		alpha = 0.5

	var points: PackedVector2Array = _shape_points(arrow)
	if _spins.has(arrow.id):
		var phase: float = clampf(float(_spins[arrow.id]) / SPIN_TIME, 0.0, 1.0)
		var angle: float = -(PI / 2.0) * (1.0 - _ease_out_back(phase))
		var pivot: Vector2 = _cell_center(arrow.cells[0])
		for i: int in points.size():
			points[i] = (points[i] - pivot).rotated(angle) + pivot
	for i: int in points.size():
		points[i] += offset

	var head_dir: Vector2 = (points[points.size() - 1] - points[points.size() - 2]).normalized()
	var locked: bool = arrow.lock > model.removed_count
	var color: Color = _arrow_color(arrow)
	if locked:
		color = color.darkened(0.35)

	if arrow.id == _selected_id:
		var pulse: float = 0.45 + 0.35 * sin(_time * 8.0)
		_stroke(points, width * 2.4, _with_alpha(ThemeManager.current["accent"], pulse))
	_draw_snake(points, head_dir, color, width, alpha, arrow.kind == Arrow.Kind.DOUBLE, not arrow.revealed)
	if arrow.frozen:
		_stroke(points, width * 1.7, Palette.ICE)
		_stroke(points, width * 0.35, _with_alpha(Palette.ICE_EDGE, 0.9))
	if arrow.revealed:
		_draw_head_decor(arrow, points[points.size() - 1], head_dir, alpha)
	_draw_badges(arrow, offset, alpha, locked)


## A snake: dark outline, bright body, soft highlight, arrow head (and a tail head for
## double arrows). hide_head draws a "?" bubble instead of the head.
func _draw_snake(points: PackedVector2Array, head_dir: Vector2, color: Color, width: float, alpha: float,
		double_ended: bool, hide_head: bool) -> void:
	if points.size() < 2 or alpha <= 0.01:
		return
	if bool(ThemeManager.current["flat"]):
		_stroke(points, width, _with_alpha(color, alpha))
		var flat_tip: Vector2 = points[points.size() - 1]
		if hide_head:
			draw_circle(flat_tip, width * 1.9, _with_alpha(color, alpha))
			_draw_text(flat_tip, "?", width * 2.6, Color(1.0, 1.0, 1.0, alpha))
		else:
			_draw_flat_head(flat_tip, head_dir, color, width, alpha)
			if double_ended:
				_draw_flat_head(points[0], (points[0] - points[1]).normalized(), color, width, alpha)
		return
	var shadow: PackedVector2Array = PackedVector2Array()
	var sheen: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		shadow.append(p + Vector2(0.0, width * 0.28))
		sheen.append(p + Vector2(0.0, -width * 0.14))
	_stroke(shadow, width * 1.15, _with_alpha(Color(0.0, 0.0, 0.0, 0.35), alpha))
	_stroke(points, width * 1.12, _with_alpha(color.darkened(0.42), alpha))
	_stroke(points, width * 0.82, _with_alpha(color, alpha))
	_stroke(sheen, width * 0.22, _with_alpha(Color(1.0, 1.0, 1.0, 0.38), alpha))

	var head: Vector2 = points[points.size() - 1]
	if hide_head:
		draw_circle(head, width * 0.95, _with_alpha(color.darkened(0.42), alpha))
		draw_circle(head, width * 0.78, _with_alpha(color, alpha))
		_draw_text(head, "?", width * 1.2, Color(1.0, 1.0, 1.0, alpha))
	else:
		_draw_head(head, head_dir, color, width, alpha)
	if double_ended and not hide_head:
		var tail_dir: Vector2 = (points[0] - points[1]).normalized()
		_draw_head(points[0], tail_dir, color, width, alpha)


func _draw_flat_head(base: Vector2, direction: Vector2, color: Color, width: float, alpha: float) -> void:
	var side: Vector2 = Vector2(-direction.y, direction.x)
	draw_colored_polygon(PackedVector2Array([
		base + direction * width * 2.3, base + side * width * 1.45 - direction * width * 0.3,
		base - side * width * 1.45 - direction * width * 0.3,
	]), _with_alpha(color, alpha))


func _draw_head(base: Vector2, direction: Vector2, color: Color, width: float, alpha: float) -> void:
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var half: float = width * 0.98
	var length: float = width * 1.35
	var outer: PackedVector2Array = PackedVector2Array([
		base + direction * (length + width * 0.2), base + side * (half + width * 0.16) - direction * width * 0.1,
		base - side * (half + width * 0.16) - direction * width * 0.1,
	])
	var inner: PackedVector2Array = PackedVector2Array([
		base + direction * length, base + side * half, base - side * half,
	])
	draw_colored_polygon(outer, _with_alpha(color.darkened(0.42), alpha))
	draw_colored_polygon(inner, _with_alpha(color.lightened(0.06), alpha))


## Small symbols that tell special arrows apart.
func _draw_head_decor(arrow: Arrow, head: Vector2, direction: Vector2, alpha: float) -> void:
	var unit: float = _cell_size
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		for k: int in 8:
			var ray: Vector2 = Vector2.from_angle(float(k) * TAU / 8.0)
			draw_line(head + ray * unit * 0.34, head + ray * unit * 0.5, _ink(0.7 * alpha), unit * 0.05, true)
	elif arrow.kind == Arrow.Kind.ROTATING:
		var badge: Vector2 = head - direction * unit * 0.5
		draw_arc(badge, unit * 0.13, -PI * 0.9, PI * 0.35, 14, _ink(0.95 * alpha), unit * 0.05, true)
	elif arrow.kind == Arrow.Kind.SPECIAL:
		_draw_sparkle(head - direction * unit * 0.5, unit * 0.16, alpha)
	elif arrow.kind == Arrow.Kind.MOVING:
		var patrol: Vector2 = Vector2(Direction.to_vector(arrow.patrol)).normalized()
		_draw_chevron(head + patrol * unit * 0.5, patrol, unit * 0.1, alpha)
		_draw_chevron(head - patrol * unit * 0.5, -patrol, unit * 0.1, alpha)


func _draw_badges(arrow: Arrow, offset: Vector2, alpha: float, locked: bool) -> void:
	var rect: Rect2 = _cell_rect(arrow.cells[0])
	rect.position += offset
	if locked:
		var remaining: int = arrow.lock - _session.model.removed_count
		var lock_center: Vector2 = rect.position + rect.size * Vector2(0.2, 0.2)
		var lock_radius: float = rect.size.x * 0.21
		draw_arc(lock_center + Vector2(0.0, -lock_radius * 0.9), lock_radius * 0.5, PI, TAU, 12,
			Color(1.0, 1.0, 1.0, 0.95 * alpha), lock_radius * 0.2, true)
		draw_circle(lock_center, lock_radius, _with_alpha(Palette.BADGE, alpha))
		_draw_text(lock_center, str(remaining), lock_radius * 1.3, Color(1.0, 1.0, 1.0, alpha))
	if _session.model.ordered_colors and arrow.color >= 0:
		var tag_center: Vector2 = rect.position + rect.size * Vector2(0.8, 0.8)
		var tag_radius: float = rect.size.x * 0.2
		draw_circle(tag_center, tag_radius, _with_alpha(Palette.BADGE, alpha))
		_draw_text(tag_center, str(arrow.color + 1), tag_radius * 1.3, Color(1.0, 1.0, 1.0, alpha))


func _draw_wall(rect: Rect2) -> void:
	var radius: float = rect.size.x * 0.22
	draw_style_box(_style(Color(0.0, 0.0, 0.0, 0.30), radius),
		Rect2(rect.position + Vector2(0.0, rect.size.x * 0.10), rect.size))
	draw_style_box(_style(Palette.WALL, radius), rect)
	draw_style_box(_style(_with_alpha(Palette.WALL_TOP, 0.55), radius * 0.6),
		Rect2(rect.position + rect.size * Vector2(0.10, 0.08), rect.size * Vector2(0.80, 0.28)))


func _draw_sparkle(center: Vector2, radius: float, alpha: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 8:
		var length: float = radius if k % 2 == 0 else radius * 0.35
		var angle: float = float(k) * PI / 4.0
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(points, _ink(0.95 * alpha))


func _draw_chevron(tip_base: Vector2, direction: Vector2, size: float, alpha: float) -> void:
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var points: PackedVector2Array = PackedVector2Array([
		tip_base + direction * size, tip_base - direction * size * 0.5 + side * size * 0.8,
		tip_base - direction * size * 0.5 - side * size * 0.8,
	])
	draw_colored_polygon(points, _ink(0.85 * alpha))


func _draw_text(center: Vector2, text: String, font_size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size_px: int = maxi(int(font_size), 8)
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px)
	var baseline: float = center.y + (font.get_ascent(size_px) - font.get_descent(size_px)) * 0.5
	draw_string(font, Vector2(center.x - measured.x * 0.5, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, color)


## Thick round-capped polyline.
func _stroke(points: PackedVector2Array, width: float, color: Color) -> void:
	draw_polyline(points, color, width, true)
	for p: Vector2 in points:
		draw_circle(p, width * 0.5, color)


# ----------------------------------------------------------------- helpers

func _update_layout() -> void:
	var cols: int = _session.model.width
	var rows: int = _session.model.height
	var available: Vector2 = size - Vector2(BOARD_MARGIN, BOARD_MARGIN) * 2.0
	var fitted: float = minf(available.x / float(cols), available.y / float(rows))
	var new_size: float = maxf(floorf(minf(fitted, MAX_CELL_SIZE)), 8.0)
	if not is_equal_approx(new_size, _cell_size):
		_style_cache.clear()
	_cell_size = new_size
	var board_size: Vector2 = Vector2(cols, rows) * _cell_size
	_origin = ((size - board_size) * 0.5).floor()


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(cell) * _cell_size, Vector2(_cell_size, _cell_size))


func _cell_center(cell: Vector2i) -> Vector2:
	return _cell_rect(cell).get_center()


func _arrow_color(arrow: Arrow) -> Color:
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		return Palette.EXPLOSIVE
	if arrow.kind == Arrow.Kind.SPECIAL:
		return Palette.SPECIAL
	var colors: Array = ThemeManager.current["lines"]
	if arrow.color >= 0:
		return colors[arrow.color % colors.size()]
	if _tints.has(arrow.id):
		return colors[int(_tints[arrow.id]) % colors.size()]
	# Stable per arrow (not per position) so snakes keep their colour while moving.
	return colors[posmod(arrow.id * 7 + arrow.cells.size() * 3, colors.size())]


## Alpha is quantised so the style cache stays small while animating.
func _with_alpha(color: Color, alpha: float) -> Color:
	var quantised: float = roundf(clampf(color.a * alpha, 0.0, 1.0) * 16.0) / 16.0
	return Color(color.r, color.g, color.b, quantised)


func _style(color: Color, radius: float, border: int = 0) -> StyleBoxFlat:
	var key: String = "%d_%d_%d" % [color.to_rgba32(), int(radius), border]
	if _style_cache.has(key):
		return _style_cache[key]
	if _style_cache.size() > STYLE_CACHE_LIMIT:
		_style_cache.clear()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(int(radius))
	style.anti_aliasing = true
	if border > 0:
		style.draw_center = false
		style.set_border_width_all(border)
		style.border_color = color
	else:
		style.bg_color = color
	_style_cache[key] = style
	return style


func _ease_out_back(t: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)
