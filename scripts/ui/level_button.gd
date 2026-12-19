extends Control
## One tile of the level list: number, earned stars, lock and "current" marker.
## Drawn with vectors. Passes touch events up so the list can still be scrolled.

const Palette = preload("res://scripts/ui/palette.gd")

signal selected(level_id: int)

const TAP_SLOP: float = 24.0

var level_id: int = 1
var stars: int = 0
var locked: bool = false
var is_current: bool = false

var _press_position: Vector2 = Vector2.ZERO
var _pressed: bool = false


func setup(id: int, star_count: int, is_locked: bool, current: bool) -> void:
	level_id = id
	stars = clampi(star_count, 0, 3)
	locked = is_locked
	is_current = current
	custom_minimum_size = Vector2(150.0, 150.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_press_position = click.position
		_pressed = true
		queue_redraw()
		return
	var moved: float = click.position.distance_to(_press_position)
	var inside: bool = Rect2(Vector2.ZERO, size).has_point(click.position)
	_pressed = false
	queue_redraw()
	if inside and moved < TAP_SLOP and not locked:
		selected.emit(level_id)


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size).grow(-4.0)
	var radius: int = int(minf(rect.size.x, rect.size.y) * 0.22)
	var fill: Color = Palette.PANEL if locked else Palette.PANEL_LIGHT
	if _pressed:
		fill = fill.lightened(0.12)

	var face: StyleBoxFlat = StyleBoxFlat.new()
	face.bg_color = fill
	face.set_corner_radius_all(radius)
	face.anti_aliasing = true
	face.border_width_bottom = 6
	face.border_color = fill.darkened(0.35)
	if is_current:
		face.set_border_width_all(5)
		face.border_color = Palette.ACCENT
	draw_style_box(face, rect)

	var center: Vector2 = rect.get_center()
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(rect.size.y * 0.34)
	var text: String = str(level_id)
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var text_color: Color = Palette.TEXT_MUTED if locked else Palette.TEXT
	var baseline: float = rect.position.y + rect.size.y * 0.46
	draw_string(font, Vector2(center.x - measured.x * 0.5, baseline), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, text_color)

	var row_y: float = rect.position.y + rect.size.y * 0.76
	if locked:
		_draw_lock(Vector2(center.x, row_y), rect.size.x * 0.11)
		return
	for i: int in 3:
		var star_center: Vector2 = Vector2(center.x + float(i - 1) * rect.size.x * 0.25, row_y)
		var color: Color = Palette.ACCENT if i < stars else Color(1.0, 1.0, 1.0, 0.14)
		draw_colored_polygon(_star_points(star_center, rect.size.x * 0.09), color)


func _draw_lock(center: Vector2, unit: float) -> void:
	var color: Color = Palette.LOCK_GREY
	draw_arc(center + Vector2(0.0, -unit * 0.3), unit * 0.7, PI, TAU, 14, color, unit * 0.32, true)
	draw_rect(Rect2(center + Vector2(-unit, -unit * 0.3), Vector2(unit * 2.0, unit * 1.5)), color)


func _star_points(center: Vector2, outer_radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 10:
		var radius: float = outer_radius if k % 2 == 0 else outer_radius * 0.46
		var angle: float = -PI / 2.0 + float(k) * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
