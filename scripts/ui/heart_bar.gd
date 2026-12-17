extends Control
## Row of vector hearts showing remaining lives.

const Palette = preload("res://scripts/ui/palette.gd")

const HEART_SIZE: float = 58.0
const HEART_GAP: float = 14.0
const CURVE_STEPS: int = 36

var _lives: int = 0
var _max_lives: int = 0
var _unit_heart: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_unit_heart = _build_unit_heart()


func set_lives(lives: int, max_lives: int) -> void:
	_lives = clampi(lives, 0, max_lives)
	_max_lives = max_lives
	custom_minimum_size = Vector2(float(max_lives) * (HEART_SIZE + HEART_GAP) - HEART_GAP, HEART_SIZE)
	queue_redraw()


func _draw() -> void:
	if _unit_heart.is_empty():
		_unit_heart = _build_unit_heart()
	for i: int in _max_lives:
		var center: Vector2 = Vector2(float(i) * (HEART_SIZE + HEART_GAP) + HEART_SIZE * 0.5, HEART_SIZE * 0.5)
		var points: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in _unit_heart:
			points.append(center + p * HEART_SIZE)
		if i < _lives:
			draw_colored_polygon(points, Palette.HEART)
			# Soft highlight on the upper-left lobe.
			draw_circle(center + Vector2(-HEART_SIZE * 0.17, -HEART_SIZE * 0.14), HEART_SIZE * 0.07, Color(1.0, 1.0, 1.0, 0.55))
		else:
			draw_colored_polygon(points, Color(1.0, 1.0, 1.0, 0.10))


## Heart curve normalised to fit a 1x1 box centred on the origin.
func _build_unit_heart() -> PackedVector2Array:
	var raw: PackedVector2Array = PackedVector2Array()
	for i: int in CURVE_STEPS:
		var t: float = TAU * float(i) / float(CURVE_STEPS)
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		raw.append(Vector2(x, y))
	var min_p: Vector2 = raw[0]
	var max_p: Vector2 = raw[0]
	for p: Vector2 in raw:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var extent: float = maxf(max_p.x - min_p.x, max_p.y - min_p.y)
	var middle: Vector2 = (min_p + max_p) * 0.5
	var unit: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in raw:
		unit.append((p - middle) / extent * 0.92)
	return unit
