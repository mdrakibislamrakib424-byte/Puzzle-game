extends Control
## Draws the puzzle board with pure vector graphics (no image assets, crisp at any
## resolution), plays the animations and converts taps into cell events.

const Direction = preload("res://scripts/grid/direction.gd")
const GridModel = preload("res://scripts/grid/grid_model.gd")
const PuzzleSession = preload("res://scripts/grid/puzzle_session.gd")
const Palette = preload("res://scripts/ui/palette.gd")

signal cell_tapped(cell: Vector2i)

const MAX_CELL_SIZE: float = 190.0
const BOARD_MARGIN: float = 28.0
const FLY_ACCEL: float = 9000.0
const FLY_LIFETIME: float = 0.55
const SHAKE_TIME: float = 0.35
const FLASH_TIME: float = 0.75
const POP_TIME: float = 0.24
const STYLE_CACHE_LIMIT: int = 600

var _session: PuzzleSession
var _cell_size: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _style_cache: Dictionary = {}

# Animation state
var _flying: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _shake: Dictionary = {}  # Vector2i -> seconds remaining
var _pops: Dictionary = {}  # Vector2i -> seconds elapsed
var _flash_time: float = 0.0
var _flash_path: Array[Vector2i] = []
var _flash_blocker: Vector2i = GridModel.NO_CELL
var _was_active: bool = false

# Arrow glyph pointing up, spanning roughly -0.5..0.5.
var _glyph: PackedVector2Array = PackedVector2Array([
	Vector2(0.0, -0.44), Vector2(0.35, -0.03), Vector2(0.15, -0.03), Vector2(0.15, 0.42),
	Vector2(-0.15, 0.42), Vector2(-0.15, -0.03), Vector2(-0.35, -0.03),
])


func bind_session(session: PuzzleSession) -> void:
	if _session != null:
		_session.arrow_exited.disconnect(_on_arrow_exited)
		_session.arrow_blocked.disconnect(_on_arrow_blocked)
		_session.arrow_restored.disconnect(_on_arrow_restored)
	_session = session
	_session.arrow_exited.connect(_on_arrow_exited)
	_session.arrow_blocked.connect(_on_arrow_blocked)
	_session.arrow_restored.connect(_on_arrow_restored)
	_flying.clear()
	_particles.clear()
	_shake.clear()
	_pops.clear()
	_flash_time = 0.0
	_flash_path.clear()
	queue_redraw()


# ------------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var cell: Vector2i = _cell_at(click.position)
		if cell != GridModel.NO_CELL:
			cell_tapped.emit(cell)


func _cell_at(point: Vector2) -> Vector2i:
	if _session == null or _cell_size <= 0.0:
		return GridModel.NO_CELL
	var relative: Vector2 = point - _origin
	if relative.x < 0.0 or relative.y < 0.0:
		return GridModel.NO_CELL
	var cell: Vector2i = Vector2i(int(relative.x / _cell_size), int(relative.y / _cell_size))
	if not _session.model.is_inside(cell):
		return GridModel.NO_CELL
	return cell


# --------------------------------------------------------------- animation

func _process(delta: float) -> void:
	var i: int = _flying.size() - 1
	while i >= 0:
		var elapsed: float = float(_flying[i]["t"]) + delta
		_flying[i]["t"] = elapsed
		if elapsed >= FLY_LIFETIME:
			_flying.remove_at(i)
		i -= 1

	i = _particles.size() - 1
	while i >= 0:
		var particle: Dictionary = _particles[i]
		var life: float = float(particle["life"]) + delta
		particle["life"] = life
		particle["pos"] = Vector2(particle["pos"]) + Vector2(particle["vel"]) * delta
		particle["vel"] = Vector2(particle["vel"]) * pow(0.02, delta)
		if life >= float(particle["max"]):
			_particles.remove_at(i)
		i -= 1

	for cell: Vector2i in _shake.keys():
		var remaining: float = float(_shake[cell]) - delta
		if remaining <= 0.0:
			_shake.erase(cell)
		else:
			_shake[cell] = remaining

	for cell: Vector2i in _pops.keys():
		var elapsed_pop: float = float(_pops[cell]) + delta
		if elapsed_pop >= POP_TIME:
			_pops.erase(cell)
		else:
			_pops[cell] = elapsed_pop

	_flash_time = maxf(_flash_time - delta, 0.0)

	var active: bool = not (_flying.is_empty() and _particles.is_empty() and _shake.is_empty()
			and _pops.is_empty() and _flash_time <= 0.0)
	if active or _was_active:
		queue_redraw()
	_was_active = active


func _on_arrow_exited(cell: Vector2i, direction: int) -> void:
	var rect: Rect2 = _cell_rect(cell).grow(-_cell_size * 0.08)
	var color: Color = _color_for(cell)
	_flying.append({
		"from": rect.position,
		"step": Vector2(Direction.to_vector(direction)).normalized(),
		"dir": direction,
		"color": color,
		"size": rect.size.x,
		"t": 0.0,
	})
	_spawn_particles(rect.get_center(), color)
	queue_redraw()


func _on_arrow_blocked(cell: Vector2i, blocker: Vector2i) -> void:
	_shake[cell] = SHAKE_TIME
	_flash_time = FLASH_TIME
	_flash_blocker = blocker
	_flash_path.clear()
	for path_cell: Vector2i in _session.model.get_path_cells(cell):
		_flash_path.append(path_cell)
		if path_cell == blocker:
			break
	queue_redraw()


func _on_arrow_restored(cell: Vector2i, _direction: int) -> void:
	_pops[cell] = 0.0
	queue_redraw()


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

	# Empty cell slots.
	for y: int in model.height:
		for x: int in model.width:
			draw_style_box(_style(Palette.CELL, radius * 0.8),
				_cell_rect(Vector2i(x, y)).grow(-_cell_size * 0.05))

	# Blocked-path warning.
	if _flash_time > 0.0:
		var strength: float = clampf(_flash_time / FLASH_TIME, 0.0, 1.0)
		for path_cell: Vector2i in _flash_path:
			draw_style_box(_style(_with_alpha(Palette.DANGER, 0.30 * strength), radius * 0.8),
				_cell_rect(path_cell).grow(-_cell_size * 0.05))
		draw_style_box(_style(_with_alpha(Palette.DANGER, strength), radius, maxi(int(_cell_size * 0.05), 2)),
			_cell_rect(_flash_blocker).grow(-_cell_size * 0.04))

	# Arrows on the board.
	for cell: Vector2i in model.get_arrow_cells():
		var rect: Rect2 = _cell_rect(cell).grow(-_cell_size * 0.08)
		if _shake.has(cell):
			var remaining: float = float(_shake[cell])
			rect.position.x += sin(remaining * 70.0) * _cell_size * 0.09 * (remaining / SHAKE_TIME)
		if _pops.has(cell):
			var progress: float = clampf(float(_pops[cell]) / POP_TIME, 0.0, 1.0)
			var factor: float = lerpf(0.55, 1.0, _ease_out_back(progress))
			rect = Rect2(rect.get_center() - rect.size * factor * 0.5, rect.size * factor)
		_draw_arrow_tile(rect, _color_for(cell), model.get_direction(cell), 1.0)

	# Arrows flying off the board (with a short ghost trail).
	for fly: Dictionary in _flying:
		var t: float = fly["t"]
		var step: Vector2 = fly["step"]
		var origin: Vector2 = fly["from"]
		var side: float = fly["size"]
		var dir: int = fly["dir"]
		var color: Color = fly["color"]
		var fade: float = clampf(1.0 - t / FLY_LIFETIME, 0.0, 1.0)
		for ghost: int in range(3, -1, -1):
			var gt: float = maxf(t - 0.028 * float(ghost), 0.0)
			var offset: Vector2 = step * (0.5 * FLY_ACCEL * gt * gt)
			var ghost_alpha: float = fade if ghost == 0 else fade * 0.16
			_draw_arrow_tile(Rect2(origin + offset, Vector2(side, side)), color, dir, ghost_alpha)

	# Particles.
	for particle: Dictionary in _particles:
		var ratio: float = 1.0 - float(particle["life"]) / float(particle["max"])
		var tint: Color = particle["color"]
		draw_circle(particle["pos"], float(particle["size"]) * ratio, Color(tint.r, tint.g, tint.b, ratio))


func _draw_arrow_tile(rect: Rect2, color: Color, direction: int, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var radius: float = rect.size.x * 0.24
	var depth: float = rect.size.x * 0.07
	draw_style_box(_style(_with_alpha(Color(0.0, 0.0, 0.0, 0.30), alpha), radius),
		Rect2(rect.position + Vector2(0.0, depth * 1.9), rect.size))
	draw_style_box(_style(_with_alpha(color.darkened(0.38), alpha), radius),
		Rect2(rect.position + Vector2(0.0, depth), rect.size))
	draw_style_box(_style(_with_alpha(color, alpha), radius), rect)
	draw_style_box(_style(_with_alpha(Color(1.0, 1.0, 1.0, 0.15), alpha), radius * 0.6),
		Rect2(rect.position + rect.size * Vector2(0.10, 0.07), rect.size * Vector2(0.80, 0.30)))
	_draw_glyph(rect.get_center(), rect.size.x * 0.84, direction, alpha)


func _draw_glyph(center: Vector2, extent: float, direction: int, alpha: float) -> void:
	var angle: float = Direction.to_angle(direction)
	var nudge: Vector2 = Vector2(0.0, extent * 0.04)
	var body: PackedVector2Array = PackedVector2Array()
	var shade: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in _glyph:
		var rotated: Vector2 = (p * extent).rotated(angle)
		body.append(center + rotated)
		shade.append(center + rotated + nudge)
	draw_colored_polygon(shade, Color(0.0, 0.0, 0.0, 0.22 * alpha))
	draw_colored_polygon(body, Color(1.0, 1.0, 1.0, 0.97 * alpha))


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


func _color_for(cell: Vector2i) -> Color:
	var colors: Array = Palette.ARROW_COLORS
	return colors[posmod(cell.x * 2 + cell.y * 3, colors.size())]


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
