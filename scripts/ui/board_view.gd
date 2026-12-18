extends Control
## Draws the puzzle board with pure vector graphics (no image assets, crisp at any
## resolution), plays the animations and converts taps into cell events.

const Arrow = preload("res://scripts/arrows/arrow.gd")
const Direction = preload("res://scripts/grid/direction.gd")
const GridModel = preload("res://scripts/grid/grid_model.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")
const Palette = preload("res://scripts/ui/palette.gd")

signal cell_tapped(cell: Vector2i)

const MAX_CELL_SIZE: float = 190.0
const BOARD_MARGIN: float = 28.0
const FLY_ACCEL: float = 9000.0
const FLY_LIFETIME: float = 0.55
const FADE_TIME: float = 0.40
const BLAST_TIME: float = 0.45
const SHAKE_TIME: float = 0.35
const FLASH_TIME: float = 0.75
const POP_TIME: float = 0.24
const SPIN_TIME: float = 0.22
const TAP_DEBOUNCE_MS: int = 90
const PICK_RADIUS: float = 0.62
const STYLE_CACHE_LIMIT: int = 600

var _session: PuzzleSession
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

# Arrow glyph pointing up, spanning roughly -0.5..0.5.
var _glyph: PackedVector2Array = PackedVector2Array([
	Vector2(0.0, -0.44), Vector2(0.35, -0.03), Vector2(0.15, -0.03), Vector2(0.15, 0.42),
	Vector2(-0.15, 0.42), Vector2(-0.15, -0.03), Vector2(-0.35, -0.03),
])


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
	queue_redraw()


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
	_flying.append({"arrow": arrow, "points": _build_flight(event), "t": 0.0})
	var center: Vector2 = _cell_center(cell)
	var color: Color = _arrow_color(arrow)
	_spawn_particles(center, color)
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		_blasts.append({"pos": center, "t": 0.0})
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
	for i: int in 12:
		var angle: float = randf() * TAU
		_particles.append({
			"pos": origin,
			"vel": Vector2.from_angle(angle) * randf_range(200.0, 560.0),
			"life": 0.0,
			"max": randf_range(0.35, 0.6),
			"size": randf_range(5.0, 11.0),
			"color": color.lightened(0.25),
		})


## Centres of the cells the arrow travels over, then a few cells beyond the edge.
func _build_flight(event: Dictionary) -> PackedVector2Array:
	var arrow: Arrow = event["arrow"]
	var points: PackedVector2Array = PackedVector2Array()
	points.append(_cell_center(arrow.cells[0]))
	for path_cell: Vector2i in event["path"]:
		points.append(_cell_center(path_cell))
	var heading: Vector2 = Vector2(Direction.to_vector(int(event["dir"]))).normalized()
	if points.size() >= 2:
		heading = (points[points.size() - 1] - points[points.size() - 2]).normalized()
	points.append(points[points.size() - 1] + heading * _cell_size * 4.0)
	return points


func _point_on_path(points: PackedVector2Array, distance: float) -> Vector2:
	var remaining: float = distance
	for i: int in range(points.size() - 1):
		var segment: Vector2 = points[i + 1] - points[i]
		var length: float = segment.length()
		if length > 0.0 and remaining <= length:
			return points[i] + segment / length * remaining
		remaining -= length
	var last: Vector2 = points[points.size() - 1]
	var before: Vector2 = points[points.size() - 2]
	return last + (last - before).normalized() * remaining


# ----------------------------------------------------------------- drawing

func _draw() -> void:
	if _session == null:
		return
	_update_layout()
	var model: GridModel = _session.model
	var radius: float = _cell_size * 0.22
	var pad: float = _cell_size * 0.12

	# Board panel: shadow, border, fill.
	var board_rect: Rect2 = Rect2(_origin, Vector2(model.width, model.height) * _cell_size).grow(pad)
	draw_style_box(_style(Palette.BOARD_SHADOW, radius * 1.3),
		Rect2(board_rect.position + Vector2(0.0, 12.0), board_rect.size))
	draw_style_box(_style(Palette.BOARD_BORDER, radius * 1.3), board_rect.grow(4.0))
	draw_style_box(_style(Palette.BOARD_FILL, radius * 1.3), board_rect)

	# Cell slots, holes (skipped) and walls.
	for y: int in model.height:
		for x: int in model.width:
			var cell: Vector2i = Vector2i(x, y)
			if model.is_hole(cell):
				continue
			if model.is_wall(cell):
				_draw_wall(_cell_rect(cell).grow(-_cell_size * 0.06))
			else:
				draw_style_box(_style(Palette.CELL, radius * 0.8), _cell_rect(cell).grow(-_cell_size * 0.05))

	# Blocked-path warning.
	if _flash_time > 0.0:
		var strength: float = clampf(_flash_time / FLASH_TIME, 0.0, 1.0)
		for path_cell: Vector2i in _flash_path:
			draw_style_box(_style(_with_alpha(Palette.DANGER, 0.30 * strength), radius * 0.8),
				_cell_rect(path_cell).grow(-_cell_size * 0.05))
		if _flash_blocker != GridModel.NO_CELL:
			draw_style_box(_style(_with_alpha(Palette.DANGER, strength), radius, maxi(int(_cell_size * 0.05), 2)),
				_cell_rect(_flash_blocker).grow(-_cell_size * 0.04))

	# Arrows on the board, lowest layer first.
	var arrows: Array[Arrow] = model.get_arrows()
	arrows.sort_custom(func(a: Arrow, b: Arrow) -> bool: return a.layer < b.layer)
	for arrow: Arrow in arrows:
		_draw_board_arrow(arrow, model)

	# Arrows flying off the board (with a short ghost trail).
	for fly: Dictionary in _flying:
		var t: float = fly["t"]
		var points: PackedVector2Array = fly["points"]
		var fade: float = clampf(1.0 - t / FLY_LIFETIME, 0.0, 1.0)
		for ghost: int in range(3, -1, -1):
			var gt: float = maxf(t - 0.028 * float(ghost), 0.0)
			var offset: Vector2 = _point_on_path(points, 0.5 * FLY_ACCEL * gt * gt) - points[0]
			var ghost_alpha: float = fade if ghost == 0 else fade * 0.16
			_draw_arrow(fly["arrow"], offset, ghost_alpha, 1.0, false)

	# Destroyed arrows fade and swell.
	for item: Dictionary in _fading:
		var progress: float = clampf(float(item["t"]) / FADE_TIME, 0.0, 1.0)
		_draw_arrow(item["arrow"], Vector2.ZERO, 1.0 - progress, 1.0 + 0.3 * progress, false)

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
	var offset: Vector2 = Vector2.ZERO
	var size_mul: float = 1.0
	var alpha: float = 1.0
	if _shake.has(arrow.id):
		var remaining: float = float(_shake[arrow.id])
		offset.x = sin(remaining * 70.0) * _cell_size * 0.09 * (remaining / SHAKE_TIME)
	if _slide.has(arrow.id):
		offset += Vector2(_slide[arrow.id])
	if _pops.has(arrow.id):
		var progress: float = clampf(float(_pops[arrow.id]) / POP_TIME, 0.0, 1.0)
		size_mul *= lerpf(0.55, 1.0, _ease_out_back(progress))
	if arrow.id == _pressed_id:
		size_mul *= 0.92
	if model.is_covered(arrow):
		size_mul *= 0.86
		alpha = 0.55
	_draw_arrow(arrow, offset, alpha, size_mul, true)


## Draws one arrow (all its cells). live = also draw state overlays (lock, ice, selection).
func _draw_arrow(arrow: Arrow, offset: Vector2, alpha: float, size_mul: float, live: bool) -> void:
	if alpha <= 0.01:
		return
	var locked: bool = arrow.lock > _session.model.removed_count
	var base: Color = _arrow_color(arrow)
	var tile_color: Color = base.darkened(0.30) if locked else base
	var along: Vector2 = Vector2(Direction.to_vector(arrow.dir)).normalized()

	for i: int in range(arrow.cells.size() - 1, -1, -1):
		var rect: Rect2 = _tile_rect(arrow.cells[i], offset, size_mul)
		_draw_tile(rect, tile_color, alpha)
		if i > 0:
			var middle: Vector2 = rect.get_center()
			draw_line(middle - along * rect.size.x * 0.22, middle + along * rect.size.x * 0.22,
				Color(1.0, 1.0, 1.0, 0.5 * alpha), rect.size.x * 0.1, true)
		else:
			_draw_head_art(arrow, rect, alpha)
			if live:
				_draw_badges(arrow, rect, alpha, locked)

	if live:
		if arrow.frozen:
			for cell: Vector2i in arrow.cells:
				_draw_ice(_tile_rect(cell, offset, size_mul))
		if arrow.id == _selected_id:
			var pulse: float = 0.65 + 0.35 * sin(_time * 8.0)
			for cell: Vector2i in arrow.cells:
				var outline: Rect2 = _tile_rect(cell, offset, size_mul).grow(_cell_size * 0.03)
				draw_style_box(_style(_with_alpha(Palette.SELECT, pulse), outline.size.x * 0.26,
					maxi(int(_cell_size * 0.05), 2)), outline)


func _draw_tile(rect: Rect2, color: Color, alpha: float) -> void:
	var radius: float = rect.size.x * 0.24
	var depth: float = rect.size.x * 0.07
	draw_style_box(_style(_with_alpha(Color(0.0, 0.0, 0.0, 0.30), alpha), radius),
		Rect2(rect.position + Vector2(0.0, depth * 1.9), rect.size))
	draw_style_box(_style(_with_alpha(color.darkened(0.38), alpha), radius),
		Rect2(rect.position + Vector2(0.0, depth), rect.size))
	draw_style_box(_style(_with_alpha(color, alpha), radius), rect)
	draw_style_box(_style(_with_alpha(Color(1.0, 1.0, 1.0, 0.15), alpha), radius * 0.6),
		Rect2(rect.position + rect.size * Vector2(0.10, 0.07), rect.size * Vector2(0.80, 0.30)))


func _draw_wall(rect: Rect2) -> void:
	var radius: float = rect.size.x * 0.22
	draw_style_box(_style(Color(0.0, 0.0, 0.0, 0.30), radius),
		Rect2(rect.position + Vector2(0.0, rect.size.x * 0.10), rect.size))
	draw_style_box(_style(Palette.WALL, radius), rect)
	draw_style_box(_style(_with_alpha(Palette.WALL_TOP, 0.55), radius * 0.6),
		Rect2(rect.position + rect.size * Vector2(0.10, 0.08), rect.size * Vector2(0.80, 0.28)))
	var middle: Vector2 = rect.get_center()
	var arm: float = rect.size.x * 0.16
	draw_line(middle + Vector2(-arm, -arm), middle + Vector2(arm, arm), Color(1.0, 1.0, 1.0, 0.18), rect.size.x * 0.07, true)
	draw_line(middle + Vector2(-arm, arm), middle + Vector2(arm, -arm), Color(1.0, 1.0, 1.0, 0.18), rect.size.x * 0.07, true)


func _draw_ice(rect: Rect2) -> void:
	var radius: float = rect.size.x * 0.24
	draw_style_box(_style(Palette.ICE, radius), rect)
	draw_style_box(_style(Palette.ICE_EDGE, radius, maxi(int(rect.size.x * 0.04), 2)), rect)
	var corner: Vector2 = rect.position + rect.size * Vector2(0.22, 0.2)
	draw_line(corner, corner + rect.size * Vector2(0.18, 0.18), Color(1.0, 1.0, 1.0, 0.8), rect.size.x * 0.05, true)
	draw_line(corner + rect.size * Vector2(0.06, -0.04), corner + rect.size * Vector2(0.24, 0.12), Color(1.0, 1.0, 1.0, 0.5), rect.size.x * 0.035, true)


func _draw_head_art(arrow: Arrow, rect: Rect2, alpha: float) -> void:
	var center: Vector2 = rect.get_center()
	var extent: float = rect.size.x * 0.84
	if not arrow.revealed:
		_draw_text(center, "?", extent * 0.75, Color(1.0, 1.0, 1.0, 0.97 * alpha))
		return

	var spin: float = 0.0
	if _spins.has(arrow.id):
		var phase: float = clampf(float(_spins[arrow.id]) / SPIN_TIME, 0.0, 1.0)
		spin = -(PI / 2.0) * (1.0 - _ease_out_back(phase))
	var forward: Vector2 = Vector2(Direction.to_vector(arrow.dir)).normalized()

	if arrow.kind == Arrow.Kind.CURVED:
		_draw_curved_glyph(center, extent, arrow, alpha)
	elif arrow.kind == Arrow.Kind.DOUBLE:
		_draw_glyph(center + forward * extent * 0.2, extent * 0.62, arrow.dir, alpha, 0.0)
		_draw_glyph(center - forward * extent * 0.2, extent * 0.62, (arrow.dir + 4) % 8, alpha, 0.0)
	else:
		if arrow.kind == Arrow.Kind.EXPLOSIVE:
			for k: int in 8:
				var ray: Vector2 = Vector2.from_angle(float(k) * TAU / 8.0)
				draw_line(center + ray * extent * 0.40, center + ray * extent * 0.56,
					Color(1.0, 1.0, 1.0, 0.6 * alpha), extent * 0.06, true)
		_draw_glyph(center, extent, arrow.dir, alpha, spin)

	match arrow.kind:
		Arrow.Kind.ROTATING:
			var badge: Vector2 = rect.position + rect.size * Vector2(0.82, 0.2)
			draw_arc(badge, rect.size.x * 0.11, -PI * 0.9, PI * 0.35, 14, Color(1.0, 1.0, 1.0, 0.9 * alpha), rect.size.x * 0.045, true)
		Arrow.Kind.SPECIAL:
			_draw_sparkle(rect.position + rect.size * Vector2(0.82, 0.2), rect.size.x * 0.13, alpha)
		Arrow.Kind.MOVING:
			var patrol: Vector2 = Vector2(Direction.to_vector(arrow.patrol)).normalized()
			_draw_chevron(center + patrol * rect.size.x * 0.43, patrol, rect.size.x * 0.1, alpha)
			_draw_chevron(center - patrol * rect.size.x * 0.43, -patrol, rect.size.x * 0.1, alpha)


func _draw_badges(arrow: Arrow, rect: Rect2, alpha: float, locked: bool) -> void:
	if locked:
		var remaining: int = arrow.lock - _session.model.removed_count
		var lock_center: Vector2 = rect.position + rect.size * Vector2(0.2, 0.24)
		var lock_radius: float = rect.size.x * 0.19
		draw_arc(lock_center + Vector2(0.0, -lock_radius * 0.9), lock_radius * 0.5, PI, TAU, 12,
			Color(1.0, 1.0, 1.0, 0.95 * alpha), lock_radius * 0.2, true)
		draw_circle(lock_center, lock_radius, _with_alpha(Palette.BADGE, alpha))
		_draw_text(lock_center, str(remaining), lock_radius * 1.3, Color(1.0, 1.0, 1.0, alpha))
	if _session.model.ordered_colors and arrow.color >= 0:
		var tag_center: Vector2 = rect.position + rect.size * Vector2(0.8, 0.8)
		var tag_radius: float = rect.size.x * 0.17
		draw_circle(tag_center, tag_radius, _with_alpha(Palette.BADGE, alpha))
		_draw_text(tag_center, str(arrow.color + 1), tag_radius * 1.3, Color(1.0, 1.0, 1.0, alpha))


func _draw_glyph(center: Vector2, extent: float, direction: int, alpha: float, extra_angle: float) -> void:
	var angle: float = Direction.to_angle(direction) + extra_angle
	var nudge: Vector2 = Vector2(0.0, extent * 0.04)
	var body: PackedVector2Array = PackedVector2Array()
	var shade: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in _glyph:
		var rotated: Vector2 = (p * extent).rotated(angle)
		body.append(center + rotated)
		shade.append(center + rotated + nudge)
	draw_colored_polygon(shade, Color(0.0, 0.0, 0.0, 0.22 * alpha))
	draw_colored_polygon(body, Color(1.0, 1.0, 1.0, 0.97 * alpha))


## Bent arrow: straight shaft, then a 90 degree turn towards arrow.turn.
func _draw_curved_glyph(center: Vector2, extent: float, arrow: Arrow, alpha: float) -> void:
	var angle: float = Direction.to_angle(arrow.dir)
	var side: float = float(arrow.turn)
	var shaft: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in [Vector2(0.0, 0.38), Vector2(0.0, -0.06), Vector2(side * 0.2, -0.06)]:
		shaft.append(center + (p * extent).rotated(angle))
	var head: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in [Vector2(side * 0.43, -0.06), Vector2(side * 0.18, -0.26), Vector2(side * 0.18, 0.14)]:
		head.append(center + (p * extent).rotated(angle))
	draw_polyline(shaft, Color(0.0, 0.0, 0.0, 0.22 * alpha), extent * 0.17, true)
	draw_polyline(shaft, Color(1.0, 1.0, 1.0, 0.97 * alpha), extent * 0.15, true)
	draw_colored_polygon(head, Color(1.0, 1.0, 1.0, 0.97 * alpha))


func _draw_sparkle(center: Vector2, radius: float, alpha: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 8:
		var length: float = radius if k % 2 == 0 else radius * 0.35
		var angle: float = float(k) * PI / 4.0
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(points, Color(1.0, 1.0, 1.0, 0.95 * alpha))


func _draw_chevron(tip_base: Vector2, direction: Vector2, size: float, alpha: float) -> void:
	var side: Vector2 = Vector2(-direction.y, direction.x)
	var points: PackedVector2Array = PackedVector2Array([
		tip_base + direction * size, tip_base - direction * size * 0.5 + side * size * 0.8,
		tip_base - direction * size * 0.5 - side * size * 0.8,
	])
	draw_colored_polygon(points, Color(1.0, 1.0, 1.0, 0.8 * alpha))


func _draw_text(center: Vector2, text: String, font_size: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size_px: int = maxi(int(font_size), 8)
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px)
	var baseline: float = center.y + (font.get_ascent(size_px) - font.get_descent(size_px)) * 0.5
	draw_string(font, Vector2(center.x - measured.x * 0.5, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, color)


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


## Inner tile rectangle of a cell, shifted and scaled about its centre.
func _tile_rect(cell: Vector2i, offset: Vector2, size_mul: float) -> Rect2:
	var rect: Rect2 = _cell_rect(cell).grow(-_cell_size * 0.08)
	rect.position += offset
	if not is_equal_approx(size_mul, 1.0):
		rect = Rect2(rect.get_center() - rect.size * size_mul * 0.5, rect.size * size_mul)
	return rect


func _arrow_color(arrow: Arrow) -> Color:
	if arrow.kind == Arrow.Kind.EXPLOSIVE:
		return Palette.EXPLOSIVE
	if arrow.kind == Arrow.Kind.SPECIAL:
		return Palette.SPECIAL
	var colors: Array = Palette.ARROW_COLORS
	if arrow.color >= 0:
		return colors[arrow.color % colors.size()]
	if arrow.kind == Arrow.Kind.MOVING:
		return colors[posmod(arrow.id * 5 + 2, colors.size())]
	var head: Vector2i = arrow.cells[0]
	return colors[posmod(head.x * 2 + head.y * 3, colors.size())]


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
