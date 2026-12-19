extends Control
## Clickable preview of one theme: a small board with sample snakes and its name.

const ThemeLibrary = preload("res://scripts/ui/theme_library.gd")

signal chosen(theme_id: String)

const TAP_SLOP: float = 24.0

var theme_id: String = ""
var _data: Dictionary = {}
var _press_position: Vector2 = Vector2.ZERO


func setup(id: String) -> void:
	theme_id = id
	_data = ThemeLibrary.get_theme(id)
	custom_minimum_size = Vector2(280.0, 250.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeManager.theme_changed.connect(queue_redraw)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_press_position = click.position
		return
	var inside: bool = Rect2(Vector2.ZERO, size).has_point(click.position)
	if inside and click.position.distance_to(_press_position) < TAP_SLOP:
		chosen.emit(theme_id)


func _draw() -> void:
	var selected: bool = ThemeManager.current_id == theme_id
	var card: Rect2 = Rect2(Vector2.ZERO, size).grow(-4.0)
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = _data["bg_bottom"]
	frame.set_corner_radius_all(28)
	frame.anti_aliasing = true
	if selected:
		frame.set_border_width_all(6)
		frame.border_color = Color.html("FFC857")
	else:
		frame.set_border_width_all(2)
		frame.border_color = Color(1.0, 1.0, 1.0, 0.25)
	draw_style_box(frame, card)

	# Mini board.
	var board: Rect2 = Rect2(card.position + card.size * Vector2(0.14, 0.1), card.size * Vector2(0.72, 0.62))
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = _data["board_fill"]
	panel.border_color = _data["board_border"]
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(16)
	panel.anti_aliasing = true
	draw_style_box(panel, board)

	var lines: Array = _data["lines"]
	var width: float = board.size.x * (0.045 if bool(_data["flat"]) else 0.07)
	var samples: Array = [
		[Vector2(0.15, 0.25), Vector2(0.55, 0.25), Vector2(0.55, 0.55), Vector2(0.80, 0.55)],
		[Vector2(0.20, 0.80), Vector2(0.20, 0.45), Vector2(0.38, 0.45)],
		[Vector2(0.80, 0.20), Vector2(0.80, 0.38), Vector2(0.65, 0.38), Vector2(0.65, 0.80)],
	]
	for i: int in samples.size():
		var color: Color = lines[i % lines.size()]
		var points: PackedVector2Array = PackedVector2Array()
		for unit: Vector2 in samples[i]:
			points.append(board.position + board.size * unit)
		draw_polyline(points, color, width, true)
		for p: Vector2 in points:
			draw_circle(p, width * 0.5, color)
		var tip: Vector2 = points[points.size() - 1]
		var heading: Vector2 = (tip - points[points.size() - 2]).normalized()
		var side: Vector2 = Vector2(-heading.y, heading.x)
		draw_colored_polygon(PackedVector2Array([
			tip + heading * width * 1.6, tip + side * width * 1.0, tip - side * width * 1.0,
		]), color)

	var font: Font = ThemeDB.fallback_font
	var font_size: int = 36
	var label: String = str(_data["name"])
	var measured: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	draw_string(font, Vector2(card.get_center().x - measured.x * 0.5, card.position.y + card.size.y * 0.92),
		label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, _data["text"])
